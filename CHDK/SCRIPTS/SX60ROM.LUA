--[[
@title SX60 ROM v2.2
@chdk_version 1.6
@param a Lectura 0=prueba 1=ROM
@default a 0
@range a 0 1
]]
-- No poke/native calls or firmware writes. Target fixed, no arbitrary addresses.
-- ROM map: SX60HS port documentation, 0xFC000000 + 32 MiB.
local base=0xFC000000
local sample=65536
local full=33554432
local size=(a==1) and full or sample
local function abort(msg) print(msg); return end
local b=get_buildinfo()
if type(b)~="table" or b.platform~="sx60hs" or b.platsub~="100h" or b.build_number~="1.6.1" or tostring(b.build_revision)~="6355" then
  return abort("Solo SX60HS 100h / 6355")
end
local rec,vid=get_mode()
if rec or vid then return abort("Use modo reproduccion") end
if get_vbatt()<7600 then return abort("Cargue bateria al 100%") end
if get_free_disk_space()<65536 then return abort("SD sin espacio (64MiB)") end
if type(peek)~="function" or type(bitand)~="function" or type(bitshru)~="function" or type(os.stat)~="function" or type(os.rename)~="function" then
  return abort("API requerida ausente")
end
if a~=nil and a~=0 and a~=1 then return abort("Parametro invalido") end
local function word(addr)
  local w=peek(addr,4)
  if type(w)~="number" then error("Lectura de ROM fallida") end
  return string.char(bitand(w,255),bitand(bitshru(w,8),255),bitand(bitshru(w,16),255),bitand(bitshru(w,24),255))
end
if size==full then
  -- Require a completed probe file from this card and compare its first word.
  local found=false
  for n=1,999 do
    local path=string.format("A/ROMP%03d.BIN",n)
    local st=os.stat(path)
    if st and st.size==sample then
      local f=io.open(path,"rb")
      if f then
        local data=f:read(4); f:close()
        local good,w=pcall(word,base)
        if good and data==w then found=true; break end
      end
    end
  end
  if not found then return abort("Primero lectura 0=prueba") end
end
-- Require a fresh SET confirmation for both modes, avoiding saved parameter/autostart surprises.
print(size==full and "ROM completa: 32 MiB" or "Prueba ROM: 64 KiB")
print("SET confirma; MENU cancela")
local confirmed=false
for i=1,300 do
  wait_click(100)
  if is_key("menu") then return abort("Cancelado") end
  if is_key("set") then confirmed=true; break end
end
if not confirmed then return abort("Sin confirmacion") end
local out,tmp,final,logpath
local prefix=size==full and "ROMF" or "ROMP"
for n=1,999 do
  local p=string.format("A/%s%03d",prefix,n)
  if not os.stat(p..".BIN") and not os.stat(p..".TMP") and not os.stat(p..".LOG") then
    out=io.open(p..".TMP","wb")
    if out then tmp=p..".TMP"; final=p..".BIN"; logpath=p..".LOG"; break end
  end
end
if not out then return abort("No se creo archivo") end
local count=0
-- Append and close the log at each checkpoint, so diagnostics survive a failed run.
local function logline(s)
  local l=io.open(logpath,"ab")
  if not l then return false end
  local w=l:write(s.."\r\n")
  local c=l:close()
  return w~=nil and w~=false and c~=nil and c~=false
end
local function fail(msg)
  pcall(logline,"ERROR="..tostring(msg).." bytes="..count)
  pcall(print,msg)
  pcall(print,tmp)
  pcall(print,logpath)
end
if not logline("SX60 ROM v2.2 esperado="..size.." inicio_mV="..get_vbatt()) then
  pcall(function() out:close() end)
  print("No se creo registro LOG")
  return
end

-- CHDK Lua 5.1 cannot yield (sleep/wait_click) from a protected C call.
-- Protect each small non-yielding read/write block, not the whole loop.
local words={}
local function copy_block(off)
  for j=0,1023 do words[j+1]=word(base+off+4*j) end
  local buf=table.concat(words)
  if #buf~=4096 then error("Bloque de tamano incorrecto") end
  local ok,err=out:write(buf)
  if not ok then error(err or "Error de SD") end
  count=count+#buf
end
local function checkpoint()
  local rec,vid=get_mode()
  if rec or vid then error("Cambio de modo") end
  local mv=get_vbatt()
  if mv<7400 then error("Bateria baja: "..mv.." mV") end
  if is_pressed("menu") then error("Cancelado por usuario") end
  return mv
end
local ok,err=true,nil
for off=0,size-4096,4096 do
  ok,err=pcall(copy_block,off)
  if not ok then break end
  if count%65536==0 then
    local good,mv=pcall(checkpoint)
    if not good then ok=false; err=mv; break end
    if count==65536 or count==131072 or count%1048576==0 or count==size then
      if not logline("PROGRESO bytes="..count.." bateria_mV="..mv) then
        ok=false; err="Error al guardar LOG"; break
      end
    end
    if count==65536 or count%262144==0 or count==size then
      -- CHDK Lua uses integers and may not expose math.floor.
      -- Reporting is optional: a console error must not abort file copying.
      local shown,why=pcall(print,"Bytes: "..count.." / "..size)
      if not shown then pcall(logline,"AVISO pantalla="..tostring(why)) end
    end
    -- MUST be outside pcall: this CHDK function yields the script.
    if count<size then sleep(10) end
  end
end
pcall(logline,"ETAPA cerrar bytes="..count)
local closed,result,closeerr=pcall(function() return out:close() end)
if not ok then fail("ROM incompleta: "..tostring(err)); return end
if not closed or not result then fail("Error cerrar: "..tostring(closeerr or result)); return end
pcall(logline,"ETAPA verificar TMP")
local statok,st=pcall(os.stat,tmp)
if not statok then fail("Error stat: "..tostring(st)); return end
if not st or st.size~=size or count~=size or os.stat(final) then
  fail("Tamano no validado: "..tostring(st and st.size)); return
end
pcall(logline,"ETAPA renombrar")
local renameok,renamed,rerr=pcall(os.rename,tmp,final)
if not renameok or not renamed then
  fail("Tamano completo; renombrado fallo: "..tostring(rerr or renamed)); return
end
pcall(logline,"ETAPA verificar BIN")
local verifiedok,verified=pcall(os.stat,final)
if not verifiedok or not verified or verified.size~=size then
  fail("No se verifico BIN final"); return
end
logline("COMPLETO bytes="..count.." archivo="..final)
print("Lectura terminada:")
print(final)
