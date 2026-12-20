-- Synthetic snapshots, including failures before and after leaving ALT.
local script=assert(loadfile("NATIVE/SX60FUNC.LUA"))
local say=print
local scenarios=0
local function run(s)
    scenarios=scenarios+1
    local time,alt,reads,exits,writes=0,true,0,0,0
    local files={["A/UF4001.LOG"]="old",["A/UF4002.LOG"]="older"}
    local path="A/UF4003.LOG"
    function print(m) end
    function get_buildinfo() return {platform="sx60hs",platsub=s.sub or "100h",
        platformid=12954,build_number="1.6.1",build_revision=s.rev or "6355"} end
    function get_propset() return 8 end
    function autostarted() return not s.manual end
    function get_autostart() return s.always and 1 or 0 end
    function exit_alt()
        assert(files[path]:find("STAGE EXIT_ALT",1,true))
        exits=exits+1
        if s.exit_error then error("ALT error") end
        alt=s.stuck or false
    end
    function get_alt_mode() return alt end
    function sleep(n)
        time=time+n; assert(time<80000)
        if s.interrupt and time>=s.interrupt then error("simulated interruption") end
    end
    function get_tick_count() return s.frozen and 0 or time end
    function get_mode() return not s.play and not(s.contextloss and time>=3500), s.video or false, 0 end
    function get_shooting() return s.shooting or false end
    function get_video_recording() return s.recording or false end
    function get_free_disk_space() return s.lowspace and 60 or 20000 end
    function get_vbatt() return (s.low or (s.drain and time>=3500)) and 7100 or 8000 end
    function get_prop(id)
        if id==50 then
            if s.prop_error then error("prop read failed") end
            return (s.wrongdial or (time>=8000 and time<10000)) and -32766 or -32763
        end
        if id==216 then return 1 end
        if id==224 then return 0 end
        assert(id==59); return 2
    end
    function is_pressed(k)
        if k=="set" then return time>=1000 and time<1200 or time>=5000 and time<5200 end
        if k=="down" then return time>=2000 and time<2200 end
        if k=="right" then return time>=3000 and time<3200 end
        if k=="left" then return time>=4000 and time<4200 end
        if k=="menu" then return s.menu or false end
        return false
    end
    function peek(a,n)
        reads=reads+1
        assert(exits==1 and not alt)
        assert(files[path]:find("STAGE ROM_CHECK",1,true))
        if a>=0xfc15c1f9 and a<=0xfc15c1ff then
            assert(n==1)
            return string.byte(s.badver and "GM1.00B" or "GM1.00H",a-0xfc15c1f8)
        end
        local fields={
            [0xfc2dec64]={4,s.badmap and 1 or 0x27064},[0xfc2de3a8]={4,0x26fd8},
            [0xfc2deb7a]={2,0x2923},[0xfc2df684]={2,0x2c0e},
            [0xc240]={4,s.menu and 1 or 0xc23c},[0x26fd8]={2,time>=1000 and time<5000 and 1 or 0},
            [0x26fe0]={4,0},[0x27064]={2,10},[0x27066]={2,time>=2000 and 3 or 2},
            [0x27068]={2,6},[0x270aa]={2,s.noisy and time or (time>=3000 and time<4000 and 2 or 0)}}
        assert(fields[a] and fields[a][1]==n)
        if a<0xfc000000 then
            assert(files[path]:find("STAGE TRACE",1,true))
            if s.read and time>3500 then error("read failed") end
        end
        return fields[a][2]
    end
    if s.missing then get_prop=nil end
    os.stat=function(p) if files[p] then return {size=#files[p]} end end
    io.open=function(p,m)
        assert(p==path)
        if s.open then return nil end
        if m=="wb" then assert(not files[p]); files[p]="" else assert(m=="ab" and files[p]) end
        writes=writes+1
        if s.writefail and writes>=s.writefail then return nil end
        return {write=function(_,v) files[p]=files[p]..(s.partial and "x" or v); return true end,
            close=function() return not s.close end}
    end
    math=nil
    local ok,why=pcall(script)
    if not s.interrupt then assert(ok,why) else assert(not ok) end
    assert(files["A/UF4001.LOG"]=="old" and files["A/UF4002.LOG"]=="older")
    return files[path],reads,time
end
local log,reads,time=run({})
assert(log and reads>0 and time>=45000)
assert(log:find("STAGE START",1,true) and log:find("STAGE READY",1,true))
assert(log:match("END count=%d+ reason=time"))
assert(log:find(",1,32773,0,1,0,2",1,true) and log:find(",16,32773,",1,true))
assert(log:find(",0,32770,",1,true) and log:find(",3,6,2,16,",1,true))
for _,case in ipairs({
    {"sub","identity"},{"rev","identity"},{"always","autostart"},{"video","not_ready"},
    {"play","not_ready"},{"stuck","not_ready"},{"wrongdial","not_ready"},
    {"shooting","not_ready"},{"recording","not_ready"},{"low","power"},
    {"lowspace","power"},{"exit_error","exit_alt"},{"prop_error","context_api"},{"missing","api"}
}) do
    local l,r=run({[case[1]]=true})
    assert(l and l:find("reason="..case[2],1,true) and r==0,case[1])
end
for _,name in ipairs({"badmap","badver"}) do
    local l=run({[name]=true}); assert(l:find("reason=rom",1,true) and not l:find("STAGE TRACE",1,true))
end
assert(run({read=true}):find("reason=read",1,true))
assert(run({contextloss=true}):find("reason=context",1,true))
assert(run({drain=true}):find("reason=battery",1,true))
assert(run({manual=true}):find("autostarted=false",1,true))
assert(run({menu=true}):find("reason=time",1,true))
assert(run({noisy=true}):find("END count=160 reason=full",1,true))
assert(run({frozen=true}):find("reason=limit",1,true))
local partial=run({interrupt=4200})
assert(partial:find("STAGE TRACE",1,true) and not partial:find("END count=",1,true))
assert(partial:find(",1,32773,",1,true))
local denied,r=run({open=true}); assert(not denied and r==0)
for _,scenario in ipairs({{partial=true},{close=true},{writefail=4}}) do
    local l,n=run(scenario); assert(l and n==0 and not l:find("STAGE TRACE",1,true))
end
say("SX60 FUNC N0.4 simulated scenarios",scenarios)
