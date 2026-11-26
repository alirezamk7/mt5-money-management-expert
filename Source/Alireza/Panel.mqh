#ifndef ALIREZA_PANEL
#define ALIREZA_PANEL
#include "UIEngine.mqh"
#include "ChecklistHelpers.mqh"
#include "QuickOrder.mqh"
#include "OrderControls.mqh"
#include "ToolPanel.mqh"
#include "SettingsNumbers.mqh"

void DrawContext(){
 TitleRow("ctxTitle","Market context");string times[3]={"H1","H4","D1"};
 for(int tf=0;tf<3;tf++){int recorded=0;for(int f=0;f<3;f++)if(g_context[tf][f]>0)recorded++;
 WideButton("context:"+(string)tf,times[tf]+" | "+(string)recorded+" / 3");
 if(g_context_open==tf)for(int f=0;f<3;f++)Drop("ctx_"+(string)tf+"_"+(string)f,MarketLabel(f),"Not set|Bullish|Bearish|Neutral",g_context[tf][f]);}
}
void DrawChecklist(){
 DrawContext();TitleRow("m5Title","M5 entry checklist");
 WrapRow("customHelp","Define your own conditions in Settings > Checklist. All checks start empty.",C_MUTED);
 for(int i=0;i<7;i++)Check("entry:"+(string)i,ConditionLabel(i),g_entry[i]);
 WrapRow("m5ResetInfo","Review the conditions again after each new M5 candle.",C_MUTED);
 TitleRow("moodTitle","Emotions");int half=(g_width-36-UI_GAP)/2;
 for(int row=0;row<3;row++){for(int col=0;col<2;col++){int i=row*2+col;Button("mood:"+(string)i,(g_mood[i]?"✓ ":"")+MoodName(i),g_x+18+(IsRTL()?1-col:col)*(half+UI_GAP),g_cy,half,31,g_mood[i]?(i==0?C_GREEN:C_ORANGE):C_CARD,g_mood[i]?C_BG:C_TEXT);}g_cy+=31+UI_GAP;}
 Field("note","Notes",g_note);if(NegativeMood())WrapRow("moodWarn","Emotion warning: pause and review your plan before trading. This reminder does not block orders.",C_ORANGE);
 DrawPhotoChoice();WideButton("saveChecklist","Save checklist and screenshot");if(g_shot_feedback!="")WrapRow("shotFeedback",g_shot_feedback,C_MUTED);
 WideButton("resetChecks","Reset M5 checks");WideButton("resetSession","Clear context, emotions and notes");WideButton("goRisk","Go to trading",C_ACCENT);
}
void DrawNewOrder()
{
   TitleRow("orderTitle","New order - "+_Symbol);
   if(g_market_wait>0){TextRow("awaitMarket","Order accepted by broker; waiting for the first stage to fill",C_ORANGE);WideButton("cancelPreview","Discard remaining stage preview",C_CANCEL);return;}
   if(g_next_leg>0){DrawRemaining();return;}
   Segments("side","Direction","BUY|SELL",g_direction);
   Segments("order","Order type","Market|Limit|Stop",cfg.order_type);
   Segments("stages","Staged entry","1|2|3",cfg.stage_count-1);
   Segments("riskmode","Risk model","Percent|Cash|Lots",cfg.risk_mode);
   DrawRiskValue();
   Field("daily","Maximum daily loss",N(cfg.daily_limit));
   if(cfg.order_type!=0)Field("entryPrice","Entry price",N(g_entry_price,_Digits));
   TitleRow("orderStopSection","Stop loss");
   Field("sl","Base stop loss",N(OrderBaseStop(),_Digits));
   Field("orderBuffer","Stop buffer (points)",N(g_order_buffer,1));
   TextRow("finalStop","Final stop: "+N(g_sl,_Digits),C_MUTED);
   double volume,risk,profit,margin;string error;bool valid=CalculateBatch(volume,risk,profit,margin,error);
   double entry=g_legs[0].entry;
   Field("slPoints","Final distance (points)",entry>0&&g_sl>0?N(MathAbs(entry-g_sl)/_Point,0):"0");
   int third=(g_width-36-2*UI_GAP)/3;
   Button("pick:sl","Pick on chart S",g_x+18+2*(third+UI_GAP),g_cy,third,29,C_CARD,C_RED);
   Button("slSwing","Recent swing",g_x+18+third+UI_GAP,g_cy,third,29,C_CARD,C_TEXT);
   Button("slATR","ATR × 1.5",g_x+18,g_cy,third,29,C_CARD,C_TEXT);g_cy+=36;
   TitleRow("orderTargetSection","Take profit");
   Drop("tpmode","Take-profit method","Manual|Fixed reward / risk",cfg.tp_mode);
   if(cfg.tp_mode==0){Field("tp","Take profit",N(g_tp,_Digits));Field("tpPoints","Target distance (points)",entry>0&&g_tp>0?N(MathAbs(g_tp-entry)/_Point,0):"0");WideButton("pick:tp","Pick target on chart T");}
   else Field("rr","Target / risk ratio",N(cfg.rr));
   if(valid) {
      LiveOrderCard(volume,risk,profit,margin,entry);
      TextRow("costNote",cfg.close_fee_per_lot>0?"Configured cost estimate is included":"Fees unknown; configure the cost estimate in Settings",C_MUTED);
      if(StringFind(_Symbol,"XAU")>=0||StringFind(_Symbol,"GOLD")>=0){double total=0;for(int p=0;p<PositionsTotal();p++)if(PositionGetTicket(p)>0){string s=PositionGetString(POSITION_SYMBOL);if(StringFind(s,"XAU")>=0||StringFind(s,"GOLD")>=0)total+=PositionGetDouble(POSITION_VOLUME);}if(total+volume>cfg.gold_lots+1e-8)WrapRow("goldWarn","Warning: this order exceeds the selected total open gold-volume threshold",C_ORANGE);}
   }else WrapRow("planError",error,C_ORANGE);
   TitleRow("orderActionSection","Review and submit order");
   if(Missing()!=""||Score()<cfg.score_threshold)WrapRow("advisory","Checklist reminders are advisory; review your conditions before submission",C_ORANGE);
   if(cfg.daily_entry_warning>0&&g_today_entries>=cfg.daily_entry_warning)WrapRow("countWarn","Warning: today's entries reached the configured reminder threshold",C_ORANGE);
   for(int i=0;i<PhaseEnd();i++)if(valid)TextRow("legSummary"+(string)i,"Stage "+(string)(i+1)+" | "+N(g_legs[i].volume,3)+" lots | Risk "+Cash(g_legs[i].risk),C_MUTED);
   WideButton("preview","Preview order");
   if(g_submission==4){WrapRow("unknownSend","Previous submission result is unknown; check account history before any new order",C_RED);WideButton("ackUnknown","I checked history; unlock preparation",C_CARD);}
   if(g_submission==3)TextRow("consumedPlan","Previous confirmation consumed; create a preview for a new entry",C_MUTED);
   WideButton("reverseSide","Reverse direction");
   int actionw=(g_width-48)/2;
   Button("cancelPreview","Cancel preview",g_x+18,g_cy,actionw,38,C_CANCEL,ButtonInk(C_CANCEL));
   Button("send",g_day_locked?"Confirm with daily-loss warning":(g_direction==0?"Confirm and submit BUY":"Confirm and submit SELL"),g_x+30+actionw,g_cy,actionw,38,C_CONFIRM,clrWhite);g_cy+=45;
   int groupn=PendingGroupCount();if(groupn>0)WideButton("cancelGroup","Cancel remaining pending stages in the last group - "+_Symbol+" ("+(string)groupn+")",C_RED);
   WideButton("resetPlan","Reset lines");
}
void DrawSelectedPending(ulong ticket)
{
   if(!OrderSelect(ticket))return;
   string symbol=OrderGetString(ORDER_SYMBOL);int digits=(int)SymbolInfoInteger(symbol,SYMBOL_DIGITS);
   BeginCard("pendingSelectedTitle","Pending order details #"+U(ticket));
   TextRow("pendingPrices","Entry "+N(OrderGetDouble(ORDER_PRICE_OPEN),digits)+" | SL "+N(OrderGetDouble(ORDER_SL),digits)+" | TP "+N(OrderGetDouble(ORDER_TP),digits),C_MUTED);
   datetime expiry=(datetime)OrderGetInteger(ORDER_TIME_EXPIRATION);
   TextRow("pendingExpiry",expiry>0?"Expiry: "+TimeToString(expiry,TIME_DATE|TIME_MINUTES):"No expiry",C_MUTED);
   ENUM_ORDER_TYPE type=(ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE);
   if(type==ORDER_TYPE_BUY_STOP_LIMIT||type==ORDER_TYPE_SELL_STOP_LIMIT)TextRow("pendingStopLimit","Limit price: "+N(OrderGetDouble(ORDER_PRICE_STOPLIMIT),digits),C_MUTED);
   WideButton("cancelOrder:"+U(ticket),"Cancel this pending order #"+U(ticket),C_CANCEL);EndCard();
}
void DrawPendingOrders()
{
   bool title=false,found=false;
   for(int i=0;i<OrdersTotal();i++){
      ulong ticket=OrderGetTicket(i);if(ticket==0)continue;
      ENUM_ORDER_TYPE type=(ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE);
      if(type!=ORDER_TYPE_BUY_LIMIT&&type!=ORDER_TYPE_SELL_LIMIT&&type!=ORDER_TYPE_BUY_STOP&&type!=ORDER_TYPE_SELL_STOP&&type!=ORDER_TYPE_BUY_STOP_LIMIT&&type!=ORDER_TYPE_SELL_STOP_LIMIT)continue;
      if(!title){TitleRow("pendingTitle","Account pending orders");title=true;}
      bool selected=g_selected_pending==ticket;if(selected)found=true;
      string text="#"+U(ticket)+" | "+OrderGetString(ORDER_SYMBOL)+" | "+EnumToString(type)+" | "+N(OrderGetDouble(ORDER_VOLUME_CURRENT),3)+" lot";
      Button("pending:"+U(ticket),text,g_x+18,g_cy,g_width-36,32,selected?C_ACCENT:C_CARD,C_TEXT);g_cy+=38;
      if(selected)DrawSelectedPending(ticket);
      else WideButton("cancelOrder:"+U(ticket),"Cancel pending order #"+U(ticket),C_CARD);
   }
   if(!found)g_selected_pending=0;
}
void DrawSelectedPosition()
{
   if(!PositionSelectByTicket(g_selected)){TextRow("selectPosition","Select a position to manage",C_MUTED);return;}
   string s=PositionGetString(POSITION_SYMBOL);int digits=(int)SymbolInfoInteger(s,SYMBOL_DIGITS);int mode=0;
   for(int i=0;i<ArraySize(g_positions);i++)if(g_positions[i].ticket==g_selected)mode=(int)Saved("p."+U(g_positions[i].id)+".mode",g_positions[i].mode);
   BeginCard("selectedTitle","Manage position "+U(g_selected));
   TextRow("selectedPrices","Entry "+N(PositionGetDouble(POSITION_PRICE_OPEN),digits)+" | SL "+N(PositionGetDouble(POSITION_SL),digits)+" | TP "+N(PositionGetDouble(POSITION_TP),digits),C_MUTED);
   if(g_management_selected!=g_selected){g_management_selected=g_selected;g_pending_mode=mode;g_pending_tf=TfIndex(cfg.trail_tf);g_pending_buffer=Saved("p."+U((ulong)PositionGetInteger(POSITION_IDENTIFIER))+".buffer",DefaultStopBufferPoints(s));for(int i=0;i<ArraySize(g_positions);i++)if(g_positions[i].ticket==g_selected){g_pending_tf=TfIndex(g_positions[i].management_tf);g_pending_buffer=Saved("p."+U(g_positions[i].id)+".buffer",g_positions[i].management_buffer);}}
   Drop("positionmode","Stop management","Fixed|R-step|ATR trailing|Swing trailing",g_pending_mode);
   if(g_pending_mode==2||g_pending_mode==3)Drop("positiontf","Management timeframe for this position","M1|M5|M15|M30|H1|H4|D1|W1",g_pending_tf);
   Field("positionBuffer","Stop buffer (points)",N(g_pending_buffer,1));
   WideButton("applyManagement","Apply stop management",C_ACCENT);
   for(int i=0;i<ArraySize(g_positions);i++)if(g_positions[i].ticket==g_selected){
      string names[4]={"Fixed","R-step","ATR","Swing"};int m=MathMax(0,MathMin(3,g_positions[i].mode));
      TextRow("managementSaved","Recorded: "+names[m]+" | "+TfName(g_positions[i].management_tf),C_GREEN);
      if(m==2)TextRow("managementATR","ATR "+(string)g_positions[i].management_atr_period+" × "+N(g_positions[i].management_atr_mult),C_MUTED);
      WrapRow("managementStatus",m==0?"Stop remains fixed":(g_positions[i].management_status==""?"Settings recorded; waiting for activation conditions":g_positions[i].management_status),C_MUTED);
   }
   WideButton("breakEven","Break-even with cost coverage",C_ACCENT);
   WrapRow("modeInfo","Confirm to apply the model and timeframe to this position; stops are never loosened",C_MUTED);
   TextRow("exitTitle","Exit alert - closed M5 candle",C_ACCENT);
   WideButton("captureContext","Capture current context for manual position");
   WideButton("positionShot","Position screenshot");
   WideButton("closePosition","Close selected position",C_RED);EndCard();
}
void DrawOpenPositions()
{
   TitleRow("positionsTitle","Account open positions");
   if(PositionsTotal()==0)TextRow("noPositions","No open positions",C_MUTED);
   bool found=false;
   for(int i=0;i<PositionsTotal();i++) {
      ulong ticket=PositionGetTicket(i);if(ticket==0)continue;
      string text=PositionGetString(POSITION_SYMBOL)+" | "+(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY?"BUY":"SELL")+" "+N(PositionGetDouble(POSITION_VOLUME),3)+" | "+Cash(PositionGetDouble(POSITION_PROFIT));
      Button("position:"+U(ticket),text,g_x+18,g_cy,g_width-36,32,g_selected==ticket?C_ACCENT:C_CARD,g_selected==ticket?C_BG:C_TEXT);g_cy+=38;
      if(g_selected==ticket){found=true;DrawSelectedPosition();}
   }
   if(!found)TextRow("selectPosition","Select a position to manage",C_MUTED);
   WideButton("closeAll","Close all open account positions",C_RED);
   WideButton("closeSymbol","Close all positions for this symbol - "+_Symbol,C_ORANGE);
   if(StringLen(g_bulk_status)>0)WrapRow("bulkStatus",g_bulk_status,C_MUTED);
   DrawPendingOrders();
}
void DrawRisk()
{
   int w=(g_width-36-2*UI_GAP)/3;
   Button("riskTab:2","Quick order",g_x+18+(IsRTL()?2:0)*(w+UI_GAP),g_cy,w,32,g_risk_tab==2?SettingsActive():SettingsIdle(),C_TEXT);
   Button("riskTab:0","New order",g_x+18+w+UI_GAP,g_cy,w,32,g_risk_tab==0?SettingsActive():SettingsIdle(),C_TEXT);
   Button("riskTab:1","Positions",g_x+18+(IsRTL()?0:2)*(w+UI_GAP),g_cy,w,32,g_risk_tab==1?SettingsActive():SettingsIdle(),C_TEXT);g_cy+=40;
   if(g_risk_tab==2)DrawQuick();else if(g_risk_tab==0)DrawNewOrder();else DrawOpenPositions();
}
void DrawNews()
{
   TitleRow("sessionsTitle","Market sessions");
   string names[4]={"Sydney","Tokyo","London","New York"};color colors[4]={C_ACCENT,clrMediumPurple,C_GREEN,C_ORANGE};
   int x=g_x+22,w=g_width-145;
   color sessionTrack=SettingsBlend(C_CARD,C'0,0,0',0.56);
   color sessionEdge=SettingsBlend(C_EDGE,C_MUTED,0.74);
   MqlDateTime dt;TimeToStruct(TimeGMT(),dt);double utc=dt.hour+dt.min/60.0;
   for(int i=0;i<4;i++){
      int start,end;SessionHours(i,start,end);bool active=start<end?(utc>=start&&utc<end):(utc>=start||utc<end);
      Label("sessName"+(string)i,names[i]+(active?" ●":""),g_x+g_width-120,g_cy,95,active?colors[i]:C_MUTED);
      Rect("sessBg"+(string)i,x,g_cy+8,w,9,sessionTrack,sessionEdge);
      for(int hour=0;hour<24;hour++){double local=hour+cfg.news_utc_hours;while(local>=24)local-=24;while(local<0)local+=24;bool inside=start<end?(hour>=start&&hour<end):(hour>=start||hour<end);if(inside)Rect("sess"+(string)i+"_"+(string)hour,x+(int)(local*w/24.0),g_cy+8,MathMax(2,w/24),9,colors[i],colors[i]);}
      double localNow=utc+cfg.news_utc_hours;while(localNow>=24)localNow-=24;while(localNow<0)localNow+=24;Rect("now"+(string)i,x+(int)(localNow*w/24),g_cy+3,2,20,C_TEXT,C_TEXT);g_cy+=30;
   }
   TextRow("sessionActive","Active: "+ActiveSessions(),C_MUTED);
   TitleRow("newsTitle","Forex Factory economic calendar");
   Drop("impact","Impact filter","High only|High and medium",cfg.news_high_only?0:1);
   Check("newsSymbol","Only currencies for the current symbol",cfg.news_symbol_only);
   datetime localday=DayStart(TimeGMT()+(int)(cfg.news_utc_hours*3600))+g_news_day*86400;
   MqlDateTime d;TimeToStruct(localday,d);
   Rect("dateCard",g_x+18,g_cy,g_width-40,44,C_CARD,C_CARD);
   Button("newsDay:-1","",g_x+24,g_cy+7,32,29,C_BG,C_TEXT);Button("newsDay:1","",g_x+g_width-58,g_cy+7,32,29,C_BG,C_TEXT);
   Label("newsToday",NewsDayCaption(g_news_day),g_x+g_width-155,g_cy+9,80,C_MUTED);
   Label("newsDateTitle",StringFormat("%04d-%02d-%02d",d.year,d.mon,d.day),g_x+80,g_cy+9,g_width-245,C_TEXT,FontSize(),false);UISetS(UI_PREFIX+"newsDateTitle",OBJPROP_FONT,"Tahoma");g_cy+=53;
   if(g_news_updated>0)TextRow("newsUpdated","Last download: "+TimeToString(g_news_updated+(int)(cfg.news_utc_hours*3600)),TimeGMT()-g_news_updated>7200?C_ORANGE:C_MUTED);
   TextRow("newsState",g_news_status,ArraySize(g_news)>0?C_MUTED:C_ORANGE);
   if(g_news_permission){
      WrapRow("newsPermission","News connection is not permitted in MetaTrader. Add this address to the allowlist:",C_ORANGE);
      Label("newsDomain","https://nfs.faireconomy.media",g_x+24,g_cy,g_width-52,C_TEXT,11,false);UISetS(UI_PREFIX+"newsDomain",OBJPROP_FONT,"Tahoma");g_cy+=30;
      WrapRow("newsSteps","Tools > Options > Expert Advisors: enable Allow WebRequest and add the address above.",C_MUTED);
   }
   WideButton("newsRefresh",g_news_requested?"Queued for download...":"Refresh news and actuals",C_ACCENT);
   TextRow("newsActualStatus",g_actual_status==""?"Actual: refresh to check the result":g_actual_status,C_MUTED);
   TextRow("newsActualTime",g_actual_checked>0?"Last Actual check: "+TimeToString(g_actual_checked+(int)(cfg.news_utc_hours*3600),TIME_DATE|TIME_SECONDS):"Actual: not checked yet",C_MUTED);
   datetime utcstart=localday-(int)(cfg.news_utc_hours*3600),utcend=utcstart+86400;
   bool covered=g_news_coverage_start>0&&utcstart>=g_news_coverage_start&&utcend<=g_news_coverage_end;
   EndAllCards();int shown=0;
   for(int i=0;i<ArraySize(g_news);i++){
      NewsEvent e=g_news[i];if(e.utc<utcstart||e.utc>=utcend||!NewsCurrency(e.currency)||!NewsImpact(e.impact))continue;
      color impact=e.impact=="High"?C_RED:C_ORANGE;
      int yy=g_cy;NewsCard(g_x+18,yy,g_width-40,209,C_CARD,C_EDGE);
      if(IntersectsViewport(yy,209)){
         NewsCard(g_x+g_width-32,yy+17,4,173,impact,impact,2);
         Label("newsTime"+(string)i,TimeToString(e.utc+(int)(cfg.news_utc_hours*3600),TIME_MINUTES)+"  |  "+e.currency,g_x+34,yy+10,g_width-84,impact,FontSize()+1);
         Label("newsEvent"+(string)i,e.title,g_x+34,yy+37,g_width-84,C_TEXT,FontSize());
         DrawCountdown("newsCountdown"+(string)i,(int)(e.utc-TimeGMT()),yy+64);
         string actual=NewsNumberText(e.actual),forecast=NewsNumberText(e.forecast),previous=NewsNumberText(e.previous);
         Label("newsValues"+(string)i,"Actual: "+actual+"   Forecast: "+forecast+"   Previous: "+previous,g_x+34,yy+91,g_width-84,C_TEXT,10,false,"Tahoma");
         Label("newsEffectTitle"+(string)i,"Usual Effect",g_x+34,yy+116,g_width-84,C_ACCENT,9,false,"Tahoma");
         string effect=StringLen(e.effect)==0?"Not in verified Forex Factory reference":e.effect;
         Label("newsEffect"+(string)i,effect,g_x+34,yy+137,g_width-84,C_TEXT,9,false,"Tahoma");
         UISetS(UI_PREFIX+"newsEffect"+(string)i,OBJPROP_TOOLTIP,StringLen(e.effect_source)>0?e.effect_source:effect);
         string comparison=NewsActualComparison(e.actual,e.forecast,e.effect,e.currency);
         Label("newsComparison"+(string)i,comparison,g_x+34,yy+158,g_width-84,C_MUTED,9,false,"Tahoma");
         Label("newsActualSource"+(string)i,e.actual!=""?"Actual source: "+e.actual_source:"Actual: "+(e.actual_status==""?(e.utc>TimeGMT()?"Not released":"Awaiting source check"):e.actual_status),g_x+34,yy+180,g_width-84,C_MUTED,8,false,"Tahoma");
      }g_cy+=219;shown++;
   }

   if(shown==0)WrapRow("noNews",covered?"No events for this day with the current filter":"This day is not downloaded or is outside weekly coverage",C_MUTED);
   if(!covered)WrapRow("coverage","The feed covers one week; missing data does not mean no news",C_ORANGE);
}
void DrawJournal()
{
   TitleRow("journalTitle","Alireza trade journal");
   WrapRow("journalIntro","Trades are read from account history. Entry context is captured when an order is submitted.",C_MUTED);
   Field("reportFrom","Report start date",g_report_from);
   Field("reportTo","Report end date",g_report_end_today?TimeToString(DayStart(TimeCurrent()),TIME_DATE):g_report_to);
   Check("reportToday","Always end the report today",g_report_end_today);
   WideButton("exportReport","Generate HTML and CSV report",C_ACCENT);
   WideButton("openReportFolder","Open report folder");
   ReadOnlyPath("reportPath","Last report path",LastReportFullPath());
   TitleRow("journalPhotoSection","Screenshot and notes");
   DrawPhotoChoice();
   WideButton("journalShot","Screenshot and note");
   if(g_shot_last!=""){
      WrapRow("lastPhoto","Last screenshot: "+g_shot_last,C_MUTED);
      if(g_selected>0)WideButton("linkLastPhoto","Link screenshot to position");
   }
   if(g_shot_feedback!="")WrapRow("journalShotFeedback",g_shot_feedback,C_MUTED);
   int shownphotos=0;string seenphotos="|";
   for(int i=ArraySize(g_photos)-1;i>=0&&shownphotos<8;i--)if(StringFind(seenphotos,"|"+g_photos[i].shot+"|")<0){
      WrapRow("photo"+(string)shownphotos++,PhotoID(g_photos[i].shot)+" | "+(g_photos[i].position>0?"Position "+U(g_photos[i].position):(g_photos[i].order>0?"Order "+U(g_photos[i].order):"Unlinked")),C_MUTED);seenphotos+=g_photos[i].shot+"|";
   }
   WrapRow("journalPath","Output: MetaTrader > File > Open Shared Data Folder > Files > AlirezaPublic",C_MUTED);
   WrapRow("accountFolder","Account folder: "+g_root,C_MUTED);
   TitleRow("recentTitle","Latest account deals");
   if(!HistorySelect(TimeCurrent()-30*86400,TimeCurrent()))return;
   int shown=0;
   for(int i=HistoryDealsTotal()-1;i>=0&&shown<15;i--) {
      ulong d=HistoryDealGetTicket(i);long ty=HistoryDealGetInteger(d,DEAL_TYPE);if(ty!=DEAL_TYPE_BUY&&ty!=DEAL_TYPE_SELL)continue;
      double net=HistoryDealGetDouble(d,DEAL_PROFIT)+HistoryDealGetDouble(d,DEAL_COMMISSION)+HistoryDealGetDouble(d,DEAL_SWAP)+HistoryDealGetDouble(d,DEAL_FEE);
      TextRow("deal"+(string)shown,HistoryDealGetString(d,DEAL_SYMBOL)+" | "+TimeToString((datetime)HistoryDealGetInteger(d,DEAL_TIME),TIME_DATE|TIME_MINUTES)+" | "+Cash(net),net>=0?C_GREEN:C_RED);shown++;
   }
}
void DrawSettings()
{
   string pages[4]={"General","Stop management","Checklist","Trading tools"};
   int columns=2,w=(g_width-36-UI_GAP*(columns-1))/columns;
   for(int i=0;i<4;i++)Button("settingsPage:"+(string)i,pages[i],g_x+18+(IsRTL()?columns-1-i%columns:i%columns)*(w+UI_GAP),g_cy+(i/columns)*38,w,31,g_settings==i?SettingsActive():SettingsIdle(),g_settings==i?ButtonInk(SettingsActive()):C_TEXT);
   g_cy+=38*(4/columns)+2;
   if(g_settings==0) {
      TitleRow("generalTitle","General settings");
      Drop("language","Language",LANGUAGE_CHOICES,g_language);
      Drop("theme","Color theme","Navy and teal|Charcoal and blue|Navy and gold|Light and green|Teal and gold|Light gray and blue|Black and copper|Classic blue|Sand|Gray",cfg.theme);
      Drop("panelFont","Font",PANEL_FONT_CHOICES,g_panel_font<0?0:g_panel_font);
      if(panel_font_status!="")WrapRow("fontStatus",panel_font_status,C_ORANGE);
      Field("shotFolder","Extra screenshot folder",g_shot_extra);
      WrapRow("photoFolderHelp","Subfolder inside Common Files for an additional screenshot copy.",C_MUTED);
      Edit("shotPath",PhotoFolderFull(),g_x+18,g_cy,g_width-40,32);UISetI(UI_PREFIX+"edit:shotPath",OBJPROP_READONLY,true);g_cy+=39;
      SettingsNumber("fontSize","Font size",FontSize(),1,PANEL_FONT_MIN,PANEL_FONT_MAX,0,true);
      SettingsNumber("scoreThreshold","Completion reminder threshold",cfg.score_threshold,1,0,100,2,false);SettingsNumber("goldLimit","Gold-volume reminder (lots)",cfg.gold_lots,MathMax(0.001,SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP)),0,DBL_MAX,3,false);
      SettingsNumber("countWarning","Entry-count reminder (0 = off)",cfg.daily_entry_warning,1,0,1000,0,true);
      SettingsNumber("pipSize","Pip size (0 = automatic)",g_pip_size,_Point,0,DBL_MAX,MathMax(5,_Digits),false);
      SettingsNumber("fee","Estimated exit fee / lot",cfg.close_fee_per_lot,0.1,0,DBL_MAX,2,false);SettingsNumber("beBuffer","Break-even buffer (points)",cfg.be_buffer,1,0,DBL_MAX,2,false);
      TitleRow("stagedSettings","Stage allocations - each group must total 100%");
      SettingsNumber("stage20","Two stages - allocation 1 (%)",cfg.stage_w2[0],1,0,100,2,false);SettingsNumber("stage21","Two stages - allocation 2 (%)",cfg.stage_w2[1],1,0,100,2,false);
      for(int i=0;i<3;i++)SettingsNumber("stage3"+(string)i,"Three stages - allocation "+(string)(i+1)+" (%)",cfg.stage_w3[i],1,0,100,2);
      SettingsNumber("stageGap","Stage distance (price)",cfg.stage_gap,_Point,0,DBL_MAX,MathMax(5,_Digits),false);
      WrapRow("stageUnits","Zero distance: gold 5 price units, FX 50 pips. Risk is split across stages.",C_MUTED);
      SettingsNumber("beCash","Break-even margin (account currency)",cfg.be_cash,0.1,0,DBL_MAX,2,false);
      SettingsNumber("swingGeneral","Stop buffer (points)",cfg.swing_buffer,1,0,DBL_MAX,2,false);
      WrapRow("bufferUnits","Zero buffer: gold 0.20 price units, FX 2 pips. Break-even is an estimate.",C_MUTED);
      TitleRow("rsiSettingsTitle","RSI exit-alert settings");
      SettingsNumber("rsiPeriod","RSI period",cfg.rsi_period,1,2,200,0,true);SettingsNumber("rsiMA","RSI moving-average period",cfg.rsi_ma,1,2,200,0,true);
      Check("rsiAlert","RSI reverse-cross alert - M5",cfg.rsi_alert);
      Check("autoShot","Automatic entry and exit screenshots - M5",cfg.auto_shot);
      SettingsNumber("utc","UTC offset (hours)",cfg.news_utc_hours,0.5,-12,14,2,false);
      SettingsNumber("newsBefore","News alert (minutes)",cfg.news_before_minutes,1,0,1440,0,true);Check("newsAlert","News alerts enabled",cfg.news_alert);
      WrapRow("guardInfo","Daily net includes today's closed results and open account P/L; zero disables the threshold",C_MUTED);
   }
   if(g_settings==1) {
      TitleRow("trailingTitle","Stop-management settings");
      Drop("trailTF","ATR and swing timeframe","M1|M5|M15|M30|H1|H4|D1|W1",TfIndex(cfg.trail_tf));
      SettingsNumber("atrPeriod","ATR period",cfg.atr_period,1,2,500,0,true);SettingsNumber("atrMult","ATR multiplier",cfg.atr_mult,0.1,0.00000001,DBL_MAX,2,false);
      SettingsNumber("trailStart","Trailing start (R)",cfg.trail_start_r,0.1,0,DBL_MAX,2,false);
      SettingsNumber("step","Trailing step (R)",cfg.step_r,0.1,0.00000001,DBL_MAX,2,false);SettingsNumber("distance","Trailing distance (R)",cfg.distance_r,0.1,0.00000001,DBL_MAX,2,false);
      SettingsNumber("pivotLeft","Bars before swing",cfg.pivot_left,1,1,20,0,true);SettingsNumber("pivotRight","Bars after swing",cfg.pivot_right,1,1,20,0,true);
      SettingsNumber("swingBuffer","Swing buffer (points)",cfg.swing_buffer,1,0,DBL_MAX,2,false);
      Check("newBar","Update ATR and swing trailing on a new candle",cfg.trail_newbar);
      WrapRow("unknownR","Without recoverable initial risk, manually enabled ATR and swing management wait for profit; R-step remains unavailable",C_MUTED);
   }
   if(g_settings==2){TitleRow("checklistSettings","Checklist settings");
 WrapRow("checklistHelp","Type your own rules. Blank conditions are excluded from the completion score. Editing a rule clears its previous check.",C_MUTED);
 for(int i=0;i<7;i++)Field("condition"+(string)i,"Condition "+(string)(i+1),g_check_labels[i]);
 TitleRow("marketSettings","Market context labels");for(int f=0;f<3;f++)Field("marketLabel"+(string)f,"Context field "+(string)(f+1),g_market_labels[f]);
 WrapRow("contextSettingsHelp","Each field is recorded separately for H1, H4 and D1 as bullish, bearish or neutral. These observations are manual.",C_MUTED);}
   if(g_settings==3) {
      TitleRow("toolSettings","Trading-tool settings");
      for(int i=0;i<ArraySize(tool_periods);i++)SettingsNumber("emaPeriod"+(string)i,"EMA "+(string)(i+1),tool_periods[i],1,2,2000,0,true);
      string kinds[6]={"FVG BUY","FVG SELL","IFVG BUY","IFVG SELL","Order Block BUY","Order Block SELL"};
      for(int i=0;i<6;i++)Drop("zoneColor"+(string)i,kinds[i],"Green|Red|Blue|Orange|Purple|Teal|Yellow|Gray",zone_color_choice[i]);
   }
   WideButton("settingsClose","Save and return",C_ACCENT);
}
void Render()
{
   if(g_rendering||g_editing!="")return;g_rendering=true;ulong started=GetMicrosecondCount();g_ui_dirty=false;g_clip=false;
   if(ui_chart_w<=0||ui_chart_h<=0)UIChartSize();
   UpdateUIScale();int chartw=ui_chart_w,charth=ui_chart_h;
   g_width=MathMax(380,MathMin(570,chartw-24));g_height=MathMax(280,(int)((charth-20)/ui_scale));g_x=MathMax(8,chartw-g_width-12);g_y=10;
   if(!SurfaceBegin()){g_rendering=false;Dirty();return;}
   ArrayResize(setting_numbers,0);
   Rect("panel",g_x,g_y,g_width,g_collapsed?132:g_height,C_BG,C_EDGE);
   Label("name","Alireza",g_x+260,g_y+8,g_width-281,C_TEXT,FontSize()+1);
   Label("version",APP_VERSION,g_x+20,g_y+16,75,C_MUTED,FontSize()-2,false);
   Button("collapse",g_collapsed?"+":"−",g_x+86,g_y+10,28,27,C_CARD,C_TEXT);
   Button("settings","Settings",g_x+126,g_y+10,110,30,C_CARD,C_ACCENT);
   int cardy=g_y+48;Rect("dailyCard",g_x+14,cardy,g_width-28,68,C_CARD,C_EDGE);
   Label("dailyNet","Today's net: "+Cash(g_daily_net)+" | Entries: "+(string)g_today_entries+" | Open: "+(string)PositionsTotal(),g_x+25,cardy+8,g_width-50,g_daily_net>=0?C_GREEN:C_RED);
   Label("dailyLimit",g_day_locked?"Daily-loss threshold reached - acknowledge new entries":(cfg.daily_limit>0?"Daily loss: "+Cash(cfg.daily_limit)+" | Risk: "+N(cfg.risk_value)+(cfg.risk_mode==0?"%":"") :"Daily-loss threshold disabled"),g_x+25,cardy+37,g_width-50,g_day_locked?C_RED:C_MUTED,FontSize()-1);
   if(!g_collapsed){
      string tabs[5]={"Checklist","Trading","News","Journal","Trading tools"};int columns=5,w=(g_width-28-4*UI_GAP)/5;
      uint textWidth=0,textHeight=0;TextSetFont(PanelFont(),-FontSize()*10);
      for(int i=0;i<5;i++){TextGetSize(LocalizeText(tabs[i]),textWidth,textHeight);if((int)textWidth>w-20)columns=3;}
      int rows=columns==5?1:2;w=(g_width-28-UI_GAP*(columns-1))/columns;
      for(int i=0;i<5;i++)Button("tab:"+(string)i,tabs[i],g_x+14+(IsRTL()?columns-1-i%columns:i%columns)*(w+UI_GAP),g_y+126+(i/columns)*41,w,34,g_settings<0&&g_tab==i?C_ACCENT:C_CARD,g_settings<0&&g_tab==i?C_BG:C_TEXT);
      g_top=g_y+132+rows*41;g_bottom=g_y+g_height-96;g_cy=g_top-g_scroll;g_clip=true;
      if(g_settings>=0)DrawSettings();else if(g_tab==0)DrawChecklist();else if(g_tab==1)DrawRisk();else if(g_tab==2)DrawNews();else if(g_tab==3)DrawJournal();else DrawTools();
      EndAllCards();g_content_max=MathMax(0,g_cy+g_scroll-g_bottom+8);
      if(g_scroll>g_content_max){g_scroll=g_content_max;g_ui_dirty=true;}
      g_clip=false;Rect("footer",g_x+14,g_bottom+5,g_width-28,81,C_CARD,C_CARD);
      double score=Score();string missing=Missing();color sc=missing!=""?C_ORANGE:(score>=cfg.score_threshold?C_GREEN:C_ORANGE);
      Label("score","Completion "+N(score,1)+" / 100  |  "+(missing!=""?missing:(score>=cfg.score_threshold?"Your checklist is complete":"Review incomplete conditions")),g_x+25,g_bottom+11,g_width-50,sc,FontSize()-1);
      Rect("scoreBg",g_x+26,g_bottom+39,g_width-52,5,C_EDGE,C_EDGE);
      if(score>0)Rect("scoreValue",g_x+26,g_bottom+39,(int)((g_width-52)*MathMin(100,score)/100),5,sc,sc);
      string message=g_pick!=""?"Click the chart to set "+g_pick+" on the chart":g_notice;
      Label("notice",message,g_x+96,g_bottom+54,g_width-121,C_MUTED,FontSize()-2);
      if(g_content_max>0){Button("scrollUp","▲",g_x+23,g_bottom+50,27,26,C_BG,C_TEXT);Button("scrollDown","▼",g_x+55,g_bottom+50,27,26,C_BG,C_TEXT);}
      // Lightweight scrollbar track; mouse wheel and the thumb use the available panel height.
      if(g_content_max>0){int vh=g_bottom-g_top;Rect("track",g_x+g_width-10,g_top,3,vh,C_CARD,C_CARD);int thumb=MathMax(28,(int)((double)vh*vh/(vh+g_content_max)));int offset=(int)((double)g_scroll*(vh-thumb)/MathMax(1,g_content_max));Rect("thumb",g_x+g_width-10,g_top+offset,3,thumb,C_ACCENT,C_ACCENT);}
      Popup();
   }
   SurfaceEnd();g_last_render_ms=(GetMicrosecondCount()-started)/1000.0;g_rendering=false;
   static ulong lastlog=0;if(g_last_render_ms>250&&GetTickCount64()-lastlog>10000){PrintFormat("Alireza UI render %.1f ms; nodes=%d",g_last_render_ms,ArraySize(ui_nodes));lastlog=GetTickCount64();}
}
void ClearEntry(){for(int i=0;i<7;i++)g_entry[i]=false;g_signal_bar=0;}
void Choose(string id,int value)
{
   if(StringFind(id,"ctx_")==0){int tf=(int)StringToInteger(StringSubstr(id,4,1)),field=(int)StringToInteger(StringSubstr(id,6,1));if(tf>=0&&tf<3&&field>=0&&field<3){if(value>=0&&value<=3)g_context[tf][field]=value;}}
   if(id=="language"){SetLanguage(value);g_notice="";g_scroll=0;ui_rebuild_surface=true;}
   if(id=="quickStop")g_quick_atr=value==1;
   if(id=="panelFont"&&value>=0&&value<3){g_panel_font=value;EnsurePanelFont(value);g_scroll=0;MarkSettingsDirty();}
   if(StringFind(id,"zoneColor")==0){int k=(int)StringToInteger(StringSubstr(id,9));if(k>=0&&k<6){zone_color_choice[k]=value;SetSaved("zoneColor"+(string)k,value);for(int t=0;t<tool_slots;t++)for(int j=TK_FVG;j<=TK_BLOCK;j++)tool_layers[j][t].dirty=true;}}
   if(id=="theme"){cfg.theme=value;ApplyTheme(value);MarkSettingsDirty();}
   if(id=="photoPosition"){if(value>=0&&value<ArraySize(g_photo_choices))g_selected=g_photo_choices[value];}
   if(id=="side"){g_direction=value;ClearEntry();ResetPlan();}
   if(id=="order"){ClearPreview();cfg.order_type=value;InvalidateLegs();if(value!=0&&g_entry_price<=0){MqlTick tick;if(SymbolInfoTick(_Symbol,tick))g_entry_price=Price(_Symbol,g_direction==0?tick.ask:tick.bid);}InvalidatePreview();}
   if(id=="riskmode"){cfg.risk_mode=value;cfg.risk_value=value==2?0.01:(value==1?10:1);}
   if(id=="tpmode"){cfg.tp_mode=value;g_preview_frozen_tp=false;InvalidateLegs();}
   if(id=="positionmode")g_pending_mode=value;if(id=="positiontf")g_pending_tf=value;
   if(id=="stages"){cfg.stage_count=value+1;ClearPreview();InvalidateLegs();}
   if(id=="impact")cfg.news_high_only=value==0;if(id=="trailTF")cfg.trail_tf=TfAt(value);
   g_dropdown="";MarkSettingsDirty();
}
void HandleClick(string name)
{
   ulong clickstart=GetMicrosecondCount();g_last_interaction=GetTickCount64();
   if(StringFind(name,UI_PREFIX)!=0)return;string id=StringSubstr(name,StringLen(UI_PREFIX));
   if(StringFind(id,"edit:")==0){g_editing=name;return;}
   if(g_editing!=""){HandleEdit(g_editing);g_editing="";}
   if(StringFind(id,"choice:")==0){string a[];if(StringSplit(id,58,a)==3)Choose(a[1],(int)StringToInteger(a[2]));}
   if(StepSettingNumber(id)){Dirty();Render();return;}
   if(id=="popupUp"||id=="popupDown"){ScrollPopup(id=="popupUp"?-1:1);Dirty();Render();return;}
   if(id=="riskMinus"||id=="riskPlus"){
      double step=RiskStep(),newval=NormalizeDouble(cfg.risk_value+(id=="riskPlus"?step:-step),8);
      if(newval>0&&(cfg.risk_mode!=0||newval<=100)){cfg.risk_value=newval;MarkSettingsDirty();InvalidatePreview();}
   }
   if(id=="quickLotPlus"||id=="quickLotMinus"){double step=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);g_quick_lots=NormalizeDouble(MathMax(SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN),MathMin(SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX),g_quick_lots+(id=="quickLotPlus"?step:-step))),8);}
   if(id=="quickBuy"||id=="quickSell")SendQuickOrder(id=="quickBuy");
   if(id=="quickAck")g_quick_unknown=false;
   if(id=="autoGain"||id=="autoLoss"){
      if(g_rule_closing>0)Notify("Automatic closing is in progress");
      else if(id=="autoGain"){
         close_gain_toggle=!(close_gain_toggle_edited?close_gain_toggle:g_close_gain_on);
         close_gain_toggle_edited=true;
         close_settings_saved=false;
      }else{
         close_loss_toggle=!(close_loss_toggle_edited?close_loss_toggle:g_close_loss_on);
         close_loss_toggle_edited=true;
         close_settings_saved=false;
      }
   }
   if(id=="autoConfirm")ApplyCloseDraft();
   if(id=="sendRemaining")SendPlan(true);
   if(StringFind(id,"tool:")==0)ToolClick(id);
   if(id=="collapse")g_collapsed=!g_collapsed;
   if(id=="settings"){g_settings=g_settings<0?0:-1;g_scroll=0;g_dropdown="";}
   if(id=="settingsClose"){MarkSettingsDirty();g_settings=-1;g_scroll=0;}
   if(StringFind(id,"settingsPage:")==0){g_settings=(int)StringToInteger(StringSubstr(id,13));g_scroll=0;g_dropdown="";}
   if(StringFind(id,"tab:")==0){g_tab=(int)StringToInteger(StringSubstr(id,4));g_scroll=0;g_settings=-1;g_dropdown="";}
   if(StringFind(id,"riskTab:")==0){g_risk_tab=(int)StringToInteger(StringSubstr(id,8));g_scroll=0;}
   if(StringFind(id,"drop:")==0){string key=StringSubstr(id,5);g_dropdown=g_dropdown==key?"":key;ui_popup_key="";}
   if(StringFind(id,"option:")==0){string a[];StringSplit(id,58,a);if(ArraySize(a)==3)Choose(a[1],(int)StringToInteger(a[2]));}
   if(StringFind(id,"context:")==0){int v=(int)StringToInteger(StringSubstr(id,8));g_context_open=g_context_open==v?-1:v;g_dropdown="";}
   if(StringFind(id,"side:")==0){g_direction=(int)StringToInteger(StringSubstr(id,5));ClearEntry();ClearPreview();}
   if(StringFind(id,"mood:")==0){int i=(int)StringToInteger(StringSubstr(id,5));if(i>=0&&i<6)g_mood[i]=!g_mood[i];if(NegativeMood())Notify("Emotion reminders are advisory and recorded; review your risk carefully");}
   if(StringFind(id,"entry:")==0){int i=(int)StringToInteger(StringSubstr(id,6));if(i>=0&&i<7){if(g_check_labels[i]=="")Notify("Define this condition in Settings > Checklist first");else g_entry[i]=!g_entry[i];}}
   if(id=="resetSession"){ClearEntry();for(int t=0;t<3;t++)for(int f=0;f<3;f++)g_context[t][f]=0;for(int m=0;m<6;m++)g_mood[m]=false;g_note="";}
   if(id=="resetChecks")ClearEntry();if(id=="goRisk"){g_tab=1;g_risk_tab=0;g_scroll=0;}
   if(StringFind(id,"pick:")==0){g_pick=StringSubstr(id,5);Notify("Select the desired point on the chart");}
   if(id=="slATR"){double a=ATR(_Symbol,cfg.trail_tf,cfg.atr_period);MqlTick t;if(a>0&&SymbolInfoTick(_Symbol,t)){ApplyOrderBaseStop((g_direction==0?t.ask:t.bid)+(g_direction==0?-1:1)*a*1.5);}else Notify("Insufficient ATR data");}
   if(id=="slSwing"){double p=Swing(_Symbol,PERIOD_M5,g_direction==0);if(p>0){ApplyOrderBaseStop(p);}else Notify("No confirmed swing found in the available data");}
   if(id=="cancelPreview"){ClearPreview();Notify("Preview cleared; submitted orders remain unchanged");}
   if(StringFind(id,"cancelOrder:")==0)CancelPending((ulong)StringToInteger(StringSubstr(id,12)));
   if(id=="resetPlan")ResetPlan();if(id=="preview"){
      if(g_submission==4)Notify("Previous result unknown; check account history first");
      else if(g_sl<=0||g_tp<=0)ResetPlan();else {ArmPlan();InvalidatePreview();UpdatePlanLines();}
   }if(id=="send")SendPlan();
   if(id=="reverseSide"){g_direction=1-g_direction;ClearEntry();ResetPlan();}
   if(StringFind(id,"position:")==0){ulong ticket=(ulong)StringToInteger(StringSubstr(id,9));g_selected=g_selected==ticket?0:ticket;g_selected_pending=0;g_management_selected=0;}
   if(StringFind(id,"pending:")==0){ulong ticket=(ulong)StringToInteger(StringSubstr(id,8));if(OrderSelect(ticket)){g_selected_pending=g_selected_pending==ticket?0:ticket;g_selected=0;}}
   if(id=="closeSymbol")StartBulkClose(_Symbol);
   if(id=="closeAll")CloseAllOpen();if(id=="applyManagement")SetPositionMode(g_pending_mode);
   if(id=="ackUnknown"&&g_submission==4){ClearPreview();g_submission=3;Notify("Unlocked; create a new preview before a new order");}
   if(id=="cancelGroup")CancelPendingGroup();
   if(id=="breakEven")BreakEven();if(id=="captureContext")CaptureCurrentContext();if(id=="closePosition")ClosePosition(g_selected);
   if(id=="saveChecklist"||id=="journalShot"||id=="positionShot"){string shot=RequestScreenshot();RegisterSelectedPhoto(shot,"Checklist capture");Audit("Screenshot and checklist",g_selected,Snapshot()+" | Screenshot="+shot);if(shot!="")Notify(g_shot_feedback+" | Waiting for file save");}
   if(id=="linkLastPhoto"){RegisterSelectedPhoto("shots/"+g_shot_last,"Manual screenshot-to-position link");Notify(g_shot_feedback);}
   if(id=="newsSymbol"){cfg.news_symbol_only=!cfg.news_symbol_only;MarkSettingsDirty();}if(id=="newsAlert"){cfg.news_alert=!cfg.news_alert;MarkSettingsDirty();}
   if(id=="newsRefresh"){g_news_manual=true;g_news_requested=true;RequestActualRefresh();g_news_status="Waiting for news download...";}if(id=="newsToday"||StringFind(id,"newsDay:")==0){g_news_day=id=="newsToday"?0:g_news_day+(int)StringToInteger(StringSubstr(id,8));RequestActualRefresh();}
   if(id=="newsTomorrow")g_news_day=1;if(id=="newsAfter")g_news_day=2;
   if(id=="rsiAlert"){cfg.rsi_alert=!cfg.rsi_alert;MarkSettingsDirty();}if(id=="autoShot"){cfg.auto_shot=!cfg.auto_shot;MarkSettingsDirty();}if(id=="newBar"){cfg.trail_newbar=!cfg.trail_newbar;MarkSettingsDirty();}
   if(id=="openReportFolder")OpenReportFolder();
   if(id=="reportToday"){g_report_end_today=!g_report_end_today;g_report_to=TimeToString(DayStart(TimeCurrent()),TIME_DATE);}
   if(id=="exportReport")ExportReport();if(id=="scrollUp")g_scroll=MathMax(0,g_scroll-180);if(id=="scrollDown")g_scroll=MathMin(g_content_max,g_scroll+180);
   Dirty();Render();g_last_click_ms=(GetMicrosecondCount()-clickstart)/1000.0;PrintFormat("Alireza UI click %s %.1f ms",id,g_last_click_ms);
}
bool ReadNumber(string text,double &v)
{
   text=Trim(text);StringReplace(text,"٫",".");StringReplace(text,"٬","");StringReplace(text,",","");string clean="";int dots=0,digits=0;
   for(int i=0;i<StringLen(text);i++){int c=StringGetCharacter(text,i);if(c>=1776&&c<=1785)c-=1728;if(c>=1632&&c<=1641)c-=1584;if(c>=48&&c<=57){digits++;clean+=ShortToString((ushort)c);}else if(c==46&&++dots<=1)clean+=".";else if(c==45&&i==0)clean+="-";else return false;}
   if(digits==0)return false;v=StringToDouble(clean);return Finite(v);
}
void HandleEdit(string name)
{
   if(StringFind(name,UI_PREFIX+"edit:")!=0)return;string id=StringSubstr(name,StringLen(UI_PREFIX+"edit:")),text=ObjectGetString(0,name,OBJPROP_TEXT);
   if(HandlePublicPreferenceEdit(id,text))return;
   if(id=="reportPath")return;
   if(id=="shotFolder"){SetPhotoFolder(text);return;}if(id=="shotPath")return;
   if(id=="reportTo"){if(StringToTime(text)>0){g_report_to=text;g_report_end_today=false;}else Notify("Invalid report end date");return;}
   if(id=="note"){g_note=text;return;}if(id=="reportFrom"){if(StringToTime(text)>0)g_report_from=text;else Notify("Invalid date");return;}
   if(id=="newsDate"){datetime date=StringToTime(text);if(date>0)g_news_day=(int)((DayStart(date)-DayStart(TimeGMT()+(int)(cfg.news_utc_hours*3600)))/86400);else Notify("Invalid date");return;}
   if(id=="closeGain"||id=="closeLoss"){
      if(g_rule_closing>0){Notify("Automatic closing is in progress");return;}
      if(id=="closeGain"){close_gain_draft=text;close_gain_edited=true;}
      else {close_loss_draft=text;close_loss_edited=true;}
      close_settings_saved=false;
      return;
   }
   double v;
   if(!ReadNumber(text,v)){Notify("Enter a valid number");return;}
   int setting=FindSettingNumber(id);
   if(setting>=0){ApplySettingNumber(setting,v);return;}
   MarkSettingsDirty();
   if(v<0){Notify("Negative values are not allowed");return;}
   if(id=="positionBuffer"){g_pending_buffer=v;return;}
   if(id=="orderBuffer"){if(!ChangeOrderBuffer(v))Notify("Buffer cannot be changed right now");return;}
   if(id=="quickBuffer"){g_quick_buffer=v;SetSaved("quickBuffer."+_Symbol,v);return;}
   if(id=="quickLot"||id=="quickRR"){if(v<=0)Notify("The number must be positive");else if(id=="quickLot")g_quick_lots=v;else g_quick_rr=v;return;}
   if(StringFind(id,"tailBudget")==0){int i=(int)StringToInteger(StringSubstr(id,10));if(cfg.risk_mode==2&&v>0&&g_next_leg>0&&i>=g_next_leg&&i<g_leg_count){double actual=Volume(_Symbol,v);if(MathAbs(actual-v)<1e-8||actual==0)g_leg_budget[i]=v;else Notify("Volume must match the symbol's lot step");}InvalidatePreview();return;}
   if(id=="daily"){cfg.daily_limit=v;SetSaved("daily",v);GlobalVariablesFlush();Audit("Daily-loss threshold changed",0,N(v));}
   if(id=="risk"){if(v>0&&(cfg.risk_mode!=0||v<=100))cfg.risk_value=v;else Notify("Risk must be positive; percentage cannot exceed 100");}
   if(id=="entryPrice")g_entry_price=v;if(id=="sl")g_sl=BufferedStop(_Symbol,g_direction==0,v,g_order_buffer);if(id=="tp")g_tp=v;
   if(id=="slPoints"||id=="tpPoints"){MqlTick t;if(SymbolInfoTick(_Symbol,t)){double e=cfg.order_type==0?(g_direction==0?t.ask:t.bid):g_entry_price;if(id=="slPoints")g_sl=e+(g_direction==0?-1:1)*v*_Point;else g_tp=e+(g_direction==0?1:-1)*v*_Point;}}
   if(g_legs_initialized){if(id=="entryPrice")g_legs[0].entry=g_entry_price;if(id=="sl"||id=="slPoints")g_legs[0].sl=g_sl;if(id=="tp"||id=="tpPoints")g_legs[0].tp=g_tp;if(id=="entryPrice"||id=="sl"||id=="slPoints")RefreshLegReward(0);}
   if(!g_preview_active&&(id=="entryPrice"||id=="sl"||id=="slPoints"||id=="tp"||id=="tpPoints"))InvalidateLegs();
   if(id=="rr"&&v>0){cfg.rr=v;g_preview_frozen_tp=false;InvalidateLegs();}
   if(id=="waveStart")g_wave_start=v;if(id=="waveEnd")g_wave_end=v;

}
#endif
