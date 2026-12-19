--[[
@title SX60 FUNC N0.3
@chdk_version 1.6
]]
-- Only for the one-shot SX60HS 100h kit. No key emulation, no captures,
-- no native calls, no changes to Canon settings or CHDK configuration.
local function stop(s) print(s) end
local b=get_buildinfo()
if type(b)~="table" or b.platform~="sx60hs" or b.platsub~="100h"
   or b.platformid~=12954 or b.build_number~="1.6.1"
   or tostring(b.build_revision)~="6355" or get_propset()~=8 then
    return stop("Solo SX60HS 100h / 6355")
end
if not autostarted() or get_autostart()~=0 then return stop("Use el kit de un inicio") end
if type(peek)~="function" or type(exit_alt)~="function" or type(get_alt_mode)~="function"
   or type(os.stat)~="function" or type(os.rename)~="function"
   or type(get_video_recording)~="function" then return stop("Falta API de CHDK") end

-- CHDK starts a GUI script inside ALT. Let Canon receive its own buttons.
exit_alt()
local function mode()
    local m=get_prop(50)
    if m<0 then return m+65536 end
    return m
end
local function photo()
    local rec,vid=get_mode()
    return rec and not vid and not get_alt_mode() and not get_video_recording()
        and not get_shooting() and not is_pressed("shoot_half")
end
local ready=0
for n=1,100 do
    sleep(100)
    if photo() and mode()==32773 then ready=ready+1 else ready=0 end
    if ready==6 then break end
end
if ready~=6 then return stop("Se requiere foto en P") end
if get_vbatt()<7500 or get_free_disk_space()<1024 then return stop("Revise bateria y SD") end

-- Match several static landmarks before sampling fixed scalar fields.
local version="GM1.00H"
for i=1,#version do
    if peek(0xfc15c1f8+i,1)~=string.byte(version,i) then return stop("Firmware distinto") end
end
if peek(0xfc2dec64,4)~=0x27064 or peek(0xfc2de3a8,4)~=0x26fd8
   or peek(0xfc2deb7a,2)~=0x2923 or peek(0xfc2df684,2)~=0x2c0e then
    return stop("Mapa no reconocido")
end
local base
for i=1,99 do
    local name=string.format("A/UFN%03d",i)
    if not os.stat(name..".LOG") and not os.stat(name..".TMP") then base=name; break end
end
if not base then return stop("Sin nombre libre") end

local names={"set","up","down","left","right","menu"}
local function keys()
    local mask,bit=0,1
    for i=1,#names do
        if is_pressed(names[i]) then mask=mask+bit end
        bit=bit*2
    end
    return mask
end
local function general() return peek(0xc240,4)~=0xc23c end
local function sample(k)
    -- No RAM pointers followed or written. Keep candidate labels provisional.
    return string.format("%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d",
        peek(0x26fd8,2),peek(0x26fe0,4)~=0 and 1 or 0,
        peek(0x27064,2),peek(0x27066,2),peek(0x27068,2),peek(0x270aa,2),
        k,mode(),general() and 1 or 0,get_prop(216),get_prop(224),get_prop(59))
end
local lines={"SX60HS GM1.00H FUNC N0.3 CHDK 1.6.1-6355",
    "ms,state,pending,item,row,group,option,keys,mode,general,format,size,quality"}
local last,reason=nil,"limit"
local count=0
print("FUNC 45 s - Pulsa SET")
local start=get_tick_count()
for t=1,1150 do
    local ms=get_tick_count()-start
    if ms<0 or ms>=45000 then reason="time"; break end
    if not photo() then reason="context"; break end
    if t%20==0 and get_vbatt()<7300 then reason="battery"; break end
    local k=keys()
    local ok,data=pcall(sample,k)
    if not ok then reason="read"; break end
    if data~=last then
        count=count+1
        lines[#lines+1]=tostring(ms)..","..data
        last=data
        if count>=160 then reason="full"; break end
    end
    sleep(50)
end
-- Wait briefly for idle, including release of the last physical key.
local idle=0
for i=1,50 do
    sleep(100)
    if photo() and keys()==0 and not general() then idle=idle+1 else idle=0 end
    if idle==4 then break end
end
if idle~=4 or get_vbatt()<7200 or get_free_disk_space()<128 then
    return stop("Sin guardar: revise estado")
end
local tmp,final=base..".TMP",base..".LOG"
if os.stat(tmp) or os.stat(final) then return stop("Nombre ocupado") end
lines[#lines+1]="END count="..count.." reason="..reason
local data=table.concat(lines,"\r\n").."\r\n"
local f=io.open(tmp,"wb")
if not f then return stop("Error al crear TMP") end
local ok,w=pcall(function() return f:write(data) end)
local closed,c=pcall(function() return f:close() end)
local st=os.stat(tmp)
if not ok or not w or not closed or not c or not st or st.size~=#data
   or os.stat(final) or not os.rename(tmp,final) then
    return stop("Incompleto: revise TMP")
end
print("Guardado "..final)
