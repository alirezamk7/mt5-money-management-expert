const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict');
const {body,translate}=require('./mql-host.cjs');
const c={ArraySize:a=>a.length,MathMin:Math.min,MathMax:Math.max,_Point:.01,TAATR:()=>2};
vm.createContext(c);
for(const [name,args] of [['TAPivot','r,p,radius,high'],['LastPivot','r,before,high,radius=2'],['Wave','r'],['RecentWave','r']])
 vm.runInContext('function '+name+'('+args+')'+translate(body(name)),c);
const r=[10,9,7,9,10,11,13,11,10,9,8].map((v,i)=>({time:i+1,open:v,close:v,low:v-.5,high:v+.5}));
assert(c.RecentWave(r));assert.equal(c.a,6);assert.equal(c.b,10);assert.equal(c.up,false);
r[10].low=5;assert(c.RecentWave(r));assert.equal(c.a,6);assert.equal(c.b,10);assert.equal(c.up,false);
const report={passed:2,failed:0,cases:['Latest developing leg follows the last confirmed high','New extreme extends the current leg without picking the preceding completed wave']};
fs.writeFileSync(path.join(__dirname,'wave021-results.json'),JSON.stringify(report,null,2));console.log(JSON.stringify(report));
