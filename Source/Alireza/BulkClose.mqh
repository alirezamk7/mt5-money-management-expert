#ifndef ALIREZA_BULK_CLOSE
#define ALIREZA_BULK_CLOSE
struct BulkCloseLeg
{
   ulong ticket,position_id;
   string symbol;
   double sent_volume;
   uint request_id;
   int state,attempts,pair;
   ulong sent_at,retry_at;
};
BulkCloseLeg g_bulk[];
bool g_bulk_active=false;
bool g_bulk_close_by_disabled=false;
string g_bulk_status="";

string BulkTicketKey(ulong ticket){return g_key+".closing."+U(ticket);}
bool BulkTicketBusy(ulong ticket)
{
   string key=BulkTicketKey(ticket);
   return GlobalVariableCheck(key)&&GlobalVariableGet(key)>TimeLocal();
}
void BulkUnlock(int i){GlobalVariableDel(BulkTicketKey(g_bulk[i].ticket));}
bool BulkStillOpen(int i)
{
   return PositionSelectByTicket(g_bulk[i].ticket)&&
          (ulong)PositionGetInteger(POSITION_IDENTIFIER)==g_bulk[i].position_id&&
          PositionGetString(POSITION_SYMBOL)==g_bulk[i].symbol;
}
bool BulkCanRetry(uint code)
{
   return code==TRADE_RETCODE_REQUOTE||code==TRADE_RETCODE_PRICE_CHANGED||
          code==TRADE_RETCODE_PRICE_OFF||code==TRADE_RETCODE_TOO_MANY_REQUESTS;
}
void BulkResultLeg(int i,uint code)
{
   if(g_bulk[i].pair>=0&&(code==TRADE_RETCODE_INVALID_ORDER||code==TRADE_RETCODE_INVALID))
   {
      g_bulk_close_by_disabled=true;g_bulk[i].state=0;
      g_bulk[i].retry_at=GetTickCount64()+200;BulkUnlock(i);return;
   }
   if(code==TRADE_RETCODE_DONE||code==TRADE_RETCODE_DONE_PARTIAL||code==TRADE_RETCODE_PLACED)
      g_bulk[i].state=2;
   else if(code==0||code==TRADE_RETCODE_TIMEOUT||code==TRADE_RETCODE_CONNECTION)
      g_bulk[i].state=5;
   else
   {
      g_bulk[i].state=BulkCanRetry(code)&&g_bulk[i].attempts<3?0:4;
      g_bulk[i].retry_at=GetTickCount64()+1000;
      BulkUnlock(i);
   }
}
void BulkCloseTransaction(const MqlTradeTransaction &trans,const MqlTradeRequest &request,const MqlTradeResult &result)
{
   if(!g_bulk_active||trans.type!=TRADE_TRANSACTION_REQUEST)return;
   for(int i=0;i<ArraySize(g_bulk);i++)
      if(g_bulk[i].request_id>0&&g_bulk[i].request_id==result.request_id)
      {
         BulkResultLeg(i,result.retcode);
         if(g_bulk[i].state==4)Audit("Bulk close failed",g_bulk[i].ticket,result.comment);
      }
}
void SendBulkLeg(int i,int opposite=-1)
{
   if(!BulkStillOpen(i)){g_bulk[i].state=3;return;}
   if(BulkTicketBusy(g_bulk[i].ticket)){g_bulk[i].state=4;return;}
   MqlTradeRequest r;
   MqlTradeResult result;
   ZeroMemory(r);ZeroMemory(result);
   r.position=g_bulk[i].ticket;r.symbol=g_bulk[i].symbol;r.magic=InpMagic;
   r.deviation=InpDeviationPoints;r.comment="Alireza bulk close";
   g_bulk[i].sent_volume=PositionGetDouble(POSITION_VOLUME);
   if(opposite>=0)
   {
      r.action=TRADE_ACTION_CLOSE_BY;
      r.position_by=g_bulk[opposite].ticket;
      if(!BulkStillOpen(opposite)||BulkTicketBusy(r.position_by)){g_bulk[i].state=0;return;}
      g_bulk[opposite].sent_volume=PositionGetDouble(POSITION_VOLUME);
   }
   else
   {
      MqlTick tick;
      if(!SymbolInfoTick(r.symbol,tick)){g_bulk[i].state=4;return;}
      r.action=TRADE_ACTION_DEAL;r.volume=g_bulk[i].sent_volume;
      r.type=PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY?ORDER_TYPE_SELL:ORDER_TYPE_BUY;
      r.price=r.type==ORDER_TYPE_BUY?tick.ask:tick.bid;r.type_filling=Filling(r.symbol);
   }
   int targets[2]={i,opposite};
   for(int n=0;n<2;n++)if(targets[n]>=0)
   {
      int j=targets[n];
      g_bulk[j].attempts++;g_bulk[j].state=1;g_bulk[j].sent_at=GetTickCount64();
      g_bulk[j].pair=n==0?opposite:i;
      GlobalVariableSet(BulkTicketKey(g_bulk[j].ticket),TimeLocal()+60);
   }
   ResetLastError();
   bool sent=OrderSendAsync(r,result);
   for(int n=0;n<2;n++)if(targets[n]>=0)
   {
      int j=targets[n];g_bulk[j].request_id=result.request_id;
      if(!sent){g_bulk[j].state=4;BulkUnlock(j);}
   }
   if(!sent)Audit("Bulk close submission failed",r.position,(string)GetLastError()+" / "+result.comment);
}
void BulkCloseTimer()
{
   if(!g_bulk_active||!Lease("bulkclose"))return;
   int pending=0,closed=0,failed=0,unknown=0;
   ulong now=GetTickCount64();
   for(int i=0;i<ArraySize(g_bulk);i++)
   {
      if(g_bulk[i].state==3){closed++;continue;}
      if(!BulkStillOpen(i))
      {
         g_bulk[i].state=3;BulkUnlock(i);closed++;g_reconcile=true;continue;
      }
      if(g_bulk[i].state==1||g_bulk[i].state==2||g_bulk[i].state==5)
      {
         GlobalVariableSet(BulkTicketKey(g_bulk[i].ticket),TimeLocal()+60);
         double volume=PositionGetDouble(POSITION_VOLUME);
         if(g_bulk[i].state==2&&volume<g_bulk[i].sent_volume-1e-9)
         {
            g_bulk[i].state=g_bulk[i].attempts<3?0:4;
            g_bulk[i].retry_at=now+200;BulkUnlock(i);
         }
         else if(now-g_bulk[i].sent_at>15000)g_bulk[i].state=5;
      }
      if(g_bulk[i].state==4)failed++;
      else if(g_bulk[i].state==5)unknown++;
      else pending++;
   }
   // Use a bounded burst so the terminal remains responsive with many positions.
   int issued=0;
   bool fifo=(bool)AccountInfoInteger(ACCOUNT_FIFO_CLOSE);
   bool close_by=!g_bulk_close_by_disabled&&
                 AccountInfoInteger(ACCOUNT_MARGIN_MODE)==ACCOUNT_MARGIN_MODE_RETAIL_HEDGING&&!fifo;
   if(fifo)for(int i=0;i<ArraySize(g_bulk);i++)
      if(g_bulk[i].state==1||g_bulk[i].state==2||g_bulk[i].state==5)return;
   for(int i=0;i<ArraySize(g_bulk)&&issued<8;i++)
   {
      if(g_bulk[i].state!=0||now<g_bulk[i].retry_at)continue;
      int opposite=-1;
      if(close_by&&(SymbolInfoInteger(g_bulk[i].symbol,SYMBOL_ORDER_MODE)&SYMBOL_ORDER_CLOSEBY)!=0&&BulkStillOpen(i))
      {
         long side=PositionGetInteger(POSITION_TYPE);
         for(int j=i+1;j<ArraySize(g_bulk);j++)
            if(g_bulk[j].state==0&&g_bulk[j].symbol==g_bulk[i].symbol&&now>=g_bulk[j].retry_at&&
               BulkStillOpen(j)&&PositionGetInteger(POSITION_TYPE)!=side){opposite=j;break;}
      }
      SendBulkLeg(i,opposite);issued++;
      if(fifo)break;
   }
   g_bulk_status="Closed "+(string)closed+" of "+(string)ArraySize(g_bulk)+
                 " | Remaining "+(string)(ArraySize(g_bulk)-closed)+" | Errors "+(string)failed;
   if(unknown>0)g_bulk_status+=" | Unknown results "+(string)unknown+"; check account history";
   if(pending==0&&unknown==0)
   {
      g_bulk_active=false;
      Notify(g_bulk_status);Audit("Bulk close result",0,g_bulk_status);
   }
}
void StartBulkClose(string symbol="")
{
   if(g_bulk_active){Notify(g_bulk_status);return;}
   if(!CanTrade()){Notify("Check connection and trading permissions");return;}
   if(!Lease("bulkclose")){Notify("Bulk close is running in another panel");return;}
   ArrayResize(g_bulk,0);
   for(int i=0;i<PositionsTotal();i++)
   {
      ulong ticket=PositionGetTicket(i);
      if(ticket==0||(StringLen(symbol)>0&&PositionGetString(POSITION_SYMBOL)!=symbol))continue;
      BulkCloseLeg leg;ZeroMemory(leg);leg.ticket=ticket;leg.position_id=(ulong)PositionGetInteger(POSITION_IDENTIFIER);
      leg.symbol=PositionGetString(POSITION_SYMBOL);leg.pair=-1;
      int n=ArraySize(g_bulk);ArrayResize(g_bulk,n+1);g_bulk[n]=leg;
   }
   if(ArraySize(g_bulk)==0){Notify("No open positions to close");return;}
   g_bulk_active=true;g_bulk_close_by_disabled=false;g_bulk_status="Submitting close requests";
   BulkCloseTimer();
}
#endif
