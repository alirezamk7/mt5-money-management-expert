#ifndef ALIREZA_JOURNAL
#define ALIREZA_JOURNAL
#include "Photos.mqh"
string RequestScreenshot()
{
   string stamp=TimeToString(TimeLocal(),TIME_DATE|TIME_SECONDS);StringReplace(stamp,".","");StringReplace(stamp,":","");StringReplace(stamp," ","_");
   string name=stamp+"_"+(string)(GetTickCount()%100000)+".png";
   if(ChartScreenShot(0,"AlirezaPublic\\shots\\"+name,1280,800,ALIGN_RIGHT)) {int n=ArraySize(g_pending_shots);ArrayResize(g_pending_shots,n+1);g_pending_shots[n]=name;g_shot_last=name;return "shots/"+name;}
   Notify("Could not save the screenshot");return "";
}
#include "TradePhotos.mqh"
void CompleteScreenshots()
{
   for(int i=ArraySize(g_pending_shots)-1;i>=0;i--)if(FileIsExist("AlirezaPublic\\shots\\"+g_pending_shots[i])) {
      if(FileCopy("AlirezaPublic\\shots\\"+g_pending_shots[i],0,g_root+"\\shots\\"+g_pending_shots[i],FILE_COMMON|FILE_REWRITE)){PhotoSaved(g_pending_shots[i]);ArrayRemove(g_pending_shots,i,1);}
      else {static datetime warned=0;g_shot_feedback="Could not save the journal screenshot copy; will retry";if(TimeLocal()-warned>=10){warned=TimeLocal();Notify(g_shot_feedback);}}
   }
}
bool Seen(ulong ticket) { for(int i=0;i<ArraySize(g_seen_deals);i++)if(g_seen_deals[i]==ticket)return true;return false; }
void Remember(ulong ticket) { int n=ArraySize(g_seen_deals);ArrayResize(g_seen_deals,n+1);g_seen_deals[n]=ticket; }
void LoadJournalIndex()
{
   int f=FileOpen(g_root+"\\deals.csv",FILE_READ|FILE_CSV|FILE_COMMON|FILE_ANSI|FILE_SHARE_READ,';',CP_UTF8);if(f==INVALID_HANDLE)return;
   while(!FileIsEnding(f)){string s=FileReadString(f);ulong t=(ulong)StringToInteger(s);if(t>0)Remember(t);while(!FileIsEnding(f)&&!FileIsLineEnding(f))FileReadString(f);}
   FileClose(f);
}
bool ReadOrderContext(ulong order,string &context,string &mood,string &profile,double &risk,string &shot,double &score)
{
   int f=FileOpen(g_root+"\\order_"+U(order)+".csv",FILE_READ|FILE_CSV|FILE_COMMON|FILE_ANSI|FILE_SHARE_READ,';',CP_UTF8);if(f==INVALID_HANDLE)return false;
   context=Dec(FileReadString(f));mood=Dec(FileReadString(f));profile=FileReadString(f);risk=StringToDouble(FileReadString(f));FileReadString(f);shot=FileReadString(f);score=StringToDouble(FileReadString(f));FileClose(f);return true;
}
double ReadOrderVolume(ulong order)
{
   int f=FileOpen(g_root+"\\order_"+U(order)+".csv",FILE_READ|FILE_CSV|FILE_COMMON|FILE_ANSI|FILE_SHARE_READ,';',CP_UTF8);if(f==INVALID_HANDLE)return 0;
   for(int i=0;i<8&&!FileIsEnding(f);i++)FileReadString(f);
   double v=FileIsEnding(f)?0:StringToDouble(FileReadString(f));FileClose(f);return v;
}
bool ReadPositionContext(ulong id,string &context,string &mood,string &profile,double &risk,string &shot,double &score)
{
   int f=FileOpen(g_root+"\\context_"+U(id)+".csv",FILE_READ|FILE_CSV|FILE_COMMON|FILE_ANSI|FILE_SHARE_READ,';',CP_UTF8);if(f==INVALID_HANDLE)return false;
   context=Dec(FileReadString(f));mood=Dec(FileReadString(f));profile=FileReadString(f);risk=StringToDouble(FileReadString(f));shot=FileReadString(f);score=StringToDouble(FileReadString(f));FileClose(f);return true;
}
void WritePositionContext(ulong id,string context,string mood,string profile,double risk,string shot,double score)
{
   int f=FileOpen(g_root+"\\context_"+U(id)+".csv",FILE_WRITE|FILE_CSV|FILE_COMMON|FILE_ANSI,';',CP_UTF8);if(f==INVALID_HANDLE)return;
   FileWrite(f,Enc(context),Enc(mood),profile,N(risk,8),shot,N(score,8));FileClose(f);
}
void ReconcileHistory()
{
   static datetime scanned=0;
   datetime from=scanned>0?scanned-86400:TimeCurrent()-MathMax(1,InpHistoryImportDays)*86400;
   if(!HistorySelect(from,TimeCurrent())){g_reconcile=true;return;}
   ulong ids[];ArrayResize(ids,HistoryDealsTotal());for(int i=0;i<ArraySize(ids);i++)ids[i]=HistoryDealGetTicket(i);
   int f=FileOpen(g_root+"\\deals.csv",FILE_READ|FILE_WRITE|FILE_CSV|FILE_COMMON|FILE_ANSI|FILE_SHARE_READ,';',CP_UTF8);if(f==INVALID_HANDLE){g_reconcile=true;return;}
   // Refresh IDs while holding the exclusive writer handle: multiple charts/terminals must not duplicate deals.
   ArrayResize(g_seen_deals,0);FileSeek(f,0,SEEK_SET);
   while(!FileIsEnding(f)){string s=FileReadString(f);ulong old=(ulong)StringToInteger(s);if(old>0)Remember(old);while(!FileIsEnding(f)&&!FileIsLineEnding(f))FileReadString(f);}
   if(FileSize(f)==0){FileWriteString(f,ShortToString(0xFEFF));FileWrite(f,"Deal ID","Position ID","Order ID","Server time","Symbol","Type","Entry / exit","Volume","Execution price","Gross profit","Commission","Swap","Fee","Deal net","Reason","Checklist","Emotions","Completion","Planned risk","Screenshot","Recorded context","Execution SL","Execution TP");}
   FileSeek(f,0,SEEK_END);
   for(int i=0;i<ArraySize(ids);i++) {
      ulong d=ids[i];if(Seen(d))continue;long type=HistoryDealGetInteger(d,DEAL_TYPE);if(type!=DEAL_TYPE_BUY&&type!=DEAL_TYPE_SELL)continue;
      ulong pos=(ulong)HistoryDealGetInteger(d,DEAL_POSITION_ID),order=(ulong)HistoryDealGetInteger(d,DEAL_ORDER);long en=HistoryDealGetInteger(d,DEAL_ENTRY);BindOrderPhotos(order,pos);
      string ctx="Entry context not recorded: trade outside the panel or before installation",mood="Not recorded",profile="Manual or legacy",shot="";double risk=0,score=0;
      if(en==DEAL_ENTRY_IN||en==DEAL_ENTRY_INOUT) {
         if(ReadOrderContext(order,ctx,mood,profile,risk,shot,score)) {
            string oldctx,oldmood,oldprofile,oldshot;double oldrisk=0,oldscore=0;
            if(!ReadPositionContext(pos,oldctx,oldmood,oldprofile,oldrisk,oldshot,oldscore))WritePositionContext(pos,ctx,mood,profile,risk,shot,score);
         }else ReadPositionContext(pos,ctx,mood,profile,risk,shot,score);
      }else ReadPositionContext(pos,ctx,mood,profile,risk,shot,score);
      double profit=HistoryDealGetDouble(d,DEAL_PROFIT),com=HistoryDealGetDouble(d,DEAL_COMMISSION),swap=HistoryDealGetDouble(d,DEAL_SWAP),fee=HistoryDealGetDouble(d,DEAL_FEE);
      FileWrite(f,U(d),U(pos),U(order),TimeToString((datetime)HistoryDealGetInteger(d,DEAL_TIME),TIME_DATE|TIME_SECONDS),HistoryDealGetString(d,DEAL_SYMBOL),EnumToString((ENUM_DEAL_TYPE)type),EnumToString((ENUM_DEAL_ENTRY)en),N(HistoryDealGetDouble(d,DEAL_VOLUME),8),N(HistoryDealGetDouble(d,DEAL_PRICE),10),N(profit,8),N(com,8),N(swap,8),N(fee,8),N(profit+com+swap+fee,8),EnumToString((ENUM_DEAL_REASON)HistoryDealGetInteger(d,DEAL_REASON)),profile,mood,N(score),N(risk),shot,Enc(ctx),N(HistoryDealGetDouble(d,DEAL_SL),10),N(HistoryDealGetDouble(d,DEAL_TP),10));
      Remember(d);
   }
   FileFlush(f);FileClose(f);scanned=TimeCurrent();
}
void CaptureCurrentContext()
{
   if(!PositionSelectByTicket(g_selected)){Notify("Select a position first");return;}
   ulong id=(ulong)PositionGetInteger(POSITION_IDENTIFIER);string ctx,mood,profile,shot;double risk,score;
   if(ReadPositionContext(id,ctx,mood,profile,risk,shot,score)){Notify("Initial context for this position is already recorded and will not be overwritten");return;}
   string captured=cfg.auto_shot?RequestScreenshot():"";RegisterPhoto(captured,id,g_selected,0,"Post-entry context capture");
   WritePositionContext(id,"Post-entry capture at "+TimeToString(TimeCurrent(),TIME_DATE|TIME_SECONDS)+" | "+Snapshot(),MoodText(),"Custom checklist",0,captured,Score());
   Audit("Post-entry context capture",g_selected,"This capture does not replace historical entry context");Notify("Current context saved with a post-entry label");
}
int ReportIndex(ulong id)
{
   for(int i=0;i<ArraySize(g_report);i++)if(g_report[i].id==id)return i;
   int n=ArraySize(g_report);ArrayResize(g_report,n+1);ZeroMemory(g_report[n]);g_report[n].id=id;g_report[n].risk_known=true;
   for(int j=0;j<PositionsTotal();j++)if(PositionGetTicket(j)>0&&(ulong)PositionGetInteger(POSITION_IDENTIFIER)==id){g_report[n].open=true;break;}
   return n;
}
#include "Report017.mqh"
#endif
