local path="CHDK/SCRIPTS/SX60ROM.LUA"
local files={}
local msgs={}
local oldprint=print
local mode=false
local battery=8000
local firmware="100h"
local key="set"
local stop=false
local reads=0
local base=0xFC000000
local full=33554432
local function run(n) a=n; assert(loadfile(path))() end
print=function(s) msgs[#msgs+1]=s end
get_buildinfo=function() return {platform="sx60hs",platsub=firmware,build_number="1.6.1",build_revision="6355"} end
get_mode=function() return mode,false end
get_vbatt=function() return battery end
get_free_disk_space=function() return 100000 end
wait_click=function() end
is_key=function(k) return k==key end
is_pressed=function(k) return stop and k=="menu" end
sleep=function() end
-- Constant signed negative word proves unsigned little-endian conversion.
peek=function(addr,n) assert(n==4 and addr>=base and addr<base+full and (addr-base)%4==0); reads=reads+1; return -2147417599 end
bitshru=function(n,k) return math.floor((n%4294967296)/2^k) end
bitand=function(n,mask) assert(mask==255); return n%256 end
os.stat=function(p) return files[p] and {size=files[p].size} or nil end
os.rename=function(src,dst) assert(files[src] and not files[dst]); files[dst]=files[src]; files[src]=nil; return true end
io.open=function(p,m)
  if m=="rb" then
    local f=files[p]; if not f then return nil end
    return {read=function(self,n) return f.first:sub(1,n) end,close=function() return true end}
  end
  assert(m=="wb" and not files[p])
  files[p]={size=0,first=""}
  return {write=function(self,s) local f=files[p]; if f.size==0 then f.first=s:sub(1,4) end; f.size=f.size+#s; return true end,close=function() return true end}
end
firmware="100g"; run(0); assert(reads==0 and not next(files))
firmware="100h"; mode=true; run(0); assert(reads==0 and not next(files))
mode=false; battery=7500; run(0); assert(reads==0)
battery=8000; run(1); assert(reads==0)
key="menu"; run(0); assert(reads==0)
key="set"; run(0)
local p=assert(files["A/ROMP001.BIN"]); assert(p.size==65536 and reads==16384)
assert(p.first==string.char(1,2,1,128))
run(0); assert(files["A/ROMP002.BIN"] and files["A/ROMP001.BIN"]==p)
stop=true; run(0); assert(files["A/ROMP003.TMP"] and not files["A/ROMP003.BIN"])
stop=false; run(1)
assert(files["A/ROMF001.BIN"].size==full)
assert(msgs[#msgs]=="A/ROMF001.BIN")
oldprint("ROM: OK - guards, probe, confirmation, endian, cancellation, full 32 MiB")
