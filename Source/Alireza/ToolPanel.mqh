#include "ToolDrawing.mqh"
string tool_names[TK_COUNT]={"Trendlines","EMA","Fibo","POC","Candles","FVG","IFVG","BOS","CHoCH","Order Block","RSI 3-Push DIV","Supply / Demand","Key Levels","Sessions"};
ENUM_TIMEFRAMES warm_tf[21];int warm_handle[21],warm_count=0;
bool ToolSeriesReady(ENUM_TIMEFRAMES tf){
   int i=0;for(;i<warm_count;i++)if(warm_tf[i]==tf)break;
   if(i==warm_count){if(i>=21)return false;warm_handle[i]=iMA(_Symbol,tf,2,0,MODE_SMA,PRICE_CLOSE);if(warm_handle[i]==INVALID_HANDLE)return false;warm_tf[i]=tf;warm_count++;}
   return BarsCalculated(warm_handle[i])>0&&(bool)SeriesInfoInteger(_Symbol,tf,SERIES_SYNCHRONIZED);
}
void ToolOverlayLabel(string name,string caption,int x,int y,color ink)
{
   ObjectCreate(0,name,OBJ_LABEL,0,0,0);ObjectSetInteger(0,name,OBJPROP_CORNER,CORNER_LEFT_LOWER);
   ObjectSetInteger(0,name,OBJPROP_ANCHOR,ANCHOR_LEFT_LOWER);ObjectSetInteger(0,name,OBJPROP_XDISTANCE,x);ObjectSetInteger(0,name,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,name,OBJPROP_COLOR,ink);ObjectSetString(0,name,OBJPROP_FONT,"Tahoma");ObjectSetInteger(0,name,OBJPROP_FONTSIZE,9);
   ObjectSetString(0,name,OBJPROP_TEXT,caption);ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
}
string ToolPersistKey(int k,ENUM_TIMEFRAMES tf){return "ARPublic2."+(string)ChartID()+"."+_Symbol+"."+((string)k)+"."+TfName(tf);}
string EMAChoiceKey(int slot){return ToolPersistKey(TK_EMA,tool_tf[slot])+".p";}
void ReadEMAChoices()
{
   int initial=0;
   for(int j=0;j<ArraySize(tool_periods);j++){
      if(Saved("emaOn"+(string)j,j==0?1:0)>0){initial=j;break;}
   }
   for(int slot=0;slot<tool_slots;slot++){
      string key=EMAChoiceKey(slot);
      double saved=GlobalVariableCheck(key)?GlobalVariableGet(key):initial;
      ema_choice[slot]=(saved>=0&&saved<ArraySize(tool_periods))?(int)saved:initial;
   }
}

void SaveToolPeriods(){
   SetSaved("emaCount",(double)ArraySize(tool_periods));
   for(int i=0;i<ArraySize(tool_periods);i++)SetSaved("emaPeriod"+(string)i,tool_periods[i]);
}
void InitTools()
{
   tool_visible_count=0;tool_slots=0;tool_cursor=0;warm_count=0;
   ArrayResize(tool_periods,0);
   ArrayInitialize(ema_live_created,false);
   ema_selector_slot=-1;
   ema_selector_reveal=false;
   ArrayInitialize(warm_handle,INVALID_HANDLE);
   for(int k=0;k<TK_COUNT;k++)for(int t=0;t<21;t++){
      tool_layers[k][t].objects=0;tool_layers[k][t].bar=0;
      ArrayResize(tool_layers[k][t].types,0);ArrayResize(tool_layers[k][t].captions,0);
   }
   ArrayInitialize(ema_handles,INVALID_HANDLE);ArrayInitialize(profile_handle,INVALID_HANDLE);ObjectsDeleteAll(0,TOOL_PREFIX);
   ENUM_TIMEFRAMES known[]={PERIOD_M1,PERIOD_M2,PERIOD_M3,PERIOD_M4,PERIOD_M5,PERIOD_M6,PERIOD_M10,PERIOD_M12,PERIOD_M15,PERIOD_M20,PERIOD_M30,PERIOD_H1,PERIOD_H2,PERIOD_H3,PERIOD_H4,PERIOD_H6,PERIOD_H8,PERIOD_H12,PERIOD_D1,PERIOD_W1,PERIOD_MN1};
   string items[];string list=","+InpToolTimeframes+",";StringReplace(list," ","");StringToUpper(list);
   tool_slots=ArraySize(known);
   for(int i=0;i<tool_slots;i++){
      tool_tf[i]=known[i];
      if(known[i]==_Period)tool_visible[tool_visible_count++]=i;
      for(int k=0;k<TK_COUNT;k++){tool_layers[k][i].enabled=GlobalVariableCheck(ToolPersistKey(k,known[i]))&&GlobalVariableGet(ToolPersistKey(k,known[i]))>0;tool_layers[k][i].dirty=true;}
   }
   for(int i=0;i<tool_slots&&tool_visible_count<5;i++)if(PeriodSeconds(known[i])>PeriodSeconds(_Period)&&StringFind(list,","+TfName(known[i])+",")>=0)tool_visible[tool_visible_count++]=i;
   if(tool_visible_count==0){tool_visible[0]=0;tool_visible_count=1;}
   for(int i=0;i<6;i++)zone_color_choice[i]=(int)MathMax(0,MathMin(7,Saved("zoneColor"+(string)i,zone_color_choice[i])));
   StringSplit(InpEMAPeriods,',',items);
   for(int i=0;i<ArraySize(items)&&ArraySize(tool_periods)<8;i++){
      int p=(int)StringToInteger(Trim(items[i]));if(p<2||p>2000)continue;bool exists=false;
      for(int j=0;j<ArraySize(tool_periods);j++)if(tool_periods[j]==p)exists=true;
      if(!exists){int j=ArraySize(tool_periods);ArrayResize(tool_periods,j+1);tool_periods[j]=p;}
   }
   if(ArraySize(tool_periods)==0){ArrayResize(tool_periods,1);tool_periods[0]=50;}
   int savedCount=(int)Saved("emaCount",0);
   if(savedCount>0&&savedCount<=8){ArrayResize(tool_periods,savedCount);for(int i=0;i<savedCount;i++)tool_periods[i]=(int)Saved("emaPeriod"+(string)i,20);}
   ReadEMAChoices();
}
void DestroyTools(){for(int t=0;t<21;t++)for(int j=0;j<8;j++)if(ema_handles[t][j]!=INVALID_HANDLE){IndicatorRelease(ema_handles[t][j]);ema_handles[t][j]=INVALID_HANDLE;}for(int i=0;i<warm_count;i++)if(warm_handle[i]!=INVALID_HANDLE)IndicatorRelease(warm_handle[i]);warm_count=0;for(int s=0;s<tool_slots;s++)ReleaseProfile(s);ObjectsDeleteAll(0,TOOL_PREFIX);}
void RemoveLayer(int k,int s)
{
   if(k==TK_FIB||k==TK_TREND)RemoveAnchorObjects(k,s);
   if(k==TK_POC)ReleaseProfile(s);
   if(k==TK_EMA)ClearLiveEMA(s);
   string prefix=ToolKey(k,s);for(int i=0;i<tool_layers[k][s].objects;i++)ObjectDelete(0,prefix+(string)i);
   ArrayResize(tool_layers[k][s].captions,0);tool_layers[k][s].objects=0;tool_layers[k][s].bar=0;
   if(k==TK_TREND){tool_status[s]="";ObjectDelete(0,TOOL_PREFIX+"STATUS"+(string)s);}
}
void ChangeChartTheme(int index)
{
   color backgrounds[]={C'19,23,34',C'251,252,253',C'245,225,184',C'44,46,56'};
   color bulls[]={C'36,166,154',C'8,145,129',C'231,157,57',C'210,212,219'};
   color bears[]={C'239,83,80',C'222,64,82',C'128,128,128',C'219,131,49'};
   if(index<0||index>=4)return;ChartSetInteger(0,CHART_MODE,CHART_CANDLES);
   ChartSetInteger(0,CHART_COLOR_BACKGROUND,backgrounds[index]);ChartSetInteger(0,CHART_COLOR_FOREGROUND,index==0||index==3?clrWhite:clrBlack);
   ChartSetInteger(0,CHART_SHOW_GRID,false);ChartSetInteger(0,CHART_COLOR_CANDLE_BULL,bulls[index]);ChartSetInteger(0,CHART_COLOR_CHART_UP,bulls[index]);
   ChartSetInteger(0,CHART_COLOR_CANDLE_BEAR,bears[index]);ChartSetInteger(0,CHART_COLOR_CHART_DOWN,bears[index]);
   for(int k=0;k<TK_COUNT;k++)for(int s=0;s<tool_slots;s++)tool_layers[k][s].dirty=true;ChartRedraw();
}
void ToolViewport()
{
   static long first=-1,scale=-1;static int width=-1,height=-1;static double low=0,high=0;
   long bar=ChartGetInteger(0,CHART_FIRST_VISIBLE_BAR),zoom=ChartGetInteger(0,CHART_SCALE);
   if(first==bar&&scale==zoom&&width==ui_chart_w&&height==ui_chart_h&&low==g_chart_price_min&&high==g_chart_price_max)return;
   first=bar;scale=zoom;width=ui_chart_w;height=ui_chart_h;low=g_chart_price_min;high=g_chart_price_max;
   for(int k=0;k<TK_COUNT;k++)for(int s=0;s<tool_slots;s++)if(tool_layers[k][s].enabled)tool_layers[k][s].dirty=true;
}
void TickTools()
{
   if(tools_hidden||g_chart_mouse_down||g_bulk_active)return;
   static ulong live_due[TK_COUNT][21];int slots=tool_slots*TK_COUNT;
   for(int j=0;j<slots;j++){
      int index=tool_cursor++%slots,k=index/tool_slots,s=index%tool_slots;if(tool_cursor>=slots)tool_cursor=0;
      if(!tool_layers[k][s].enabled)continue;
      bool sessions=k==TK_SESSION||k==TK_LEVEL;
      ENUM_TIMEFRAMES tf=sessions?PERIOD_M15:tool_tf[s];datetime bar=(datetime)SeriesInfoInteger(_Symbol,tf,SERIES_LASTBAR_DATE);
      if((k==TK_CANDLES||k==TK_FIB)&&GetTickCount64()>=live_due[k][s]){tool_layers[k][s].dirty=true;live_due[k][s]=GetTickCount64()+1500;}
      if(k==TK_POC&&profile_poll[s]&&GetTickCount64()>profile_next[s]){tool_layers[k][s].dirty=true;profile_next[s]=GetTickCount64()+2500;}
      if(bar>0&&!tool_layers[k][s].dirty&&tool_layers[k][s].bar==bar){
         if(k==TK_EMA&&GetTickCount64()>=live_due[k][s]){
            live_due[k][s]=GetTickCount64()+750;
            if(UpdateLiveEMA(s))ChartRedraw();
         }
         continue;
      }
      if(!ToolSeriesReady(tf))return;
      MqlRates r[];int count=230;
      // EMA history uses the closed source candles. The live segment is updated separately.
      if(k==TK_EMA)count=96;
      count=MathMin(count,(int)SeriesInfoInteger(_Symbol,tf,SERIES_BARS_COUNT)-1);
      if(count<1||CopyRates(_Symbol,tf,(k==TK_CANDLES||k==TK_FIB)?0:1,count,r)<(k==TK_CANDLES?1:8))return;
      ArrayResize(tool_layers[k][s].captions,0);
      draw_kind=k;draw_slot=s;draw_count=0;draw_prefix=ToolKey(k,s);
      int n=ArraySize(r),sec=PeriodSeconds(tf);color ink=tool_colors[s%5];
      if(k==TK_TREND){DrawTrend(r,s,sec,ink);if(tool_status[s]!="")ToolOverlayLabel(TOOL_PREFIX+"STATUS"+(string)s,TfName(tf)+"   "+tool_status[s],12,22+s*19,ink);else ObjectDelete(0,TOOL_PREFIX+"STATUS"+(string)s);}
      else if(k==TK_EMA){
         if(!DrawEMA(r,s))return;
         UpdateLiveEMA(s);
         live_due[k][s]=GetTickCount64()+750;
      }
      else if(k==TK_POC||k==TK_FIB)DrawWaveTool(r,k,s,ink);
      else if(k==TK_CANDLES)for(int i=MathMax(0,n-12);i<n;i++){
         datetime mid=r[i].time+sec/2;color c=r[i].close>=r[i].open?clrMediumSeaGreen:clrIndianRed;
         ToolLine(mid,r[i].low,mid,r[i].high,c);ToolBox(r[i].time+sec/8,MathMin(r[i].open,r[i].close),r[i].time+7*sec/8,MathMax(r[i].open,r[i].close),c,false);
      }
      else if(k==TK_BOS||k==TK_CHOCH)DrawStructure(r,k,s);
      else if(k==TK_DIV)DrawDivergence(r,s);
      else if(sessions)DrawSessions(k);else DrawZones(r,k,s);
      for(int i=draw_count;i<tool_layers[k][s].objects;i++)ObjectDelete(0,draw_prefix+(string)i);
      tool_layers[k][s].objects=draw_count;tool_layers[k][s].bar=bar;tool_layers[k][s].dirty=false;
      ChartRedraw();return;
   }
}
void DrawEMASelector(int x,int full)
{
   int slot=ema_selector_slot;
   if(slot<0||slot>=tool_slots||tools_hidden||!tool_layers[TK_EMA][slot].enabled)return;
   int count=ArraySize(tool_periods),columns=MathMin(4,count);
   if(columns==0)return;
   int rows=(count+columns-1)/columns, height=51+rows*41;
   if(ema_selector_reveal){
      ema_selector_reveal=false;
      if(g_bottom-g_top>=height&&g_cy+height>g_bottom){
         g_scroll+=g_cy+height-g_bottom;
         Dirty();
      }
   }
   int y=g_cy;
   NewsCard(x,y,full,height,SettingsBlend(C_CARD,C_BG,0.52),ButtonBorder(C_CARD));
   Label("emaSelectorTitle","EMA · "+TfName(tool_tf[slot]),x+12,y+12,full-162,C_TEXT,FontSize(),false,"Tahoma");
   Button("tool:emaOff","Off",x+full-132,y+8,82,30,C_CARD,C_TEXT);
   Button("tool:emaClose","×",x+full-43,y+8,32,30,C_CARD,C_TEXT);
   int width=(full-24-UI_GAP*(columns-1))/columns;
   for(int j=0;j<count;j++){
      int buttonX=x+12+(j%columns)*(width+UI_GAP),buttonY=y+46+(j/columns)*41;
      Button("tool:emaPeriod:"+(string)j,(string)tool_periods[j],buttonX,buttonY,width,32,j==ema_choice[slot]?C_ACCENT:C_CARD,C_TEXT);
   }
   g_cy+=height+UI_GAP;
}

void DrawTools()
{
   TitleRow("toolTitle","Trading tools");
   int x=g_x+18,full=g_width-40,titlew=94,w=(full-titlew)/tool_visible_count;
   color heading=SettingsBlend(C_ACCENT,C_CARD,0.42);
   for(int k=0;k<=TK_CANDLES;k++){
      Rect("toolNameBox"+(string)k,x,g_cy,titlew-UI_GAP,30,heading,ButtonBorder(heading));
      BoxText("toolName"+(string)k,tool_names[k],x,g_cy,titlew-UI_GAP,30,ButtonInk(heading),FontSize()-1,"Tahoma",3);
      for(int s=0;s<tool_visible_count;s++){int t=tool_visible[s];Button("tool:layer:"+(string)k+":"+(string)t,TfName(tool_tf[t]),x+titlew+s*w,g_cy,w-UI_GAP,30,tool_layers[k][t].enabled?C_ACCENT:C_CARD,C_TEXT);}
      g_cy+=30+UI_GAP;
      if(k==TK_EMA)DrawEMASelector(x,full);

   }
   TitleRow("toolPatternsSection","Structure and zones");
   int half=(full-UI_GAP)/2;
   for(int k=TK_FVG;k<TK_COUNT;k++){
      int col=(k-TK_FVG)%2;
      int current=tool_visible[0];Button("tool:layer:"+(string)k+":"+(string)current,tool_names[k],x+col*(half+UI_GAP),g_cy,half,32,tool_layers[k][current].enabled?C_ACCENT:C_CARD,C_TEXT);
      if(col==1||k==TK_COUNT-1)g_cy+=32+UI_GAP;
   }
   TitleRow("toolActionSection","Tool controls");
   Button("tool:news","FF News",x,g_cy,half,32,C_CARD,C_TEXT);Button("journalShot","Screenshot",x+half+UI_GAP,g_cy,half,32,C_CARD,C_TEXT);g_cy+=39;
   Button("tool:hide",tools_hidden?"Show drawings":"Hide drawings",x,g_cy,half,32,C_CARD,C_TEXT);
   Button("tool:clear","Clear chart tools",x+half+UI_GAP,g_cy,half,32,C_CARD,C_TEXT);g_cy+=38;
   WideButton("tool:autoAnchors","Reset Fibonacci and trendline anchors to automatic");
   TitleRow("chartThemeTitle","Chart colors");string names[]={"Dark","Light","Sand","Gray"};
   for(int i=0;i<4;i++)Button("tool:theme:"+(string)i,names[i],x+i*(full/4),g_cy,full/4-UI_GAP,32,C_CARD,C_TEXT);g_cy+=32+UI_GAP;
}
void ToolClick(string id)
{
   string a[];int n=StringSplit(id,':',a);if(n<2)return;
   if(a[1]=="emaClose"){ema_selector_slot=-1;ema_selector_reveal=false;return;}
   if((a[1]=="emaPeriod"&&n==3)||a[1]=="emaOff"){
      int slot=ema_selector_slot;
      if(slot<0||slot>=tool_slots||!tool_layers[TK_EMA][slot].enabled)return;
      if(a[1]=="emaOff"){
         tool_layers[TK_EMA][slot].enabled=false;
         GlobalVariableSet(ToolPersistKey(TK_EMA,tool_tf[slot]),0);
         RemoveLayer(TK_EMA,slot);
         ema_selector_slot=-1;
         ema_selector_reveal=false;
         return;
      }
      int choice=(int)StringToInteger(a[2]);
      if(choice<0||choice>=ArraySize(tool_periods)||choice==ema_choice[slot])return;
      if(GlobalVariableSet(EMAChoiceKey(slot),choice)==0){Notify("Could not save EMA period");return;}
      ClearLiveEMA(slot);
      ema_choice[slot]=choice;
      tool_layers[TK_EMA][slot].dirty=true;
      tool_cursor=TK_EMA*tool_slots+slot;
      return;
   }
   if(a[1]=="autoAnchors"){ResetManualAnchors();return;}
   if(a[1]=="news"){g_tab=2;g_scroll=0;return;}
   if(a[1]=="theme"&&n==3){ChangeChartTheme((int)StringToInteger(a[2]));return;}
   if(a[1]=="layer"&&n==4){
      int k=(int)StringToInteger(a[2]),s=(int)StringToInteger(a[3]);if(k<0||k>=TK_COUNT||s<0||s>=tool_slots)return;
      tool_layers[k][s].enabled=k==TK_EMA||!tool_layers[k][s].enabled;
      if(k==TK_EMA){
         tools_hidden=false;
         ema_selector_slot=s;
         ema_selector_reveal=true;
      }
      GlobalVariableSet(ToolPersistKey(k,tool_tf[s]),tool_layers[k][s].enabled?1:0);tool_layers[k][s].dirty=true;
      if(!tool_layers[k][s].enabled)RemoveLayer(k,s);
      tool_cursor=k*tool_slots+s;return;
   }
   if(a[1]=="clear"||a[1]=="hide"){
      bool clear=a[1]=="clear";tools_hidden=clear?false:!tools_hidden;
      for(int k=0;k<TK_COUNT;k++)for(int s=0;s<tool_slots;s++){
         if(clear||tools_hidden)RemoveLayer(k,s);if(clear){if(k==TK_FIB||k==TK_TREND)ClearManualAnchor(k,s);tool_layers[k][s].enabled=false;GlobalVariableSet(ToolPersistKey(k,tool_tf[s]),0);}tool_layers[k][s].dirty=true;
      }
      ema_selector_slot=-1;ema_selector_reveal=false;ChartRedraw();
   }
}
bool ToolChartEvent(const int id,const long &l,const double &d,const string &name)
{
   if(StringFind(name,TOOL_PREFIX+"ANCHOR_")==0){
      if(id==CHARTEVENT_OBJECT_DRAG){SaveDraggedAnchor(name);g_chart_mouse_down=false;ChartRedraw();}
      return true;
   }
   return false;
}
