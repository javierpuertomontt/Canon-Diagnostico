local path="CHDK/SCRIPTS/SX60ADV.LUA"
local files={}
local msgs={}
local record=true
local movie=1
local battery=8000
local firmware="100h"
local oldprint=print
print=function(s) msgs[#msgs+1]=s end
get_buildinfo=function() return {platform="sx60hs",platsub=firmware,build_number="1.6.1",build_revision="6355"} end
get_mode=function() return record,false,2565 end
get_movie_status=function() return movie end
get_vbatt=function() return battery end
get_free_disk_space=function() return 100000 end
get_zoom=function() return 10 end
get_tv96=function() return 768 end
get_focus=function() error("mock error") end
get_meminfo=function() return {free_size=500000} end
get_dofinfo=function() return {focus_valid=false} end
get_prop=function(id) assert(id==1); return 123 end
require=function(name) if name=="propcase" then return {TV=1} else return {get_raw_width=function() return 4700 end} end end
os.stat=function(p) return files[p] and {size=#files[p]} or nil end
io.open=function(p,mode)
  if mode=="rb" then return nil end
  assert(mode=="wb" and not files[p])
  files[p]=""
  return {write=function(self,s) files[p]=files[p]..s; return true end,close=function() return true end}
end
local function run() assert(loadfile(path))() end
firmware="100g"; run(); assert(not next(files))
firmware="100h"; record=false; run(); assert(not next(files))
record=true; movie=4; run(); assert(not next(files))
movie=1; battery=7000; run(); assert(not next(files))
battery=8000; run()
local s=assert(files["A/ADV_001.TXT"])
for _,v in ipairs({"estado=COMPLETO","get_raw_width=4700","TV=123","enfoque_mm=N/D","tv96=768","dof.focus_valid=false"}) do assert(s:find(v,1,true),v) end
run(); assert(files["A/ADV_002.TXT"] and files["A/ADV_001.TXT"]==s)
oldprint("ADV: OK - guards, read-only report, missing API, numbering")
