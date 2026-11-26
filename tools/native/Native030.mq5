#property strict
#define ALIREZA_NO_WINDOWS_OPEN
// The native panel is rendered against explicit synthetic account fixtures.
// These adapters never read a user's account or execute a broker request.
double DocumentationAccountDouble(ENUM_ACCOUNT_INFO_DOUBLE key){return key==ACCOUNT_MARGIN_FREE?9800:10000;}
string DocumentationAccountString(ENUM_ACCOUNT_INFO_STRING key){return key==ACCOUNT_CURRENCY?"USD":"Documentation fixture";}
long DocumentationAccountInteger(ENUM_ACCOUNT_INFO_INTEGER key){return key==ACCOUNT_MARGIN_MODE?ACCOUNT_MARGIN_MODE_RETAIL_HEDGING:0;}
bool DocumentationProfit(ENUM_ORDER_TYPE type,string symbol,double volume,double entry,double exit,double &profit){profit=(type==ORDER_TYPE_BUY?exit-entry:entry-exit)*100000*volume;return true;}
bool DocumentationMargin(ENUM_ORDER_TYPE type,string symbol,double volume,double price,double &margin){margin=price*100000*volume/100;return true;}
#define AccountInfoDouble DocumentationAccountDouble
#define AccountInfoString DocumentationAccountString
#define AccountInfoInteger DocumentationAccountInteger
#define OrderCalcProfit DocumentationProfit
#define OrderCalcMargin DocumentationMargin
#include "../../Experts/Alireza030Public/Types.mqh"
#include "../../Experts/Alireza030Public/Storage.mqh"
#include "../../Experts/Alireza030Public/Trading.mqh"
#include "../../Experts/Alireza030Public/News.mqh"
#include "../../Experts/Alireza030Public/Journal.mqh"
#include "../../Experts/Alireza030Public/Panel.mqh"
int qa_file=INVALID_HANDLE,qa_passed=0,qa_failed=0;
void Expect030(bool value,string caption){if(value)qa_passed++;else qa_failed++;FileWriteString(qa_file,(value?"PASS ":"FAIL ")+caption+"\r\n");FileFlush(qa_file);}
void Capture030(string filename){g_notice="Documentation preview - trading disabled";ui_chart_w=1360;ui_chart_h=1000;Render();if(g_ui_dirty)Render();ChartRedraw();Sleep(250);Expect030(ObjectFind(0,UI_PREFIX+"surface")>=0&&g_x+g_width<=1360,"Native panel fits capture for "+filename);bool ok=ChartScreenShot(0,"Public030\\"+filename,1440,1000,ALIGN_RIGHT);Expect030(ok,"Screenshot "+filename);Sleep(400);}
void OnStart(){
 FolderCreate("Public030");qa_file=FileOpen("Public030\\native-results.txt",FILE_WRITE|FILE_TXT|FILE_ANSI,0,CP_UTF8);if(qa_file==INVALID_HANDLE)return;
 g_key="ARPublic.QA030";g_root="AlirezaPublic_QA030";FolderCreate(g_root,FILE_COMMON);
 cfg.risk_value=1;cfg.rr=2;cfg.atr_period=14;cfg.atr_mult=2;cfg.rsi_period=14;cfg.rsi_ma=14;cfg.trail_tf=PERIOD_M5;cfg.theme=0;cfg.stage_count=1;cfg.score_threshold=100;
 cfg.stage_w2[0]=50;cfg.stage_w2[1]=50;cfg.stage_w3[0]=30;cfg.stage_w3[1]=40;cfg.stage_w3[2]=30;
 ui_font_size=10;SetLanguage(0);LoadPublicPreferences();
 for(int i=0;i<7;i++){g_check_labels[i]="";g_entry[i]=false;}for(int t=0;t<3;t++)for(int f=0;f<3;f++)g_context[t][f]=0;
 Expect030(ConfiguredChecks()==0&&Score()==0,"Blank checklist has no readiness score");
 g_check_labels[0]="Rule; quoted \"text\" % فارسی 中文 हिन्दी";g_entry[0]=true;SavePublicPreferences();g_check_labels[0]="";LoadPublicPreferences();
 Expect030(g_check_labels[0]=="Rule; quoted \"text\" % فارسی 中文 हिन्दी","UTF-8 checklist persistence with delimiters");
 Expect030(Score()==100,"Named and checked rule completes checklist");
 HandlePublicPreferenceEdit("condition0","Updated rule");Expect030(!g_entry[0]&&Score()==0,"Editing a condition clears its prior check");
 g_market_labels[1]="RSI";g_context[0][1]=1;g_context[1][1]=2;g_context[2][1]=3;HandlePublicPreferenceEdit("marketLabel1","Momentum");
 Expect030(g_context[0][1]==0&&g_context[1][1]==0&&g_context[2][1]==0,"Context label edit clears every timeframe");
 string expected[]={"Checklist","چک‌لیست","قائمة التحقق","检查清单","Liste de contrôle","जाँच सूची","Lista de control"};
 for(int lang=0;lang<7;lang++){SetLanguage(lang);Expect030(LocalizeText("Checklist")==expected[lang],"Locale "+(string)lang);Expect030(IsRTL()==(lang==1||lang==2),"Text direction "+(string)lang);Expect030(LocalizeText("\x02My Checklist") == "My Checklist","User text remains verbatim "+(string)lang);}
 SetLanguage(0);double number;Expect030(ReadNumber("۱۲٫۵",number)&&MathAbs(number-12.5)<1e-8,"Persian decimal input");Expect030(ReadNumber("١٢٫٥",number)&&MathAbs(number-12.5)<1e-8,"Arabic decimal input");
 Expect030(!ReadNumber("1..5",number),"Malformed decimal is rejected");
 string note="%;\"\r\n中文";Expect030(Dec(Enc(note))==note,"Snapshot encoding round trip");
 ApplyTheme(0);UIChartSize();InitTools();ChangeChartTheme(0);ChartSetInteger(0,CHART_SHOW_VOLUMES,false);g_report_from="2026.11.01";g_report_to="2026.11.25";g_report_end_today=true;g_sl=1.099;g_tp=1.115;cfg.tp_mode=1;cfg.gold_lots=1;
 for(int i=0;i<7;i++){g_check_labels[i]="";g_entry[i]=false;}g_market_labels[0]="Channel";g_market_labels[1]="RSI";g_market_labels[2]="Trend";
 g_context_open=0;g_settings=-1;g_tab=0;g_scroll=0;Capture030("01-checklist-empty-en.png");
 string example[]={"Market structure reviewed","Entry trigger confirmed","Invalidation level defined","Spread and news checked","Reward-to-risk reviewed","Position size checked","I accept the planned risk"};
 for(int i=0;i<7;i++)g_check_labels[i]=example[i];g_entry[0]=true;g_entry[1]=true;g_context[0][0]=1;g_context[0][2]=1;g_context_open=-1;g_scroll=0;Capture030("02-checklist-custom-en.png");
 g_scroll=640;g_mood[1]=true;g_note="Example only: pause and review the plan.";Capture030("03-emotions-en.png");g_mood[1]=false;
 g_settings=2;g_scroll=0;Capture030("04-checklist-settings-en.png");g_scroll=400;Capture030("11-context-settings-en.png");g_settings=0;g_scroll=0;Capture030("05-general-settings-en.png");
 g_settings=-1;g_tab=1;g_risk_tab=0;g_scroll=0;Capture030("06-new-order-en.png");
 int buy_x=-1,sell_x=-1;for(int h=0;h<ArraySize(ui_hits);h++){if(ui_hits[h].id=="choice:side:0")buy_x=ui_hits[h].x;if(ui_hits[h].id=="choice:side:1")sell_x=ui_hits[h].x;}Expect030(buy_x>=0&&buy_x<sell_x,"English order segments run left to right");
 SetLanguage(2);Render();for(int h=0;h<ArraySize(ui_hits);h++){if(ui_hits[h].id=="choice:side:0")buy_x=ui_hits[h].x;if(ui_hits[h].id=="choice:side:1")sell_x=ui_hits[h].x;}Expect030(buy_x>sell_x,"Arabic order segments run right to left");SetLanguage(0);
 g_risk_tab=2;Capture030("07-quick-order-en.png");
 g_tab=4;Capture030("08-trading-tools-en.png");g_tab=3;Capture030("09-journal-en.png");g_settings=1;Capture030("10-stop-settings-en.png");
 for(int lang=1;lang<7;lang++){SetLanguage(lang);g_settings=2;g_scroll=0;Capture030("locale-"+(string)lang+".png");}
 DestroyTools();UIDestroy();FileWriteString(qa_file,"RESULT "+(string)qa_passed+" passed, "+(string)qa_failed+" failed\r\n");FileClose(qa_file);
}
