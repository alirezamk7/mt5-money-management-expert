#ifndef ALIREZA_STORAGE
#define ALIREZA_STORAGE
#include "PublicPreferences.mqh"
void SetSaved(string key,double value) { GlobalVariableSet(g_key+"."+key,value); }
double Saved(string key,double fallback) { string k=g_key+"."+key;return GlobalVariableCheck(k)?GlobalVariableGet(k):fallback; }
void SaveSettings()
{
   SavePublicPreferences();SetSaved("language",g_language);
   SetSaved("fontChoice",g_panel_font);SetSaved("theme",cfg.theme);SetSaved("stages",cfg.stage_count);SetSaved("stagegap."+_Symbol,cfg.stage_gap);SetSaved("becash",cfg.be_cash);
   for(int i=0;i<2;i++)SetSaved("sw2"+(string)i,cfg.stage_w2[i]);for(int i=0;i<3;i++)SetSaved("sw3"+(string)i,cfg.stage_w3[i]);
   SetSaved("risk",cfg.risk_value);SetSaved("riskmode",cfg.risk_mode);SetSaved("score",cfg.score_threshold);SetSaved("gold",cfg.gold_lots);
   SetSaved("countwarn",cfg.daily_entry_warning);
   SetSaved("atrp",cfg.atr_period);SetSaved("atrm",cfg.atr_mult);SetSaved("tf",(double)cfg.trail_tf);SetSaved("start",cfg.trail_start_r);SetSaved("step",cfg.step_r);SetSaved("distance",cfg.distance_r);
   SetSaved("left",cfg.pivot_left);SetSaved("right",cfg.pivot_right);SetSaved("sbuffer",cfg.swing_buffer);SetSaved("bebuffer",cfg.be_buffer);SetSaved("fee",cfg.close_fee_per_lot);
   SetSaved("newbar",cfg.trail_newbar);SetSaved("rsi",cfg.rsi_period);SetSaved("rsima",cfg.rsi_ma);SetSaved("rsialert",cfg.rsi_alert);
   SetSaved("high",cfg.news_high_only);SetSaved("nsymbol",cfg.news_symbol_only);SetSaved("nalert",cfg.news_alert);SetSaved("utc",cfg.news_utc_hours);SetSaved("before",cfg.news_before_minutes);SetSaved("shot",cfg.auto_shot);
}
void LoadSettings()
{
   SetLanguage((int)Saved("language",InpLanguage));LoadPublicPreferences();
   g_panel_font=(int)Saved("fontChoice",-1);if(g_panel_font < -1 || g_panel_font > 2)g_panel_font=-1;
   cfg.theme=(int)MathMax(0,MathMin(9,Saved("theme",0)));cfg.stage_count=1;cfg.stage_gap=Saved("stagegap."+_Symbol,0);cfg.be_cash=Saved("becash",0.10);
   for(int i=0;i<2;i++)cfg.stage_w2[i]=Saved("sw2"+(string)i,50);for(int i=0;i<3;i++)cfg.stage_w3[i]=Saved("sw3"+(string)i,i==1?40:30);
   cfg.risk_value=Saved("risk",cfg.risk_value);cfg.risk_mode=(int)Saved("riskmode",0);cfg.daily_limit=Saved("daily",0);cfg.score_threshold=Saved("score",70);cfg.gold_lots=Saved("gold",0.05);
   cfg.daily_entry_warning=(int)Saved("countwarn",0);
   cfg.atr_period=(int)Saved("atrp",14);cfg.atr_mult=Saved("atrm",2);cfg.trail_tf=(ENUM_TIMEFRAMES)(int)Saved("tf",PERIOD_M5);cfg.trail_start_r=Saved("start",1);cfg.step_r=Saved("step",0.5);cfg.distance_r=Saved("distance",1);
   cfg.pivot_left=(int)Saved("left",2);cfg.pivot_right=(int)Saved("right",2);cfg.swing_buffer=Saved("sbuffer",10);cfg.be_buffer=Saved("bebuffer",2);cfg.close_fee_per_lot=Saved("fee",0);
   if(Saved("bufferVersion",0)<13){if(cfg.swing_buffer==10)cfg.swing_buffer=0;SetSaved("bufferVersion",13);SetSaved("sbuffer",cfg.swing_buffer);}
   cfg.trail_newbar=(bool)Saved("newbar",1);cfg.rsi_period=(int)Saved("rsi",14);cfg.rsi_ma=(int)Saved("rsima",14);cfg.rsi_alert=(bool)Saved("rsialert",1);
   cfg.news_high_only=(bool)Saved("high",1);cfg.news_symbol_only=(bool)Saved("nsymbol",1);cfg.news_alert=(bool)Saved("nalert",1);cfg.news_utc_hours=Saved("utc",0);cfg.news_before_minutes=(int)Saved("before",30);cfg.auto_shot=(bool)Saved("shot",0);
   cfg.risk_value=MathMax(0.01,cfg.risk_value);cfg.atr_period=MathMax(2,cfg.atr_period);cfg.step_r=MathMax(0.01,cfg.step_r);cfg.rsi_period=MathMax(2,cfg.rsi_period);cfg.rsi_ma=MathMax(2,cfg.rsi_ma);
}
void LoadDayState()
{
   g_day_stamp=DayStamp(TimeCurrent());g_day_key=g_key+".lock."+(string)g_day_stamp;
   g_day_key=g_key+".warn."+ (string)g_day_stamp;g_day_locked=GlobalVariableCheck(g_day_key)&&GlobalVariableGet(g_day_key)>0;
}
string Snapshot(){
 string s="Version="+APP_VERSION+" | Strategy=Custom checklist | Direction="+(g_direction==0?"BUY":"SELL")+" | Symbol="+_Symbol+" | Completion="+N(Score())+" | Emotion="+MoodText()+" | Note="+g_note;
 string times[3]={"H1","H4","D1"};for(int t=0;t<3;t++)for(int f=0;f<3;f++)s+=" | "+times[t]+" "+g_market_labels[f]+"="+(string)g_context[t][f];
 for(int i=0;i<7;i++)if(g_check_labels[i]!="")s+=" | Condition "+(string)(i+1)+"="+g_check_labels[i]+":"+(g_entry[i]?"checked":"unchecked");
 s+=" | Balance="+N(AccountInfoDouble(ACCOUNT_BALANCE))+" | Risk="+N(cfg.risk_value)+" | Risk model="+(string)cfg.risk_mode;
 s+=" | ATR="+TfName(cfg.trail_tf)+","+(string)cfg.atr_period+","+N(cfg.atr_mult)+" | Sessions="+ActiveSessions();return s;
}
#include "PositionStorage.mqh"
void Audit(string action,ulong ticket,string detail)
{
   int f=FileOpen(g_root+"\\actions.csv",FILE_READ|FILE_WRITE|FILE_CSV|FILE_COMMON|FILE_ANSI|FILE_SHARE_READ,';',CP_UTF8);
   if(f==INVALID_HANDLE){Print("Audit file error ",GetLastError());return;}
   if(FileSize(f)==0)FileWrite(f,"Server time","Action","Ticket","Details");
   FileSeek(f,0,SEEK_END);FileWrite(f,TimeToString(TimeCurrent(),TIME_DATE|TIME_SECONDS),action,U(ticket),Enc(detail));FileFlush(f);FileClose(f);
}
#endif
