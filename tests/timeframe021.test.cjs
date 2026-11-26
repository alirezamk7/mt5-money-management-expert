// Run the production InitTools and ToolClick functions with MT5 global variables
// and chart calls replaced by an in-memory host. No broker access.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict');
const {body,translate}=require('./mql-host.cjs');
const globals=new Map(),choices=new Map(), results=[];
const c={};
Object.assign(c,{
 PERIOD_M1:1,PERIOD_M2:2,PERIOD_M3:3,PERIOD_M4:4,PERIOD_M5:5,PERIOD_M6:6,PERIOD_M10:10,PERIOD_M12:12,
 PERIOD_M15:15,PERIOD_M20:20,PERIOD_M30:30,PERIOD_H1:60,PERIOD_H2:120,PERIOD_H3:180,PERIOD_H4:240,
 PERIOD_H6:360,PERIOD_H8:480,PERIOD_H12:720,PERIOD_D1:1440,PERIOD_W1:10080,PERIOD_MN1:43200,
 _Period:5,_Symbol:'XAUUSD',InpToolTimeframes:'M5,M15,M30,H1,H4,D1,W1',InpEMAPeriods:'20,50,100,200,400',
 TK_COUNT:14,TK_EMA:1,INVALID_HANDLE:-1,TOOL_PREFIX:'TEST_',tool_tf:[],tool_visible:new Proxy(Array(5),{set(a,k,v){if(/^\d+$/.test(k)&&+k>=5)throw Error("Array out of range");a[k]=v;return true}}),tool_visible_count:0,
 tool_slots:0,tool_periods:[],ema_choice:Array(21),ema_live_created:Array(21),ema_selector_slot:-1,ema_selector_reveal:false,zone_color_choice:[0,1,4,3,5,2],
 tool_layers:Array.from({length:14},()=>Array.from({length:21},()=>({enabled:false,dirty:false,types:[],captions:[]}))),
 warm_handle:Array(21),warm_count:0,ema_handles:Array.from({length:21},()=>Array(8).fill(-1)),profile_handle:Array(21),tools_hidden:false,tool_cursor:0,g_tab:0,g_scroll:0,
 ArrayInitialize:(a,v)=>{if(Array.isArray(a[0]))a.forEach(x=>x.fill(v));else a.fill(v)},ArraySize:a=>a.length,ArrayResize:(a,n)=>{a.length=n;return n},
 ObjectsDeleteAll:()=>{},ChartID:()=>123,PeriodSeconds:n=>n*60,
 TfName:n=>({1:'M1',5:'M5',15:'M15',30:'M30',60:'H1',240:'H4',1440:'D1',10080:'W1'}[n]||'TF'+n),
 GlobalVariableCheck:k=>globals.has(k),GlobalVariableGet:k=>globals.get(k),GlobalVariableSet:(k,v)=>{globals.set(k,v);return 1;},ClearLiveEMA:()=>{},
 Saved:(k,v)=>choices.has(k)?choices.get(k):v,SetSaved:(k,v)=>choices.set(k,v),
 MathMax:Math.max,MathMin:Math.min,Trim:s=>s.trim(),StringToInteger:s=>parseInt(s,10)||0,StringFind:(s,v)=>s.indexOf(v),
 stringSplit:(s,sep)=>s.split(sep),DrawEMABar:()=>{},ChangeChartTheme:()=>{},RemoveLayer:()=>{},ChartRedraw:()=>{}
});
vm.createContext(c);
function install(name,args,transform=x=>x){let s=transform(body(name));vm.runInContext('function '+name+'('+args+')'+translate(s),c)}
install('ToolPersistKey','k,tf',s=>s.replace(/\(string\)/g,''));
install('EMAChoiceKey','slot');install('ReadEMAChoices','');
install('InitTools','',s=>s
 .replace(/ENUM_TIMEFRAMES known\[\]=\{([^}]+)\};/,'let known=[$1];')
 .replace('StringReplace(list," ","");StringToUpper(list);','list=list.replace(/ /g,"").toUpperCase();')
 .replace("StringSplit(InpEMAPeriods,',',items);","items=stringSplit(InpEMAPeriods,',');")
 .replace('(bool)Saved("emaOn"+(string)i,i==0?1:0)','Boolean(Saved("emaOn"+(string)i,i==0?1:0))')
 .replace(/\(ENUM_TIMEFRAMES\)/g,''));
install('ToolClick','id',s=>s.replace("StringSplit(id,':',a)","(a=stringSplit(id,':')).length"));
function test(name,fn){try{fn();results.push({name,ok:true})}catch(e){results.push({name,ok:false,error:e.stack})}}
function reinit(tf){
 c._Period=tf;

 c.InitTools();assert(c.tool_visible_count<=5);
}
test('M5 and M15 EMA survive M5 to M15 to M5, retaining their actual periods',()=>{
 reinit(5);const m5=c.tool_tf.indexOf(5),m15=c.tool_tf.indexOf(15),m30=c.tool_tf.indexOf(30);
 c.ToolClick('tool:layer:1:'+m5);c.ToolClick('tool:layer:1:'+m15);c.ToolClick('tool:layer:0:'+m30);
 reinit(15);assert(c.tool_layers[1][m5].enabled);assert(c.tool_layers[1][m15].enabled);assert(c.tool_layers[0][m30].enabled);
 assert.equal(c.tool_tf[c.tool_visible[0]],15);assert.equal(c.tool_tf[c.tool_visible[1]],30);
 reinit(5);assert(c.tool_layers[1][m5].enabled);assert(c.tool_layers[1][m15].enabled);assert(c.tool_layers[0][m30].enabled);
});
test('disabling a higher timeframe remains disabled after timeframe changes',()=>{
 const m15=c.tool_tf.indexOf(15);c.ToolClick('tool:layer:1:'+m15);c.ToolClick('tool:emaOff');reinit(15);assert(!c.tool_layers[1][m15].enabled);
});
test('legacy saved periods migrate and selection and closing are local to the clicked timeframe',()=>{
 choices.set('emaCount',3);choices.set('emaPeriod0',20);choices.set('emaPeriod1',30);choices.set('emaPeriod2',200);
 choices.set('emaOn0',0);choices.set('emaOn1',1);choices.set('emaOn2',1);reinit(5);
 assert.deepEqual(Array.from(c.tool_periods),[20,30,200]);const m5=c.tool_tf.indexOf(5),m15=c.tool_tf.indexOf(15);
 assert.equal(c.ema_choice[m5],1);assert.equal(c.ema_choice[m15],1);
 c.ToolClick('tool:layer:1:'+m15);c.ToolClick('tool:emaPeriod:2');
 c.ToolClick('tool:emaClose');assert.equal(c.ema_selector_slot,-1);assert(c.tool_layers[1][m15].enabled);
 reinit(5);assert.equal(c.ema_choice[m5],1);assert.equal(c.ema_choice[m15],2);
 c.ToolClick('tool:layer:1:'+m15);assert.equal(c.ema_selector_slot,m15);
});
test('100 consecutive initializations keep live globals and stay inside fixed array bounds',()=>{
 for(let i=0;i<100;i++){reinit([1,5,15,30,60,240][i%6]);assert.equal(c.tool_tf[c.tool_visible[0]],c._Period);}
});
const report={passed:results.filter(x=>x.ok).length,failed:results.filter(x=>!x.ok).length,results};
fs.writeFileSync(path.join(__dirname,'timeframe021-results.json'),JSON.stringify(report,null,2));
console.log(JSON.stringify(report,null,2));if(report.failed)process.exitCode=1;
