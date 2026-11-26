const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict');
const {body,translate}=require('./mql-host.cjs');const results=[],g=new Map(),c={};
Object.assign(c,{_Point:.01,MathMax:Math.max,MathMin:Math.min,MathAbs:Math.abs,ArraySize:a=>a.length,
 StringLen:s=>s.length,StringSubstr:(s,a,n)=>n===undefined?s.slice(a):s.slice(a,a+n),StringToInteger:s=>parseInt(s)||0,
 ToolPersistKey:(k,tf)=>'chart1.'+k+'.'+tf,GlobalVariableCheck:k=>g.has(k),GlobalVariableGet:k=>g.get(k),
 GlobalVariableSet:(k,v)=>g.set(k,v),GlobalVariableDel:k=>g.delete(k),GlobalVariablesFlush:()=>{},
 TK_FIB:2,TK_TREND:0,TOOL_PREFIX:'TOOLS_',tool_tf:[5,15],tool_slots:2,tool_layers:Array.from({length:14},()=>[{},{}]),
 ObjectGetInteger:(chart,name,prop,n)=>c.anchor.times[n],ObjectGetDouble:(chart,name,prop,n)=>c.anchor.prices[n],
 OBJPROP_TIME:1,OBJPROP_PRICE:2,Notify:()=>{},TfName:String,
 anchor:{times:[10,20],prices:[100,120]},notes:[],lines:[],
 INVALID_HANDLE:-1,MODE_EMA:1,PRICE_CLOSE:0,_Symbol:'XAUUSD',EMPTY_VALUE:Number.MAX_VALUE,
 tool_periods:[20,100],ema_choice:[1,0],ema_handles:[[-1,-1]],tool_colors:[1,2,3,4,5],
 iMA:(s,tf,period,shift,mode,price)=>{c.maCalls.push({tf,period,shift,mode,price});return period;},
 iTime:()=>300,BarsCalculated:()=>1000,CopyBuffer:(handle,buffer,start,n,out)=>{for(let i=0;i<n;i++)out[i]=100+i;return n},
 ToolBlend:a=>a,ToolLine:(ta,p,tb,q)=>c.lines.push({ta,p,tb,q}),ToolText:()=>{},maCalls:[]
});
vm.createContext(c);
function load(n,a,edit=x=>x){let s=edit(body(n)).replace(/\(datetime\)/g,'').replace(/\bcolor\s+/g,'let ');vm.runInContext('function '+n+'('+a+')'+translate(s),c)}
load('AnchorKey','kind,slot,edge');
load('SaveDraggedAnchor','name',s=>s.replace("StringSplit(suffix,'_',parts)","(parts=suffix.split('_')).length"));
load('ReadManualAnchor','kind,slot,edge');load('ClearManualAnchor','kind,slot');load('ResetManualAnchors','');
load('DrawEMA','r,slot');
function test(name,f){try{f();results.push({name,ok:true})}catch(e){results.push({name,ok:false,error:e.stack})}}
test('dragged Fibonacci anchors keep their exact prices and times',()=>{
 c.SaveDraggedAnchor('TOOLS_ANCHOR_2_0_0');assert(c.ReadManualAnchor(2,0,0));
 assert.equal(c.a,10);assert.equal(c.b,20);assert.equal(c.p,100);assert.equal(c.q,120);
});
test('manual trend coordinates are independent by timeframe and support/resistance edge',()=>{
 c.anchor={times:[50,30],prices:[90,105]};c.SaveDraggedAnchor('TOOLS_ANCHOR_0_1_1');
 assert(c.ReadManualAnchor(0,1,1));assert.equal(c.a,30);assert.equal(c.b,50);assert.equal(c.p,105);assert.equal(c.q,90);
 assert(!c.ReadManualAnchor(0,0,1));
});
test('reset manual coordinates returns both tool kinds to automatic',()=>{
 c.ResetManualAnchors();assert(!c.ReadManualAnchor(2,0,0));assert(!c.ReadManualAnchor(0,1,1));
 assert(c.tool_layers[2][0].dirty);assert(c.tool_layers[0][1].dirty);
});
test('EMA uses the selected native period and the exact closed source candle timestamps',()=>{
 const r=[{time:100},{time:200},{time:300}];assert(c.DrawEMA(r,0));assert.equal(c.maCalls.length,1);
 assert.equal(c.maCalls[0].period,100);assert.equal(c.maCalls[0].tf,5);
 assert.deepEqual(c.lines.map(x=>[x.ta,x.tb]),[[100,200],[200,300]]);
});
test('unfinished native indicator calculation is retried',()=>{
 c.ema_handles=[[-1,-1]];c.BarsCalculated=()=>0;assert.equal(c.DrawEMA([{time:100},{time:300}],0),false);
});
Object.assign(c,{_Period:1,ema_handles:[[-1,-1],[20,-1]],ema_live_created:[false,false],ema_live_end:[],ema_live_value:[],
 iTime:(symbol,tf,shift)=>tf===1?c.chartBar:(shift?100:1000),chartBar:1300,live:103,Finite:Number.isFinite,
 CopyBuffer:(h,b,start,n,out)=>{assert.equal(start,0);assert.equal(n,2);out.push(102,c.live);return 2;},
 OBJ_TREND:1,ObjectCreate:(chart,name,type,window,a,p,b,q)=>{c.livePoints=[[a,p],[b,q]];return true;},
 ObjectMove:(chart,name,i,t,p)=>{c.livePoints[i]=[t,p];return true;},ObjectSetInteger:()=>true,ObjectDelete:()=>{},
 OBJPROP_RAY_LEFT:1,OBJPROP_RAY_RIGHT:2,OBJPROP_BACK:3,OBJPROP_SELECTABLE:4,OBJPROP_HIDDEN:5,OBJPROP_COLOR:6
});
load('EMALiveName','slot');load('UpdateLiveEMA','slot');load('ClearLiveEMA','slot');
test('M15 EMA reaches the last M1 candle and tracks price within the same M15 bar',()=>{
 assert(c.UpdateLiveEMA(1));assert.equal(JSON.stringify(c.livePoints),JSON.stringify([[100,102],[1300,103]]));
 c.chartBar=1360;c.live=104;assert(c.UpdateLiveEMA(1));assert.equal(JSON.stringify(c.livePoints[1]),JSON.stringify([1360,104]));
 assert.equal(c.UpdateLiveEMA(1),false);assert.equal(c.lines.length,2);c.ClearLiveEMA(1);assert(!c.ema_live_created[1]);
});
const report={passed:results.filter(x=>x.ok).length,failed:results.filter(x=>!x.ok).length,results};
fs.writeFileSync(path.join(__dirname,'manual021-results.json'),JSON.stringify(report,null,2));console.log(JSON.stringify(report,null,2));if(report.failed)process.exitCode=1;
