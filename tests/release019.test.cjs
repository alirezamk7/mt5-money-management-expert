// Execute production MQL function bodies using deterministic symbol, chart and broker adapters.
const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict'),path=require('node:path');
const {source,translate}=require('./mql-host.cjs');
const outcomes=[];
function test(name,f){try{f();outcomes.push({name,ok:true})}catch(e){outcomes.push({name,ok:false,error:e.message});console.error(name,e.stack)}}
const c={
  cfg:{},_Symbol:'TEST',_Digits:2,_Point:.01,_Period:5,PERIOD_M1:1,PERIOD_M5:5,
  MathMax:Math.max,MathMin:Math.min,MathFloor:Math.floor,MathAbs:Math.abs,MathRound:Math.round,
  NormalizeDouble:(x,d)=>+x.toFixed(d),Finite:Number.isFinite,MathIsValidNumber:Number.isFinite,
  StringFind:(s,k)=>s.indexOf(k),Price:(s,v)=>+v.toFixed(2),N:String,U:String,Cash:String,Enc:String,
  AccountInfoDouble:k=>k===1?1000:1e7,AccountInfoInteger:()=>4,ACCOUNT_BALANCE:1,ACCOUNT_MARGIN_FREE:2,ACCOUNT_MARGIN_MODE:3,ACCOUNT_MARGIN_MODE_RETAIL_HEDGING:4,
  SYMBOL_VOLUME_STEP:1,SYMBOL_VOLUME_MIN:2,SYMBOL_VOLUME_MAX:3,SymbolInfoDouble:(s,k)=>k===3?100:.01,
  SymbolInfoTick:(s,q)=>{Object.assign(q,{ask:c.ask,bid:c.bid});return true},
  ORDER_TYPE_BUY:0,ORDER_TYPE_SELL:1,ORDER_TYPE_BUY_LIMIT:2,ORDER_TYPE_SELL_LIMIT:3,ORDER_TYPE_BUY_STOP:4,ORDER_TYPE_SELL_STOP:5,ORDER_TIME_GTC:0,
  TRADE_ACTION_DEAL:1,TRADE_ACTION_PENDING:2,TRADE_RETCODE_PLACED:10008,TRADE_RETCODE_DONE:10009,TRADE_RETCODE_DONE_PARTIAL:10010,TRADE_RETCODE_ERROR:10011,TRADE_RETCODE_TIMEOUT:10012,TRADE_RETCODE_CONNECTION:10031,
  Filling:()=>1,InpMagic:42,InpDeviationPoints:20,DailyGuard:()=>{},ConfirmDailyEntry:()=>true,CanTrade:()=>true,ZeroMemory:()=>{},
  StopLossCash:(s,d,v,e,sl)=>Math.abs(e-sl)*v*100,profitOf:(d,s,v,e,p)=>Math.abs(e-p)*v*100,
  Audit:()=>{},RecordEntry:()=>{},Snapshot:()=>'snapshot',RegisterPendingLeg:()=>{},DropSentLines:()=>{},UpdatePlanLines:()=>{},
  ClearPreview:()=>{c.g_preview_active=false;c.g_next_leg=0;c.g_legs_initialized=false;},
  ChartSetInteger:()=>{},CHART_SHOW_TRADE_LEVELS:1,Notify:s=>c.notes.push(s),HistoryDealSelect:()=>false,
  OrderCheck:(r,check)=>{c.checked.push({...r});check.retcode=c.rejectRet;if(c.rejectIndex===c.checked.length)return false;return true;},
  TradeRequest:(r,out)=>{c.sent.push({...r});out.retcode=c.sent.length===c.failAt?c.failCode:10009;out.order=c.sent.length;return out.retcode===10009||out.retcode===10010||out.retcode===10008;},
  ArraySize:a=>a.length,ArrayResize:(a,n)=>{while(a.length<n)a.push({});a.length=n;},ArrayInitialize:(a,x)=>a.fill(x),ArrayRemove:(a,i,n)=>a.splice(i,n),
  EMPTY_VALUE:Number.MAX_VALUE,StageGap:()=>5,PointOf:()=>.01,PipSize:()=>.1,InvalidatePreview:()=>{},
  g_order_buffer:0,BufferedStop:(s,buy,base,points)=>base+(buy?-1:1)*points*.01,RefreshLegReward:()=>{},Swing:(s,tf,buy)=>{c.lastTF=tf;return buy?94:106},SwingBuffer:()=>0,ATR:(s,tf)=>{c.lastTF=tf;return 4},
};
vm.createContext(c);
function load(name,args,edit=s=>s){
  const match=source.match(new RegExp('(?:bool|void|double|int|ulong|string|ENUM_ORDER_TYPE)\\s+'+name+'\\s*\\('));
  assert(match,'missing '+name);const a=source.indexOf('{',match.index);let b=a+1,depth=1;
  while(depth){if(source[b]==='{')depth++;if(source[b]==='}')depth--;b++;}
  let s=edit(source.slice(a,b)).replace(/MqlTradeRequest requests\[3\];/g,'let requests=[{},{},{}];')
    .replace(/MqlTradeRequest request=requests\[i\];/g,'let request={...requests[i]};')
    .replace(/(?:MqlTick|MqlTradeCheckResult|MqlTradeRequest|MqlTradeResult) (\w+)=\{\};/g,'let $1={};')
    .replace(/TAZone (\w+)\[\];/g,'let $1=[];');
  vm.runInContext('function '+name+'('+args+')'+translate(s),c);
}
for(const [n,a] of Object.entries({Volume:'symbol,value',StageCount:'',StageWeight:'i,count',PlanBudget:'',PhaseEnd:'',LegType:'i,q',InitializeLegs:'',BeginRemaining:'fill',FillLegRequest:'i,quote,r',ConsumeDraft:'',SendPlan:'remainder=false',SendQuickOrder:'buy',TAPivot:'r,p,radius,high',TAEMA:'r,period,out',TAATR:'r,end,period',TARSI:'r,period,out',TAThreePush:'r,rsi,a,b,c,high',TAAppendZone:'z,born,confirmed,side,lo,hi,touches,family',TATouches:'r,first,lo,hi',TAFairGaps:'r,inverted,min_gap,out',TAActiveZone:'r,first,side,lo,hi',TAMarketStructure:'r,radius,out',TAOrderBlocks:'r,breaks,out',TAVolumeProfile:'r,lookback,bins,result'}))load(n,a);
load('CalculateLeg','i,budget,fee',s=>s.replace(/!OrderCalcProfit\(([^;]+?),profit\)/,'!Number.isFinite(profit=profitOf($1))').replace(/!OrderCalcMargin\(([^;]+?),margin\)/,'!Number.isFinite(margin=1)'));
load('CalculateBatch','',s=>s.replace('totalvol=0;','totalvol=0;')); // MQL reference outputs are globals in the adapter
function reset(type=0,count=3){
  Object.assign(c,{ask:100,bid:99.98,g_shown_type:[-1,-1,-1],g_legs:Array.from({length:3},()=>({})),g_leg_budget:[0,0,0],g_leg_error:['','',''],g_leg_count:count,g_next_leg:0,g_submission:1,g_preview_active:true,g_plan_tag:'order',g_direction:0,g_sl:95,g_tp:110,g_entry_price:100,g_legs_initialized:false,g_day_locked:false,g_quick_unknown:false,g_quick_lots:.05,g_quick_rr:2,g_quick_buffer:0,g_quick_atr:false,_Period:5,
  sent:[],checked:[],notes:[],failCode:0,failAt:0,rejectIndex:0,rejectRet:0,cfg:{risk_mode:1,risk_value:60,stage_count:count,stage_w2:[50,50],stage_w3:[30,40,30],order_type:type,close_fee_per_lot:0,tp_mode:1,rr:2,atr_period:14}});
}
test('Market first leg only, preview then explicit confirmation, no duplicate submission',()=>{
 reset();c.SendPlan();assert.equal(c.sent.length,1);assert.equal(c.sent[0].action,1);assert.equal(c.g_next_leg,1);c.SendPlan();assert.equal(c.sent.length,1);
 c.SendPlan(true);assert.deepEqual(c.sent.map(x=>x.action),[1,2,2]);assert.equal(new Set(c.sent.map(x=>x.comment)).size,3);c.SendPlan(true);assert.equal(c.sent.length,3);
});
test('Below-minimum third leg holds both; correcting it submits both without re-entering market',()=>{
 reset();c.SendPlan();c.g_legs[2].sl=c.g_legs[2].entry-30;
 c.SendPlan(true);assert.equal(c.sent.length,1);assert.equal(c.checked.length,1);assert.equal(c.g_submission,1);assert.equal(c.g_next_leg,1);assert(c.g_leg_error[2].includes('minimum'));assert.equal(c.g_leg_error[1],'');
 c.g_legs[2].sl=c.g_legs[2].entry-3;c.SendPlan(true);assert.equal(c.sent.length,3);
});
for(const mode of [0,1,2])test('Changing a stop recalculates only its own allocation, mode '+mode,()=>{
 reset();c.cfg.risk_mode=mode;c.cfg.risk_value=mode===0?6:mode===1?60:.30;c.SendPlan();assert(c.CalculateBatch());const a=c.g_legs[1].volume,b=c.g_legs[2].volume,r=c.g_legs[1].risk;
 c.g_legs[1].sl=c.g_legs[1].entry-10;assert(c.CalculateBatch());assert.equal(c.g_legs[2].volume,b);
 if(mode===2)assert.equal(c.g_legs[1].volume,a);else {assert(c.g_legs[1].volume<a);assert(c.g_legs[1].risk<=c.g_leg_budget[1]);}
});
test('Automatic side uses ask for buy and bid for sell',()=>{
 reset();c.InitializeLegs();let q={ask:101,bid:99};for(const [dir,entry,type] of [[0,98,2],[0,104,4],[1,103,3],[1,98,5]]){c.g_direction=dir;c.g_legs[1].entry=entry;assert.equal(c.LegType(1,q),type);}
});
test('Rejection in group preflight sends neither pending leg',()=>{reset();c.SendPlan();c.rejectIndex=3;c.SendPlan(true);assert.equal(c.sent.length,1);assert.equal(c.g_next_leg,1);});
test('Check result retcode vetoes even if adapter returns true',()=>{reset();c.SendPlan();c.rejectRet=10016;c.SendPlan(true);assert.equal(c.sent.length,1);});
test('Changed quote crossing a displayed entry requires a new confirmation',()=>{reset();c.SendPlan();c.g_shown_type[1]=4;c.SendPlan(true);assert.equal(c.sent.length,1);assert.equal(c.g_submission,1);});
test('Broker rejects third after accepting second, retry can submit only third',()=>{reset();c.SendPlan();c.failAt=3;c.failCode=10016;c.SendPlan(true);assert.equal(c.g_next_leg,2);c.SendPlan(true);assert.deepEqual(c.sent.map(r=>r.comment),['order/1','order/2','order/3','order/3']);});
test('Ambiguous broker response prevents retry',()=>{reset();c.SendPlan();c.failAt=2;c.failCode=10012;c.SendPlan(true);c.SendPlan(true);assert.equal(c.sent.length,2);assert.equal(c.g_submission,4);});
for(const count of [1,2,3])test('Explicit limit keeps original single-confirmation behavior '+count,()=>{reset(1,count);c.SendPlan();assert.equal(c.sent.length,count);assert(c.sent.every(x=>x.type===2));});
for(const [tf,atr,expected] of [[1,false,5],[30,false,30],[1,true,1],[15,true,15]])test('Quick order timeframe '+tf+' ATR='+atr,()=>{reset();c._Period=tf;c.g_quick_atr=atr;c.SendQuickOrder(true);assert.equal(c.lastTF,expected);assert.equal(c.sent.length,1);assert.equal(c.sent[0].tp,112);assert.equal(c.sent[0].sl,94);});
test('Manual quick RR applies to sell',()=>{reset();c.g_quick_rr=3;c.g_quick_atr=true;c.SendQuickOrder(false);assert.equal(c.sent[0].tp,81.98);assert.equal(c.sent[0].sl,105.98);});
test('Quick order with invalid lot does not send',()=>{reset();c.g_quick_lots=.006;c.SendQuickOrder(true);assert.equal(c.sent.length,0);});
const bar=(o,h,l,x,vol=1)=>({open:o,high:h,low:l,close:x,tick_volume:vol,real_volume:0});
test('Volume profile pools price-bin volume across multiple candles',()=>{let r=[bar(0,1,0,1,3),bar(0,1,0,1,3),bar(1,2,1,2,5)],out=[];assert(c.TAVolumeProfile(r,3,2,out));assert.equal(out[0],.5);assert.equal(out[3],11);assert.equal(out[4],0);});
test('EMA SMA seed and next weighted close',()=>{let r=[1,2,3,4].map(x=>bar(x,x,x,x)),out=[];assert(c.TAEMA(r,3,out));assert.equal(out[2],2);assert.equal(out[3],3);});
test('Inversion requires close through gap and retests count re-entry once',()=>{let r=[bar(9,10,8,9),bar(10,13,9,12),bar(13,14,12,13)],z=[];c.TAFairGaps(r,false,0,z);assert.equal(z.length,1);r.push(bar(12,13,9,9),bar(9,11,8,9),bar(9,11,8,9));c.TAFairGaps(r,true,0,z);assert(z.some(i=>i.side===-1&&i.touches===1));});
test('Structure requires a closing break and subsequent reversal is CHoCH',()=>{let r=[bar(1,2,0,1),bar(2,4,1,2),bar(2,3,0,1),bar(3,5,1,3),bar(4,6,2,5.5),bar(2,3,-2,-1)],out=[];c.TAMarketStructure(r,1,out);assert.deepEqual(out.map(i=>[i.bar,i.side,i.change]),[[4,1,false],[5,-1,true]]);});
test('Three-push bullish divergence requires all three lower lows and higher RSI',()=>{let r=[3,2,1].map(x=>bar(x,x,x,x));assert(c.TAThreePush(r,[20,25,30],0,1,2,false));assert(!c.TAThreePush(r,[20,25,19],0,1,2,false));});
test('Exchange placement acknowledgement alone does not open the pending-leg phase',()=>{reset();c.failAt=1;c.failCode=10008;c.SendPlan();assert.equal(c.g_market_wait,1);assert.equal(c.g_next_leg,0);c.SendPlan(true);assert.equal(c.sent.length,1);});
test('Opposite candle OB qualifies after displacement and keeps a broken-zone record',()=>{
 const r=Array.from({length:22},(_,i)=>bar(100,101,99,100));
 r[15]=bar(100.5,101,98,99);r[16]=bar(99,107,98.5,106);r[17]=bar(106,107,103,105);
 r[18]=bar(102,103,100,101);r[19]=bar(102,103,100,102);r[20]=bar(103,104,102,104);r[21]=bar(102,103,96,97);
 let z=[];c.TAOrderBlocks(r,[{bar:16,pivot:10,side:1}],z);
 assert.equal(z.length,1);assert.equal(z[0].born,15);assert.equal(z[0].broken,true);assert.equal(z[0].touches,2);assert.equal(z[0].grade,0);
});
load('LastPivot','r,before,high,radius=2');load('Wave','r'); // a, b and up are reference outputs
test('Last completed wave ignores the two unconfirmed right-edge candles',()=>{
 let values=[10,9,7,9,10,11,13,11,10,20];let r=values.map(x=>bar(x,x+.25,x-.25,x));assert(c.Wave(r));
 assert.equal(c.a,2);assert.equal(c.b,6);assert.equal(c.up,true);
});
test('Volume profile prefers real volume when all component bars supply it',()=>{
 const r=[bar(1,2,1,1.5,3),bar(2,3,2,2.5,7)];r[0].real_volume=20;r[1].real_volume=1;
 const v=[];assert(c.TAVolumeProfile(r,2,2,v));assert.equal(v[0],1.5);assert.equal(v[4],1);
});
test('A gap disappears after a full fill without a closing inversion',()=>{
 const r=[bar(8,10,7,9),bar(9,13,9,12),bar(13,14,12,13),bar(13,13.5,10,12)],z=[];
 c.TAFairGaps(r,false,0,z);assert.equal(z.length,0);c.TAFairGaps(r,true,0,z);assert.equal(z.length,0);
});
test('Native-facing routes use the existing news, journal screenshot and four chart palettes',()=>{
 assert(source.includes('if(a[1]=="news"){g_tab=2;'));assert(source.includes('Button("journalShot","Screenshot"'));assert(source.includes('{"Dark","Light","Sand","Gray"}'));
 assert(source.includes('#resource "WaveProfile019.ex5"'));assert(source.includes('"::WaveProfile019.ex5"'));
});
load('Bucket','price');load('ReadWindow','',s=>s.replace('MqlTick ticks[];','let ticks=[];'));
test('Raw POC counts trade prints only and ignores carried volume on quote ticks',()=>{
 Object.assign(c,{cursor:1000,WaveEnd:2,PriceLow:100,PriceHigh:148,ExpectedTicks:4,ExpectedVolume:25,seen:0,volume:0,quotes:Array(48).fill(0),trades:Array(48).fill(0),mode:0,poc:0,
  COPY_TICKS_ALL:0,TICK_FLAG_LAST:8,TICK_FLAG_VOLUME:16,ResetLastError:()=>{},GetLastError:()=>0,CopyTicksRange:(s,out)=>{out.push({bid:111,last:110,flags:24,volume_real:20},{bid:111,last:110,flags:2,volume_real:20},{bid:111,last:110,flags:4,volume_real:20},{bid:121,last:120,flags:24,volume_real:5});return out.length;}});
 c.ReadWindow();assert.equal(c.mode,2);assert.equal(c.volume,25);assert.equal(c.poc,110.5);
});
test('Incomplete tick coverage leaves the approximate bar profile in place',()=>{
 Object.assign(c,{cursor:1000,seen:0,volume:0,mode:0,ExpectedTicks:100,ExpectedVolume:200});c.ReadWindow();assert.equal(c.mode,-1);
});
for(const atr of [false,true])for(const buy of [false,true])test('Quick final stop buffer and RR, ATR='+atr+' buy='+buy,()=>{
 reset();c.g_quick_atr=atr;c.g_quick_buffer=50;c.g_quick_rr=2;
 c.SendQuickOrder(buy);assert.equal(c.sent.length,1);
 const order=c.sent[0],entry=buy?100:99.98,base=atr?(buy?94:105.98):(buy?94:106);
 assert.equal(order.sl,buy?base-.5:base+.5);
 assert(Math.abs(Math.abs(order.tp-entry)-2*Math.abs(order.sl-entry))<.011);
});
const report={passed:outcomes.filter(x=>x.ok).length,failed:outcomes.filter(x=>!x.ok).length,outcomes};
fs.writeFileSync(path.join(__dirname,'release019-results.json'),JSON.stringify(report,null,2));console.log(report.passed+' passed, '+report.failed+' failed');if(report.failed)process.exitCode=1;

