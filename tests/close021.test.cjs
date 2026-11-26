const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const {body,translate}=require('./mql-host.cjs');const results=[],saved=new Map(),c={};
function test(name,fn){try{fn();results.push({name,ok:true})}catch(e){results.push({name,ok:false,error:e.stack})}}
Object.assign(c,{MathMin:Math.min,ArraySize:a=>a.length,ArrayResize:(a,n)=>{while(a.length<n)a.push({});a.length=n;return n},
 g_key:'TEST',g_rule_ids:[],g_bulk:[],g_rule_last_attempt:0,g_rule_closing:0,g_bulk_active:false,
 g_close_gain_on:false,g_close_loss_on:false,g_close_gain:0,g_close_loss:-100,g_open_net:0,
 cfg:{daily_limit:100},g_day_stamp:1,g_day_key:'warn',g_day_locked:false,g_guard_last:0,
 N:String,Cash:String,Notify:s=>c.notices.push(s),Audit:()=>{},GlobalVariablesFlush:()=>{},
 GetTickCount64:()=>c.clock,TimeCurrent:()=>c.time,DayStamp:()=>1,LoadDayState:()=>{},
 Saved:(k,v)=>saved.has(k)?saved.get(k):v,SetSaved:(k,v)=>saved.set(k,v),
 GlobalVariableCheck:k=>saved.has(k),GlobalVariableGet:k=>saved.get(k),
 GlobalVariableSet:(k,v)=>{saved.set(k.startsWith('TEST.')?k.slice(5):k,v);return 1;},
 PositionGetTicket:i=>{c.selected=c.positions[i];return c.selected?.ticket||0},
 PositionsTotal:()=>c.positions.length,
 PositionGetInteger:k=>c.selected.id,PositionGetString:()=>c.selected.symbol,
 POSITION_IDENTIFIER:1,POSITION_SYMBOL:2,
 CanTrade:()=>c.connected,Lease:()=>true,
 BulkCloseTimer:()=>c.requests.push(...c.g_bulk.map(x=>({...x}))),
 OpenPositionNet:()=>c.net,DailyNet:()=>c.daily,DailyThresholdHit:(x,l)=>l>0&&x<=-l,
 EMPTY_VALUE:Number.MAX_VALUE,MB_YESNO:4,MB_ICONWARNING:48,IDYES:6,LocalizeText:s=>s,MessageBox:()=>{c.prompts++;return c.answer},
 notices:[],requests:[],positions:[],connected:true,clock:10000,time:1,checked:0
});
vm.createContext(c);
function load(name,args,edit=s=>s){
 let s=edit(body(name)).replace(/BulkCloseLeg leg=\{\};/g,'let leg={};')
  .replace(/static ulong checked=0;/g,'')
  .replace(/\(bool\)Saved\(([^;]+)\)/g,'Boolean(Saved($1))');
 vm.runInContext('function '+name+'('+args+')'+translate(s),c);
}
load('ReadCloseOptions','');
load('RuleHasID','id');load('FinishCloseRule','');load('DriveCloseRule','');
load('BeginCloseRule','kind',s=>s.replace('(double)(g_rule_ids[i]>>32)','Math.floor(g_rule_ids[i]/4294967296)').replace('(double)(g_rule_ids[i]&0xFFFFFFFF)','g_rule_ids[i]%4294967296'));
load('LoadCloseRules','',s=>s.replace('(high<<32)|low','high*4294967296+low'));
load('AutoCloseTimer','');load('DailyGuard','');load('ConfirmDailyEntry','');
function reset(){
 saved.clear();Object.assign(c,{positions:[{ticket:11,id:71,symbol:'XAUUSD'},{ticket:12,id:72,symbol:'SOLUSD'}],
   g_rule_ids:[],g_rule_closing:0,g_rule_last_attempt:0,g_bulk:[],g_bulk_active:false,requests:[],notices:[],
   g_guard_last:0,g_day_locked:false,g_day_key:'warn',clock:10000,checked:0,connected:true,time:1,net:-5,daily:-5,answer:6,prompts:0});
}
test('profit zero closes the captured account positions, then disables only after confirmed disappearance',()=>{
 reset();saved.set('exitGainOn',1);c.net=0;c.AutoCloseTimer();assert.equal(c.requests.length,2);assert.equal(saved.get('exitGainOn'),1);
 c.positions=[];c.AutoCloseTimer();assert.equal(saved.get('exitGainOn'),0);assert.equal(c.g_rule_closing,0);
});
test('loss negative threshold works and later positions never join the closing job',()=>{
 reset();saved.set('exitLossOn',1);c.net=-100;c.AutoCloseTimer();assert.equal(c.requests.length,2);
 c.positions=[{ticket:13,id:73,symbol:'EURUSD'}];c.AutoCloseTimer();assert.equal(saved.get('exitLossOn'),0);
 assert.deepEqual(c.requests.map(x=>x.position_id),[71,72]);
});
test('without open positions an armed condition stays armed',()=>{
 reset();c.positions=[];saved.set('exitGainOn',1);c.net=0;c.AutoCloseTimer();assert.equal(c.requests.length,0);assert.equal(saved.get('exitGainOn'),1);
});
test('failed or unresolved close keeps the option on and tracks only original identifiers',()=>{
 reset();saved.set('exitGainOn',1);c.net=1;c.AutoCloseTimer();
 c.g_bulk_active=false;c.clock+=6000;c.AutoCloseTimer();assert.equal(saved.get('exitGainOn'),1);assert.equal(c.requests.length,4);
});
test('disconnected trigger captures a job and completes when connectivity returns',()=>{
 reset();c.connected=false;saved.set('exitGainOn',1);c.net=1;c.AutoCloseTimer();assert.equal(c.requests.length,0);assert.equal(c.g_rule_closing,2);
 c.connected=true;c.clock+=6000;c.AutoCloseTimer();assert.equal(c.requests.length,2);
});
test('persisted job recovers full 64-bit identifiers using separate high and low parts',()=>{
 reset();saved.set('exitGainOn',1);c.g_open_net=0;c.positions[0].id=4294967296+123;c.BeginCloseRule(2);c.g_rule_ids=[];c.LoadCloseRules();
 assert.equal(c.g_rule_ids[0],4294967296+123);
});
test('daily limit closes once, preserves pending orders through API isolation, and later entry can be confirmed',()=>{
 reset();c.daily=-100;c.DailyGuard();assert.equal(c.requests.length,2);assert(c.g_day_locked);
 assert(!c.ConfirmDailyEntry());c.positions=[];c.DriveCloseRule();
 c.positions=[{ticket:13,id:73,symbol:'EURUSD'}];c.time++;c.DailyGuard();assert.equal(c.requests.length,2);
 assert(c.ConfirmDailyEntry());assert.equal(c.prompts,1);
 c.answer=7;assert(!c.ConfirmDailyEntry());
});
c.ReadNumber=(text,out)=>Number.isFinite(Number(text));c.Dirty=()=>{};
load('HasCloseDraft','');load('ResetCloseDraft','');
load('ApplyCloseDraft','',s=>s.replace(/string keys\[4\]=\{([^}]+)\};/,'let keys=[$1];')
 .replace('ReadNumber(close_gain_draft,gain)','ReadNumber(close_gain_draft,gain=Number(close_gain_draft))')
 .replace('ReadNumber(close_loss_draft,loss)','ReadNumber(close_loss_draft,loss=Number(close_loss_draft))')
 .replace('double old[4],updated[4];','let old=[],updated=[];'));
test('A draft does not arm or change active thresholds until confirmed, while invalid inputs preserve saved values',()=>{
 reset();c.ResetCloseDraft();
 Object.assign(c,{close_gain_edited:true,close_gain_draft:'15',close_loss_edited:true,close_loss_draft:'8',close_gain_toggle_edited:true,close_gain_toggle:true});
 c.net=20;c.AutoCloseTimer();assert.equal(c.requests.length,0);
 c.ApplyCloseDraft();assert(!c.close_settings_saved);assert(!saved.has('exitGain'));
 c.close_loss_draft='-8';c.ApplyCloseDraft();
 assert(c.close_settings_saved);assert(!c.HasCloseDraft());
 assert.equal(saved.get('exitGain'),15);assert.equal(saved.get('exitLoss'),-8);assert.equal(saved.get('exitGainOn'),true);
 c.clock+=800;c.AutoCloseTimer();assert.equal(c.requests.length,2);
});
test('A trigger using stale options is rechecked before any positions are captured',()=>{
 reset();c.g_open_net=20;saved.set('exitGainOn',1);saved.set('exitGain',30);
 assert.equal(c.BeginCloseRule(2),false);assert.equal(c.requests.length,0);
});
const result={passed:results.filter(x=>x.ok).length,failed:results.filter(x=>!x.ok).length,results};
fs.writeFileSync(path.join(__dirname,'close021-results.json'),JSON.stringify(result,null,2));console.log(JSON.stringify(result,null,2));if(result.failed)process.exitCode=1;
