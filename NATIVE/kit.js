// Standalone, offline. Only the script name and the one-shot flag change.
"use strict";
const encoder = new TextEncoder();
const scriptPath = 'A/CHDK/SCRIPTS/SX60FUNC.LUA';
function check(condition, message) {
  if (!condition) throw Error(message);
}
function prepare(original) {
  const bad = 'El archivo no corresponde a CCHDK4.CFG de CHDK 1.6.1 o está incompleto. Usa la copia original.';
  check(original instanceof Uint8Array && original.length>=8 && original.length<=65536,bad);
  const view = new DataView(original.buffer,original.byteOffset,original.length);
  check(view.getUint32(0,true)===0x33204741 && view.getUint32(4,true)===1000,bad);
  const fields = new Map();
  let last=0;
  for(let p=8; p<original.length;) {
    check(p+4<=original.length,bad);
    const id=view.getUint16(p,true), size=view.getUint16(p+2,true);
    p+=4;
    check(id>0 && id<=999 && !fields.has(id) && size>0 && p+size<=original.length,bad);
    fields.set(id,{offset:p,size}); last=id; p+=size;
  }
  const field=(id,n)=>{
    const f=fields.get(id); check(f && f.size===n,bad); return f.offset;
  };
  const get=id=>view.getUint32(field(id,4),true);
  check(last===999 && fields.has(1),bad);
  check(get(1)===12954,'El identificador de cámara no corresponde a la SX60 HS.');
  check(get(53)===0,'Autostart ya está activo. Conserva tus ajustes y busca el respaldo original con Autostart en Off.');
  check(get(224)===0,'Está activo Restart Lua on error. No se preparó el inicio automático.');
  check(![1,2,3,4,5,10].includes(get(220)),'La tecla ALT coincide con un control de esta prueba.');
  const off=field(54,100);
  const name=original.subarray(off,off+100);
  check(name.includes(0),bad);
  const path=String.fromCharCode(...name.subarray(0,name.indexOf(0)));
  check(!path.toUpperCase().endsWith('/SX60FUNC.LUA'),'Esta copia ya tiene seleccionada la prueba. Usa el respaldo anterior.');
  const out=new Uint8Array(original);
  new DataView(out.buffer).setUint32(field(53,4),2,true);
  out.fill(0,off,off+100);
  out.set(encoder.encode(scriptPath),off);
  return out;
}
// Classic ZIP, stored entries, fixed ASCII paths, no external dependencies.
function crc32(a) {
  let c=0xffffffff;
  for (const b of a) {
    c^=b;
    for(let i=0;i<8;i++) c=(c>>>1)^((c&1)?0xedb88320:0);
  }
  return (~c)>>>0;
}
function join(parts) {
  const result=new Uint8Array(parts.reduce((n,a)=>n+a.length,0));
  let pos=0;
  for(const a of parts){result.set(a,pos);pos+=a.length}
  return result;
}
function zip(files) {
  const local=[],central=[];
  let pos=0;
  const header=(size,sig)=>{
    const a=new Uint8Array(size);
    const data=new DataView(a.buffer);
    data.setUint32(0,sig,true);
    return {a,w:(p,v)=>data.setUint16(p,v,true),d:(p,v)=>data.setUint32(p,v,true)};
  };
  for(const [path,b] of files){
    const name=encoder.encode(path);
    const l=header(30,0x04034b50), c=header(46,0x02014b50);
    l.w(4,20); l.w(12,33); l.d(14,crc32(b)); l.d(18,b.length); l.d(22,b.length); l.w(26,name.length);
    c.w(4,20); c.a.set(l.a.subarray(4),6); c.d(42,pos);
    local.push(l.a,name,b); central.push(c.a,name);
    pos+=l.a.length+name.length+b.length;
  }
  const folder=join(central),end=header(22,0x06054b50);
  end.w(8,files.length);end.w(10,files.length);end.d(12,folder.length);end.d(16,pos);
  return join([...local,folder,end.a]);
}
function makeKit(original,lua,guide){
  const cfg=prepare(original);
  check(lua.startsWith('--[[') && lua.includes('@title SX60 FUNC N0.4'),'Falta el script en este HTML. Descarga la versión completa.');
  return zip([['RESPALDO-PC/CCHDK4.CFG',original],
    ['PRUEBA/CHDK/SCRIPTS/SX60FUNC.LUA',encoder.encode(lua)],
    ['PRUEBA/CHDK/CCHDK4.CFG',cfg],
    ['LEEME.txt',encoder.encode('\uFEFF'+guide.replace(/\r?\n/g,'\r\n'))]]);
}
function inspectLog(raw){
  const bad='El registro está incompleto o tiene otro formato. Conserva el original para revisarlo.';
  const lines=raw.trim().split(/\r?\n/);
  const first=lines.shift();
  const legacy=first==='SX60HS GM1.00H FUNC N0.3 CHDK 1.6.1-6355';
  check(legacy || first==='SX60HS FUNC N0.4',bad);
  const header='ms,state,pending,item,row,group,option,keys,mode,general,format,size,quality';
  let status='';
  if(!legacy){
    const stage=lines.filter(l=>l.startsWith('STAGE '));
    status=stage.pop()||'';
  }
  const end=/^END count=(\d+) reason=([a-z_]+)$/.exec(lines[lines.length-1]);
  if(end)lines.pop();
  const details=lines.filter(l=>l.startsWith('DETAIL '));
  const index=lines.indexOf(header);
  const records=index>=0?lines.slice(index+1).filter(l=>!l.startsWith('DETAIL ')):[];
  check(!legacy || (index===0 && end),bad);
  check(records.length<=160 && (!end || +end[1]===records.length),bad);
  const reason=end?end[2]:'incomplete';
  let before=0,set=0,vertical=0,horizontal=0,prevMs=-1;
  const modes=new Set();
  for(const line of records){
    check(/^\d+(,-?\d+){12}$/.test(line),bad);
    const a=line.split(',').map(Number),k=a[7],edge=k&~before;
    check(a.every(Number.isSafeInteger) && k>=0 && k<=63 && a[0]>=prevMs,bad);
    if(edge&1) set++;
    if(edge&6) vertical++;
    if(edge&24) horizontal++;
    modes.add(({32773:'P',32772:'Tv',32771:'Av',32770:'M',32768:'AUTO'})[a[8]]||'otro');
    before=k; prevMs=a[0];
  }
  return {set,vertical,horizontal,modes:[...modes],reason,rows:records.length,status,detail:details.pop()||''};
}
if(typeof module!=='undefined') module.exports={prepare,makeKit,inspectLog,crc32};
