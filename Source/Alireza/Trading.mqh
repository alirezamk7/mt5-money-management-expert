#ifndef ALIREZA_TRADING
#define ALIREZA_TRADING
bool Lease(string name)
{
   string k=g_key+".owner."+name,h=k+".time";
   double me=(double)(ChartID()%1000000000+1),now=(double)TimeLocal();
   if(!GlobalVariableCheck(k))GlobalVariableSet(k,0);
   double owner=GlobalVariableGet(k);
   if(owner==me){GlobalVariableSet(h,now);return true;}
   if(!GlobalVariableCheck(h)||now-GlobalVariableGet(h)>5) {
      if(GlobalVariableSetOnCondition(k,me,owner)){GlobalVariableSet(h,now);return true;}
   }return false;
}
bool CanTrade()
{
   return TerminalInfoInteger(TERMINAL_CONNECTED)&&TerminalInfoInteger(TERMINAL_TRADE_ALLOWED)&&MQLInfoInteger(MQL_TRADE_ALLOWED)&&AccountInfoInteger(ACCOUNT_TRADE_ALLOWED)&&AccountInfoInteger(ACCOUNT_TRADE_EXPERT);
}
ENUM_ORDER_TYPE_FILLING Filling(string symbol,bool pending=false)
{
   if(pending)return ORDER_FILLING_RETURN;
   long flags=SymbolInfoInteger(symbol,SYMBOL_FILLING_MODE);
   if((flags&SYMBOL_FILLING_FOK)!=0)return ORDER_FILLING_FOK;
   if((flags&SYMBOL_FILLING_IOC)!=0)return ORDER_FILLING_IOC;
   return ORDER_FILLING_RETURN;
}
double Price(string symbol,double value,int rounding=0)
{
   double step=SymbolInfoDouble(symbol,SYMBOL_TRADE_TICK_SIZE);if(step<=0)step=PointOf(symbol);
   if(step<=0)return 0;
   double n=value/step;
   return NormalizeDouble((rounding<0?MathFloor(n+1e-8):(rounding>0?MathCeil(n-1e-8):MathRound(n)))*step,(int)SymbolInfoInteger(symbol,SYMBOL_DIGITS));
}
double Volume(string symbol,double value)
{
   double step=SymbolInfoDouble(symbol,SYMBOL_VOLUME_STEP),minv=SymbolInfoDouble(symbol,SYMBOL_VOLUME_MIN),maxv=SymbolInfoDouble(symbol,SYMBOL_VOLUME_MAX);
   if(step<=0||value<=0)return 0;
   double v=NormalizeDouble(MathFloor((MathMin(value,maxv)+1e-10)/step)*step,8);
   return v+1e-9<minv?0:v;
}
bool DailyThresholdHit(double net,double limit) { return Finite(net)&&Finite(limit)&&limit>0&&net<=-limit; }
bool CanTightenPrice(bool buy,double bid,double ask,double old,double sl,double pt,double min_dist)
{
   if(!Finite(sl)||sl<=0||pt<=0)return false;
   if(old>0&&(buy?sl<=old+pt/2:sl>=old-pt/2))return false;
   return buy?sl<bid-min_dist:sl>ask+min_dist;
}
double StopLossCash(string symbol,int side,double volume,double entry,double stop)
{
   double result=0;if(volume<=0||entry<=0||stop<=0)return -1;
   if(!OrderCalcProfit(side==0?ORDER_TYPE_BUY:ORDER_TYPE_SELL,symbol,volume,entry,stop,result))return -1;
   return MathMax(0,-result);
}
bool CalculatePlan(double &entry,double &stop,double &target,double &volume,double &risk,double &profit,double &margin,string &error)
{
   entry=0;stop=0;target=0;volume=0;risk=0;profit=0;margin=0;error="";
   MqlTick tick;if(!SymbolInfoTick(_Symbol,tick)||tick.bid<=0||tick.ask<=0){error="Valid price not received";return false;}
   entry=Price(_Symbol,cfg.order_type==0?(g_direction==0?tick.ask:tick.bid):g_entry_price);
   stop=Price(_Symbol,g_sl,g_direction==0?-1:1);
   if(entry<=0||stop<=0){error="Set entry price and stop loss";return false;}
   if((g_direction==0&&stop>=entry)||(g_direction==1&&stop<=entry)){error="Stop loss must be on the loss side";return false;}
   if(cfg.tp_mode==1)target=Price(_Symbol,g_preview_frozen_tp&&g_tp>0?g_tp:entry+(g_direction==0?1:-1)*MathAbs(entry-stop)*cfg.rr);
   else target=Price(_Symbol,g_tp);
   if(target<=0||(g_direction==0&&target<=entry)||(g_direction==1&&target>=entry)){error="Take profit must be on the profit side";return false;}
   double unit=StopLossCash(_Symbol,g_direction,1,entry,stop);
   if(unit<=0){error="Could not calculate symbol risk";return false;}
   double cost=2*cfg.close_fee_per_lot;
   double wanted=cfg.risk_mode==0?AccountInfoDouble(ACCOUNT_BALANCE)*cfg.risk_value/100.0:cfg.risk_value;
   volume=Volume(_Symbol,cfg.risk_mode==2?cfg.risk_value:wanted/(unit+cost));
   if(volume<=0){error="Calculated volume is below the broker minimum";return false;}
   risk=unit*volume+cost*volume;
   if(!OrderCalcProfit(g_direction==0?ORDER_TYPE_BUY:ORDER_TYPE_SELL,_Symbol,volume,entry,target,profit)){error="Could not calculate profit";return false;}
   profit-=cost*volume;
   if(!OrderCalcMargin(g_direction==0?ORDER_TYPE_BUY:ORDER_TYPE_SELL,_Symbol,volume,entry,margin)){error="Could not calculate margin";return false;}
   return true;
}
bool TradeRequest(MqlTradeRequest &request,MqlTradeResult &result,bool check=true)
{
   ZeroMemory(result);
   if(!CanTrade()){Notify("Connection or automated trading permission is unavailable");return false;}
   if(check) {
      MqlTradeCheckResult cr;ZeroMemory(cr);
      if(!OrderCheck(request,cr)){Notify("Order check: "+cr.comment+" / "+(string)GetLastError());return false;}
   }
   ResetLastError();
   bool sent=OrderSend(request,result);
   bool accepted=sent&&(result.retcode==TRADE_RETCODE_DONE||result.retcode==TRADE_RETCODE_PLACED||result.retcode==TRADE_RETCODE_DONE_PARTIAL);
   if(!accepted) { Notify("Broker response: "+result.comment+" / "+(string)result.retcode);Audit("Order error",request.position,result.comment); }
   return accepted;
}
double DailyNet()
{
   datetime end=TimeCurrent();double result=0;ulong entry_orders[];
   if(!HistorySelect(DayStart(end),end))return EMPTY_VALUE;
   for(int i=0;i<HistoryDealsTotal();i++) {
      ulong id=HistoryDealGetTicket(i);long type=HistoryDealGetInteger(id,DEAL_TYPE);
      if(type==DEAL_TYPE_BUY||type==DEAL_TYPE_SELL||type==DEAL_TYPE_COMMISSION||type==DEAL_TYPE_COMMISSION_DAILY||type==DEAL_TYPE_COMMISSION_MONTHLY||type==DEAL_TYPE_CHARGE) {
         result+=HistoryDealGetDouble(id,DEAL_PROFIT)+HistoryDealGetDouble(id,DEAL_COMMISSION)+HistoryDealGetDouble(id,DEAL_SWAP)+HistoryDealGetDouble(id,DEAL_FEE);
      }
      if((type==DEAL_TYPE_BUY||type==DEAL_TYPE_SELL)&&(HistoryDealGetInteger(id,DEAL_ENTRY)==DEAL_ENTRY_IN||HistoryDealGetInteger(id,DEAL_ENTRY)==DEAL_ENTRY_INOUT)){
         ulong order=(ulong)HistoryDealGetInteger(id,DEAL_ORDER);bool known=false;for(int j=0;j<ArraySize(entry_orders);j++)if(entry_orders[j]==order)known=true;if(!known){int n=ArraySize(entry_orders);ArrayResize(entry_orders,n+1);entry_orders[n]=order;}
      }
   }
   for(int i=0;i<PositionsTotal();i++)if(PositionGetTicket(i)>0)result+=PositionGetDouble(POSITION_PROFIT)+PositionGetDouble(POSITION_SWAP);
   g_today_entries=ArraySize(entry_orders);return result;
}
#include "BulkClose.mqh"
#include "CloseRules.mqh"
bool ClosePosition(ulong ticket,string reason="Manual panel exit")
{
   if(BulkTicketBusy(ticket))return false;
   if(!PositionSelectByTicket(ticket))return true;
   string symbol=PositionGetString(POSITION_SYMBOL);MqlTick tick;if(!SymbolInfoTick(symbol,tick))return false;
   MqlTradeRequest r;MqlTradeResult result;ZeroMemory(r);
   r.action=TRADE_ACTION_DEAL;r.position=ticket;r.symbol=symbol;r.magic=InpMagic;r.volume=PositionGetDouble(POSITION_VOLUME);r.deviation=InpDeviationPoints;
   r.type=PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY?ORDER_TYPE_SELL:ORDER_TYPE_BUY;
   r.price=r.type==ORDER_TYPE_BUY?tick.ask:tick.bid;r.type_filling=Filling(symbol);r.comment="Alireza close";
   bool ok=TradeRequest(r,result);if(ok)Audit("Close position",ticket,reason);return ok;
}
void DailyGuard()
{
   datetime now=TimeCurrent();if(now==0)return;
   if(DayStamp(now)!=g_day_stamp)LoadDayState();
   cfg.daily_limit=Saved("daily",cfg.daily_limit);
   g_day_locked=GlobalVariableCheck(g_day_key)&&GlobalVariableGet(g_day_key)>0;
   if(now==g_guard_last)return;g_guard_last=now;
   double value=DailyNet();if(value==EMPTY_VALUE)return;g_daily_net=value;
   if(DailyThresholdHit(value,cfg.daily_limit)&&!g_day_locked&&Lease("guardian")){
      if(PositionsTotal()>0&&!BeginCloseRule(1))return;
      g_day_locked=true;GlobalVariableSet(g_day_key,1);GlobalVariablesFlush();
      Notify("Daily-loss threshold reached; new orders require warning acknowledgement",true);
      Audit("Daily-loss warning",0,Cash(value));
   }
}
#include "Stages.mqh"
#include "StopBuffers023.mqh"
#include "Execution.mqh"
#include "PendingGroups.mqh"
void StorePosition(int i)
{
   string k="p."+U(g_positions[i].id)+".";
   SetSaved(k+"buffer",g_positions[i].management_buffer);SetSaved(k+"tf",g_positions[i].management_tf);SetSaved(k+"atrp",g_positions[i].management_atr_period);SetSaved(k+"atrm",g_positions[i].management_atr_mult);
   SetSaved(k+"mode",g_positions[i].mode);SetSaved(k+"entry",g_positions[i].initial_entry);SetSaved(k+"distance",g_positions[i].initial_distance);
   SetSaved(k+"risk",g_positions[i].initial_risk);SetSaved(k+"volume",g_positions[i].initial_volume);SetSaved(k+"known",g_positions[i].original_known?1:0);
}
void SyncPositions()
{
   if(g_position_loading||(!TerminalInfoInteger(TERMINAL_CONNECTED)&&!MQLInfoInteger(MQL_TESTER)))return;
   for(int j=ArraySize(g_positions)-1;j>=0;j--)if(!PositionSelectByTicket(g_positions[j].ticket))ArrayRemove(g_positions,j,1);
   for(int i=0;i<PositionsTotal();i++) {
      ulong ticket=PositionGetTicket(i);if(ticket==0)continue;
      ulong id=(ulong)PositionGetInteger(POSITION_IDENTIFIER);int found=-1;
      for(int j=0;j<ArraySize(g_positions);j++)if(g_positions[j].id==id){found=j;break;}
      if(found>=0){g_positions[found].ticket=ticket;continue;}
      PositionState ps;ZeroMemory(ps);ps.ticket=ticket;ps.id=id;ps.symbol=PositionGetString(POSITION_SYMBOL);ps.initial_entry=PositionGetDouble(POSITION_PRICE_OPEN);ps.initial_volume=PositionGetDouble(POSITION_VOLUME);ps.last_sl=PositionGetDouble(POSITION_SL);
      string k="p."+U(id)+".";
      if(GlobalVariableCheck(g_key+"."+k+"entry")) {
         ps.mode=(int)Saved(k+"mode",0);ps.initial_entry=Saved(k+"entry",0);ps.initial_distance=Saved(k+"distance",0);ps.initial_risk=Saved(k+"risk",0);ps.initial_volume=Saved(k+"volume",0);ps.original_known=(bool)Saved(k+"known",0);
      } else {
         // Recover ORIGINAL server-side entry SL from first entry deal, never infer it from current trailing SL.
         if(HistorySelectByPosition(id))for(int d=0;d<HistoryDealsTotal();d++) {
            ulong deal=HistoryDealGetTicket(d);if(HistoryDealGetInteger(deal,DEAL_ENTRY)!=DEAL_ENTRY_IN)continue;
            double original_sl=HistoryDealGetDouble(deal,DEAL_SL),original_entry=HistoryDealGetDouble(deal,DEAL_PRICE);
            if(original_sl>0&&original_entry>0){ps.initial_entry=original_entry;ps.initial_distance=MathAbs(original_entry-original_sl);ps.original_known=ps.initial_distance>0;ps.initial_risk=StopLossCash(ps.symbol,HistoryDealGetInteger(deal,DEAL_TYPE)==DEAL_TYPE_BUY?0:1,HistoryDealGetDouble(deal,DEAL_VOLUME),original_entry,original_sl);}
            break;
         }
      }
      ps.management_buffer=Saved(k+"buffer",LegacyManagedBufferPoints(ps.symbol,ps.mode));
      ps.management_tf=(ENUM_TIMEFRAMES)(int)Saved(k+"tf",cfg.trail_tf);ps.management_atr_period=(int)Saved(k+"atrp",cfg.atr_period);ps.management_atr_mult=Saved(k+"atrm",cfg.atr_mult);
      int n=ArraySize(g_positions);ArrayResize(g_positions,n+1);g_positions[n]=ps;StorePosition(n);
   }
   if(g_selected>0&&!PositionSelectByTicket(g_selected))g_selected=0;
   g_positions_synchronized=true;
}
bool Tighten(ulong ticket,double requested,string reason)
{
   if(!PositionSelectByTicket(ticket))return false;
   string s=PositionGetString(POSITION_SYMBOL);bool buy=PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY;
   double old=PositionGetDouble(POSITION_SL),tp=PositionGetDouble(POSITION_TP),pt=PointOf(s);MqlTick tick;
   if(!SymbolInfoTick(s,tick))return false;
   double sl=Price(s,requested,buy?1:-1),min_dist=MathMax(SymbolInfoInteger(s,SYMBOL_TRADE_STOPS_LEVEL),SymbolInfoInteger(s,SYMBOL_TRADE_FREEZE_LEVEL))*pt;
   if(!CanTightenPrice(buy,tick.bid,tick.ask,old,sl,pt,min_dist))return false;
   MqlTradeRequest r;MqlTradeResult result;ZeroMemory(r);r.action=TRADE_ACTION_SLTP;r.position=ticket;r.symbol=s;r.sl=sl;r.tp=tp;r.magic=InpMagic;
   bool ok=TradeRequest(r,result);if(ok)Audit("Stop modification",ticket,reason+" | "+N(old,8)+" -> "+N(sl,8));return ok;
}
int Indicator(string symbol,ENUM_TIMEFRAMES tf,int period,int kind)
{
   for(int i=0;i<ArraySize(g_indicators);i++)if(g_indicators[i].symbol==symbol&&g_indicators[i].tf==tf&&g_indicators[i].period==period&&g_indicators[i].kind==kind)return g_indicators[i].handle;
   int handle=kind==0?iATR(symbol,tf,period):iRSI(symbol,tf,period,PRICE_CLOSE);if(handle==INVALID_HANDLE)return handle;
   int n=ArraySize(g_indicators);ArrayResize(g_indicators,n+1);g_indicators[n].symbol=symbol;g_indicators[n].tf=tf;g_indicators[n].period=period;g_indicators[n].kind=kind;g_indicators[n].handle=handle;return handle;
}
double ATR(string symbol,ENUM_TIMEFRAMES tf,int period)
{
   int handle=Indicator(symbol,tf,period,0);if(handle==INVALID_HANDLE)return 0;
   double v[1];int count=CopyBuffer(handle,0,1,1,v);return count==1?v[0]:0;
}
double Swing(string symbol,ENUM_TIMEFRAMES tf,bool low)
{
   MqlRates rates[];ArraySetAsSeries(rates,true);int got=CopyRates(symbol,tf,0,200,rates);
   int left=cfg.pivot_left,right=cfg.pivot_right;
   for(int i=right+1;i<got-left;i++) {
      bool valid=true;double level=low?rates[i].low:rates[i].high;
      for(int j=1;j<=right;j++)if(low?rates[i-j].low<=level:rates[i-j].high>=level){valid=false;break;}
      if(!valid)continue;
      for(int j=1;j<=left;j++)if(low?rates[i+j].low<=level:rates[i+j].high>=level){valid=false;break;}
      if(valid)return level;
   }return 0;
}
void ManageTrailing()
{
   if(g_position_loading||!g_positions_synchronized)return;
   datetime now=TimeCurrent();if(now==g_last_trail)return;g_last_trail=now;
   if(!CanTrade()||g_day_locked||!Lease("trailing"))return;
   for(int i=0;i<ArraySize(g_positions);i++) {
      g_positions[i].mode=(int)Saved("p."+U(g_positions[i].id)+".mode",g_positions[i].mode);
      int mode=g_positions[i].mode;if(mode==0||BulkTicketBusy(g_positions[i].ticket)||!PositionSelectByTicket(g_positions[i].ticket))continue;
      string s=g_positions[i].symbol;MqlTick tick;if(!SymbolInfoTick(s,tick))continue;
      bool buy=PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY;double current=buy?tick.bid:tick.ask,entry=g_positions[i].initial_entry;
      double progress=(buy?1:-1)*(current-entry),dist=g_positions[i].initial_distance;
      if(g_positions[i].original_known&&dist>0) {if(progress<cfg.trail_start_r*dist){g_positions[i].management_status="Waiting for profit to reach "+N(cfg.trail_start_r)+"R";continue;}}
      else {if(mode==1){g_positions[i].management_status="Initial risk is unknown for R-step management";continue;}}
      ENUM_TIMEFRAMES tf=(ENUM_TIMEFRAMES)(int)Saved("p."+U(g_positions[i].id)+".tf",g_positions[i].management_tf);
      g_positions[i].management_buffer=Saved("p."+U(g_positions[i].id)+".buffer",g_positions[i].management_buffer);
      g_positions[i].management_atr_period=(int)Saved("p."+U(g_positions[i].id)+".atrp",g_positions[i].management_atr_period);g_positions[i].management_atr_mult=Saved("p."+U(g_positions[i].id)+".atrm",g_positions[i].management_atr_mult);
      datetime bar=iTime(s,tf,0);if(bar==0)continue;
      if((mode==2||mode==3)&&cfg.trail_newbar&&bar==g_positions[i].last_bar)continue;
      if(now-g_positions[i].last_attempt<2)continue;
      double candidate=0;
      if(mode==1&&dist>0){double r=progress/dist;double reached=cfg.trail_start_r+MathFloor((r-cfg.trail_start_r+1e-8)/cfg.step_r)*cfg.step_r;candidate=BufferedStop(s,buy,entry+(buy?1:-1)*(reached-cfg.distance_r)*dist,g_positions[i].management_buffer);}
      if(mode==2){double atr=ATR(s,tf,g_positions[i].management_atr_period);if(atr<=0)continue;candidate=BufferedStop(s,buy,current+(buy?-1:1)*g_positions[i].management_atr_mult*atr,g_positions[i].management_buffer);}
      if(mode==3){double swing=Swing(s,tf,buy);if(swing<=0)continue;candidate=BufferedStop(s,buy,swing,g_positions[i].management_buffer);}
      g_positions[i].last_attempt=now;
      if(candidate>0){double existing=PositionGetDouble(POSITION_SL);if(existing>0&&(buy?candidate<=existing:candidate>=existing))g_positions[i].management_status="Active; existing stop is better";
         else if(Tighten(g_positions[i].ticket,candidate,"Trailing "+(string)mode))g_positions[i].management_status="Active; last stop accepted";
         else g_positions[i].management_status="Active; last change failed; check broker response";
         g_positions[i].last_bar=bar;}
   }
}
void ApplyInitialManagedStop(int index)
{
   PositionState p=g_positions[index];
   if(!PositionSelectByTicket(p.ticket)){g_positions[index].management_status="Position is no longer open";return;}
   if(!CanTrade()||g_day_locked||BulkTicketBusy(p.ticket))
   {g_positions[index].management_status="Settings recorded; connection or stop-management permission unavailable";return;}
   bool buy=PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY;
   double old=PositionGetDouble(POSITION_SL),candidate=0;MqlTick tick;
   if(!SymbolInfoTick(p.symbol,tick)){g_positions[index].management_status="Active; waiting for symbol price";return;}
   if(p.mode==3)
   {
      double level=Swing(p.symbol,p.management_tf,buy);
      if(level<=0){g_positions[index].management_status="Active; waiting for a confirmed swing on the selected timeframe";return;}
      candidate=BufferedStop(p.symbol,buy,level,p.management_buffer);
   }
   if(p.mode==2)
   {
      double atr=ATR(p.symbol,p.management_tf,p.management_atr_period);
      if(atr<=0){g_positions[index].management_status="Active; waiting for ATR data";return;}
      candidate=BufferedStop(p.symbol,buy,(buy?tick.bid:tick.ask)+(buy?-1:1)*p.management_atr_mult*atr,p.management_buffer);
   }
   if(old>0&&(buy?candidate<=old:candidate>=old))
   {g_positions[index].management_status="Trailing is active; existing stop provides better protection";return;}
   g_positions[index].last_attempt=TimeCurrent();
   if(Tighten(p.ticket,candidate,"Apply stop management"))
   {
      g_positions[index].management_status="Trailing activated; stop sent to broker";
      g_positions[index].last_bar=iTime(p.symbol,p.management_tf,0);
      ChartSetInteger(0,CHART_SHOW_TRADE_LEVELS,true);
   }
   else g_positions[index].management_status="Active; stop not applied; check price distance and broker response";
}
void SetPositionMode(int mode)
{
   if(g_position_loading){Notify("Recovering position state; try again shortly");return;}
   SyncPositions();for(int i=0;i<ArraySize(g_positions);i++)if(g_positions[i].ticket==g_selected) {
      if(mode==1&&!g_positions[i].original_known){Notify("Initial risk is unknown; R-step was not enabled");return;}
      if(!PositionSelectByTicket(g_selected))return;
      if(PositionGetDouble(POSITION_SL)<=0&&mode==1){Notify("Set an initial stop loss for this position first");return;}
      if(!Finite(g_pending_buffer)||g_pending_buffer<0){Notify("Invalid stop buffer");return;}
      g_positions[i].management_buffer=g_pending_buffer;SetSaved("manageBuffer."+g_positions[i].symbol,g_pending_buffer);
      g_positions[i].mode=mode;g_positions[i].management_tf=TfAt(g_pending_tf);g_positions[i].management_atr_period=cfg.atr_period;g_positions[i].management_atr_mult=cfg.atr_mult;
      g_positions[i].management_status=mode==0?"Fixed stop":"Settings recorded; waiting for activation conditions";g_positions[i].last_bar=0;StorePosition(i);GlobalVariablesFlush();SavePositionStates();
      Audit("Stop-model selection",g_selected,(string)mode);
      if(mode==2||mode==3)ApplyInitialManagedStop(i);
      Notify(mode==0?"Existing stop remained fixed":g_positions[i].management_status);return;
   }
}
void BreakEven()
{
   if(!PositionSelectByTicket(g_selected)){Notify("Select a position first");return;}
   string s=PositionGetString(POSITION_SYMBOL);ulong id=(ulong)PositionGetInteger(POSITION_IDENTIFIER);bool buy=PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY;
   double entry=PositionGetDouble(POSITION_PRICE_OPEN),volume=PositionGetDouble(POSITION_VOLUME),cost=0;
   double history_volume=0,history_cost=0;
   if(HistorySelectByPosition(id))for(int i=0;i<HistoryDealsTotal();i++) {
      ulong d=HistoryDealGetTicket(i);
      if(HistoryDealGetInteger(d,DEAL_ENTRY)==DEAL_ENTRY_IN){history_volume+=HistoryDealGetDouble(d,DEAL_VOLUME);history_cost-=HistoryDealGetDouble(d,DEAL_COMMISSION)+HistoryDealGetDouble(d,DEAL_FEE);}
   }
   double entry_cost=history_volume>0?MathMax(0,history_cost)*MathMin(1,volume/history_volume):0;
   // If no explicit exit-fee estimate was entered, conservatively estimate it from paid entry fees.
   cost=entry_cost+(cfg.close_fee_per_lot>0?cfg.close_fee_per_lot*volume:entry_cost);
   if(!PositionSelectByTicket(g_selected))return;
   cost+=MathMax(0,-PositionGetDouble(POSITION_SWAP));
   double ticksize=SymbolInfoDouble(s,SYMBOL_TRADE_TICK_SIZE),unit=0;
   if(ticksize<=0||!OrderCalcProfit(buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL,s,volume,entry,entry+(buy?ticksize:-ticksize),unit)||unit<=0){Notify("Could not calculate cost coverage");return;}
   double offset=(cost+cfg.be_cash)/unit*ticksize+cfg.be_buffer*PointOf(s);
   double requested=Price(s,entry+(buy?offset:-offset),buy?1:-1);
   if(Tighten(g_selected,requested,"Break-even with cost coverage")){
      double accepted=0,gross=0;if(PositionSelectByTicket(g_selected))accepted=PositionGetDouble(POSITION_SL);
      Audit("Break-even check",g_selected,"Request="+N(requested,10)+" | Accepted="+N(accepted,10)+" | Cost="+N(cost)+" | Margin="+N(cfg.be_cash));
      bool confirmed=accepted>0&&(buy?accepted>=requested-ticksize/2:accepted<=requested+ticksize/2);
      if(confirmed&&OrderCalcProfit(buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL,s,volume,entry,accepted,gross))Notify("Break-even applied | SL "+N(accepted,(int)SymbolInfoInteger(s,SYMBOL_DIGITS))+" | Estimated net "+Cash(gross-cost));
      else Notify("Stop request accepted; final price confirmation awaits account response");
   }
   else Notify("Break-even not applied; price has not advanced enough or existing stop is better");
}
void CheckClosedBar()
{
   datetime bar=iTime(_Symbol,PERIOD_M5,0);if(bar==0||bar==g_last_m5)return;g_last_m5=bar;
   // A confirmation is valid only within the current M5 candle.
   for(int i=0;i<7;i++)g_entry[i]=false;g_signal_bar=0;Dirty();
   if(!cfg.rsi_alert)return;
   int handle=Indicator(_Symbol,PERIOD_M5,cfg.rsi_period,1);if(handle==INVALID_HANDLE)return;
   double values[];ArraySetAsSeries(values,true);int got=CopyBuffer(handle,0,0,cfg.rsi_ma+3,values);
   if(got<cfg.rsi_ma+3)return;
   double avg1=0,avg2=0;for(int i=1;i<=cfg.rsi_ma;i++){avg1+=values[i];avg2+=values[i+1];}avg1/=cfg.rsi_ma;avg2/=cfg.rsi_ma;
   bool down=values[2]>=avg2&&values[1]<avg1,up=values[2]<=avg2&&values[1]>avg1;
   for(int i=0;i<PositionsTotal();i++)if(PositionGetTicket(i)>0&&PositionGetString(POSITION_SYMBOL)==_Symbol) {
      bool buy=PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY;
      if((buy&&down)||(!buy&&up)){Notify("Technical exit alert: RSI reverse cross on a closed M5 candle",true);Audit("RSI alert",PositionGetInteger(POSITION_TICKET),"Alert only; exit manually");break;}
   }
}
void ResetPlan()
{
   if(g_submission==4){Notify("Previous result unknown; check account history first");return;}
   g_legs_initialized=false;g_preview_frozen_tp=false;
   MqlTick tick;if(!SymbolInfoTick(_Symbol,tick))return;
   double distance=ATR(_Symbol,PERIOD_M5,14);if(distance<=0)distance=200*PointOf(_Symbol);
   double entry=g_direction==0?tick.ask:tick.bid;g_entry_price=entry;g_sl=BufferedStop(_Symbol,g_direction==0,entry+(g_direction==0?-1:1)*distance*1.5,g_order_buffer);g_tp=Price(_Symbol,entry+(g_direction==0?1:-1)*distance*3);
   ArmPlan();UpdatePlanLines();
}
#include "Preview.mqh"
void HandleLine(string name)
{
   if(!g_preview_active||g_submission==2||g_submission==4)return;
   string kind="";int leg=-1;
   for(int i=0;i<g_leg_count;i++)for(int k=0;k<3;k++){string key=k==0?"ENTRY":(k==1?"SL":"TP");if(name==LINE_PREFIX+key+"_"+(string)i){kind=key;leg=i;}}
   if(leg<0||(kind=="ENTRY"&&cfg.order_type==0&&leg==0))return;
   double value=Price(_Symbol,ObjectGetDouble(0,name,OBJPROP_PRICE));
   if(kind=="ENTRY")g_legs[leg].entry=value;if(kind=="SL")g_legs[leg].sl=value;if(kind=="TP")g_legs[leg].tp=value;
   if(kind=="ENTRY"||kind=="SL")RefreshLegReward(leg);
   g_entry_price=g_legs[0].entry;g_sl=g_legs[0].sl;g_tp=g_legs[0].tp;
   if(kind=="TP"&&g_next_leg==0)cfg.tp_mode=0;
   g_chart_mouse_down=false;g_preview_pause_until=GetTickCount64()+300;InvalidatePreview();UpdatePlanLines();Dirty();Render();
}
bool CancelPending(ulong ticket)
{
   if(ticket==0||!OrderSelect(ticket)){Notify("This pending order is no longer active");return false;}
   ENUM_ORDER_TYPE type=(ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE);
   if(!PendingType(type)){Notify("Cancelling an order does not close an open position");return false;}
   MqlTradeRequest r;MqlTradeResult result;ZeroMemory(r);r.action=TRADE_ACTION_REMOVE;r.order=ticket;r.symbol=OrderGetString(ORDER_SYMBOL);
   if(!TradeRequest(r,result,false))return false;
   Audit("Cancel pending order",ticket,r.symbol);if(ticket==g_last_pending)g_last_pending=0;g_reconcile=true;Notify("Pending order cancelled #"+U(ticket));return true;
}
void PickChartPrice(int x,int y)
{
   if(x>=g_x&&x<=g_x+g_width&&y>=g_y&&y<=UIY(g_y+g_height))return;
   int window=0;datetime time;double price;if(!ChartXYToTimePrice(0,x,y,window,time,price)||window!=0)return;
   if(g_pick=="sl")g_sl=BufferedStop(_Symbol,g_direction==0,price,g_order_buffer);if(g_pick=="tp"){g_tp=price;cfg.tp_mode=0;}if(g_pick=="entry")g_entry_price=price;
   if(g_legs_initialized){g_legs[0].entry=g_entry_price;g_legs[0].sl=g_sl;g_legs[0].tp=g_tp;}
   g_pick="";UpdatePlanLines();Render();
}
#endif
