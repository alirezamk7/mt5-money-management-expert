#include "ChartMath.mqh"
#define TOOL_PREFIX "AR019_TOOLS_"
enum ToolKind { TK_TREND,TK_EMA,TK_FIB,TK_POC,TK_CANDLES,TK_FVG,TK_IFVG,TK_BOS,TK_CHOCH,TK_BLOCK,TK_DIV,TK_SUPPLY,TK_LEVEL,TK_SESSION,TK_COUNT };
struct ToolCaption {int x,y,w;};
struct ToolLayer {ToolCaption captions[];bool enabled,dirty;datetime bar;int objects;int types[];};
ToolLayer tool_layers[TK_COUNT][21];
ENUM_TIMEFRAMES tool_tf[21];int tool_visible[5],tool_visible_count=0,tool_slots=0,tool_periods[],tool_cursor=0;
bool tools_hidden=false;
int ema_choice[21],ema_selector_slot=-1;
bool ema_selector_reveal=false;
bool ema_live_created[21];
datetime ema_live_end[21];
double ema_live_value[21];
color tool_colors[5]={clrDarkTurquoise,clrCornflowerBlue,clrOrange,clrMediumSeaGreen,clrOrchid};
string tool_status[21];
color zone_palette[8]={clrMediumSeaGreen,clrIndianRed,clrCornflowerBlue,clrDarkOrange,clrMediumPurple,clrDarkTurquoise,clrGold,clrSlateGray};
int zone_color_choice[6]={0,1,4,3,5,2};
int ema_handles[21][8];
int profile_handle[21];
datetime profile_from[21],profile_until[21];bool profile_poll[21];ulong profile_next[21];
void ReleaseProfile(int slot){
   if(profile_handle[slot]!=INVALID_HANDLE)IndicatorRelease(profile_handle[slot]);
   profile_handle[slot]=INVALID_HANDLE;profile_from[slot]=0;profile_until[slot]=0;profile_poll[slot]=false;
}
void ReadProfile(int slot,MqlRates &bars[],datetime end,double &price,string &source)
{
   int n=ArraySize(bars);datetime start=bars[0].time;
   if(profile_from[slot]!=start||profile_until[slot]!=end){
      ReleaseProfile(slot);profile_from[slot]=start;profile_until[slot]=end;
      long ticks=0,real=0;double low=bars[0].low,high=bars[0].high;bool complete=true;
      for(int i=0;i<n;i++){
         low=MathMin(low,bars[i].low);high=MathMax(high,bars[i].high);
         ticks+=bars[i].tick_volume;real+=bars[i].real_volume;if(bars[i].real_volume<=0)complete=false;
      }
      profile_handle[slot]=iCustom(_Symbol,tool_tf[slot],"::WaveProfile019.ex5",start,end,low,high,ticks,complete?real:0);
      profile_poll[slot]=profile_handle[slot]!=INVALID_HANDLE;
   }
   if(profile_handle[slot]==INVALID_HANDLE||BarsCalculated(profile_handle[slot])<1)return;
   double mode[1],level[1];
   if(CopyBuffer(profile_handle[slot],1,0,1,mode)!=1||mode[0]==EMPTY_VALUE||mode[0]==0)return;
   if(mode[0]<0){profile_poll[slot]=false;return;}
   if(CopyBuffer(profile_handle[slot],0,0,1,level)==1&&level[0]!=EMPTY_VALUE&&level[0]>0){
      price=level[0];source=mode[0]==2?"trade volume":"tick count";profile_poll[slot]=false;
   }
}
string draw_prefix;int draw_count=0,draw_kind=0,draw_slot=0;
string ToolKey(int kind,int slot){return TOOL_PREFIX+(string)kind+"_"+(string)slot+"_";}
#include "ManualTools.mqh"
color ToolBlend(color a,color b,double weight)
{
   int c=0;for(int i=0;i<3;i++){int x=((int)a>>(8*i))&255,y=((int)b>>(8*i))&255;c|=((int)MathRound(x*weight+y*(1-weight)))<<(8*i);}return (color)c;
}
string DrawObject(ENUM_OBJECT type,datetime t1,double p1,datetime t2=0,double p2=0)
{
   int index=draw_count++;string name=draw_prefix+(string)index;
   if(index>=ArraySize(tool_layers[draw_kind][draw_slot].types))ArrayResize(tool_layers[draw_kind][draw_slot].types,index+1,64);
   else if(tool_layers[draw_kind][draw_slot].types[index]!=(int)type)ObjectDelete(0,name);
   tool_layers[draw_kind][draw_slot].types[index]=(int)type;
   ObjectCreate(0,name,type,0,t1,p1,t2,p2);
   ObjectSetInteger(0,name,OBJPROP_BACK,true);ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);return name;
}
void ToolLine(datetime a,double p,datetime b,double q,color ink,ENUM_LINE_STYLE style=STYLE_SOLID,bool ray=false)
{
   string id=DrawObject(OBJ_TREND,a,p,b,q);ObjectSetInteger(0,id,OBJPROP_COLOR,ink);ObjectSetInteger(0,id,OBJPROP_STYLE,style);ObjectSetInteger(0,id,OBJPROP_RAY_RIGHT,ray);
}
bool CaptionSlot(int x,int y,int width)
{
   for(int k=0;k<TK_COUNT;k++)for(int s=0;s<tool_slots;s++){
      int n=ArraySize(tool_layers[k][s].captions);
      for(int i=0;i<n;i++){
         ToolCaption other=tool_layers[k][s].captions[i];
         if(MathAbs(y-other.y)<15&&x<other.x+other.w+3&&other.x<x+width+3)return false;
      }
   }return true;
}
void PositionToolText(datetime &t,double &p,string label)
{
   int x,y;if(!ChartTimePriceToXY(0,0,t,p,x,y)||x<0||x>=ui_chart_w||y<0||y>=ui_chart_h)return;
   int width=7*StringLen(label)+5;
   for(int pass=0;pass<13;pass++){
      int dest=y+((pass%2==1)?-1:1)*((pass+1)/2)*16;
      if(dest<16||dest>ui_chart_h-4||!CaptionSlot(x,dest,width))continue;
      int n=ArraySize(tool_layers[draw_kind][draw_slot].captions);
      ArrayResize(tool_layers[draw_kind][draw_slot].captions,n+1);
      tool_layers[draw_kind][draw_slot].captions[n].x=x;tool_layers[draw_kind][draw_slot].captions[n].y=dest;
      tool_layers[draw_kind][draw_slot].captions[n].w=width;
      if(dest!=y){int window=0;datetime aligned;double price;if(ChartXYToTimePrice(0,x,dest,window,aligned,price)&&window==0)p=price;}
      return;
   }
}
void ToolText(datetime t,double p,string label,color ink)
{
   PositionToolText(t,p,label);
   string id=DrawObject(OBJ_TEXT,t,p);ObjectSetString(0,id,OBJPROP_TEXT,label);ObjectSetString(0,id,OBJPROP_FONT,"Tahoma");ObjectSetInteger(0,id,OBJPROP_FONTSIZE,8);
   ObjectSetInteger(0,id,OBJPROP_COLOR,ink);ObjectSetInteger(0,id,OBJPROP_ANCHOR,ANCHOR_LEFT_LOWER);
}
void ToolBox(datetime a,double low,datetime b,double high,color ink,bool fill=true)
{
   string id=DrawObject(OBJ_RECTANGLE,a,low,b,high);ObjectSetInteger(0,id,OBJPROP_COLOR,ink);ObjectSetInteger(0,id,OBJPROP_FILL,fill);
}
int LastPivot(MqlRates &r[],int before,bool high,int radius=2)
{
   for(int p=MathMin(before,ArraySize(r)-radius-1);p>=radius;p--)if(TAPivot(r,p,radius,high))return p;return -1;
}
bool Wave(MqlRates &r[],int &a,int &b,bool &up)
{
   int h=LastPivot(r,ArraySize(r),true),l=LastPivot(r,ArraySize(r),false);if(h<0||l<0||h==l)return false;
   up=h>l;b=up?h:l;
   int prior=LastPivot(r,b-1,up),nearest=LastPivot(r,b-1,!up);
   if(nearest<0)return false;
   a=nearest;
   int bound=prior>=0?prior:0;
   for(int i=nearest-1;i>bound;i--)if(TAPivot(r,i,2,!up)){
      if(up?r[i].low<r[a].low:r[i].high>r[a].high)a=i;
   }
   return up?r[b].high>r[a].low:r[b].low<r[a].high;
}
void DrawTrend(MqlRates &r[],int slot,int seconds,color ink)
{
   string stat="";int n=ArraySize(r);
   for(int k=0;k<2;k++){
      bool high=k==1;int end=LastPivot(r,n,high),start=-1;
      datetime ta=0,tb=0;double p=0,q=0;
      bool manual=ReadManualAnchor(TK_TREND,slot,k,ta,p,tb,q);
      double tolerance=MathMax(_Point,TAATR(r,n-1,14)*0.10);
      if(!manual&&end>=0){
         q=high?r[end].high:r[end].low;int candidate=LastPivot(r,end-1,high),attempts=0;
         while(candidate>=0&&attempts++<12){
            double first=high?r[candidate].high:r[candidate].low;
            double slope=(q-first)/(double)(r[end].time-r[candidate].time);bool valid=true;
            for(int j=candidate+1;j<n;j++){
               double line=first+slope*(r[j].time-r[candidate].time);
               if(high?r[j].high>line+tolerance:r[j].low<line-tolerance){valid=false;break;}
            }
            if(valid){start=candidate;p=first;break;}
            candidate=LastPivot(r,candidate-1,high);
         }
         if(start>=0){ta=r[start].time;tb=r[end].time;}
      }
      if(ta==0||tb<=ta){ObjectDelete(0,AnchorName(TK_TREND,slot,k));continue;}
      double slope=(q-p)/(double)(tb-ta);int touches=0;bool previous=false;
      for(int j=0;j<n;j++)if(r[j].time>=ta){
         double line=p+slope*(r[j].time-ta);bool hit=MathAbs((high?r[j].high:r[j].low)-line)<=tolerance;
         if(hit&&!previous)touches++;previous=hit;
      }
      string role=high?"RES":"SUP",direction=MathAbs(q-p)<tolerance?"—":(q>p?"↑":"↓");
      DrawAnchor(TK_TREND,slot,k,ta,p,tb,q,ink);ToolText(tb,q,TfName(tool_tf[slot])+" "+role,ink);
      stat+=(stat==""?"":" / ")+role+direction+" ×"+(string)touches;
   }
   tool_status[slot]=stat;
}
bool RecentWave(MqlRates &r[],int &a,int &b,bool &up)
{
   int n=ArraySize(r);
   int high=LastPivot(r,n-4,true),low=LastPivot(r,n-4,false);
   if(high<0||low<0||high==low)return Wave(r,a,b,up);
   up=low>high;a=up?low:high;b=a+1;if(b>=n)return false;
   for(int i=a+2;i<n;i++)if(up?r[i].high>r[b].high:r[i].low<r[b].low)b=i;
   double movement=up?r[b].high-r[a].low:r[a].high-r[b].low;
   if(movement<MathMax(_Point,TAATR(r,n-1,14)*0.5))return Wave(r,a,b,up);
   return true;
}
void DrawWaveTool(MqlRates &r[],int kind,int slot,color ink)
{
   int a,b;bool up;if(kind==TK_FIB){if(!RecentWave(r,a,b,up))return;}else if(!Wave(r,a,b,up))return;
   int n=ArraySize(r);datetime end=r[n-1].time+PeriodSeconds(tool_tf[slot]);string tf=TfName(tool_tf[slot]);
   double start=up?r[a].low:r[a].high,finish=up?r[b].high:r[b].low;
   if(kind==TK_POC){
      MqlRates bars[];ArrayCopy(bars,r,0,a,b-a+1);double profile[];
      string detailSource="~bar";
      // Use complete M1 detail only when its tick volume matches the selected wave.
      // Missing history leaves the original timeframe profile available.
      datetime waveEnd=r[b+1].time;
      if(tool_tf[slot]!=PERIOD_M1&&waveEnd-r[a].time<=300000&&ToolSeriesReady(PERIOD_M1)){
         MqlRates detail[];int got=CopyRates(_Symbol,PERIOD_M1,r[a].time,waveEnd-1,detail);
         long expected=0,found=0;
         for(int i=0;i<ArraySize(bars);i++)expected+=bars[i].tick_volume;
         for(int i=0;i<got;i++)found+=detail[i].tick_volume;
         if(got>0&&expected>0&&found==expected){ArrayCopy(bars,detail);detailSource="~M1 bar";}
      }
      if(TAVolumeProfile(bars,ArraySize(bars),48,profile)){
         string source=detailSource+(profile[4]>0?" real volume":" tick volume");
         ReadProfile(slot,bars,waveEnd,profile[0],source);
         ToolLine(r[a].time,profile[0],end,profile[0],ink,STYLE_DOT);
         ToolText(r[a].time,profile[0],tf+" POC "+source,ink);
      }return;
   }
   datetime first=r[a].time,last=r[b].time;
   ReadManualAnchor(TK_FIB,slot,0,first,start,last,finish);
   if(last<=first)return;
   DrawAnchor(TK_FIB,slot,0,first,start,last,finish,ink);
   double levels[7]={0,.236,.382,.5,.618,.786,1};
   double g1=finish+(start-finish)*.618,g2=finish+(start-finish)*.786;
   ToolBox(last,MathMin(g1,g2),end,MathMax(g1,g2),ToolBlend(ink,(color)ChartGetInteger(0,CHART_COLOR_BACKGROUND),.16));
   ToolText(last,(g1+g2)/2,tf+" Golden Zone",ink);
   for(int i=0;i<7;i++){double v=finish+(start-finish)*levels[i];ToolLine(first,v,end,v,ink,STYLE_DOT);ToolText(first,v,tf+" "+N(levels[i]*100,1)+"%",ink);}
}
string EMALiveName(int slot){return TOOL_PREFIX+"EMA_LIVE_"+(string)slot;}

bool DrawEMA(MqlRates &r[],int slot)
{
   int n=ArraySize(r),j=ema_choice[slot];
   if(n<2||j<0||j>=ArraySize(tool_periods))return false;
   if(ema_handles[slot][j]==INVALID_HANDLE)
      ema_handles[slot][j]=iMA(_Symbol,tool_tf[slot],tool_periods[j],0,MODE_EMA,PRICE_CLOSE);
   int handle=ema_handles[slot][j];
   if(handle==INVALID_HANDLE||BarsCalculated(handle)<n+1)return false;
   double values[];
   if(CopyBuffer(handle,0,1,n,values)!=n||iTime(_Symbol,tool_tf[slot],1)!=r[n-1].time)return false;
   color ink=ToolBlend(tool_colors[slot%5],tool_colors[(slot+j+1)%5],0.55);
   for(int i=MathMax(0,n-96);i<n-1;i++){
      if(values[i]==EMPTY_VALUE||values[i+1]==EMPTY_VALUE)continue;
      ToolLine(r[i].time,values[i],r[i+1].time,values[i+1],ink);
   }
   if(values[n-1]!=EMPTY_VALUE)ToolText(r[n-1].time,values[n-1],TfName(tool_tf[slot])+" EMA "+(string)tool_periods[j],ink);
   return true;
}

bool UpdateLiveEMA(int slot)
{
   int j=ema_choice[slot],handle=ema_handles[slot][j];
   if(handle==INVALID_HANDLE)return false;
   ENUM_TIMEFRAMES source=tool_tf[slot];
   datetime previous=iTime(_Symbol,source,1),sourceNow=iTime(_Symbol,source,0);
   datetime chartNow=iTime(_Symbol,_Period,0);
   if(previous<=0||sourceNow<=previous||chartNow<=0)return false;
   datetime endpoint=chartNow>sourceNow?chartNow:sourceNow;
   double values[];
   if(CopyBuffer(handle,0,0,2,values)!=2||iTime(_Symbol,source,0)!=sourceNow)return false;
   if(values[0]==EMPTY_VALUE||values[1]==EMPTY_VALUE||!Finite(values[0])||!Finite(values[1]))return false;
   if(ema_live_created[slot]&&ema_live_end[slot]==endpoint&&ema_live_value[slot]==values[1])return false;

   string name=EMALiveName(slot);
   if(!ema_live_created[slot]){
      if(!ObjectCreate(0,name,OBJ_TREND,0,previous,values[0],endpoint,values[1]))return false;
      ObjectSetInteger(0,name,OBJPROP_RAY_LEFT,false);
      ObjectSetInteger(0,name,OBJPROP_RAY_RIGHT,false);
      ObjectSetInteger(0,name,OBJPROP_BACK,true);
      ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,name,OBJPROP_COLOR,ToolBlend(tool_colors[slot%5],tool_colors[(slot+j+1)%5],0.55));
      ema_live_created[slot]=true;
   }else{
      ObjectMove(0,name,0,previous,values[0]);
      ObjectMove(0,name,1,endpoint,values[1]);
   }
   ema_live_end[slot]=endpoint;
   ema_live_value[slot]=values[1];
   return true;
}

void ClearLiveEMA(int slot)
{
   if(ema_live_created[slot])ObjectDelete(0,EMALiveName(slot));
   ema_live_created[slot]=false;
}

void DrawZones(MqlRates &r[],int kind,int slot)
{
   TAZone z[];TABreak breaks[];
   if(kind==TK_BLOCK){TAMarketStructure(r,2,breaks);TAOrderBlocks(r,breaks,z);}
   else if(kind==TK_SUPPLY)TASupplyDemand(r,2,z);
   else TAFairGaps(r,kind==TK_IFVG,_Point*.5,z);
   int n=ArraySize(r);color bg=(color)ChartGetInteger(0,CHART_COLOR_BACKGROUND);
   for(int i=MathMax(0,ArraySize(z)-6);i<ArraySize(z);i++){
      int group=kind==TK_FVG?0:(kind==TK_IFVG?2:4);color ink=z[i].broken?clrSlateGray:zone_palette[zone_color_choice[group+(z[i].side>0?0:1)]];
      string status=z[i].broken?"BROKEN":(z[i].touches?"TOUCHED x"+(string)z[i].touches:"FRESH");
      string name=kind==TK_BLOCK?"OB":(kind==TK_SUPPLY?(z[i].side>0?"DEMAND":"SUPPLY"):(kind==TK_IFVG?"IFVG":"FVG"));
      string label=TfName(tool_tf[slot])+" "+name+(z[i].side>0?" BUY":" SELL")+" | "+status;
      if(kind==TK_BLOCK)label+=" | "+StringSubstr("ABC",z[i].grade,1)+(z[i].combined?" | COMBINED":"");
      ToolBox(r[z[i].born].time,z[i].low,r[n-1].time+PeriodSeconds(tool_tf[slot]),z[i].high,ToolBlend(ink,bg,z[i].broken?.12:.22));
      ToolText(r[z[i].confirmed].time,z[i].high,label,ink);
   }
}
void DrawStructure(MqlRates &r[],int kind,int slot)
{
   TABreak b[];TAMarketStructure(r,2,b);int drawn=0;
   for(int i=ArraySize(b)-1;i>=0&&drawn<9;i--){
      if(b[i].change!=(kind==TK_CHOCH))continue;
      color ink=b[i].side>0?clrMediumSeaGreen:clrTomato;string label=kind==TK_CHOCH?"CHoCH":"BOS";
      ToolLine(r[b[i].pivot].time,b[i].price,r[b[i].bar].time,b[i].price,ink,STYLE_DASH);
      ToolText(r[b[i].pivot].time,b[i].price,TfName(tool_tf[slot])+" "+label+(b[i].side>0?" UP":" DOWN"),ink);drawn++;
   }
}
void DrawDivergence(MqlRates &r[],int slot)
{
   double v[];if(!TARSI(r,cfg.rsi_period,v))return;
   for(int k=0;k<2;k++){bool high=k==1;int a=-1,b=-1,found=0;
      for(int c=ArraySize(r)-3;c>=2&&found<3;c--)if(TAPivot(r,c,2,high)){
         if(a>=0&&TAThreePush(r,v,c,b,a,high)){
            double x=high?r[c].high:r[c].low,y=high?r[b].high:r[b].low,z=high?r[a].high:r[a].low;
            color ink=high?clrIndianRed:clrMediumSeaGreen;
            ToolLine(r[c].time,x,r[b].time,y,ink);ToolLine(r[b].time,y,r[a].time,z,ink);
            ToolText(r[c].time,x,TfName(tool_tf[slot])+(high?" 3-PUSH BEARISH DIV":" 3-PUSH BULLISH DIV"),ink);found++;
         }a=b;b=c;
      }
   }
}
void DrawSessions(int kind)
{
   MqlRates r[];if(CopyRates(_Symbol,PERIOD_M15,0,330,r)<2)return;
   datetime now=TimeTradeServer(),utc=TimeGMT();if(now<=0||utc<=0)return;
   long offset=(long)MathRound((now-utc)/900.0)*900;
   string names[4]={"Sydney","Tokyo","London","New York"};
   color bg=(color)ChartGetInteger(0,CHART_COLOR_BACKGROUND);
   for(int d=0;d<2;d++)for(int s=0;s<4;s++){
      int h,e;SessionHours(s,h,e);datetime a=(datetime)(DayStart(utc)-d*86400+h*3600+offset);
      datetime b=a+((e-h+24)%24)*3600;if(a>now)continue;
      double hi=-DBL_MAX,lo=DBL_MAX;
      for(int j=0;j<ArraySize(r);j++)if(r[j].time>=a&&r[j].time<b){hi=MathMax(hi,r[j].high);lo=MathMin(lo,r[j].low);}
      if(lo>hi)continue;color ink=tool_colors[s];datetime edge=MathMin(b,now);
      if(kind==TK_SESSION){ToolBox(a,lo,edge,hi,ToolBlend(ink,bg,.12));ToolText(a,lo,names[s],ink);}
      else{ToolLine(a,hi,now,hi,ink,STYLE_DOT);ToolLine(a,lo,now,lo,ink,STYLE_DOT);ToolText(a,hi,names[s]+" high",ink);ToolText(a,lo,names[s]+" low",ink);}
   }
}

