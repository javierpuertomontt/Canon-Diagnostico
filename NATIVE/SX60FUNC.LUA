--[[
@title SX60 FUNC N0.4
@chdk_version 1.6
]]
-- Read-only observation of Canon menu state. Ordinary SD writes only.
-- Preserve earlier attempts. Write and close the log before exit_alt.
local function say(s) pcall(print,s) end
if type(os.stat)~="function" or type(io.open)~="function" then
    say("Falta API de archivos"); return
end
local path
for i=1,99 do
    local p=string.format("A/UF4%03d.LOG",i)
    local ok,st=pcall(os.stat,p)
    if not ok then say("Error al revisar SD"); return end
    if not st then path=p; break end
end
if not path then say("Sin nombre libre"); return end
local bytes=0
local function save(data)
    local f=io.open(path,bytes==0 and "wb" or "ab")
    if not f then return false end
    local ok,w=pcall(function() return f:write(data) end)
    local closed,c=pcall(function() return f:close() end)
    if not ok or not w or not closed or not c then return false end
    local st=os.stat(path)
    if not st or st.size~=bytes+#data then return false end
    bytes=bytes+#data
    return true
end
local function record(line)
    local ok,w=pcall(save,line.."\r\n")
    if not ok or not w then say("Error SD: "..path); return false end
    return true
end
local function finish(reason,count,detail)
    if detail and not record("DETAIL "..tostring(detail)) then return end
    if record("END count="..(count or 0).." reason="..reason) then
        say("Registro "..path)
    end
end
if not record("SX60HS FUNC N0.4") then return end
if not record("STAGE START") then return end
local calls={"get_buildinfo","get_propset","autostarted","get_autostart",
    "peek","exit_alt","get_alt_mode","get_mode","get_video_recording",
    "get_shooting","get_prop","is_pressed","get_tick_count","get_vbatt",
    "get_free_disk_space","sleep"}
for _,name in ipairs(calls) do
    if type(_G[name])~="function" then return finish("api",0,name) end
end
local function identity()
    local b=get_buildinfo()
    return b,get_propset(),autostarted(),get_autostart()
end
local ok,b,props,auto,startup=pcall(identity)
if not ok or type(b)~="table" then return finish("identity",0,b) end
if not record("IDENTITY "..tostring(b.platform).." "..tostring(b.platsub)
    .." "..tostring(b.build_number).." "..tostring(b.build_revision)
    .." id="..tostring(b.platformid).." props="..tostring(props)
    .." autostarted="..tostring(auto).." startup="..tostring(startup)) then return end
if b.platform~="sx60hs" or b.platsub~="100h" or b.platformid~=12954
   or b.build_number~="1.6.1" or tostring(b.build_revision)~="6355"
   or props~=8 then return finish("identity",0) end
-- It can also be manually started for troubleshooting. Refuse repeating autostart.
if startup~=0 then return finish("autostart",0,startup) end
local function power()
    return get_vbatt(),get_free_disk_space()
end
local powerok,mv,space=pcall(power)
if not powerok then return finish("power_api",0,mv) end
if not record("POWER mV="..tostring(mv).." free_KiB="..tostring(space)) then return end
if mv<7500 or space<1024 then return finish("power",0) end
local function mode()
    local m=get_prop(50)
    if m<0 then return m+65536 end
    return m
end
local function context()
    local rec,vid,id=get_mode()
    return {rec=rec,vid=vid,id=id,alt=get_alt_mode(),recording=get_video_recording(),
        shooting=get_shooting(),half=is_pressed("shoot_half"),mode=mode()}
end
local function description(c)
    return "rec="..tostring(c.rec).." video="..tostring(c.vid).." id="..tostring(c.id)
        .." alt="..tostring(c.alt).." recording="..tostring(c.recording)
        .." shooting="..tostring(c.shooting).." half="..tostring(c.half)
        .." mode="..tostring(c.mode)
end
local function photo(c)
    return c.rec and not c.vid and not c.alt and not c.recording and not c.shooting and not c.half
end
local good,c=pcall(context)
if not good then return finish("context_api",0,c) end
if not record("BEFORE "..description(c)) then return end
if not record("STAGE EXIT_ALT") then return end
local left,err=pcall(exit_alt)
if not left then return finish("exit_alt",0,err) end
sleep(250)
local ready=0
local lastcontext
for n=1,100 do
    good,c=pcall(context)
    if not good then return finish("context_api",0,c) end
    local desc=description(c)
    if desc~=lastcontext and (n==1 or n%10==0 or (photo(c) and c.mode==32773)) then
        if not record("CONTEXT "..desc) then return end
        lastcontext=desc
    end
    if photo(c) and c.mode==32773 then ready=ready+1 else ready=0 end
    if ready==6 then break end
    sleep(100)
end
if ready~=6 then return finish("not_ready",0,description(c)) end
if not record("STAGE READY") then return end
-- These literal checks are based on the private GM1.00H ROM.
local function landmarks()
    local version="GM1.00H"
    for i=1,#version do
        if peek(0xfc15c1f8+i,1)~=string.byte(version,i) then return false,"version" end
    end
    if peek(0xfc2dec64,4)~=0x27064 or peek(0xfc2de3a8,4)~=0x26fd8
       or peek(0xfc2deb7a,2)~=0x2923 or peek(0xfc2df684,2)~=0x2c0e then
        return false,"map"
    end
    return true
end
if not record("STAGE ROM_CHECK") then return end
local checked,match,detail=pcall(landmarks)
if not checked or not match then return finish("rom",0,detail or match) end
if not record("STAGE TRACE") then return end
if not record("ms,state,pending,item,row,group,option,keys,mode,general,format,size,quality") then return end

local names={"set","up","down","left","right","menu"}
local function sample(c)
    local mask,bit=0,1
    for i=1,#names do
        if is_pressed(names[i]) then mask=mask+bit end
        bit=bit*2
    end
    return string.format("%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d",
        peek(0x26fd8,2),peek(0x26fe0,4)~=0 and 1 or 0,
        peek(0x27064,2),peek(0x27066,2),peek(0x27068,2),peek(0x270aa,2),
        mask,c.mode,peek(0xc240,4)~=0xc23c and 1 or 0,
        get_prop(216),get_prop(224),get_prop(59))
end
-- Buffered in small batches; each successful flush survives subsequent failures.
local queue,count,last={},0,nil
local function flush()
    if #queue==0 then return true end
    local ok,w=pcall(save,table.concat(queue,"\r\n").."\r\n")
    if not ok or not w then say("Error SD: "..path); return false end
    queue={}
    return true
end
say("FUNC 45 s")
local start=get_tick_count()
local lastflush=start
local reason,why="limit",nil
for t=1,1150 do
    local ms=get_tick_count()-start
    if ms<0 or ms>=45000 then reason="time"; break end
    good,c=pcall(context)
    if not good then reason="context_api"; why=c; break end
    if not photo(c) then reason="context"; why=description(c); break end
    if t%20==0 then
        local p,v=pcall(get_vbatt)
        if not p then reason="power_api"; why=v; break end
        if v<7300 then reason="battery"; why=v; break end
    end
    local sampled,data=pcall(sample,c)
    if not sampled then reason="read"; why=data; break end
    if data~=last then
        count=count+1
        queue[#queue+1]=tostring(ms)..","..data
        last=data
    end
    if (#queue>0 and count==1) or #queue>=10 or get_tick_count()-lastflush>=3000 then
        if not flush() then return end
        lastflush=get_tick_count()
    end
    if count>=160 then reason="full"; break end
    sleep(50)
end
if not flush() then return end
finish(reason,count,why)
