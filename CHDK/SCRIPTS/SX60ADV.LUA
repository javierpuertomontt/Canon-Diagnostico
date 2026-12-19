--[[
@title SX60 Diagnostico V2
@chdk_version 1.6
]]
-- Query-only in still-photo capture mode. No key simulation, hooks or lens commands.
local function safe(name,...)
  local f=_G[name]
  if type(f)~="function" then return false,"API ausente" end
  return pcall(f,...)
end
local ok,b= safe("get_buildinfo")
if not ok or type(b)~="table" or b.platform~="sx60hs" or b.platsub~="100h" or b.build_number~="1.6.1" or tostring(b.build_revision)~="6355" then
  print("Solo SX60HS 100h / 6355"); return
end
local ok,rec,vid,mode=safe("get_mode")
if not ok or not rec or vid then print("Use modo foto P o M"); return end
local ok,movie=safe("get_movie_status")
if not ok or (movie~=0 and movie~=1) then print("Detenga el video"); return end
local ok,v=safe("get_vbatt")
if not ok or type(v)~="number" or v<7300 then print("Cargue la bateria"); return end
local ok,free=safe("get_free_disk_space")
if not ok or type(free)~="number" or free<1024 then print("SD sin espacio"); return end
local f,path
for n=1,999 do
  local p=string.format("A/ADV_%03d.TXT",n)
  if not os.stat(p) then
    local old=io.open(p,"rb")
    if old then old:close() else
      f=io.open(p,"wb")
      if f then path=p; break end
    end
  end
end
if not f then print("No se creo informe"); return end
local nd=0
local function write(s)
  local r,e=f:write(s.."\r\n")
  if not r then error(e or "Escritura fallida") end
end
local function field(k,val)
  if val==nil then val="N/D"; nd=nd+1 end
  write(k.."="..(tostring(val):gsub("[\r\n]"," ")))
end
local function ask(k,name,...)
  local ok,val=safe(name,...)
  if ok and (type(val)=="number" or type(val)=="boolean" or type(val)=="string") then field(k,val)
  else field(k,nil); if not ok then field(k..".nota",val) end end
end
local function fields(t,prefix,keys)
  if type(t)~="table" then field(prefix,nil); return end
  for _,k in ipairs(keys) do field(prefix.."."..k,t[k]) end
end
local function group(heading,apis)
  print(heading)
  write("["..heading.."]")
  for _,a in ipairs(apis) do ask(a[1],a[2]) end
end
local function body()
  write("CANON DIAGNOSTICO AVANZADO - V2.0")
  field("fecha_camara",os.date("%Y-%m-%d %H:%M:%S"))
  field("build.platform",b.platform); field("build.platsub",b.platsub)
  field("build.build_number",b.build_number); field("build.build_revision",b.build_revision)
  field("modo_id",mode); field("modo_captura",rec); field("modo_video",vid)
  field("bateria_inicio_mV",v); field("libre_KiB",free)
  write("Sin medio disparo ni captura: mediciones de exposición/enfoque pueden estar desactualizadas.")
  group("EXPOSICION",{
    {"iso_mercado","get_iso_market"},{"iso_real","get_iso_real"},{"tv96","get_tv96"},{"av96","get_av96"},
    {"sv96","get_sv96"},{"bv96","get_bv96"},{"tv_usuario96","get_user_tv96"},{"av_usuario96","get_user_av96"},
    {"av_min96","get_min_av96"},{"iso_modo","get_iso_mode"},{"drive_modo","get_drive_mode"},
    {"flash_modo","get_flash_mode"},{"flash_listo","get_flash_ready"},{"estabilizador_modo","get_IS_mode"},
    {"medio_disparo_listo","get_shooting"}
  })
  group("OPTICA Y ENFOQUE",{
    {"zoom_posicion","get_zoom"},{"zoom_pasos","get_zoom_steps"},{"enfoque_mm","get_focus"},
    {"enfoque_modo","get_focus_mode"},{"enfoque_ok","get_focus_ok"},{"enfoque_estado","get_focus_state"},
    {"nd_tipo","get_nd_present"}
  })
  local good,d=safe("get_dofinfo")
  fields(good and d or nil,"dof",{"hyp_valid","focus_valid","aperture","coc","focal_length","eff_focal_length","focus","near","far","dof","hyp_dist","min_stack_dist"})
  group("CAPTURA Y ALMACENAMIENTO",{
    {"raw_chdk","get_raw"},{"jpg_restantes_estimadas","get_jpg_count"},{"raw_restantes_estimadas","get_raw_count"},
    {"orientacion","get_orientation_sensor"},{"boton_video","get_video_button"},{"estado_video","get_movie_status"},{"propset","get_propset"}
  })
  print("Sensor RAW")
  write("[GEOMETRIA RAW - metadatos, no pixeles]")
  local rawok,raw=pcall(require,"rawop")
  if rawok and type(raw)=="table" then
    for _,key in ipairs({"get_raw_width","get_raw_height","get_bits_per_pixel","get_active_left","get_active_top","get_active_width","get_active_height","get_jpeg_left","get_jpeg_top","get_jpeg_width","get_jpeg_height"}) do
      local good,val=false,nil
      if type(raw[key])=="function" then good,val=pcall(raw[key]) end
      if good and type(val)=="number" then field(key,val) else field(key,nil) end
    end
  else field("rawop",nil) end
  print("Propiedades")
  write("[PROPIEDADES CHDK - valores internos]")
  local pok,props=pcall(require,"propcase")
  if pok and type(props)=="table" then
    for _,key in ipairs({"SHOOTING_MODE","ISO_MODE","SV","SV_MARKET","TV","AV","USER_TV","USER_AV","BV","FOCUS_MODE","FOCUS_STATE","AF_LOCK","AF_MODE","DRIVE_MODE","IS_MODE","FLASH_MODE","RESOLUTION","QUALITY","WB_MODE","VIDEO_RESOLUTION","VIDEO_FRAMERATE","DIGITAL_ZOOM_MODE","DIGITAL_ZOOM_STATE","OPTICAL_ZOOM_POSITION"}) do
      if type(props[key])=="number" and props[key]>=0 then ask(key,"get_prop",props[key]) else field(key,nil) end
    end
  else field("propcase",nil) end
  print("Memoria y temperatura")
  write("[HEAP - bytes, no RAM fisica]")
  local good,m=safe("get_meminfo")
  fields(good and m or nil,"heap",{"total_size","allocated_size","free_size","free_block_max_size","free_block_count"})
  ask("temp_optica_C","get_temperature",0); ask("temp_sensor_C","get_temperature",1); ask("temp_bateria_C","get_temperature",2)
  ask("bateria_fin_mV","get_vbatt")
  field("consultas_sin_dato",nd)
  write("[FIN]"); field("estado","COMPLETO")
end
local done,err=pcall(body)
if not done then pcall(field,"error",err); pcall(field,"estado","INCOMPLETO") end
local closed,ret=pcall(function() return f:close() end)
if done and closed and ret then print("Informe listo:") else print("Informe incompleto:") end
print(path)
