// One-click orders keep their own volume, stop method and reward multiple.
void SendQuickOrder(bool buy)
{
   if(g_quick_unknown){Notify("Previous quick-order result is unknown; check account history first");return;}
   DailyGuard();
   if(!ConfirmDailyEntry()||!CanTrade()){Notify("Quick-order submission is not permitted");return;}
   MqlTick q={};if(!SymbolInfoTick(_Symbol,q)||q.bid<=0||q.ask<=0){Notify("Valid price not received");return;}
   double volume=Volume(_Symbol,g_quick_lots);
   if(volume<=0||MathAbs(volume-g_quick_lots)>1e-8){Notify("Volume must match the symbol's minimum and lot step");return;}
   double entry=buy?q.ask:q.bid,side=buy?1:-1,stop;
   if(g_quick_atr){
      double atr=ATR(_Symbol,_Period,cfg.atr_period);if(atr<=0){Notify("ATR data is not ready yet");return;}
      stop=entry-side*1.5*atr;
   }else{
      ENUM_TIMEFRAMES tf=_Period==PERIOD_M1?PERIOD_M5:_Period;
      double pivot=Swing(_Symbol,tf,buy);if(pivot<=0){Notify("Confirmed swing is unavailable");return;}
      stop=pivot;
   }
   stop=Price(_Symbol,stop-side*g_quick_buffer*PointOf(_Symbol),buy?-1:1);
   if(stop<=0||side*(entry-stop)<=0||g_quick_rr<=0){Notify("Quick-order stop loss is invalid");return;}
   MqlTradeRequest r={};MqlTradeResult result={};
   r.action=TRADE_ACTION_DEAL;r.type=buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL;r.type_filling=Filling(_Symbol);
   r.symbol=_Symbol;r.magic=InpMagic;r.volume=volume;r.price=entry;r.sl=stop;
   r.tp=Price(_Symbol,entry+side*g_quick_rr*MathAbs(entry-stop),buy?1:-1);
   r.deviation=InpDeviationPoints;r.comment="Alireza Quick";
   MqlTradeCheckResult check={};
   if(!OrderCheck(r,check)||(check.retcode!=0&&check.retcode!=TRADE_RETCODE_DONE)){Notify("Quick-order check: "+check.comment);return;}
   if(!TradeRequest(r,result,false)){
      g_quick_unknown=result.retcode==0||result.retcode==TRADE_RETCODE_TIMEOUT||result.retcode==TRADE_RETCODE_CONNECTION||result.retcode==TRADE_RETCODE_ERROR;return;
   }
   ulong order=result.order;if(!order&&result.deal&&HistoryDealSelect(result.deal))order=(ulong)HistoryDealGetInteger(result.deal,DEAL_ORDER);
   RecordEntry(order,Snapshot()+" | Quick "+(buy?"BUY":"SELL")+" | RR="+N(g_quick_rr),StopLossCash(_Symbol,buy?0:1,volume,entry,stop)+2*volume*cfg.close_fee_per_lot,r);
   Audit("Quick order",order,r.comment);g_reconcile=true;Notify("Quick order accepted #"+U(order));
}

