local path="CHDK/SCRIPTS/SX60ULT.LUA"
local output=print
-- CHDK Lua has a reduced math library and cannot yield across pcall.
math=nil
local nativepcall=pcall
local protected=0
pcall=function(fn,...)
  protected=protected+1
  local ok,a,b,c=nativepcall(fn,...)
  protected=protected-1
  return ok,a,b,c
end
local cfg,clock,keys,key,shots,attempts,releases,draws,seen,logs,trace,first_frame
local function run(events,opts)
  cfg=opts or {}; clock=0; keys=events; key=nil; shots=0; attempts=0
  releases=0; draws=0; seen={}; logs={}; trace={}; first_frame=nil
  local w,h=cfg.w or 360,cfg.h or 240
  get_buildinfo=function() return {platform="sx60hs",platsub=cfg.fw or "100h",
    build_number="1.6.1",build_revision="6355"} end
  autostarted=function() return cfg.auto or false end
  get_gui_screen_width=function() return w end
  get_gui_screen_height=function() return h end
  get_mode=function() return not cfg.play,cfg.vid or false,cfg.mode or 2306 end
  get_vbatt=function()
    if cfg.low_after and clock>=cfg.low_after then return 7000 end
    return cfg.battery or 7800
  end
  get_temperature=function() return 31 end
  get_free_disk_space=function() return cfg.space or 60000000 end
  get_jpg_count=function() return 1900 end
  get_zoom=function() return 0 end
  get_zoom_steps=function() return 201 end
  get_drive_mode=function() return cfg.drive or 0 end
  get_flash_mode=function() return cfg.flash or 2 end
  get_movie_status=function() return cfg.movie or 1 end
  get_shooting=function() return cfg.busy or false end
  get_tick_count=function() return clock end
  local function bound(x,y)
    assert(x==x-x%1 and y==y-y%1,"Fractional draw coords")
    assert(x>=0 and y>=0 and x<w and y<h,"Offscreen coordinate: "..x..","..y)
  end
  local function record(...)
    local a={...}
    for i=1,#a do a[i]=tostring(a[i]) end
    trace[#trace+1]=table.concat(a,"\t")
  end
  draw_rect_filled=function(x1,y1,x2,y2,c,e,t)
    bound(x1,y1); bound(x2,y2); assert(x2>=x1 and y2>=y1)
    draws=draws+1; record("fill",x1,y1,x2,y2,c,e,t)
  end
  draw_rect=function(x1,y1,x2,y2,c,t)
    bound(x1,y1); bound(x2,y2); draws=draws+1; record("rect",x1,y1,x2,y2,c,t)
  end
  draw_line=function(x1,y1,x2,y2,c)
    bound(x1,y1); bound(x2,y2); draws=draws+1; record("line",x1,y1,x2,y2,c)
  end
  draw_string=function(x,y,s,fg,bg,sx,sy)
    bound(x,y); assert(type(s)=="string")
    local fw,fh=8,16
    if h>=360 then fw,fh=14,32 end
    assert(x+#s*fw*sx<=w, "Clipped text: "..s)
    assert(y+fh*sy<=h, "Clipped text height: "..s)
    seen[s]=true; record("text",x,y,s,fg,bg,sx,sy); draws=draws+1
  end
  draw_clear=function() record("clear") end
  set_console_autoredraw=function() end
  set_draw_title_line=function() end
  print=function(s) logs[#logs+1]=s end
  local ei=1
  local function yieldable()
    assert(protected==0,"CHDK yield inside pcall")
    coroutine.yield()
  end
  wait_click=function(ms)
    if not first_frame then first_frame=table.concat(trace,"\n") end
    local e=keys[ei]
    if e and e[1]<=clock+ms then clock=e[1]; key=e[2]; ei=ei+1
    else clock=clock+ms; key=nil end
    assert(clock<205000,"test exceeded time budget")
    yieldable()
  end
  is_key=function(k) return key==k end
  shoot=function(retry)
    assert(retry==0,"No automatic retry permitted")
    attempts=attempts+1; clock=clock+250
    yieldable()
    if cfg.fail then return 1 end
    shots=shots+1; return 0
  end
  release=function(k)
    assert(k=="shoot_half" or k=="shoot_full")
    releases=releases+1; yieldable()
  end
  local co=coroutine.create(assert(loadfile(path)))
  repeat
    local ok,err=coroutine.resume(co)
    assert(ok,tostring(err))
  until coroutine.status(co)=="dead"
  assert(ei>#keys or cfg.auto or cfg.fw,"Unconsumed scripted events")
  return shots
end
local function yes(s) assert(seen[s],"Missing screen text: "..s) end
local function list(...)
  local a={...}
  local events={}
  for i,k in ipairs(a) do events[i]={i*100,k} end
  return events
end

assert(run(list("down","set","menu","right","set","menu","menu"))==0)
yes("SX60 ULTRA"); yes("ESTADO"); yes("AYUDA")
local preview=first_frame
assert(draws>50)
assert(run(list("set","right","set","menu","menu","menu"))==0); yes("CONFIRMAR")
assert(run(list("set","set","set","menu","menu"),{play=true})==0)
yes("NO INICIADO")
for _,o in ipairs({{mode=2305},{drive=1},{flash=1},{movie=4},{busy=true},{battery=7000},{space=1000}}) do
  assert(run(list("set","set","set","menu","menu"),o)==0)
  yes("NO INICIADO"); assert(attempts==0)
end
assert(run(list("set","set","set","menu","menu","menu"))==0)
yes("CANCELADO"); assert(attempts==0)
assert(run({{100,"set"},{200,"set"},{300,"set"},{6000,"menu"},{6200,"menu"}})==1)
yes("LISTO"); assert(attempts==1)
assert(run({{100,"set"},{200,"set"},{300,"set"},{6000,"menu"},{6200,"menu"}},{fail=true})==0)
yes("DETENIDO"); assert(attempts==1 and releases==2)
assert(run({{100,"right"},{200,"set"},{300,"set"},{400,"set"},{5000,"menu"},{5200,"menu"},{5400,"menu"}})==1)
yes("CANCELADO"); assert(attempts==1)
assert(run({{100,"right"},{200,"set"},{300,"set"},{400,"set"},{14500,"menu"},{14700,"menu"}})==2)
yes("LISTO")
assert(run({{100,"set"},{200,"set"},{300,"set"},{6000,"menu"},{6200,"menu"}},{low_after=2000})==0)
yes("DETENIDO"); assert(attempts==0)
assert(run({}, {auto=true})==0 and draws==0)
assert(run({}, {fw="100g"})==0 and draws==0)
assert(run({}, {w=100,h=100})==0 and draws==0)
assert(run({}, {})==0); assert(clock>=180000)
for _,dim in ipairs({{320,200},{360,240},{480,270},{640,480},{720,480}}) do
  assert(run(list("down","set","menu","right","set","menu","up","set","set","menu","menu","menu"),
    {w=dim[1],h=dim[2]})==0)
end
if arg and arg[1]=="--preview" then output(preview)
else output("Ultra OK: navigation, read-only status, confirmation, guards, timer, intervals, cancellation, CHDK yield, display bounds, idle exit.") end
