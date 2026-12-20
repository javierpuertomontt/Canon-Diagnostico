'use strict';
const assert=require('node:assert/strict');
const {prepare,makeKit,inspectLog,crc32}=require('../kit.js');
const u16=n=>[n&255,(n>>>8)&255];
const u32=n=>[...u16(n),...u16(n>>>16)];
const field=(id,a)=>[...u16(id),...u16(a.length),...a];
const path=Buffer.alloc(100);
path.write('A/CHDK/SCRIPTS/OTHER.LUA');
function cfg({model=12954,start=0,alt=9,debug=0,script=path}={}){
  return Buffer.from([...u32(0x33204741),...u32(1000),...field(1,u32(model)),
    ...field(53,u32(start)),...field(54,script),...field(77,[9,8,7,6]),
    ...field(220,u32(alt)),...field(224,u32(debug)),...field(999,u32(1))]);
}
const original=cfg(), clone=Buffer.from(original);
const after=prepare(original);
const want=Buffer.alloc(100);
want.write('A/CHDK/SCRIPTS/SX60FUNC.LUA');
assert.deepEqual(Buffer.from(after),cfg({start:2,script:want}));
assert.deepEqual(original,clone);
for(const bad of [after, cfg({model:123}),cfg({debug:1}),cfg({start:1}),cfg({alt:5}),
  cfg({script:want}),cfg({script:Buffer.alloc(100,65)}),cfg({script:Buffer.alloc(50)}),
  Buffer.concat([original,Buffer.from(field(999,u32(0)))]), new Uint8Array(70000)]) {
  assert.throws(()=>prepare(bad));
}
for(let i=0;i<original.length;i++) assert.throws(()=>prepare(original.subarray(0,i)));
for(let i=0;i<8;i++){const bad=cfg();bad[i]^=1;assert.throws(()=>prepare(bad))}
assert.equal(crc32(Buffer.from('123456789')),0xcbf43926);
const lua=require('node:fs').readFileSync(__dirname+'/../SX60FUNC.LUA','ascii');
const z=makeKit(original,lua,'Instrucciones');
assert.equal(Buffer.from(z).readUInt32LE(0),0x04034b50);
assert.deepEqual(original,clone);
const h='SX60HS GM1.00H FUNC N0.3 CHDK 1.6.1-6355\r\nms,state,pending,item,row,group,option,keys,mode,general,format,size,quality\r\n';
const log=h+[1,1,0,2,16,0,1].map((key,i)=>[i*50,0,1,3,2,6,2,key,32773,0,1,0,2].join(',')).join('\r\n')+'\r\nEND count=7 reason=time\r\n';
assert.deepEqual(inspectLog(log),{set:2,vertical:1,horizontal:1,modes:['P'],reason:'time',rows:7,status:'',detail:''});
for(const bad of ['',h,log.slice(0,-8),log.replace('count=7','count=8'),log.replace('32773','<x>')])assert.throws(()=>inspectLog(bad));
const current=log.replace('SX60HS GM1.00H FUNC N0.3 CHDK 1.6.1-6355','SX60HS FUNC N0.4\r\nSTAGE START\r\nSTAGE TRACE');
assert.equal(inspectLog(current).status,'STAGE TRACE');
assert.equal(inspectLog(current.split('END count=')[0]).reason,'incomplete');
assert.equal(inspectLog('SX60HS FUNC N0.4\nSTAGE START\nEND count=0 reason=identity').reason,'identity');
assert.equal(inspectLog('SX60HS FUNC N0.4\nSTAGE START').reason,'incomplete');
console.log('Offline kit tests passed');
