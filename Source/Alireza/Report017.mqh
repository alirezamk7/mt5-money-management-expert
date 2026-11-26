#ifndef ALIREZA_REPORT017
#define ALIREZA_REPORT017
#include "ReportTemplate.mqh"
struct ReportMeta017
{
   ulong id;
   string symbol,context,mood,profile,shot,exit_reason;
   double net,gain,loss,commission,swap,fee,exposure,entry_amount,entry_volume,exit_amount,exit_volume,risk;
   datetime first,last,exit_time;
   bool in_range,buy,multiple_entry;
   int entry_orders;
   ulong last_entry_order;
};
ReportMeta017 g_meta017[];
#include "ReportFiles018.mqh"

string JSONText(string text)
{
   string out="\"";
   for(int i=0;i<StringLen(text);i++)
   {
      ushort c=StringGetCharacter(text,i);
      if(c==34)out+="\\\"";
      else if(c==92)out+="\\\\";
      else if(c==10)out+="\\n";
      else if(c==13)out+="\\r";
      else if(c==9)out+="\\t";
      else if(c==60)out+="\\u003c";
      else if(c<32)out+=" ";
      else out+=ShortToString(c);
   }
   return out+"\"";
}
bool ReportDates(datetime &from,datetime &through)
{
   from=StringToTime(g_report_from);
   datetime selected=g_report_end_today?DayStart(TimeCurrent()):StringToTime(g_report_to);
   if(from<=0||selected<=0||from>selected)return false;
   from=DayStart(from);
   through=(datetime)MathMin((double)TimeCurrent(),(double)(DayStart(selected)+86400-1));
   return from<=through;
}
int MetaIndex017(ulong id)
{
   for(int i=0;i<ArraySize(g_meta017);i++)if(g_meta017[i].id==id)return i;
   int n=ArraySize(g_meta017);ArrayResize(g_meta017,n+1);
   ZeroMemory(g_meta017[n]);
   g_meta017[n].id=id;g_meta017[n].context="Not recorded";g_meta017[n].mood="Not recorded";
   g_meta017[n].profile="Manual or legacy";g_meta017[n].shot="";g_meta017[n].exit_reason="";
   double risk=0,score=0;
   ReadPositionContext(id,g_meta017[n].context,g_meta017[n].mood,g_meta017[n].profile,risk,g_meta017[n].shot,score);
   return n;
}
string PositionPhotosJSON(ulong id,string primary)
{
   string out="[",seen="|";
   if(ReportPhotoAvailable(primary))
   {
      out+="{\"path\":"+JSONText(primary)+",\"label\":"+JSONText("Recorded entry screenshot")+"}";
      seen+=primary+"|";
   }
   for(int i=0;i<ArraySize(g_photos);i++)
   {
      PhotoLink p=g_photos[i];
      if(p.position!=id||!ReportPhotoAvailable(p.shot)||StringFind(seen,"|"+p.shot+"|")>=0)continue;
      if(out!="[")out+=",";
      out+="{\"path\":"+JSONText(p.shot)+",\"label\":"+JSONText(p.source+" · "+TimeToString(p.time,TIME_DATE|TIME_SECONDS))+"}";
      seen+=p.shot+"|";
   }
   return out+"]";
}
string MetaJSON017(ReportMeta017 &p)
{
   double entry=p.entry_volume>0?p.entry_amount/p.entry_volume:0;
   double exit=p.exit_volume>0?p.exit_amount/p.exit_volume:0;
   bool open=MathAbs(p.exposure)>1e-7;
   double risk=!open&&!p.multiple_entry?p.risk:0;
   string out="{\"id\":"+JSONText(U(p.id))+",\"symbol\":"+JSONText(p.symbol)+
      ",\"profile\":"+JSONText(p.profile)+",\"mood\":"+JSONText(p.mood)+",\"context\":"+JSONText(p.context)+
      ",\"exitReason\":"+JSONText(p.exit_reason)+",\"direction\":"+JSONText(p.buy?"BUY":"SELL")+
      ",\"net\":"+N(p.net,8)+",\"gain\":"+N(p.gain,8)+",\"loss\":"+N(p.loss,8)+
      ",\"commission\":"+N(p.commission,8)+",\"swap\":"+N(p.swap,8)+",\"fee\":"+N(p.fee,8)+
      ",\"first\":"+EpochSeconds(p.first)+",\"last\":"+EpochSeconds(p.last)+",\"exitTime\":"+EpochSeconds(p.exit_time)+
      ",\"entryPrice\":"+N(entry,10)+",\"exitPrice\":"+N(exit,10)+",\"risk\":"+N(risk,8)+
      ",\"digits\":"+(string)(int)SymbolInfoInteger(p.symbol,SYMBOL_DIGITS)+
      ",\"open\":"+(open?"true":"false")+",\"photos\":"+PositionPhotosJSON(p.id,p.shot)+"}";
   return out;
}
void ExportReport()
{
   datetime from,through;
   if(!ReportDates(from,through)){Notify("Invalid report range; end date must not precede start date");return;}
   LoadShotIndex();
   if(!HistorySelect(0,through)){Notify("Account history is unavailable");return;}
   g_report_export_dir=AllocateReportFolder();g_report_write_failed=false;g_report_missing_photos=0;
   if(g_report_export_dir==""){Notify("Could not create the report folder; error "+IntegerToString(GetLastError()));return;}
   ArrayResize(g_meta017,0);
   ulong deals[];ArrayResize(deals,HistoryDealsTotal());
   for(int i=0;i<ArraySize(deals);i++)deals[i]=HistoryDealGetTicket(i);
   string data_deals="[";double unallocated=0;
   int file=OpenReportCSV("export_deals.csv");
   if(file==INVALID_HANDLE){Notify("Could not write the report file");return;}
   string header[]={"Deal ID","Position ID","Server time","Symbol","Type","Entry / exit","Volume","Price","Profit","Commission","Swap","Fee","Net","Checklist","Emotions","Entry context","Execution SL","Execution TP","Screenshot IDs"};
   WriteCSVRow(file,header);
   for(int i=0;i<ArraySize(deals);i++)
   {
      ulong deal=deals[i];long type=HistoryDealGetInteger(deal,DEAL_TYPE);
      datetime time=(datetime)HistoryDealGetInteger(deal,DEAL_TIME);
      double gross=HistoryDealGetDouble(deal,DEAL_PROFIT),commission=HistoryDealGetDouble(deal,DEAL_COMMISSION),
             swap=HistoryDealGetDouble(deal,DEAL_SWAP),fee=HistoryDealGetDouble(deal,DEAL_FEE);
      double net=gross+commission+swap+fee;
      if(type!=DEAL_TYPE_BUY&&type!=DEAL_TYPE_SELL)
      {
         if(time>=from&&(type==DEAL_TYPE_COMMISSION||type==DEAL_TYPE_COMMISSION_DAILY||
            type==DEAL_TYPE_COMMISSION_MONTHLY||type==DEAL_TYPE_CHARGE))unallocated+=net;
         continue;
      }
      ulong id=(ulong)HistoryDealGetInteger(deal,DEAL_POSITION_ID);
      ulong order=(ulong)HistoryDealGetInteger(deal,DEAL_ORDER);
      string symbol=HistoryDealGetString(deal,DEAL_SYMBOL);
      int at=MetaIndex017(id);ReportMeta017 p=g_meta017[at];
      BindOrderPhotos(order,id);
      p.symbol=symbol;p.last=time;
      long entry=HistoryDealGetInteger(deal,DEAL_ENTRY);
      double volume=HistoryDealGetDouble(deal,DEAL_VOLUME),price=HistoryDealGetDouble(deal,DEAL_PRICE);
      p.exposure+=(type==DEAL_TYPE_BUY?1:-1)*volume;
      if(entry==DEAL_ENTRY_IN||entry==DEAL_ENTRY_INOUT)
      {
         if(p.first==0){p.first=time;p.buy=type==DEAL_TYPE_BUY;}
         p.entry_amount+=price*volume;p.entry_volume+=volume;
         if(order!=p.last_entry_order){p.entry_orders++;p.last_entry_order=order;}
         if(p.entry_orders>1||entry==DEAL_ENTRY_INOUT)p.multiple_entry=true;
         string ctx,mood,profile,shot;double risk=0,score=0;
         if(ReadOrderContext(order,ctx,mood,profile,risk,shot,score))
         {
            double requested=ReadOrderVolume(order);
            if(requested>0)p.risk+=risk*volume/requested;
         }
      }
      if(entry!=DEAL_ENTRY_IN)
      {
         p.exit_time=time;p.exit_amount+=price*volume;p.exit_volume+=volume;
         p.exit_reason=EnumToString((ENUM_DEAL_REASON)HistoryDealGetInteger(deal,DEAL_REASON));
      }
      if(time>=from)
      {
         p.in_range=true;p.net+=net;p.gain+=MathMax(0,gross);p.loss+=MathMax(0,-gross);
         p.commission+=commission;p.swap+=swap;p.fee+=fee;
         if(data_deals!="[")data_deals+=",";
         data_deals+="{\"position\":"+JSONText(U(id))+",\"time\":"+EpochSeconds(time)+
                     ",\"sequence\":"+(string)i+",\"net\":"+N(net,8)+"}";
         string row[]={U(deal),U(id),TimeToString(time,TIME_DATE|TIME_SECONDS),symbol,
                   EnumToString((ENUM_DEAL_TYPE)type),EnumToString((ENUM_DEAL_ENTRY)entry),
                   N(volume,8),N(price,10),N(gross,8),N(commission,8),N(swap,8),N(fee,8),N(net,8),
                   p.profile,p.mood,p.context,N(HistoryDealGetDouble(deal,DEAL_SL),10),
                   N(HistoryDealGetDouble(deal,DEAL_TP),10),PhotoIDs(id,p.shot)};
         WriteCSVRow(file,row);
      }
      g_meta017[at]=p;
   }
   FileFlush(file);FileClose(file);
   if(g_report_write_failed||!PrepareReportAssets(from,through))
   {Notify("Report export incomplete; previous reports retained");return;}
   string positions="[";
   for(int i=0;i<ArraySize(g_meta017);i++)
   {
      if(!g_meta017[i].in_range)continue;
      if(positions!="[")positions+=",";
      positions+=MetaJSON017(g_meta017[i]);
   }
   string data="{\"version\":"+JSONText(APP_VERSION)+",\"currency\":"+JSONText(AccountInfoString(ACCOUNT_CURRENCY))+
      ",\"from\":"+EpochSeconds(from)+",\"to\":"+EpochSeconds(through)+",\"unallocated\":"+N(unallocated,8)+
      ",\"positions\":"+positions+"],\"deals\":"+data_deals+"]}";
   string html=REPORT_TEMPLATE;
   StringReplace(html,"__ALIREZA_DATA__",data);
   StringReplace(html,"\r\n","\n");StringReplace(html,"\n","\r\n");
   string path=g_report_export_dir+"\\report.html",temp=path+".tmp";
   int out=FileOpen(temp,FILE_WRITE|FILE_TXT|FILE_COMMON|FILE_ANSI,0,CP_UTF8);
   if(out==INVALID_HANDLE){Notify("Could not build HTML report");return;}
   uint written=FileWriteString(out,html);FileFlush(out);FileClose(out);
   if(written!=(uint)UTF8Bytes(html)||!FileMove(temp,FILE_COMMON,path,FILE_COMMON|FILE_REWRITE))
   {Notify("Could not save HTML; CSV export is ready");return;}
   g_report_last_dir=g_report_export_dir;
   bool remembered=RememberReportFolder(g_report_export_dir);
   string message="HTML and CSV saved; open the report folder";
   if(g_report_missing_photos>0)message+=" | Missing screenshots: "+IntegerToString(g_report_missing_photos);
   if(!remembered)message="Report created; could not save its path";
   Notify(message);Print("Alireza report created: ",g_report_export_dir);
   Audit("Report export",0,g_report_from+" to "+TimeToString(through));
}
#endif
