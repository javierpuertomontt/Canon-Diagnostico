-- Synthetic snapshots. Run from repository root with Lua 5.1.
local script=assert(loadfile("NATIVE/SX60FUNC.LUA"))
local say=print
local scenarios=0
local function run(s)
    scenarios=scenarios+1
    local time,alt,reads,exits=0,true,0,0
    local files={["A/UFN001.LOG"]="old",["A/UFN002.TMP"]="old"}
    local out={}
    function print(m) out[#out+1]=m end
    function get_buildinfo() return {platform="sx60hs",platsub=s.sub or "100h",
        platformid=12954,build_number="1.6.1",build_revision=s.rev or "6355"} end
    function get_propset() return 8 end
    function autostarted() return not s.manual end
    function get_autostart() return s.always and 1 or 0 end
    function exit_alt() exits=exits+1; alt=s.stuck or false end
    function get_alt_mode() return alt end
    function sleep(n) time=time+n; assert(time<62000) end
    function get_tick_count() return s.frozen and 0 or time end
    function get_mode() return not s.play, s.video or false, 0 end
    function get_shooting() return false end
    function get_video_recording() return false end
    function get_free_disk_space() return s.lowspace and 60 or 20000 end
    function get_vbatt() return s.low and 7100 or 8000 end
    function get_prop(id)
        if id==50 then return (s.wrongdial or (time>=8000 and time<10000)) and -32766 or -32763 end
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
        return fields[a][2]
    end
    os.stat=function(p) if files[p] then return {size=#files[p]} end end
    os.rename=function(a,b)
        assert(not files[b] and files[a])
        if s.rename then return nil end
        files[b],files[a]=files[a],nil; return true
    end
    io.open=function(p,m)
        assert(p=="A/UFN003.TMP" and m=="wb" and not files[p])
        if s.open then return nil end
        files[p]=""
        return {write=function(_,v) files[p]=s.partial and "x" or v; return true end,
            close=function() return not s.close end}
    end
    math=nil
    script()
    assert(files["A/UFN001.LOG"]=="old" and files["A/UFN002.TMP"]=="old")
    return files["A/UFN003.LOG"],files["A/UFN003.TMP"],reads,time
end
local log,tmp,reads,time=run({})
assert(log and not tmp and reads>0 and time>=45000)
assert(log:find("END count=13 reason=time",1,true),log)
assert(log:find(",1,32773,0,1,0,2",1,true) and log:find(",16,32773,",1,true))
assert(log:find(",0,32770,",1,true) and log:find(",3,6,2,16,",1,true))
for _,name in ipairs({"sub","rev","manual","always","video","play","stuck","wrongdial","low","lowspace"}) do
    local l,t,r=run({[name]=true})
    assert(not l and not t and r==0,name)
end
for _,name in ipairs({"badmap","badver","menu","open"}) do
    local l,t=run({[name]=true}); assert(not l and not t,name)
end
for _,name in ipairs({"partial","close","rename"}) do
    local l,t=run({[name]=true}); assert(not l and t,name)
end
assert(run({noisy=true}):find("END count=160 reason=full",1,true))
assert(run({frozen=true}):find("reason=limit",1,true))
say("SX60 FUNC simulated scenarios",scenarios)
