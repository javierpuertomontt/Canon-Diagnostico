--[[
@title SX60 Ultra v0.1
@chdk_version 1.6
]]
-- Original on-camera UI for SX60HS 100h, CHDK 1.6.1 rev 6355.
-- No native calls, arbitrary memory access, persistent setting changes or
-- firmware writes. Capture only after explicit confirmation in photo mode.
-- CHDK Lua uses integers; do not depend on math.floor or float arithmetic.

local VERSION="0.1"
local build=get_buildinfo()
if type(build)~="table" or build.platform~="sx60hs" or build.platsub~="100h"
  or build.build_number~="1.6.1" or tostring(build.build_revision)~="6355" then
  print("Solo SX60HS 100h / 6355")
  return
end
if type(autostarted)=="function" and autostarted() then
  print("Ultra: inicio manual solamente")
  return
end
local required={"get_gui_screen_width","get_gui_screen_height","draw_rect_filled",
  "draw_rect","draw_string","draw_line","draw_clear","get_mode","get_vbatt",
  "get_temperature","get_free_disk_space","get_jpg_count","get_zoom",
  "get_zoom_steps","get_drive_mode","get_flash_mode","get_movie_status",
  "get_shooting","get_tick_count","wait_click","is_key","shoot","release"}
for _,name in ipairs(required) do
  if type(_G[name])~="function" then print("Falta API: "..name); return end
end
local W,H=get_gui_screen_width(),get_gui_screen_height()
if W<320 or H<200 or W>1920 or H>1080 then
  print("Pantalla no compatible")
  return
end

-- CHDK portable colors: avoid Canon-specific palette indices.
local BLACK,WHITE,RED,GREEN,BLUE,BLUE_DK,CYAN,GRAY,GRAY_DK,GRAY_LT,YELLOW=
  257,258,259,262,265,266,267,268,269,270,271
local function div(n,d)
  return (n-n%d)/d
end
local function x(n) return div(n*W,360) end
local function y(n) return div(n*H,240) end
local function rect(x1,y1,x2,y2,c,edge)
  draw_rect_filled(x(x1),y(y1),x(x2+1)-1,y(y2+1)-1,c,edge or c,1)
end
local function line(x1,y1,x2,y2,c)
  draw_line(x(x1),y(y1),x(x2),y(y2),c)
end
local function outline(x1,y1,x2,y2,c,n)
  draw_rect(x(x1),y(y1),x(x2+1)-1,y(y2+1)-1,c,n or 1)
end
-- For 360x240 bitmap use 8x16 font. Larger YUV bitmaps may use 14x32;
-- reserve that larger font width on larger displays to avoid clipping.
local fontw=H>=360 and 14 or 8
local function txt(px,py,s,fg,bg,scale,limit)
  scale=scale or 1
  local max=div(x(limit or (356-px)),fontw*scale)
  if max<1 then return end
  s=tostring(s)
  if #s>max then
    if max>3 then s=string.sub(s,1,max-3).."..." else s=string.sub(s,1,max) end
  end
  draw_string(x(px),y(py),s,fg or WHITE,bg or BLACK,scale,scale)
end
local function val(fn,...)
  local ok,v=pcall(fn,...)
  if ok and type(v)=="number" then return v end
  return nil
end
local function nstr(v,suffix)
  if v==nil then return "N/D" end
  return tostring(v)..(suffix or "")
end

local page="home"
local selection=1
local row=1
local delayidx,intervalidx,countidx=2,2,1
local delays={2,5,10,15,30}
local intervals={5,10,20,30,60}
local counts={2,3,5,10}
local capture_kind="timer"
local result_title,result_note,result_detail="","",""
local captured=0
local idle_limit=180000
local last_action=get_tick_count()

local function header(title,large)
  rect(0,0,359,239,BLACK)
  rect(0,0,359,44,BLACK)
  line(10,44,349,44,CYAN)
  txt(12,5,title,WHITE,BLACK,large and 2 or 1,265)
  if not large then txt(12,24,"SX60 Ultra",GRAY_LT,BLACK,1,250) end
  txt(298,13,"v"..VERSION,CYAN,BLACK,1,58)
end
local function footer(s)
  line(10,207,349,207,GRAY)
  txt(12,213,s,GRAY_LT,BLACK,1,336)
end
local function icon(kind,px,py,c)
  if kind==1 then
    -- camera / shutter
    outline(px,py+6,px+28,py+22,c,2)
    outline(px+10,py+9,px+19,py+18,c,1)
    line(px+5,py+2,px+13,py+2,c)
    line(px+5,py+2,px+5,py+6,c)
    line(px+13,py+2,px+13,py+6,c)
  elseif kind==2 then
    outline(px+3,py+1,px+25,py+23,c,2)
    line(px+14,py+5,px+14,py+12,c)
    line(px+14,py+12,px+20,py+15,c)
  elseif kind==3 then
    outline(px,py+5,px+25,py+20,c,2)
    rect(px+26,py+10,px+28,py+15,c)
    rect(px+4,py+9,px+12,py+16,c)
    rect(px+15,py+9,px+20,py+16,c)
  else
    outline(px+4,py+1,px+24,py+23,c,2)
    line(px+10,py+7,px+19,py+7,c)
    line(px+10,py+12,px+19,py+12,c)
    line(px+10,py+17,px+16,py+17,c)
  end
end
local names={"Disparo","Intervalo","Estado","Ayuda"}
local subtitles={"Temporizador","Serie de fotos","Datos en vivo","Controles"}
local function home()
  header("SX60 ULTRA",true)
  for i=1,4 do
    local px= i%2==1 and 12 or 184
    local py= i<=2 and 54 or 125
    local active=selection==i
    local bg=active and BLUE_DK or GRAY_DK
    rect(px,py,px+163,py+65,bg)
    if active then outline(px,py,px+163,py+65,CYAN,2) end
    icon(i,px+9,py+7,active and WHITE or GRAY_LT)
    txt(px+44,py+10,names[i],WHITE,bg,1,116)
    txt(px+9,py+42,subtitles[i],GRAY_LT,bg,1,145)
  end
  footer("Flechas  SET abrir  MENU salir")
end
local function field(py,label,value,selected)
  local bg=selected and BLUE_DK or GRAY_DK
  rect(12,py,347,py+36,bg)
  if selected then outline(12,py,347,py+36,CYAN,2) end
  txt(23,py+10,label,WHITE,bg,1,157)
  txt(188,py+10,selected and ("< "..value.." >") or value,WHITE,bg,1,151)
end
local function settings()
  if page=="timer" then
    header("DISPARO DIFERIDO")
    field(57,"Retraso",delays[delayidx].." s",true)
    txt(16,111,"Una foto tras la cuenta atras.",WHITE)
    txt(16,139,"Usa los ajustes de Canon.",GRAY_LT)
  else
    header("INTERVALOMETRO")
    field(57,"Numero de fotos",tostring(counts[countidx]),row==1)
    field(102,"Pausa",intervals[intervalidx].." s",row==2)
    txt(16,153,"Pausa despues de cada foto.",GRAY_LT)
    txt(16,176,"Primera foto en 3 segundos.",GRAY_LT)
  end
  footer("Flechas ajustar  SET seguir  MENU")
end
local function status()
  header("ESTADO")
  local rec,vid=get_mode()
  local mode=vid and "VIDEO" or (rec and "FOTO" or "REPRODUCCION")
  local free=val(get_free_disk_space)
  local zoom=val(get_zoom)
  local steps=val(get_zoom_steps)
  if free then free=div(free,1024) end
  local z=zoom and steps and (zoom.."/"..(steps-1)) or "N/D"
  local info={
    {"Modo",mode},{"Bateria",nstr(val(get_vbatt)," mV")},
    {"Sensor",nstr(val(get_temperature,1)," C")},
    {"SD libre",nstr(free," MiB")},
    {"Fotos est.",nstr(val(get_jpg_count))},
    {"Zoom",z}
  }
  for i,v in ipairs(info) do
    local py=52+(i-1)*24
    rect(12,py,347,py+21,GRAY_DK)
    txt(20,py+2,v[1],GRAY_LT,GRAY_DK,1,143)
    txt(170,py+2,v[2],WHITE,GRAY_DK,1,170)
  end
  footer("Actualiza solo  MENU volver")
end
local function help()
  header("AYUDA")
  local lines={
    "Flechas: mover o ajustar",
    "FUNC/SET: abrir / confirmar",
    "MENU: volver / cancelar",
    "Solo FOTO P, disparo unico",
    "Flash apagado. Sin video.",
    "No cambia ajustes de Canon."
  }
  for i,s in ipairs(lines) do txt(16,52+(i-1)*24,s,WHITE) end
  footer("SET o MENU volver")
end
local function confirm()
  header("CONFIRMAR")
  local desc=capture_kind=="timer" and ("1 foto en "..delays[delayidx].." s")
    or (counts[countidx].." fotos / pausa "..intervals[intervalidx].." s")
  txt(16,62,desc,WHITE)
  txt(16,95,"Modo foto P, flash apagado.",GRAY_LT)
  txt(16,119,"Captura: disparo unico.",GRAY_LT)
  rect(12,151,347,193,BLUE_DK,CYAN)
  txt(24,163,"SET: INICIAR",WHITE,BLUE_DK,1,300)
  footer("MENU vuelve sin tomar fotos")
end
local function result()
  header(result_title)
  txt(16,65,result_note,WHITE)
  txt(16,92,result_detail,GRAY_LT)
  txt(16,128,"Fotos confirmadas: "..captured,WHITE)
  txt(16,161,"Espera que termine la SD.",GRAY_LT)
  footer("SET o MENU volver al inicio")
end
local function render()
  if page=="home" then home()
  elseif page=="timer" or page=="interval" then settings()
  elseif page=="status" then status()
  elseif page=="help" then help()
  elseif page=="confirm" then confirm()
  elseif page=="result" then result() end
end

-- Validate every capture. Conservative thresholds for the first pilot.
-- No settings are overridden; user prepares P / single shot / flash off.
local function guard(remaining,starting)
  local rec,vid,mode=get_mode()
  -- MODE_SHOOTING_MASK=0xFF and CHDK MODE_P=2. Ignore display flags.
  if not rec or vid or type(mode)~="number" or mode%256~=2 then return "Usa modo fotografia P" end
  local mv=val(get_movie_status)
  if mv~=0 and mv~=1 then return "Video activo o no disponible" end
  if val(get_drive_mode)~=0 then return "Elige disparo unico" end
  if val(get_flash_mode)~=2 then return "Desactiva el flash" end
  local ok,shooting=pcall(get_shooting)
  if not ok or shooting then return "Camara ocupada" end
  local batt=val(get_vbatt)
  if not batt or batt<(starting and 7500 or 7350) then return "Bateria baja: recarga" end
  local free=val(get_free_disk_space)
  if not free or free<(131072+remaining*65536) then return "Espacio SD insuficiente" end
  return nil
end
local function show_result(title,note,detail)
  result_title,result_note,result_detail=title,note,detail or ""
  page="result"
end
local function countdown(sec,index,total)
  local start=get_tick_count()
  local last=-1
  while true do
    local elapsed=get_tick_count()-start
    if elapsed<0 then return false,"Reloj reiniciado" end
    if elapsed>=sec*1000 then return true end
    local left=sec-div(elapsed,1000)
    if left~=last then
      last=left
      header("CUENTA ATRAS")
      txt(16,59,"Foto "..index.." de "..total,GRAY_LT)
      rect(16,91,343,149,GRAY_DK)
      txt(31,98,tostring(left).." s",WHITE,GRAY_DK,2,290)
      outline(16,165,343,178,GRAY,1)
      local progress=div(elapsed*325,sec*1000)
      if progress>0 then rect(18,167,17+progress,176,CYAN) end
      footer("MENU cancela antes del disparo")
    end
    -- This yields; never wrap the countdown or capture in pcall.
    wait_click(100)
    if is_key("menu") then return false,"Cancelado por usuario" end
  end
end
local function run_capture()
  captured=0
  local total=capture_kind=="timer" and 1 or counts[countidx]
  local initial=capture_kind=="timer" and delays[delayidx] or 3
  local err=guard(total,true)
  if err then show_result("NO INICIADO",err); return end
  for i=1,total do
    local ok,reason=countdown(i==1 and initial or intervals[intervalidx],i,total)
    if not ok then show_result("CANCELADO",reason); return end
    err=guard(total-i+1,false)
    if err then show_result("DETENIDO",err); return end
    header("CAPTURANDO")
    txt(16,76,"Foto "..i.." de "..total,WHITE)
    txt(16,112,"Espera el fin del disparo.",GRAY_LT)
    -- CHDK shoot(0): one attempt, no automatic retry.
    local outcome=shoot(0)
    if outcome~=0 then
      -- A failed half-press must not leave a simulated key held.
      release("shoot_full")
      release("shoot_half")
      show_result("DETENIDO","CHDK no confirmo la foto","Codigo: "..tostring(outcome))
      return
    end
    captured=captured+1
  end
  show_result("LISTO","Secuencia finalizada","Revisa las fotos de Canon.")
end
local function change(index,delta,list)
  index=index+delta
  if index<1 then index=1 elseif index>#list then index=#list end
  return index
end
local function getkey()
  for _,k in ipairs({"up","down","left","right","set","menu"}) do
    if is_key(k) then return k end
  end
end
local function handle(k)
  if page=="home" then
    if k=="menu" then return false end
    if k=="up" and selection>2 then selection=selection-2
    elseif k=="down" and selection<=2 then selection=selection+2
    elseif k=="left" and selection%2==0 then selection=selection-1
    elseif k=="right" and selection%2==1 then selection=selection+1
    elseif k=="set" then
      page=({"timer","interval","status","help"})[selection]
      row=1
    end
  elseif page=="timer" or page=="interval" then
    if k=="menu" then page="home"
    elseif k=="set" then capture_kind=page; page="confirm"
    elseif k=="up" and page=="interval" then row=1
    elseif k=="down" and page=="interval" then row=2
    elseif k=="left" or k=="right" then
      local d=k=="left" and -1 or 1
      if page=="timer" then delayidx=change(delayidx,d,delays)
      elseif row==1 then countidx=change(countidx,d,counts)
      else intervalidx=change(intervalidx,d,intervals) end
    end
  elseif page=="confirm" then
    if k=="menu" then page=capture_kind
    elseif k=="set" then run_capture() end
  elseif page=="status" or page=="help" or page=="result" then
    if k=="menu" or k=="set" then page="home" end
  end
  return true
end

-- Title and console are transient overlays; normal exit restores them.
if type(set_console_autoredraw)=="function" then set_console_autoredraw(0) end
if type(set_draw_title_line)=="function" then set_draw_title_line(0) end
draw_clear()
render()
local running=true
local last_render=get_tick_count()
while running do
  wait_click(200)
  local k=getkey()
  local now=get_tick_count()
  if k then
    running=handle(k)
    last_action=get_tick_count()
    if running then render(); last_render=get_tick_count() end
  elseif now<last_action or now-last_action>=idle_limit then
    running=false
  elseif now<last_render or now-last_render>=1200 then
    -- Canon can erase overlays. Periodically repaint, without draw_clear flicker.
    local newW,newH=get_gui_screen_width(),get_gui_screen_height()
    if newW~=W or newH~=H then
      if newW<320 or newH<200 or newW>1920 or newH>1080 then
        running=false
      else
        W,H=newW,newH
        fontw=H>=360 and 14 or 8
        draw_clear()
      end
    end
    if running then render(); last_render=get_tick_count() end
  end
end
draw_clear()
if type(set_draw_title_line)=="function" then set_draw_title_line(1) end
if type(set_console_autoredraw)=="function" then set_console_autoredraw(1) end
print("SX60 Ultra: cerrado")
