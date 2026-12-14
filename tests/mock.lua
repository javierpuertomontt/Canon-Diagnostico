-- Run from repository root using Lua 5.1.
local script="CHDK/SCRIPTS/SX60DIAG.LUA"
local files={}
local messages={}
local current="100h"
local record=false
local battery=8000
local free=100000
local fail=false
local oldprint=print
print=function(...) messages[#messages+1]=tostring((...)) end
get_buildinfo=function() return {platform="sx60hs",platsub=current,version="1.6.1",os="dryos",digic=6} end
get_mode=function() return record,false,0 end
get_free_disk_space=function() return free end
get_vbatt=function() return battery end
get_meminfo=function() return {total_size=2000000,free_size=1000000} end
get_temperature=function(n) if n==1 then error("mock error") end return 25 end
get_propset=function() return 7 end
get_disk_size=function() return 64000000 end
os.stat=function(path) return files[path] and {} or nil end
io.open=function(path,mode)
  if mode=="rb" then
    if not files[path] then return nil end
    return {close=function() return true end}
  end
  assert(mode=="wb")
  assert(not files[path],"overwrite attempted")
  files[path]=""
  return {write=function(self,s)
    if fail then return nil,"mock IO failure" end
    files[path]=files[path]..s
    return true
  end,close=function() return true end}
end
local function run() assert(loadfile(script))() end
current="100g"; run(); assert(next(files)==nil)
current="100h"; record=true; run(); assert(next(files)==nil)
record=false; battery=6000; run(); assert(next(files)==nil)
battery=8000; free=10; run(); assert(next(files)==nil)
free=100000; run()
local a=assert(files["A/SX60_001.TXT"])
assert(a:find("estado=COMPLETO",1,true))
assert(a:find("temperatura_sensor_C=N/D",1,true))
assert(a:find("build.platsub=100h",1,true))
run()
assert(files["A/SX60_001.TXT"]==a)
assert(files["A/SX60_002.TXT"])
fail=true; run()
assert(files["A/SX60_003.TXT"]=="")
assert(messages[#messages-1]=="Informe incompleto")
oldprint("OK: incompatible, record, battery, space, report, missing API, no overwrite, IO failure")
