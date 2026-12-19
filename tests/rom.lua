local path="CHDK/SCRIPTS/SX60ROM.LUA"
local files={}
local msgs={}
local oldprint=print
local hostfloor=math.floor
math=nil -- CHDK has a reduced math API: do not rely on host Lua math.
local mode=false
local battery=8000
local firmware="100h"
local key="set"
local stop=false
local fail_display=false
local bad_addr=nil
local reads=0
local base=0xFC000000
local full=33554432
local nativepcall=pcall
local protected=0
pcall=function(fn,...)
  protected=protected+1
  local ok,x,y,z=nativepcall(fn,...)
  protected=protected-1
  return ok,x,y,z
end
local function run(n)
  a=n
  local co=coroutine.create(assert(loadfile(path)))
  repeat
    local ok,err=coroutine.resume(co)
    assert(ok,err)
  until coroutine.status(co)=="dead"
end
print=function(s)
  if fail_display and s:find("Bytes:",1,true) then error("simulated console failure") end
  msgs[#msgs+1]=s
end
get_buildinfo=function() return {platform="sx60hs",platsub=firmware,build_number="1.6.1",build_revision="6355"} end
get_mode=function() return mode,false end
get_vbatt=function() return battery end
get_free_disk_space=function() return 100000 end
wait_click=function() end
is_key=function(k) return k==key end
is_pressed=function(k) return stop and k=="menu" end
local yields=0
sleep=function()
  assert(protected==0,"CHDK 5.1 cannot yield inside pcall")
  yields=yields+1
  coroutine.yield()
end
-- Constant signed negative word proves unsigned little-endian conversion.
peek=function(addr,n) assert(n==4 and addr>=base and addr<base+full and (addr-base)%4==0); reads=reads+1; if addr==bad_addr then error("simulated read failure") end; return -2147417599 end
bitshru=function(n,k) return hostfloor((n%4294967296)/2^k) end
bitand=function(n,mask) assert(mask==255); return n%256 end
os.stat=function(p) return files[p] and {size=files[p].size} or nil end
os.rename=function(src,dst) assert(files[src] and not files[dst]); files[dst]=files[src]; files[src]=nil; return true end
io.open=function(p,m)
  if m=="rb" then
    local f=files[p]; if not f then return nil end
    return {read=function(self,n) return f.first:sub(1,n) end,close=function() return true end}
  end
  assert(m=="ab" or (m=="wb" and not files[p]))
  if not files[p] then files[p]={size=0,first="",contents=""} end
  return {write=function(self,s)
    local f=files[p]
    if f.size==0 then f.first=s:sub(1,4) end
    f.size=f.size+#s
    if m=="ab" then f.contents=f.contents..s end
    return true
  end,close=function() return true end}
end
firmware="100g"; run(0); assert(reads==0 and not next(files))
firmware="100h"; mode=true; run(0); assert(reads==0 and not next(files))
mode=false; battery=7500; run(0); assert(reads==0)
battery=8000; run(1); assert(reads==0)
key="menu"; run(0); assert(reads==0)
key="set"; run(0)
local p=assert(files["A/ROMP001.BIN"]); assert(p.size==65536 and reads==16384)
assert(p.first==string.char(1,2,1,128))
fail_display=true; run(0); fail_display=false
assert(files["A/ROMP002.BIN"] and files["A/ROMP001.BIN"]==p)
assert(files["A/ROMP002.LOG"].contents:find("AVISO pantalla=",1,true))
assert(files["A/ROMP002.LOG"].contents:find("COMPLETO bytes=65536",1,true))
stop=true; run(0); assert(files["A/ROMP003.TMP"] and not files["A/ROMP003.BIN"])
stop=false; run(1)
assert(files["A/ROMF001.BIN"].size==full)
assert(yields==511,"full dump must yield at every non-final 64KiB boundary")
assert(files["A/ROMF001.LOG"].contents:find("COMPLETO bytes=33554432",1,true))
assert(files["A/ROMP003.LOG"].contents:find("Cancelado por usuario",1,true))
assert(msgs[#msgs]=="A/ROMF001.BIN")
assert(files["A/ROMF001.LOG"].contents:find("PROGRESO bytes=131072",1,true))
assert(files["A/ROMF001.LOG"].contents:find("ETAPA verificar BIN",1,true))
bad_addr=base+65536; run(1)
assert(files["A/ROMF002.TMP"].size==65536 and not files["A/ROMF002.BIN"])
assert(files["A/ROMF002.LOG"].contents:find("simulated read failure",1,true))
oldprint("ROM: OK - no math library, display failure, probe, full 32 MiB, read failure, guards")
