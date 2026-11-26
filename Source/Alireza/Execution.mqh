#ifndef ALIREZA_EXECUTION
#define ALIREZA_EXECUTION
bool ConsumeDraft()
{
   if(g_submission!=1||!g_preview_active)return false;
   g_submission=2;return true;
}
void FillLegRequest(int i,const MqlTick &quote,MqlTradeRequest &r)
{
   ZeroMemory(r);r.symbol=_Symbol;r.magic=InpMagic;r.volume=g_legs[i].volume;r.sl=g_legs[i].sl;r.tp=g_legs[i].tp;r.price=g_legs[i].entry;r.deviation=InpDeviationPoints;r.type_time=ORDER_TIME_GTC;
   r.type=LegType(i,quote);
   bool pending=r.type!=ORDER_TYPE_BUY&&r.type!=ORDER_TYPE_SELL;
   r.action=pending?TRADE_ACTION_PENDING:TRADE_ACTION_DEAL;
   r.type_filling=Filling(_Symbol,pending);r.comment=g_plan_tag+"/"+(string)(i+1);
}
void RecordEntry(ulong order,string snapshot,double risk,const MqlTradeRequest &request)
{
   if(order==0)return;
   int f=FileOpen(g_root+"\\order_"+U(order)+".csv",FILE_WRITE|FILE_CSV|FILE_COMMON|FILE_ANSI,';',CP_UTF8);
   if(f==INVALID_HANDLE)return;
   FileWrite(f,Enc(snapshot),Enc(MoodText()),"Custom checklist",N(risk,8),N(request.sl,10),"",N(Score(),8),TimeToString(TimeCurrent(),TIME_DATE|TIME_SECONDS),N(request.volume,8));FileClose(f);
}
void BeginRemaining(double fill)
{
   double direction=g_direction==0?1:-1;
   double gap=StageGap(),loss=MathAbs(fill-g_legs[0].sl),reward=MathAbs(g_legs[0].tp-fill);
   for(int i=1;i<g_leg_count;i++){
      g_legs[i].entry=Price(_Symbol,fill-direction*gap*i);
      g_legs[i].sl=Price(_Symbol,g_legs[i].entry-direction*loss,g_direction==0?-1:1);
      g_legs[i].tp=Price(_Symbol,g_legs[i].entry+direction*reward,g_direction==0?1:-1);
   }
   ClearPreview();g_next_leg=1;g_legs_initialized=true;g_preview_active=true;g_submission=1;g_reconcile=true;
   g_scroll=0;UpdatePlanLines();Notify("First stage accepted; adjust and confirm the remaining stage lines");
}
void CheckMarketFill()
{
   if(!g_market_wait||!HistoryOrderSelect(g_market_wait))return;
   ENUM_ORDER_STATE state=(ENUM_ORDER_STATE)HistoryOrderGetInteger(g_market_wait,ORDER_STATE);
   if(state==ORDER_STATE_FILLED){
      double fill=HistoryOrderGetDouble(g_market_wait,ORDER_PRICE_OPEN);
      BeginRemaining(fill>0?fill:g_market_anchor);
   }else if(state==ORDER_STATE_CANCELED||state==ORDER_STATE_REJECTED||state==ORDER_STATE_EXPIRED){
      g_market_wait=0;ClearPreview();g_submission=3;Notify("First order was not fully filled; remaining stages were not submitted");
   }
}
void SendPlan(bool remainder=false)
{
   if(remainder!=(g_next_leg>0))return;
   // Consume BEFORE any synchronous work: queued duplicate mouse events cannot reuse this draft.
   if(!ConsumeDraft()){Notify(g_submission==4?"Previous submission result is unknown; check account history":"Create a new preview before a new order; previous confirmation cannot be reused");return;}
   DailyGuard();if(!ConfirmDailyEntry()){g_submission=1;return;}
   double v,risk,p,m;string error;
   if(!CanTrade()||!CalculateBatch(v,risk,p,m,error)){g_submission=1;Notify(error==""?"Connection or trading permission is unavailable":error);return;}
   // Preflight all intended legs before submitting the first. Brokerage submission is not atomic.
   int begin=g_next_leg,end=PhaseEnd();MqlTick quote;
   if(!SymbolInfoTick(_Symbol,quote)){g_submission=1;Notify("Prices are unavailable");return;}
   MqlTradeRequest requests[3];
   for(int i=begin;i<end;i++){
      MqlTradeCheckResult checked={};FillLegRequest(i,quote,requests[i]);
      if(remainder&&g_shown_type[i]>=0&&g_shown_type[i]!=(int)requests[i].type){
         g_submission=1;InvalidatePreview();UpdatePlanLines();Notify("Price movement changed the stage order type; review and confirm its new label");return;
      }
      if(!OrderCheck(requests[i],checked)||(checked.retcode!=0&&checked.retcode!=TRADE_RETCODE_DONE)){g_submission=1;Notify("Checking stage "+(string)(i+1)+": "+checked.comment);return;}
   }
   if(begin==0)for(int i=0;i<g_leg_count;i++)g_leg_budget[i]=PlanBudget()*StageWeight(i,g_leg_count);
   int accepted=0;string snapshot=Snapshot()+" | Plan ID="+g_plan_tag+" | Stages="+(string)g_leg_count;
   for(int i=begin;i<end;i++){
      MqlTradeRequest request=requests[i];MqlTradeResult result;
      Audit("Starting stage submission",0,g_plan_tag+" | "+(string)(i+1)+" | "+N(request.volume,3));
      if(!TradeRequest(request,result,false)){
         // Timeout/connection/error after submission may conceal a fill. Never retry automatically.
         bool uncertain=result.retcode==0||result.retcode==TRADE_RETCODE_TIMEOUT||result.retcode==TRADE_RETCODE_CONNECTION||result.retcode==TRADE_RETCODE_ERROR;
         g_submission=uncertain?4:(remainder?1:3);if(remainder){g_next_leg=i;DropSentLines();}Notify("Submission stopped; "+(string)accepted+" stages accepted"+(uncertain?"; last stage result is unknown; check account history":(remainder?"; review remaining stages":"; create a new preview for a new plan")));return;
      }
      accepted++;ulong order=result.order;if(order==0&&result.deal>0&&HistoryDealSelect(result.deal))order=(ulong)HistoryDealGetInteger(result.deal,DEAL_ORDER);
      if(request.action==TRADE_ACTION_PENDING){g_last_pending=order;RegisterPendingLeg(g_plan_tag,_Symbol,order);}
      RecordEntry(order,snapshot+" | Stage="+(string)(i+1)+" | Allocation="+N(StageWeight(i,g_leg_count)*100)+" | Entry="+N(request.price,_Digits)+" | SL="+N(request.sl,_Digits)+" | TP="+N(request.tp,_Digits),g_legs[i].risk,request);
      Audit("Stage order accepted",order,snapshot+" | "+(string)(i+1));
      if(cfg.order_type==0&&i==0&&g_leg_count>1){
         g_market_anchor=result.price>0?result.price:request.price;
         if(result.retcode==TRADE_RETCODE_PLACED){
            g_market_wait=order;g_submission=order>0?2:4;Notify(order>0?"Waiting for the first stage to fill at the broker":"Order ID is unknown; check account history");return;
         }
      }
      if(result.retcode==TRADE_RETCODE_DONE_PARTIAL){g_submission=4;Notify("Stage partially filled; further submission stopped; check account history");g_reconcile=true;return;}
   }
   if(cfg.order_type==0&&begin==0&&g_leg_count>1){
      // The market ticket has been consumed. Only subsequent legs may be confirmed.
      BeginRemaining(g_market_anchor);return;
   }
   g_submission=3;g_reconcile=true;ClearPreview();ChartSetInteger(0,CHART_SHOW_TRADE_LEVELS,true);
   Notify((string)accepted+" orders accepted | Total volume "+N(v,3)+" | Estimated risk "+Cash(risk));
}
void CloseAllOpen(){StartBulkClose();}
#endif
