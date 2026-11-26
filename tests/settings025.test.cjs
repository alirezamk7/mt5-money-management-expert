const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict');
const {install,body}=require('./mql-host.cjs');
const results=[],saved=new Map(),calls=[];
const c={MathMax:Math.max,MathMin:Math.min,MathFloor:Math.floor,MathSqrt:Math.sqrt,
 StringLen:s=>s.length,StringFind:(s,q)=>s.indexOf(q),StringSubstr:(s,i,n)=>n===undefined?s.slice(i):s.slice(i,i+n),StringToInteger:s=>Number(s),
 NormalizeDouble:(v,n)=>Number(v.toFixed(n)),ArraySize:a=>a.length,
 g_settings:0,ui_font_size:9,g_dropdown:'font',_Symbol:'XAUUSD',
 cfg:{score_threshold:70,stage_w2:[50,50],stage_w3:[30,40,30],news_utc_hours:0},
 setting_numbers:[],SetSaved:(k,v)=>saved.set(k,v),MarkSettingsDirty:()=>{},Dirty:()=>{},Notify:s=>calls.push(s),
 g_x:0,g_y:0,ui_surface_h:1000,UIY:y=>Math.round(y*c.scale),clrNONE:-1,ColorToARGB:v=>v,
 ui_surface:{FillRectangle:(x,y,r,b,color)=>{for(let k=x;k<=r;k++)c.pixels.set(k+','+y,color);}}
};
vm.createContext(c);
for(const [name,args] of [['FindSettingNumber','id'],['AdjustSettingNumber','value,step,minimum,maximum,direction'],['ApplySettingNumber','idx,value'],['StepSettingNumber','id']])install(c,name,args);
install(c,'RoundedInset','row,height,radius',s=>s.replace('(int)MathSqrt(radius*radius-corner*corner)','Math.floor(Math.sqrt(radius*radius-corner*corner))'));
install(c,'Rounded','x,y,w,h,fill,radius=9,border=-1',s=>s.replace('MathMin(w,height)/2','Math.floor(Math.min(w,height)/2)'));
function test(name,fn){try{fn();results.push({name,ok:true})}catch(e){results.push({name,ok:false,error:e.stack})}}
function setting(id,value,step,minimum,maximum,whole=false){c.setting_numbers.push({id,value,step,minimum,maximum,whole});return c.setting_numbers.length-1;}
test('Font plus/minus reaches 5, persists it, rejects 4, and accepts 8 by manual input',()=>{
 const idx=setting('fontSize',9,1,5,18,true);
 for(let i=0;i<8;i++)assert(c.StepSettingNumber('fontSizeMinus'));
 assert.equal(c.ui_font_size,5);assert.equal(saved.get('fontSize'),5);
 assert.equal(c.ApplySettingNumber(idx,4),false);assert.equal(c.ui_font_size,5);
 assert(c.ApplySettingNumber(idx,8));assert.equal(c.ui_font_size,8);assert.equal(saved.get('fontSize'),8);
});
test('Score advances one point from either a whole or a manually entered decimal',()=>{
 const idx=setting('scoreThreshold',70,1,0,100);
 c.StepSettingNumber('scoreThresholdPlus');assert.equal(c.cfg.score_threshold,71);
 c.StepSettingNumber('scoreThresholdPlus');assert.equal(c.cfg.score_threshold,72);
 assert(c.ApplySettingNumber(idx,70.25));c.StepSettingNumber('scoreThresholdMinus');assert.equal(c.cfg.score_threshold,69.25);
});
test('Stage percentage controls preserve decimals and respect 0 to 100 bounds',()=>{
 const idx=setting('stage20',50,1,0,100);setting('stage21',50,1,0,100);
 assert(c.ApplySettingNumber(idx,52.5));c.StepSettingNumber('stage20Plus');assert.equal(c.cfg.stage_w2[0],53.5);
 assert(c.ApplySettingNumber(idx,99.5));c.StepSettingNumber('stage20Plus');assert.equal(c.cfg.stage_w2[0],100);
 assert.equal(c.ApplySettingNumber(idx,101),false);assert.equal(c.cfg.stage_w2[1],50);
});
test('Signed UTC offsets use half-hour adjustments and keep manual fractions',()=>{
 const idx=setting('utc',0,.5,-12,14);
 c.StepSettingNumber('utcMinus');assert.equal(c.cfg.news_utc_hours,-.5);
 assert(c.ApplySettingNumber(idx,5.75));c.StepSettingNumber('utcPlus');assert.equal(c.cfg.news_utc_hours,6.25);
});
test('Scaled rectangles retain their bottom and side border and never paint the gap',()=>{
 for(const scale of [1,1.13,1.37,1.8]){
  c.scale=scale;c.pixels=new Map();c.Rounded(10,15,60,31,1,8,2);c.Rounded(77,15,60,31,3,8,4);
  const top=c.UIY(15),bottom=c.UIY(46)-1,middle=Math.floor((top+bottom)/2);
  assert.equal(c.pixels.get('40,'+bottom),2);assert.equal(c.pixels.get('107,'+bottom),4);
  assert.equal(c.pixels.get('69,'+middle),2);assert.equal(c.pixels.get('77,'+middle),4);
  for(let x=70;x<77;x++)assert(!c.pixels.has(x+','+middle));
  assert(!c.pixels.has('40,'+(bottom+1)));
 }
});
const report={passed:results.filter(x=>x.ok).length,failed:results.filter(x=>!x.ok).length,results};
fs.writeFileSync(path.join(__dirname,'settings025-results.json'),JSON.stringify(report,null,2));
console.log(JSON.stringify(report,null,2));if(report.failed)process.exitCode=1;
