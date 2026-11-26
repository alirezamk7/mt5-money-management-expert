#ifndef ALIREZA_TRADE_PHOTOS
#define ALIREZA_TRADE_PHOTOS
struct TradePhotoJob { ulong deal; int attempts; };
TradePhotoJob g_trade_photos[];
long g_photo_chart=0;
string g_auto_photo_name="",g_auto_photo_key="";
ulong g_auto_photo_position=0,g_auto_photo_order=0,g_auto_photo_started=0;
int g_auto_photo_stage=0;
string g_auto_photo_symbol="",g_auto_photo_source="";

void QueueTradePhoto(ulong deal)
{
   if(!cfg.auto_shot||deal==0)return;
   for(int i=0;i<ArraySize(g_trade_photos);i++)if(g_trade_photos[i].deal==deal)return;
   int n=ArraySize(g_trade_photos);ArrayResize(g_trade_photos,n+1);
   g_trade_photos[n].deal=deal;g_trade_photos[n].attempts=0;
}
bool PhotoPositionOpen(ulong id)
{
   for(int i=0;i<PositionsTotal();i++)
      if(PositionGetTicket(i)>0&&(ulong)PositionGetInteger(POSITION_IDENTIFIER)==id)return true;
   return false;
}
bool PhotoHistoryClosed(ulong id)
{
   if(!HistorySelectByPosition(id))return false;
   double exposure=0;int deals=0;
   for(int i=0;i<HistoryDealsTotal();i++)
   {
      ulong ticket=HistoryDealGetTicket(i);long type=HistoryDealGetInteger(ticket,DEAL_TYPE);
      if(type!=DEAL_TYPE_BUY&&type!=DEAL_TYPE_SELL)continue;
      exposure+=(type==DEAL_TYPE_BUY?1:-1)*HistoryDealGetDouble(ticket,DEAL_VOLUME);deals++;
   }
   return deals>0&&MathAbs(exposure)<1e-7;
}
void ReleasePhotoChart()
{
   if(g_photo_chart>0)ChartClose(g_photo_chart);
   g_photo_chart=0;g_auto_photo_name="";g_auto_photo_stage=0;
   if(StringLen(g_auto_photo_key)>0)GlobalVariableDel(g_auto_photo_key);
   g_auto_photo_key="";
}
void MarkPhotoPoint(string name,datetime time,double price,bool buy,string caption)
{
   if(time==0||price<=0)return;
   ObjectCreate(g_photo_chart,name,buy?OBJ_ARROW_BUY:OBJ_ARROW_SELL,0,time,price);
   ObjectSetInteger(g_photo_chart,name,OBJPROP_COLOR,buy?clrLimeGreen:clrTomato);
   ObjectSetInteger(g_photo_chart,name,OBJPROP_WIDTH,2);
   ObjectSetString(g_photo_chart,name,OBJPROP_TOOLTIP,caption);
}
bool PreparePhotoChart()
{
   datetime first=0,last=0;double entry_price=0,exit_price=0;bool buy=true;
   if(!HistorySelectByPosition(g_auto_photo_position))return false;
   for(int i=0;i<HistoryDealsTotal();i++)
   {
      ulong deal=HistoryDealGetTicket(i);long en=HistoryDealGetInteger(deal,DEAL_ENTRY);
      datetime time=(datetime)HistoryDealGetInteger(deal,DEAL_TIME);
      long type=HistoryDealGetInteger(deal,DEAL_TYPE);
      if(type!=DEAL_TYPE_BUY&&type!=DEAL_TYPE_SELL)continue;
      if((en==DEAL_ENTRY_IN||en==DEAL_ENTRY_INOUT)&&(first==0||time<first))
      {first=time;entry_price=HistoryDealGetDouble(deal,DEAL_PRICE);buy=type==DEAL_TYPE_BUY;}
      if(en!=DEAL_ENTRY_IN&&time>=last){last=time;exit_price=HistoryDealGetDouble(deal,DEAL_PRICE);}
   }
   if(first==0||entry_price<=0)return false;
   ChartSetInteger(g_photo_chart,CHART_MODE,CHART_CANDLES);
   ChartSetInteger(g_photo_chart,CHART_COLOR_BACKGROUND,C'14,23,35');
   ChartSetInteger(g_photo_chart,CHART_COLOR_FOREGROUND,clrGainsboro);
   ChartSetInteger(g_photo_chart,CHART_COLOR_CANDLE_BULL,clrMediumSeaGreen);
   ChartSetInteger(g_photo_chart,CHART_COLOR_CANDLE_BEAR,clrIndianRed);
   ChartSetInteger(g_photo_chart,CHART_SHOW_GRID,false);
   ChartSetInteger(g_photo_chart,CHART_SHIFT,true);ChartSetInteger(g_photo_chart,CHART_SCALE,3);
   MarkPhotoPoint("entry",first,entry_price,buy,"Entry · "+TimeToString(first,TIME_DATE|TIME_SECONDS)+" · "+N(entry_price,8));
   if(last>0)MarkPhotoPoint("exit",last,exit_price,!buy,"Exit · "+TimeToString(last,TIME_DATE|TIME_SECONDS)+" · "+N(exit_price,8));
   if(first>0&&last>0)
   {
      ObjectCreate(g_photo_chart,"path",OBJ_TREND,0,first,entry_price,last,exit_price);
      ObjectSetInteger(g_photo_chart,"path",OBJPROP_RAY_RIGHT,false);
      ObjectSetInteger(g_photo_chart,"path",OBJPROP_STYLE,STYLE_DOT);
      ObjectSetInteger(g_photo_chart,"path",OBJPROP_COLOR,clrGoldenrod);
   }
   string title=g_auto_photo_symbol+" · M5 · Position "+U(g_auto_photo_position)+" · Broker server time";
   string detail="Entry "+TimeToString(first,TIME_DATE|TIME_SECONDS)+" @ "+N(entry_price,8);
   if(last>0)detail+=" | Exit "+TimeToString(last,TIME_DATE|TIME_SECONDS)+" @ "+N(exit_price,8);
   string lines[2]={title,detail};
   for(int i=0;i<2;i++)
   {
      string key="caption"+(string)i;ObjectCreate(g_photo_chart,key,OBJ_LABEL,0,0,0);
      ObjectSetInteger(g_photo_chart,key,OBJPROP_XDISTANCE,16);
      ObjectSetInteger(g_photo_chart,key,OBJPROP_YDISTANCE,12+22*i);
      ObjectSetInteger(g_photo_chart,key,OBJPROP_COLOR,clrWheat);
      ObjectSetInteger(g_photo_chart,key,OBJPROP_FONTSIZE,10);
      ObjectSetString(g_photo_chart,key,OBJPROP_FONT,"Tahoma");
      ObjectSetString(g_photo_chart,key,OBJPROP_TEXT,lines[i]);
   }
   ChartRedraw(g_photo_chart);
   return true;
}
void TradePhotoTimer()
{
   if(g_photo_chart>0)
   {
      if(GetTickCount64()-g_auto_photo_started>20000)
      {Notify("Automatic screenshot failed; chart data was not ready");ReleasePhotoChart();return;}
      string path="AlirezaPublic\\shots\\"+g_auto_photo_name;
      if(g_auto_photo_stage==2)
      {
         if(FileIsExist(path)&&FileCopy(path,0,g_root+"\\shots\\"+g_auto_photo_name,FILE_COMMON|FILE_REWRITE))
         {
            RegisterPhoto("shots/"+g_auto_photo_name,g_auto_photo_position,0,g_auto_photo_order,g_auto_photo_source,g_auto_photo_symbol);
            PhotoSaved(g_auto_photo_name);ReleasePhotoChart();
         }
         return;
      }
      if(Bars(g_auto_photo_symbol,PERIOD_M5)<20||
         !SeriesInfoInteger(g_auto_photo_symbol,PERIOD_M5,SERIES_SYNCHRONIZED))return;
      if(g_auto_photo_stage==0){if(PreparePhotoChart())g_auto_photo_stage=1;return;}
      if(ChartScreenShot(g_photo_chart,path,1280,800,ALIGN_RIGHT))g_auto_photo_stage=2;
      return;
   }
   if(ArraySize(g_trade_photos)==0||!cfg.auto_shot)return;
   ulong deal=g_trade_photos[0].deal;
   if(!HistoryDealSelect(deal))
   {
      if(++g_trade_photos[0].attempts>10)ArrayRemove(g_trade_photos,0,1);
      return;
   }
   long type=HistoryDealGetInteger(deal,DEAL_TYPE),en=HistoryDealGetInteger(deal,DEAL_ENTRY);
   if(type!=DEAL_TYPE_BUY&&type!=DEAL_TYPE_SELL){ArrayRemove(g_trade_photos,0,1);return;}
   ulong position=(ulong)HistoryDealGetInteger(deal,DEAL_POSITION_ID);
   bool closing=en==DEAL_ENTRY_OUT||en==DEAL_ENTRY_OUT_BY;
   if(closing&&PhotoPositionOpen(position)){ArrayRemove(g_trade_photos,0,1);return;}
   if(closing&&!PhotoHistoryClosed(position))
   {
      if(++g_trade_photos[0].attempts>10)ArrayRemove(g_trade_photos,0,1);
      return;
   }
   string suffix=closing?"out":"in";
   string name="a"+(string)AccountInfoInteger(ACCOUNT_LOGIN)+"p"+U(position)+"_"+suffix+".png";
   if(FileIsExist(g_root+"\\shots\\"+name,FILE_COMMON)){ArrayRemove(g_trade_photos,0,1);return;}
   string key=g_key+".photo."+U(position)+"."+suffix;
   if(!GlobalVariableCheck(key))GlobalVariableSet(key,0);
   double prior=GlobalVariableGet(key),now=(double)TimeLocal();
   if(prior>now||!GlobalVariableSetOnCondition(key,now+30,prior))return;
   string symbol=HistoryDealGetString(deal,DEAL_SYMBOL);
   ulong order=(ulong)HistoryDealGetInteger(deal,DEAL_ORDER);
   long chart=ChartOpen(symbol,PERIOD_M5);
   if(chart==0){GlobalVariableDel(key);ArrayRemove(g_trade_photos,0,1);return;}
   g_auto_photo_key=key;g_auto_photo_name=name;g_auto_photo_position=position;g_auto_photo_symbol=symbol;
   g_auto_photo_order=order;g_auto_photo_source=closing?"Automatic M5 screenshot after exit":"Automatic M5 screenshot at entry";
   g_photo_chart=chart;g_auto_photo_started=GetTickCount64();g_auto_photo_stage=0;
   ArrayRemove(g_trade_photos,0,1);
   ChartSetInteger(0,CHART_BRING_TO_TOP,true);
}
#endif
