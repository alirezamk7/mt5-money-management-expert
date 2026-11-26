#ifndef ALIREZA_NEWS_ACTUAL
#define ALIREZA_NEWS_ACTUAL

bool g_actual_requested=false;
ulong g_next_actual_attempt=0;
string g_actual_status="";
datetime g_actual_checked=0;
ulong g_last_actual_attempt=0;
bool g_actual_failed=false;

string NewsNumberText(string value)
{
   return StringLen(value)>0?value:"—";
}

string CalendarTitleKey(string title)
{
   title=Trim(title);
   StringToLower(title);
   while(StringReplace(title,"  "," ")>0){}
   return title;
}

#include "NewsIdentity018.mqh"

bool SameCalendarRelease(string ff_title,string native_title,string ff_currency,string native_currency,
                         datetime ff_utc,datetime native_utc)
{
   return ff_currency==native_currency&&MathAbs((double)(ff_utc-native_utc))<=60
          &&CalendarIdentity(ff_currency,ff_title)==CalendarIdentity(native_currency,native_title);
}

// A bounded, dated excerpt of the public Forex Factory calendar, verified against Nov 16.
// It is matched by full release timestamp and never applied to later editions of these indicators.
void ApplyVerifiedActuals(datetime now){} // No hard-coded historical releases in the public edition.


string FormatCalendarActual(MqlCalendarEvent &event,MqlCalendarValue &value)
{
   if(!value.HasActualValue())return "";
   string suffix="";
   if(event.unit==CALENDAR_UNIT_PERCENT)suffix="%";
   double actual=value.GetActualValue();
   if(!MathIsValidNumber(actual))return "";
   if(event.multiplier==CALENDAR_MULTIPLIER_THOUSANDS)suffix+="K";
   else if(event.multiplier==CALENDAR_MULTIPLIER_MILLIONS)suffix+="M";
   else if(event.multiplier==CALENDAR_MULTIPLIER_BILLIONS)suffix+="B";
   else if(event.multiplier==CALENDAR_MULTIPLIER_TRILLIONS)suffix+="T";
   return DoubleToString(actual,MathMax(0,MathMin(6,(int)event.digits)))+suffix;
}

string NewsActualComparison(string actual,string forecast,string effect,string currency)
{
   if(StringLen(actual)<2||StringLen(forecast)<2||
      StringGetCharacter(actual,StringLen(actual)-1)!=37||
      StringGetCharacter(forecast,StringLen(forecast)-1)!=37)return "";
   bool greater=StringFind(effect,"'Actual' greater than 'Forecast'")==0;
   bool less=StringFind(effect,"'Actual' less than 'Forecast'")==0;
   if(!greater&&!less)return "";
   double a=0,f=0;
   if(!ReadNumber(StringSubstr(actual,0,StringLen(actual)-1),a)||
      !ReadNumber(StringSubstr(forecast,0,StringLen(forecast)-1),f))return "";
   if(MathAbs(a-f)<1e-8)return "In line with forecast";
   bool favorable=(greater&&a>f)||(less&&a<f);
   return (a>f?"Above forecast":"Below forecast")+" · "+(favorable?"Usually favorable for ":"Usually unfavorable for ")+currency;
}

void RefreshCalendarActuals()
{
   g_actual_requested=false;g_actual_failed=false;
   datetime now=TimeGMT();g_actual_checked=now;
   ApplyVerifiedActuals(now);LoadActualCache();
   if(MQLInfoInteger(MQL_TESTER)||ArraySize(g_news)==0){g_actual_status="Actual: no eligible release to check";return;}
   if(!TerminalInfoInteger(TERMINAL_CONNECTED))
   {g_actual_status="Actual: MetaTrader is disconnected";g_actual_failed=true;return;}
   datetime server=TimeTradeServer();
   if(server<=0||now<=0){g_actual_status="Actual: server time is not ready";g_actual_failed=true;return;}
   long offset=(long)MathRound((server-now)/60.0)*60;
   if(MathAbs((double)offset)>14*3600){g_actual_status="Actual: server time offset is invalid";g_actual_failed=true;return;}
   int display_offset=(int)(cfg.news_utc_hours*3600);
   datetime begin=DayStart(now+display_offset)-display_offset+g_news_day*86400,end=begin+86400;
   datetime first=0,last=0;
   int future=0;
   for(int i=0;i<ArraySize(g_news);i++)
   {
      NewsEvent e=g_news[i];
      if(e.utc<begin||e.utc>=end||e.impact=="Holiday"||!NewsCurrency(e.currency)||!NewsImpact(e.impact))continue;
      if(e.utc>now){g_news[i].actual_status="Not released yet";future++;continue;}
      if(StringLen(e.actual)>0&&e.actual_source!="MT5 Calendar")continue;
      g_news[i].actual_status="Waiting for source result";
      if(first==0||e.utc<first)first=e.utc;
      if(e.utc>last)last=e.utc;
   }
   if(first==0){g_actual_status=future>0?"Actual: future releases are not published yet":"Actual: cached results are ready";return;}
   MqlCalendarValue values[];ResetLastError();
   int count=CalendarValueHistory(values,first+offset-60,last+offset+61);
   if(count<0)
   {
      int error=GetLastError();g_actual_failed=true;
      PrintFormat("Alireza Actual: MT5 Calendar error %d",error);
      g_actual_status="Actual: MT5 retrieval failed; error "+IntegerToString(error);return;
   }
   string matches[];ulong events[];datetime periods[];int flags[];int revisions[];
   int size=ArraySize(g_news);
   ArrayResize(matches,size);ArrayResize(events,size);ArrayResize(periods,size);ArrayResize(flags,size);ArrayResize(revisions,size);
   ArrayInitialize(flags,0);ArrayInitialize(revisions,-1);
   for(int j=0;j<count;j++)
   {
      MqlCalendarValue v=values[j];datetime utc=(datetime)(v.time-offset);
      if(utc>now)continue;
      bool candidate=false;
      for(int i=0;i<size;i++)if(g_news[i].utc>=begin&&g_news[i].utc<end&&MathAbs((double)(g_news[i].utc-utc))<=60){candidate=true;break;}
      if(!candidate)continue;
      MqlCalendarEvent event;MqlCalendarCountry country;
      if(!CalendarEventById(v.event_id,event)||event.type!=CALENDAR_TYPE_INDICATOR||
         event.time_mode!=CALENDAR_TIMEMODE_DATETIME||!CalendarCountryById(event.country_id,country))continue;
      string actual=FormatCalendarActual(event,v);
      for(int i=0;i<size;i++)
      {
         NewsEvent e=g_news[i];
         if(e.utc<begin||e.utc>=end||e.utc>now||!NewsCurrency(e.currency)||!NewsImpact(e.impact)||
            (StringLen(e.actual)>0&&e.actual_source!="MT5 Calendar")||
            !SameCalendarRelease(e.title,event.name,e.currency,country.currency,e.utc,utc))continue;
         string required=NewsNativeCountry(e.currency,e.title);
         if(required!=""&&country.code!=required)continue;
         if(flags[i]>0&&(events[i]!=v.event_id||periods[i]!=v.period)){flags[i]=2;continue;}
         if(flags[i]==2)continue;
         events[i]=v.event_id;periods[i]=v.period;
         if(v.revision<revisions[i])continue;
         if(actual==""){if(flags[i]==0)flags[i]=3;continue;}
         if(flags[i]==1&&v.revision==revisions[i]&&matches[i]!=actual){flags[i]=2;continue;}
         flags[i]=1;matches[i]=actual;revisions[i]=v.revision;
      }
   }
   int found=0,waiting=0,unmatched=0;
   for(int i=0;i<size;i++)
   {
      NewsEvent e=g_news[i];
      if(e.utc<begin||e.utc>=end||e.utc>now||!NewsCurrency(e.currency)||!NewsImpact(e.impact)||
         (e.actual!=""&&e.actual_source!="MT5 Calendar"))continue;
      if(flags[i]==1)
      {
         if(e.actual!=""&&e.actual_revision>revisions[i])
         {g_news[i].actual_status="Cached result has a newer revision";found++;continue;}
         g_news[i].actual=matches[i];g_news[i].actual_source="MT5 Calendar";
         g_news[i].actual_checked=now;g_news[i].actual_revision=revisions[i];g_news[i].actual_status="Result updated";found++;
      }
      else if(flags[i]==3){g_news[i].actual_status="Source has not provided a result yet";waiting++;}
      else
      {
         g_news[i].actual_status=flags[i]==2?"Ambiguous result; verify with the source":"No matching indicator found at the source";
         if(flags[i]==2){g_news[i].actual="";g_news[i].actual_source="";g_news[i].actual_checked=now;}
         unmatched++;
      }
   }
   g_actual_status="Actual: updated "+IntegerToString(found)+" | Waiting for source "+IntegerToString(waiting)+" | Unmatched "+IntegerToString(unmatched);
   SaveActualCache();
}
void ActualTimer()
{
   ulong now=GetTickCount64();
   if(g_tab!=2&&!g_actual_requested)return;
   if(!g_actual_requested&&!InpNewsAutoRefresh)return;
   if(!g_actual_requested&&now<g_next_actual_attempt)return;
   if(g_last_actual_attempt>0&&now-g_last_actual_attempt<2000)return;
   g_last_actual_attempt=now;
   RefreshCalendarActuals();
   g_next_actual_attempt=GetTickCount64()+(g_actual_failed?60000:ActualPollInterval(TimeGMT()));
   Dirty();
}
#endif
