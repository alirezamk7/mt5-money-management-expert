#ifndef ALIREZA_NEWS
#define ALIREZA_NEWS
#include "FFSeed.mqh"
#include "FFEffects.mqh"
#define FF_SEED_START 1794114000
#define FF_SEED_END 1794718800
#define FF_SEED_FETCHED 1794231467
string g_news_last_error="";
bool g_news_permission=false,g_news_manual=false;
int g_news_http=0;
string JsonString(string text,int &pos)
{
   string out="";int len=StringLen(text);if(pos>=len||StringGetCharacter(text,pos)!=34)return "";pos++;
   while(pos<len) {
      ushort c=StringGetCharacter(text,pos++);if(c==34)break;
      if(c==92&&pos<len) {
         ushort e=StringGetCharacter(text,pos++);
         if(e==110)out+="\n";else if(e==114)out+="\r";else if(e==116)out+="\t";
         else if(e==117&&pos+4<=len){int value=0;for(int j=0;j<4;j++){int h=StringGetCharacter(text,pos++);value=value*16+(h>=48&&h<=57?h-48:(h>=65&&h<=70?h-55:h-87));}out+=ShortToString((ushort)value);}
         else out+=ShortToString(e);
      }else out+=ShortToString(c);
   }return out;
}
datetime ParseISO(string date)
{
   int len=StringLen(date);if(len<19)return 0;
   string base=StringSubstr(date,0,19);StringReplace(base,"T"," ");StringReplace(base,"-",".");
   datetime t=StringToTime(base);if(t==0)return 0;
   if(len>=25) {
      string off=StringSubstr(date,len-6);int sign=StringGetCharacter(off,0)==45?-1:1;
      int mins=(int)StringToInteger(StringSubstr(off,1,2))*60+(int)StringToInteger(StringSubstr(off,4,2));t-=sign*mins*60;
   }else if(StringSubstr(date,len-1)!="Z")return 0;
   return t;
}
bool ParseNews(string text)
{
   text=Trim(text);if(StringLen(text)>0&&StringGetCharacter(text,0)==65279)text=StringSubstr(text,1);
   if(StringLen(text)<2||StringGetCharacter(text,0)!=91||StringGetCharacter(text,StringLen(text)-1)!=93)return false;
   NewsEvent parsed[];int pos=0,len=StringLen(text);datetime cover_start=0;
   while(pos<len) {
      if(StringGetCharacter(text,pos)!=123){pos++;continue;}pos++;NewsEvent ev;ZeroMemory(ev);
      ev.title="";ev.currency="";ev.impact="";ev.forecast="";ev.previous="";ev.actual="";ev.effect="";ev.effect_source="";ev.actual_source="";
      string source_date="";
      while(pos<len&&StringGetCharacter(text,pos)!=125) {
         if(StringGetCharacter(text,pos)!=34){pos++;continue;}
         string key=JsonString(text,pos);while(pos<len&&(StringGetCharacter(text,pos)==32||StringGetCharacter(text,pos)==58||StringGetCharacter(text,pos)==9||StringGetCharacter(text,pos)==10||StringGetCharacter(text,pos)==13))pos++;
         if(pos>=len||StringGetCharacter(text,pos)!=34){while(pos<len&&StringGetCharacter(text,pos)!=44&&StringGetCharacter(text,pos)!=125)pos++;continue;}
         string val=JsonString(text,pos);
         if(key=="forecast")ev.forecast=val;if(key=="previous")ev.previous=val;if(key=="actual")ev.actual=Trim(val);if(key=="usualEffect"||key=="usual_effect")ev.effect=val;
         if(key=="title")ev.title=val;if(key=="country")ev.currency=val;if(key=="impact")ev.impact=val;if(key=="date"){ev.utc=ParseISO(val);source_date=val;}
      }
      if(pos>=len)return false;
      if(ev.title!=""&&ev.utc>0&&ev.currency!="") {
         EnrichNewsEffect(ev);
         if(StringLen(ev.actual)>0)ev.actual_source="Weekly feed";
         else for(int j=0;j<ArraySize(g_news);j++)
            if(g_news[j].utc==ev.utc&&g_news[j].currency==ev.currency&&g_news[j].title==ev.title&&
               StringLen(g_news[j].actual)>0&&g_news[j].actual_source!="Weekly feed")
            {
               ev.actual=g_news[j].actual;
               ev.actual_source=g_news[j].actual_source;ev.actual_checked=g_news[j].actual_checked;ev.actual_revision=g_news[j].actual_revision;ev.actual_status=g_news[j].actual_status;
               break;
            }
         int n=ArraySize(parsed);ArrayResize(parsed,n+1);parsed[n]=ev;
         if(cover_start==0){MqlDateTime d;string ds=StringSubstr(source_date,0,10);StringReplace(ds,"-",".");datetime local=StringToTime(ds);TimeToStruct(local,d);int off=(int)(local-ev.utc+(int)StringToInteger(StringSubstr(source_date,11,2))*3600+(int)StringToInteger(StringSubstr(source_date,14,2))*60);cover_start=local-d.day_of_week*86400-off;}
      }pos++;
   }
   if(ArraySize(parsed)==0)return false;
   ArrayResize(g_news,ArraySize(parsed));for(int i=0;i<ArraySize(parsed);i++)g_news[i]=parsed[i];
   for(int i=1;i<ArraySize(g_news);i++){NewsEvent e=g_news[i];int j=i-1;while(j>=0&&g_news[j].utc>e.utc){g_news[j+1]=g_news[j];j--;}g_news[j+1]=e;}
   g_news_coverage_start=cover_start;g_news_coverage_end=cover_start+7*86400;return true;
}
void LoadNewsCache()
{
   int f=FileOpen("AlirezaPublic\\forexfactory.json",FILE_READ|FILE_TXT|FILE_COMMON|FILE_ANSI|FILE_SHARE_READ,0,CP_UTF8);
   bool loaded=false;
   if(f!=INVALID_HANDLE){string body="";while(!FileIsEnding(f))body+=FileReadString(f);FileClose(f);loaded=ParseNews(body);}
   if(loaded){
      int meta=FileOpen("AlirezaPublic\\forexfactory.meta",FILE_READ|FILE_TXT|FILE_COMMON|FILE_ANSI,0,CP_UTF8);
      if(meta!=INVALID_HANDLE){g_news_updated=(datetime)StringToInteger(FileReadString(meta));FileClose(meta);}else if(GlobalVariableCheck("AR.FF.updated"))g_news_updated=(datetime)GlobalVariableGet("AR.FF.updated");
      g_news_status="Cached calendar is ready";
   }
   // The public distribution starts without a bundled provider-data snapshot.
}
void DownloadNews()
{
   bool manual=g_news_manual;g_news_manual=false;
   if(MQLInfoInteger(MQL_TESTER)){g_news_status="Strategy Tester reads only the cached news file";return;}
   datetime now=TimeGMT();string key="AR.FF.next";
   static datetime last_attempt=0;
   if(now-last_attempt<10){g_news_status="Wait a few seconds before retrying";Dirty();return;}
   if(GlobalVariableCheck(key)&&GlobalVariableGet(key)>now&&(!manual||g_news_http==429)){if(g_news_last_error!="")g_news_status=g_news_last_error;else g_news_status="Next refresh in "+(string)(int)((GlobalVariableGet(key)-now)/60+1)+" minutes"+(ArraySize(g_news)>0?"; showing cached data":"; no data received yet");Dirty();return;}
   last_attempt=now;
   GlobalVariableSet(key,now+300);
   char data[],response[];string headers="";ResetLastError();
   ulong started=GetMicrosecondCount();
   int status=WebRequest("GET","https://nfs.faireconomy.media/ff_calendar_thisweek.json","Accept: application/json\r\nUser-Agent: Mozilla/5.0\r\nReferer: https://www.forexfactory.com/\r\n",3000,data,response,headers);
   g_news_http=status;g_news_permission=status==-1&&GetLastError()==4014;
   int err=GetLastError();PrintFormat("Alireza news HTTP=%d MQL=%d duration=%.1f ms",status,err,(GetMicrosecondCount()-started)/1000.0);
   if(status!=200){
      if(status==-1&&err==4014){g_news_status="Error 4014: MetaTrader denied the connection; see the setup instructions below";GlobalVariableSet(key,now+10);}
      else if(status==-1&&err==5202)g_news_status="News server timed out (5202); the download will be retried";
      else if(status==-1)g_news_status="Could not connect to the news source; error "+(string)err+" was recorded in the Experts tab";
      else g_news_status="News server HTTP response "+(string)status+(status==429?"; refresh rate limit":"");
      if(status==429)GlobalVariableSet(key,now+3600);
      g_news_last_error=g_news_status;Dirty();return;
   }
   string body=CharArrayToString(response,0,-1,CP_UTF8);
   if(!ParseNews(body)){g_news_status="Invalid calendar response; previous data retained";g_news_last_error=g_news_status;Dirty();return;}
   int f=FileOpen("AlirezaPublic\\forexfactory.json",FILE_WRITE|FILE_TXT|FILE_COMMON|FILE_ANSI|FILE_SHARE_READ,0,CP_UTF8);
   if(f!=INVALID_HANDLE){FileWriteString(f,body);FileClose(f);}
   int meta=FileOpen("AlirezaPublic\\forexfactory.meta",FILE_WRITE|FILE_TXT|FILE_COMMON|FILE_ANSI,0,CP_UTF8);if(meta!=INVALID_HANDLE){FileWriteString(meta,(string)now);FileClose(meta);}
   LoadActualCache();RequestActualRefresh();
   g_news_updated=now;GlobalVariableSet("AR.FF.updated",now);GlobalVariableSet(key,now+3600);
   g_news_permission=false;g_news_last_error="";g_news_status="Downloaded from Forex Factory | "+(string)ArraySize(g_news)+" news events";Audit("Download news",0,(string)ArraySize(g_news)+" events");Dirty();
}
bool NewsCurrency(string currency)
{
   if(!cfg.news_symbol_only||currency=="All")return true;
   return currency==SymbolInfoString(_Symbol,SYMBOL_CURRENCY_BASE)||currency==SymbolInfoString(_Symbol,SYMBOL_CURRENCY_PROFIT);
}
bool NewsImpact(string impact) { return impact=="High"||(!cfg.news_high_only&&impact=="Medium"); }
#include "NewsActual.mqh"
void NewsTimer()
{
   if(InpNewsAutoRefresh&&TimeLocal()-g_started>30&&TimeGMT()-g_news_updated>=3600) {
      static datetime retry=0;if(TimeGMT()-retry>=300){retry=TimeGMT();DownloadNews();}
   }
   if(!cfg.news_alert)return;
   datetime now=TimeGMT();
   for(int i=0;i<ArraySize(g_news);i++)if(NewsCurrency(g_news[i].currency)&&NewsImpact(g_news[i].impact)) {
      int delta=(int)(g_news[i].utc-now);
      if(delta>0&&delta<=cfg.news_before_minutes*60&&g_news[i].utc>g_last_news_alert){g_last_news_alert=g_news[i].utc;Notify("Upcoming news: "+g_news[i].currency+" | "+g_news[i].title,true);}
   }
}
int NthSunday(int year,int month,int nth)
{
   MqlDateTime d;ZeroMemory(d);d.year=year;d.mon=month;d.day=1;datetime t=StructToTime(d);TimeToStruct(t,d);return 1+(7-d.day_of_week)%7+(nth-1)*7;
}
int LastSunday(int year,int month)
{
   MqlDateTime d;ZeroMemory(d);d.year=year;d.mon=month+1;d.day=1;if(month==12){d.year++;d.mon=1;}datetime t=StructToTime(d)-86400;TimeToStruct(t,d);return d.day-d.day_of_week;
}
bool AfterDay(MqlDateTime &d,int month,int day) { return d.mon>month||(d.mon==month&&d.day>=day); }
void SessionHours(int which,int &start,int &end)
{
   MqlDateTime d;TimeToStruct(TimeGMT(),d);
   bool uk=AfterDay(d,3,LastSunday(d.year,3))&&!AfterDay(d,10,LastSunday(d.year,10));
   bool us=AfterDay(d,3,NthSunday(d.year,3,2))&&!AfterDay(d,11,NthSunday(d.year,11,1));
   bool au=AfterDay(d,10,NthSunday(d.year,10,1))||!AfterDay(d,4,NthSunday(d.year,4,1));
   if(which==0){start=au?21:22;end=au?6:7;}
   if(which==1){start=0;end=9;}
   if(which==2){start=uk?7:8;end=uk?16:17;}
   if(which==3){start=us?12:13;end=us?21:22;}
}
string ActiveSessions()
{
   string names[4]={"Sydney","Tokyo","London","New York"},out="";MqlDateTime t;TimeToStruct(TimeGMT(),t);double hour=t.hour+t.min/60.0;
   for(int i=0;i<4;i++){int start,end;SessionHours(i,start,end);if(start<end?(hour>=start&&hour<end):(hour>=start||hour<end))out+=(out==""?"":", ")+names[i];}
   return out==""?"Outside displayed sessions":out;
}
#endif

