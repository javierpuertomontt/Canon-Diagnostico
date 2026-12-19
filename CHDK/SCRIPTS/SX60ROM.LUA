--[[
@title SX60 ROM (solo leer)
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
local out,tmp,final
local prefix=size==full and "ROMF" or "ROMP"
for n=1,999 do
  local p=string.format("A/%s%03d",prefix,n)
  if not os.stat(p..".BIN") and not os.stat(p..".TMP") then
    out=io.open(p..".TMP","wb")
    if out then tmp=p..".TMP"; final=p..".BIN"; break end
  end
end
if not out then return abort("No se creo archivo") end
local count=0
local function copy_rom()
  local words={}
  for off=0,size-4096,4096 do
    for j=0,1023 do words[j+1]=word(base+off+4*j) end
    local buf=table.concat(words)
    if #buf~=4096 then error("Bloque de tamano incorrecto") end
    local ok,err=out:write(buf)
    if not ok then error(err or "Error de SD") end
    count=count+#buf
    if count%65536==0 then
      local rec,vid=get_mode()
      if rec or vid then error("Cambio de modo") end
      if get_vbatt()<7400 then error("Bateria baja") end
      if is_pressed("menu") then error("Cancelado por usuario") end
      if count%262144==0 or count==size then
        print(string.format("%d%% - %d KiB",math.floor((count/4096)*100/(size/4096)),count/1024))
      end
      sleep(10)
    end
  end
end
local ok,err=pcall(copy_rom)
local closed,result=pcall(function() return out:close() end)
if not ok or not closed or not result then
  print("ROM incompleta: "..tostring(err)); print(tmp); return
end
local st=os.stat(tmp)
if not st or st.size~=size or count~=size or os.stat(final) then
  print("No se valido el tamano"); print(tmp); return
end
local renamed=os.rename(tmp,final)
if not renamed then print("No se pudo renombrar"); print(tmp); return end
print("Lectura terminada:")
print(final)
