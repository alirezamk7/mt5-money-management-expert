#ifndef ALIREZA_NEWS_IDENTITY018
#define ALIREZA_NEWS_IDENTITY018
// Approved aliases for the same indicator, never a fuzzy substring match.
string CalendarIdentity(string currency,string title)
{
   string key=CalendarTitleKey(title);
   if(currency=="USD")
   {
      if(key=="philly fed manufacturing index"||key=="philadelphia fed manufacturing index")return "us.philadelphia.manufacturing";
      if(key=="unemployment claims"||key=="initial jobless claims")return "us.initial.jobless.claims";
   }
   return key;
}
string NewsDayCaption(int day)
{
   if(day==0)return "Today";
   if(day==1)return "Next day";
   if(day==-1)return "Previous day";
   return "Selected day";
}
string NewsNativeCountry(string currency,string title)
{
   if(currency!="EUR")return "";
   if(StringFind(title,"German ")==0)return "DE";
   if(StringFind(title,"French ")==0)return "FR";
   if(StringFind(title,"Italian ")==0)return "IT";
   if(StringFind(title,"Spanish ")==0)return "ES";
   return "EU";
}
void RequestActualRefresh()
{
   g_actual_requested=true;g_next_actual_attempt=0;g_actual_status="Actual: waiting for result check";
}
void LoadActualCache()
{
   int f=FileOpen(g_root+"\\actuals_v18.csv",FILE_READ|FILE_CSV|FILE_COMMON|FILE_ANSI|FILE_SHARE_READ,';',CP_UTF8);
   if(f==INVALID_HANDLE)return;
   int rows=0;
   while(!FileIsEnding(f)&&rows++<8192)
   {
      datetime utc=(datetime)StringToInteger(FileReadString(f));
      string currency=FileReadString(f),title=FileReadString(f),actual=FileReadString(f),source=FileReadString(f);
      datetime checked=(datetime)StringToInteger(FileReadString(f));
      int revision=(int)StringToInteger(FileReadString(f));
      if(actual==""||utc>TimeGMT())continue;
      for(int i=0;i<ArraySize(g_news);i++)
      {
         if(g_news[i].utc!=utc||g_news[i].currency!=currency||g_news[i].title!=title||
            g_news[i].actual_source=="Weekly feed"||g_news[i].actual_checked>checked||
            StringFind(g_news[i].actual_status,"Ambiguous result")==0)continue;
         if(g_news[i].actual_checked==checked&&g_news[i].actual_revision>revision)continue;
         g_news[i].actual=actual;g_news[i].actual_source=source;
         g_news[i].actual_checked=checked;g_news[i].actual_revision=revision;
      }
   }
   FileClose(f);
}
void SaveActualCache()
{
   if(!Lease("actualcache"))return;
   LoadActualCache();
   string path=g_root+"\\actuals_v18.csv",temp=path+"."+IntegerToString(ChartID())+".tmp";
   int f=FileOpen(temp,FILE_WRITE|FILE_CSV|FILE_COMMON|FILE_ANSI,';',CP_UTF8);
   if(f==INVALID_HANDLE)return;
   bool ok=true;
   for(int i=0;i<ArraySize(g_news);i++)
   {
      NewsEvent e=g_news[i];
      if(e.actual==""||e.utc>TimeGMT())continue;
      if(FileWrite(f,(long)e.utc,e.currency,e.title,e.actual,e.actual_source,(long)e.actual_checked,e.actual_revision)==0)ok=false;
   }
   FileFlush(f);FileClose(f);
   if(ok)FileMove(temp,FILE_COMMON,path,FILE_COMMON|FILE_REWRITE);
}
ulong ActualPollInterval(datetime now)
{
   if(g_news_day!=0)return 90000;
   int closest=86400;
   for(int i=0;i<ArraySize(g_news);i++)
      if(NewsCurrency(g_news[i].currency)&&NewsImpact(g_news[i].impact))
         closest=MathMin(closest,(int)MathAbs((double)(g_news[i].utc-now)));
   if(closest<=120)return 5000;
   if(closest<=900)return 15000;
   return 90000;
}
#endif
