#property copyright "Alireza"
#property version   "0.30"
#property description "Alireza 0.3.0 Public | Trade Management, Trading Tools & Journal"
#property strict
#resource "WaveProfile019.ex5"

#include "Types.mqh"
#include "Storage.mqh"
#include "Trading.mqh"
#include "News.mqh"
#include "Journal.mqh"
#include "Panel.mqh"

int OnInit()
{
   if(InpFontSize<PANEL_FONT_MIN||InpFontSize>PANEL_FONT_MAX||InpDeviationPoints<0||InpMagic<0||InpLanguage<0||InpLanguage>6)return INIT_PARAMETERS_INCORRECT;
   if(AccountInfoInteger(ACCOUNT_LOGIN)==0) Print("Alireza: connect to a demo account to receive prices.");
   ObjectsDeleteAll(0,LINE_PREFIX); // Remove any stale drawings from an earlier EA instance, never broker orders.
   ObjectsDeleteAll(0,UI_PREFIX); // One-time cleanup of retained labels from a prior interrupted instance.
   ui_gesture=0;ui_last_dispatch=0;g_last_pointer=0;
   g_editing="";g_dropdown="";g_pick="";g_chart_mouse_down=false;g_rendering=false;
   g_preview_active=false;g_legs_initialized=false;g_next_leg=0;g_market_wait=0;g_submission=0;
   ArrayResize(preview_nodes,0);InvalidatePreview();
   InitConfiguration();SetLanguage(InpLanguage);
   for(int t=0;t<3;t++)for(int f=0;f<3;f++)g_context[t][f]=0;
   for(int i=0;i<7;i++)g_entry[i]=false;for(int i=0;i<6;i++)g_mood[i]=false;g_note="";
   LoadSettings();ApplyTheme(cfg.theme);LoadShotPreferences();LoadShotIndex();LoadPendingGroups();
   ui_font_size=(int)MathMax(PANEL_FONT_MIN,MathMin(PANEL_FONT_MAX,Saved("fontSize",InpFontSize)));g_pip_size=Saved("pip."+_Symbol,0);UIChartSize();
   panel_font_status="";EnsurePanelFont(g_panel_font);
   InitTools();LoadCloseRules();ResetCloseDraft();
   double symbolPoint=PointOf(_Symbol);
   double initialBuffer=cfg.swing_buffer>0?cfg.swing_buffer:(symbolPoint>0?SwingBuffer(_Symbol)/symbolPoint:0);
   g_quick_buffer=MathMax(0,Saved("quickBuffer."+_Symbol,initialBuffer));
   g_order_buffer=MathMax(0,Saved("orderBuffer."+_Symbol,initialBuffer));g_management_selected=0;
   LoadDayState();
   LoadJournalIndex();
   LoadNewsCache();LoadActualCache();LoadLastReport();
   ApplyVerifiedActuals(TimeGMT());
   if(ArraySize(g_news)==0)g_news_requested=true;
   g_last_m5=iTime(_Symbol,PERIOD_M5,0);
   ui_mouse_original=(bool)ChartGetInteger(0,CHART_MOUSE_SCROLL);
   EventSetMillisecondTimer(200);
   ChartSetInteger(0,CHART_EVENT_MOUSE_WHEEL,true);
   ChartSetInteger(0,CHART_EVENT_MOUSE_MOVE,true);
   g_reconcile=true;
   g_notice="Public 0.3.0 | Start with a demo account";
   Render();
   return INIT_SUCCEEDED;
}
void OnDeinit(const int reason)
{
   DestroyTools();ReleasePhotoChart();
   EventKillTimer();ChartSetInteger(0,CHART_MOUSE_SCROLL,ui_mouse_original);
   SaveSettings();GlobalVariablesFlush();
   SavePositionStates();
   for(int i=0;i<ArraySize(g_indicators);i++)IndicatorRelease(g_indicators[i].handle);
   ArrayResize(g_indicators,0);
   UIDestroy();ReleasePanelFonts();
   ObjectsDeleteAll(0,LINE_PREFIX);
   ChartRedraw();
}
void OnTick()
{
   DailyGuard();AutoCloseTimer();
   ManageTrailing();
}
void OnTimer()
{
   ulong now=GetTickCount64();
   AutoCloseTimer();UpdateQuickQuotes();TickTools();
   BulkCloseTimer();if(!g_bulk_active){TradePhotoTimer();ActualTimer();}
   DailyGuard();SurfaceHealth();
   if(g_position_loading)LoadPositionStates();
   static ulong maintenance=0;
   if(now-maintenance>=1000){maintenance=now;CheckMarketFill();SyncPositions();ManageTrailing();CheckClosedBar();CompleteScreenshots();
      if(g_reconcile){g_reconcile=false;ReconcileHistory();}
      static double oldnet=EMPTY_VALUE;static int oldcount=-1;
      if(oldnet!=g_daily_net||oldcount!=PositionsTotal()){oldnet=g_daily_net;oldcount=PositionsTotal();RenderStatusOnly();}
      if(g_tab==1&&(g_risk_tab==1||g_risk_tab==2))Dirty();
      static ulong newsdraw=0;if(g_tab==2&&now-newsdraw>15000){newsdraw=now;Dirty();}
   }
   if(g_preview_active&&!g_chart_mouse_down&&now>=g_preview_pause_until&&now-g_last_preview>=200){g_last_preview=now;UpdatePlanLines();if(g_plan_changed&&g_tab==1&&g_risk_tab==0)Dirty();}
   if(g_settings_dirty&&now-g_last_interaction>1200){SaveSettings();g_settings_dirty=false;}
   // Network calls run only while the user is idle, never in a tab/dropdown click.
   if(!g_bulk_active&&now-g_last_interaction>2000){if(g_news_requested){g_news_requested=false;DownloadNews();Dirty();}else NewsTimer();
   }
   if(g_ui_dirty&&g_editing=="")Render();
}
void OnTradeTransaction(const MqlTradeTransaction &trans,const MqlTradeRequest &request,const MqlTradeResult &result)
{
   BulkCloseTransaction(trans,request,result);
   if(trans.type==TRADE_TRANSACTION_DEAL_ADD)QueueTradePhoto(trans.deal);
   if(trans.type==TRADE_TRANSACTION_DEAL_ADD || trans.type==TRADE_TRANSACTION_DEAL_UPDATE || trans.type==TRADE_TRANSACTION_HISTORY_ADD)
      g_reconcile=true;
}
void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
{
   if(ToolChartEvent(id,lparam,dparam,sparam))return;
   if(id==CHARTEVENT_MOUSE_MOVE){
      PanelCapture((int)lparam,(int)dparam);
      bool down=((int)StringToInteger(sparam)&1)!=0;
      if(down&&!g_chart_mouse_down)ui_gesture++;
      if(g_chart_mouse_down&&!down)g_preview_pause_until=GetTickCount64()+300;
      g_chart_mouse_down=down;
   }
   if(id==CHARTEVENT_OBJECT_CLICK){
      if(StringFind(sparam,UI_PREFIX+"edit:")==0){ui_last_dispatch=ui_gesture;HandleClick(sparam);}
      else if(StringFind(sparam,UI_PREFIX)==0)HandlePointer((int)lparam,(int)dparam);
   }
   if(id==CHARTEVENT_OBJECT_ENDEDIT) { HandleEdit(sparam); UIInvalidateText(sparam);g_editing="";MarkSettingsDirty();Dirty();Render(); }
   if(id==CHARTEVENT_OBJECT_DRAG) HandleLine(sparam);
   if(id==CHARTEVENT_CLICK)HandlePointer((int)lparam,(int)dparam);
   if(id==CHARTEVENT_KEYDOWN && g_editing=="") {
      if((int)lparam==83) g_pick="sl";
      if((int)lparam==84) g_pick="tp";
   }
   if(id==CHARTEVENT_CHART_CHANGE){UIChartSize();ToolViewport();InvalidatePreview();if(g_preview_active&&!g_chart_mouse_down)UpdatePlanLines();Render();}
   if(id==CHARTEVENT_MOUSE_WHEEL && g_editing==""){
      int mx=(int)(short)lparam,my=(int)(short)(lparam>>16);
      if(mx>=g_x&&mx<=g_x+g_width&&my>=UIY(g_top)&&my<=UIY(g_bottom)){g_last_interaction=GetTickCount64();if(g_dropdown!="")ScrollPopup((int)dparam>0?-1:1);else g_scroll=MathMax(0,MathMin(g_content_max,g_scroll-((int)dparam>0?100:-100)));Dirty();Render();}
   }
}
