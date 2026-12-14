--[[
@title SX60 Diagnostico 1.0
@chdk_version 1.6
]]
-- Read-only camera queries. Only writes a new report to SD.
local VERSION = "1.0.0"
local function safe(name,...)
  local fn = _G[name]
  if type(fn) ~= "function" then return false,"API no disponible" end
  return pcall(fn,...)
end
local ok,bi = safe("get_buildinfo")
if not ok or type(bi) ~= "table" or
   bi.platform ~= "sx60hs" or bi.platsub ~= "100h" then
  print("Modelo/firmware incompatible")
  print("Se requiere SX60HS 100h")
  return
end
local rok,record,video,mode = safe("get_mode")
if not rok or record or video then
  print("Use modo reproduccion")
  return
end
local sok,space = safe("get_free_disk_space")
if not sok or type(space) ~= "number" or space < 1024 then
  print("Espacio SD insuficiente")
  return
end
local bok,batt = safe("get_vbatt")
if not bok or type(batt) ~= "number" or batt < 7000 then
  print("Cargue la bateria")
  return
end
local f,path
for n=1,999 do
  local candidate=string.format("A/SX60_%03d.TXT",n)
  local old=io.open(candidate,"rb")
  if old then old:close()
  else
    -- Check existence via stat where supported, before creating.
    if not os.stat or not os.stat(candidate) then
      f=io.open(candidate,"wb")
      if f then path=candidate; break end
    end
  end
end
if not f then print("No se pudo crear informe"); return end
local errors=0
local function write(s)
  local result,err=f:write(s.."\r\n")
  if not result then error(err or "Error de escritura") end
end
local function value(v)
  if v==nil then return "N/D" end
  return (tostring(v):gsub("[\r\n]"," "))
end
local function field(k,v) write(k.."="..value(v)) end
local function table_fields(prefix,t,keys)
  if type(t)~="table" then field(prefix,"N/D"); errors=errors+1; return end
  for _,k in ipairs(keys) do field(prefix.."."..k,t[k]) end
end
local function query(k,name,...)
  local good,a,b,c=safe(name,...)
  if not good or a==nil then
    field(k,"N/D"); field(k..".nota",good and "sin dato" or a)
    errors=errors+1
  else
    field(k,a)
    if b~=nil then field(k..".2",b) end
    if c~=nil then field(k..".3",c) end
  end
end
local function mem(label,...)
  local good,t=safe("get_meminfo",...)
  if not good then field(label,"N/D"); errors=errors+1; return end
  table_fields(label,t,{"name","chdk_malloc","chdk_start","chdk_size",
    "start_address","end_address","total_size","allocated_size","allocated_peak",
    "allocated_count","free_size","free_block_max_size","free_block_count"})
end
local function collect()
  write("CANON DIAGNOSTICO - INFORME LOCAL")
  field("version",VERSION)
  field("fecha_camara",os.date("%Y-%m-%d %H:%M:%S"))
  write("[IDENTIDAD CHDK]")
  table_fields("build",bi,{"platform","platsub","platformid","version","build_number",
    "build_revision","build_date","build_time","os","digic"})
  write("Nota: platsub identifica el firmware objetivo de la compilacion CHDK.")
  query("propset","get_propset")
  write("[MEMORIA - bytes; heaps, no RAM fisica total]")
  mem("heap_activo")
  mem("heap_system","system")
  mem("heap_exmem","exmem")
  write("[ALIMENTACION Y TEMPERATURA]")
  field("bateria_mV",batt)
  query("temperatura_optica_C","get_temperature",0)
  query("temperatura_sensor_C","get_temperature",1)
  query("temperatura_bateria_C","get_temperature",2)
  write("[TARJETA SD - KiB]")
  query("capacidad_KiB","get_disk_size")
  field("libre_KiB",space)
  query("fotos_jpg_estimadas","get_jpg_count")
  query("fotos_raw_estimadas","get_raw_count")
  write("[ESTADO Y CAPACIDADES]")
  field("modo_reproduccion",not record)
  field("modo_video",video)
  field("modo_id",mode)
  query("pasos_zoom","get_zoom_steps")
  query("posicion_zoom","get_zoom")
  query("nd_tipo","get_nd_present")
  query("raw_chdk_habilitado","get_raw")
  query("estado_video","get_movie_status")
  write("En reproduccion no se mide exposicion ni enfoque activos.")
  write("No se cambia el modo de captura ni se realizan disparos.")
  write("[API DISPONIBLE - no implica compatibilidad fisica]")
  for _,name in ipairs({"get_iso_market","get_iso_real","get_tv96","get_av96",
    "get_focus","get_focus_mode","get_dofinfo","get_shooting","get_video_recording",
    "get_movie_status","get_raw","get_nd_present","get_zoom_steps","get_prop",
    "get_meminfo","get_temperature"}) do
    field("api."..name,type(_G[name])=="function")
  end
  write("[FIN]")
  field("consultas_sin_dato",errors)
  field("estado","COMPLETO")
end
local done,err=pcall(collect)
if not done then
  pcall(write,"estado=INCOMPLETO")
  pcall(field,"error",err)
end
local closed,ret=pcall(function() return f:close() end)
if done and closed and ret then
  print("Informe listo:")
  print(path)
else
  print("Informe incompleto")
  print(path)
end
