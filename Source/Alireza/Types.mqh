#ifndef ALIREZA_TYPES
#define ALIREZA_TYPES
#define APP_VERSION "0.3.0"
#define PANEL_FONT_MIN 5
#define PANEL_FONT_MAX 18
#include "Localization.mqh"
#define UI_PREFIX "AR_UI_"
#define LINE_PREFIX "AR_PLAN_"

input group "Alireza Initial Settings"
input long InpMagic=130030;
input string InpFont="";
input int InpLanguage=0; // English, Persian, Arabic, Chinese, French, Hindi, Spanish
input int InpFontSize=12;
input int InpDeviationPoints=20;
input bool InpSoundAlerts=true;
input bool InpNewsAutoRefresh=true;
input int InpHistoryImportDays=30;

input group "Trading Tools"
input string InpToolTimeframes="M5,M15,M30,H1,H4,D1,W1";
input string InpEMAPeriods="20,50,100,200,400";

struct Config {
   double risk_value,daily_limit,score_threshold,gold_lots;
   int risk_mode,order_type,tp_mode,daily_entry_warning;
   double rr,stage_w2[2],stage_w3[3],stage_gap,be_cash;
   int stage_count,theme;
   ENUM_TIMEFRAMES trail_tf;
   int atr_period,pivot_left,pivot_right,rsi_period,rsi_ma;
   double atr_mult,trail_start_r,step_r,distance_r,swing_buffer,be_buffer,close_fee_per_lot;
   bool trail_newbar,news_high_only,news_symbol_only,news_alert,auto_shot,rsi_alert;
   double news_utc_hours;
   int news_before_minutes;
};
struct PositionState {
   ulong ticket,id;
   string symbol;
   int mode;
   double initial_entry,initial_distance,initial_risk,initial_volume,last_sl;
   bool original_known;
   datetime last_bar,last_attempt;
   ENUM_TIMEFRAMES management_tf;int management_atr_period;double management_atr_mult,management_buffer;string management_status;
};
struct NewsEvent { string title,currency,impact,forecast,previous,actual,effect,effect_source,actual_source,actual_status; datetime utc,actual_checked; int actual_revision; };
struct IndicatorRef { string symbol; ENUM_TIMEFRAMES tf; int period,kind,handle; };
struct ReportPosition { ulong id; double net,entry_volume,exit_volume,planned_risk; string symbol,context,mood,profile; datetime first,last; bool open,risk_known; int entries; };
struct PlanLeg { double entry,sl,tp,volume,risk,profit,margin; };
double g_quick_buffer=0,g_order_buffer=0,g_pending_buffer=0;
int g_panel_font=-1;
PlanLeg g_legs[3];string g_leg_error[3];
int g_next_leg=0,g_shown_type[3]={-1,-1,-1};
ulong g_market_wait=0;double g_market_anchor=0;
double g_leg_budget[3],g_quick_lots=0.01,g_quick_rr=2;
bool g_quick_atr=false,g_quick_unknown=false;
int g_leg_count=1,g_submission=0; // 0 idle,1 armed,2 submitting,3 consumed,4 unknown outcome
bool g_legs_initialized=false;ulong g_draft_serial=0;
int g_pending_mode=0,g_pending_tf=1;ulong g_management_selected=0;
string g_plan_tag="",g_last_pending_group="",g_shot_extra="",g_shot_feedback="";
Config cfg;
PositionState g_positions[];
NewsEvent g_news[];
IndicatorRef g_indicators[];
ReportPosition g_report[];
ulong g_seen_deals[];
string g_ui_used[],g_pending_shots[];
int g_tab=0,g_risk_tab=2,g_settings=-1,g_scroll=0,g_content_max=0,g_context_open=-1;
int g_direction=0;
int g_context[3][3]; // H1/H4/D1, three custom fields. 0 unset, 1 bullish, 2 bearish, 3 neutral.
bool g_mood[6],g_entry[7];
string g_check_labels[7],g_market_labels[3];
bool g_collapsed=false,g_day_locked=false,g_reconcile=false,g_guard_busy=false;
bool g_preview_active=false,g_preview_frozen_tp=false;
bool g_plan_changed=false,g_chart_mouse_down=false;
ulong g_preview_pause_until=0,g_last_pending=0;
double g_pip_size=0;
ulong g_selected=0,g_selected_pending=0;
string g_note="",g_notice="",g_dropdown="",g_editing="",g_pick="",g_root="",g_key="",g_day_key="";
string g_news_status="News data not received yet",g_shot_last="";
double g_entry_price=0,g_sl=0,g_tp=0,g_zone_low=0,g_zone_high=0,g_wave_start=0,g_wave_end=0,g_level=0;
datetime g_last_m5=0,g_signal_bar=0,g_news_updated=0,g_news_coverage_start=0,g_news_coverage_end=0,g_last_news_alert=0;
datetime g_guard_last=0,g_last_trail=0,g_started=0;
int g_news_day=0,g_news_page=0,g_journal_page=0,g_day_stamp=0,g_today_entries=0;
int g_x=0,g_y=10,g_width=540,g_height=720,g_top=0,g_bottom=0,g_cy=0;
double g_daily_net=0;
double g_chart_price_min=0,g_chart_price_max=0;
int g_chart_pixel_height=700;
string g_date_input="",g_report_from="",g_report_to="",g_report_last_dir="";
bool g_report_end_today=true;
color C_BG=C'13,22,38',C_CARD=C'24,38,59',C_EDGE=C'48,69,93',C_TEXT=C'232,239,246';
color C_MUTED=C'151,170,190',C_ACCENT=C'41,179,194',C_GREEN=C'54,197,143',C_RED=C'244,105,119',C_ORANGE=C'240,178,83';

string N(double v,int digits=2) { return DoubleToString(v,digits); }
string U(ulong v) { return (string)v; }
string Cash(double v) { return N(v)+" "+AccountInfoString(ACCOUNT_CURRENCY); }
double PointOf(string s) { return SymbolInfoDouble(s,SYMBOL_POINT); }
bool Finite(double x) { return MathIsValidNumber(x); }
string Trim(string s) { StringTrimLeft(s); StringTrimRight(s); return s; }
string Enc(string s) { StringReplace(s,"%","%25"); StringReplace(s,";","%3B"); StringReplace(s,"\"","%22"); StringReplace(s,"\r","%0D"); StringReplace(s,"\n","%0A"); return s; }
string Dec(string s) { StringReplace(s,"%0D","\r"); StringReplace(s,"%0A","\n"); StringReplace(s,"%3B",";"); StringReplace(s,"%22","\""); StringReplace(s,"%25","%"); return s; }
string Html(string s) { StringReplace(s,"&","&amp;"); StringReplace(s,"<","&lt;"); StringReplace(s,">","&gt;"); StringReplace(s,"\"","&quot;"); StringReplace(s,"'","&#39;"); return s; }
int DayStamp(datetime t) { MqlDateTime d; TimeToStruct(t,d); return d.year*10000+d.mon*100+d.day; }
datetime DayStart(datetime t) { MqlDateTime d; TimeToStruct(t,d); d.hour=0;d.min=0;d.sec=0; return StructToTime(d); }
string TfName(ENUM_TIMEFRAMES t) { string v=EnumToString(t); StringReplace(v,"PERIOD_",""); return v; }
ENUM_TIMEFRAMES TfAt(int i) { if(i==0)return PERIOD_M1; if(i==1)return PERIOD_M5; if(i==2)return PERIOD_M15; if(i==3)return PERIOD_M30; if(i==4)return PERIOD_H1; if(i==5)return PERIOD_H4; if(i==6)return PERIOD_D1; return PERIOD_W1; }
int TfIndex(ENUM_TIMEFRAMES tf) { for(int i=0;i<8;i++)if(TfAt(i)==tf)return i; return 1; }
bool Aligned(int tf,int field) { return g_context[tf][field]==g_direction+1; }
int ConfiguredChecks(){int n=0;for(int i=0;i<7;i++)if(g_check_labels[i]!="")n++;return n;}
double Score(){int n=ConfiguredChecks(),done=0;for(int i=0;i<7;i++)if(g_check_labels[i]!=""&&g_entry[i])done++;return n>0?100.0*done/n:0;}
string Missing(){if(ConfiguredChecks()==0)return "Configure your checklist in Settings";for(int i=0;i<7;i++)if(g_check_labels[i]!=""&&!g_entry[i])return "Not checked: "+g_check_labels[i];return "";}
string MoodText() { string names[6]={"Focused","Tired","Rushed","Greed","Revenge trading","Fear of missing out"};string s="";for(int i=0;i<6;i++)if(g_mood[i])s+=(s==""?"":", ")+names[i];return s==""?"Not recorded":s; }
bool NegativeMood() { for(int i=1;i<6;i++)if(g_mood[i])return true;return false; }
void Notify(string message,bool alert=false) { g_notice=message;Dirty();Print("Alireza: ",message);if(alert&&InpSoundAlerts)Alert("Alireza | ",LocalizeText(message)); }
void InitConfiguration()
{
   cfg.risk_value=1;cfg.daily_limit=0;cfg.risk_mode=0;cfg.order_type=0;cfg.tp_mode=0;cfg.rr=2;cfg.score_threshold=70;cfg.gold_lots=0.05;cfg.daily_entry_warning=0;
   cfg.trail_tf=PERIOD_M5;cfg.atr_period=14;cfg.atr_mult=2;cfg.trail_start_r=1;cfg.step_r=0.5;cfg.distance_r=1;
   cfg.pivot_left=2;cfg.pivot_right=2;cfg.swing_buffer=10;cfg.be_buffer=2;cfg.close_fee_per_lot=0;cfg.trail_newbar=true;
   cfg.rsi_period=14;cfg.rsi_ma=14;cfg.rsi_alert=true;
   cfg.theme=0;cfg.stage_count=1;cfg.stage_w2[0]=50;cfg.stage_w2[1]=50;cfg.stage_w3[0]=30;cfg.stage_w3[1]=40;cfg.stage_w3[2]=30;cfg.stage_gap=0;cfg.be_cash=0.10;
   cfg.news_high_only=true;cfg.news_symbol_only=true;cfg.news_alert=true;cfg.news_utc_hours=0;cfg.news_before_minutes=30;cfg.auto_shot=false;
   string server=AccountInfoString(ACCOUNT_SERVER);uint hash=2166136261;for(int i=0;i<StringLen(server);i++)hash=(hash^(uint)StringGetCharacter(server,i))*16777619;
   g_key="ARPublic."+(string)AccountInfoInteger(ACCOUNT_LOGIN)+"."+(string)hash;
   g_root="AlirezaPublic\\"+(string)AccountInfoInteger(ACCOUNT_LOGIN)+"_"+(string)hash;
   FolderCreate("AlirezaPublic",FILE_COMMON);FolderCreate(g_root,FILE_COMMON);FolderCreate(g_root+"\\shots",FILE_COMMON);
   FolderCreate("AlirezaPublic");FolderCreate("AlirezaPublic\\shots");
   g_started=TimeLocal();g_report_from=TimeToString(DayStart(TimeCurrent())-30*86400,TIME_DATE);
}
#endif
