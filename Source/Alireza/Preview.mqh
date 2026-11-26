#ifndef ALIREZA_PREVIEW
#define ALIREZA_PREVIEW
struct PreviewNode { string key; bool created; double price; datetime time; string text; };
PreviewNode preview_nodes[];
int preview_node=-1;
string preview_previous="";
int caption_count=0,caption_x[9];double caption_y[9];
double CaptionPrice(int x,double price)
{
   double range=g_chart_price_max-g_chart_price_min;if(range<=0)return price;
   double original=(g_chart_price_max-price)/range*ChartHeight(),y=original;
   for(int pass=0;pass<20;pass++){
      bool collision=false;for(int j=0;j<caption_count;j++)if(MathAbs(x-caption_x[j])<320&&MathAbs(y-caption_y[j])<24){collision=true;break;}
      if(!collision)break;y=original-(pass+1)*25;if(y<20)y=original+(pass+1)*25;
   }
   if(caption_count<9){caption_x[caption_count]=x;caption_y[caption_count++]=y;}
   return g_chart_price_max-y/ChartHeight()*range;
}
int ChartHeight(){return MathMax(100,g_chart_pixel_height);}
void InvalidatePreview(){preview_previous="";}
void DropSentLines()
{
   for(int i=0;i<ArraySize(preview_nodes);i++){
      string key=preview_nodes[i].key;int leg=(int)StringToInteger(StringSubstr(key,StringLen(key)-1));
      if(leg<g_next_leg&&preview_nodes[i].created){ObjectDelete(0,LINE_PREFIX+key);preview_nodes[i].created=false;preview_nodes[i].text="";}
   }
   InvalidatePreview();
}
void ClearPreview()
{
   if(g_market_wait>0&&g_submission==2)g_submission=3;
   g_next_leg=0;g_market_wait=0;ArrayInitialize(g_shown_type,-1);g_preview_active=false;g_preview_frozen_tp=false;g_plan_changed=false;g_pick="";
   g_legs_initialized=false;if(g_submission==1)g_submission=0;
   for(int i=0;i<ArraySize(preview_nodes);i++)ObjectDelete(0,LINE_PREFIX+preview_nodes[i].key);
   ArrayResize(preview_nodes,0);preview_node=-1;InvalidatePreview();ChartRedraw();Dirty();
}
string PreviewObject(string key,ENUM_OBJECT type,datetime time,double price,color c)
{
   int n=ArraySize(preview_nodes);preview_node=-1;for(int i=0;i<n;i++)if(preview_nodes[i].key==key){preview_node=i;break;}
   if(preview_node<0){preview_node=n;ArrayResize(preview_nodes,n+1);preview_nodes[n].key=key;preview_nodes[n].created=false;}
   string name=LINE_PREFIX+key;
   if(!preview_nodes[preview_node].created){
      if(!ObjectCreate(0,name,type,0,time,price))return name;
      preview_nodes[preview_node].created=true;preview_nodes[preview_node].price=price;preview_nodes[preview_node].time=time;
      ObjectSetInteger(0,name,OBJPROP_COLOR,c);ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
      bool movable=type==OBJ_HLINE&&(StringFind(key,"ENTRY_")!=0||(cfg.order_type!=0||g_next_leg>0));
      ObjectSetInteger(0,name,OBJPROP_SELECTABLE,movable);ObjectSetInteger(0,name,OBJPROP_SELECTED,movable);
      ObjectSetInteger(0,name,OBJPROP_BACK,true);
      ObjectSetInteger(0,name,OBJPROP_WIDTH,1);ObjectSetInteger(0,name,OBJPROP_STYLE,STYLE_DOT);ObjectSetInteger(0,name,OBJPROP_ZORDER,type==OBJ_HLINE?2:0);
      if(type==OBJ_TEXT){ObjectSetString(0,name,OBJPROP_FONT,InpFont);ObjectSetInteger(0,name,OBJPROP_FONTSIZE,11);ObjectSetInteger(0,name,OBJPROP_ANCHOR,ANCHOR_RIGHT_LOWER);}
   }
   return name;
}
double PipSize(string symbol)
{
   if(symbol==_Symbol&&g_pip_size>0)return g_pip_size;
   string base=SymbolInfoString(symbol,SYMBOL_CURRENCY_BASE),quote=SymbolInfoString(symbol,SYMBOL_CURRENCY_PROFIT);
   string fx="|USD|EUR|GBP|JPY|CHF|CAD|AUD|NZD|";
   if(base!=""&&quote!=""&&StringFind(fx,"|"+base+"|")>=0&&StringFind(fx,"|"+quote+"|")>=0){int digits=(int)SymbolInfoInteger(symbol,SYMBOL_DIGITS);return PointOf(symbol)*((digits==3||digits==5)?10:1);}
   return 0;
}
string DistanceText(double distance)
{
   double pip=PipSize(_Symbol);return pip>0?N(distance/pip,1)+" pip":N(distance/_Point,0)+" pt";
}
void PlanLine(string key,double value,color c)
{
   if(value<=0)return;string name=PreviewObject(key,OBJ_HLINE,0,value,c);
   if(preview_nodes[preview_node].price!=value){ObjectSetDouble(0,name,OBJPROP_PRICE,value);preview_nodes[preview_node].price=value;}
   if(StringFind(key,"ENTRY_")==0){ObjectSetInteger(0,name,OBJPROP_SELECTABLE,(cfg.order_type!=0||g_next_leg>0));ObjectSetInteger(0,name,OBJPROP_SELECTED,(cfg.order_type!=0||g_next_leg>0));}
}
void LineCaption(string key,string text,datetime time,double price,color c)
{
   string name=PreviewObject(key,OBJ_TEXT,time,price,c);
   if(preview_nodes[preview_node].price!=price||preview_nodes[preview_node].time!=time){ObjectMove(0,name,0,time,price);preview_nodes[preview_node].price=price;preview_nodes[preview_node].time=time;}
   if(preview_nodes[preview_node].text!=text){ObjectSetString(0,name,OBJPROP_TEXT,text);preview_nodes[preview_node].text=text;}
}
void UpdatePlanLines()
{
   g_preview_active=true;g_plan_changed=false;double vol,risk,profit,margin;string error;
   bool valid=CalculateBatch(vol,risk,profit,margin,error);
   string fingerprint=(string)valid+":"+(string)g_direction+":"+(string)cfg.order_type+":"+(string)g_x;
   MqlTick quote={};SymbolInfoTick(_Symbol,quote);fingerprint+=":"+error+":"+(string)g_next_leg;
   for(int i=g_next_leg;i<PhaseEnd();i++)fingerprint+=":"+LegCaption(i,quote);
   for(int i=g_next_leg;i<PhaseEnd();i++)fingerprint+=":"+N(g_legs[i].entry,10)+":"+N(g_legs[i].sl,10)+":"+N(g_legs[i].tp,10)+":"+N(g_legs[i].volume,8)+":"+N(g_legs[i].risk)+":"+N(g_legs[i].profit);
   if(preview_previous==fingerprint)return;preview_previous=fingerprint;g_plan_changed=true;
   caption_count=0;color slcolor=C'175,125,131',tpcolor=C'104,162,140',entrycolor=C'111,162,175';
   for(int i=g_next_leg;i<PhaseEnd();i++){
      string suffix="_"+(string)i;PlanLine("SL"+suffix,g_legs[i].sl,slcolor);PlanLine("TP"+suffix,g_legs[i].tp,tpcolor);PlanLine("ENTRY"+suffix,g_legs[i].entry,entrycolor);

      int window=0;datetime anchor=0;double unused=0;
      // Separate stage annotations horizontally even when their SL/TP prices coincide.
      int anchorx=MathMax(140,g_x-24-i*320);anchorx=MathMin(anchorx,g_x-16);
      if(!ChartXYToTimePrice(0,anchorx,80,window,anchor,unused))anchor=iTime(_Symbol,PERIOD_CURRENT,0);
      string stage="["+(string)(i+1)+"] ";g_shown_type[i]=(int)LegType(i,quote);
      if(g_leg_error[i]!=""||(!valid&&g_legs[i].volume<=0)){
         LineCaption("ENTRY_LABEL"+suffix,stage+LegCaption(i,quote)+" | "+(g_leg_error[i]!=""?g_leg_error[i]:error),anchor,CaptionPrice(anchorx,g_legs[i].entry),C_ORANGE);
         continue;
      }
      LineCaption("SL_LABEL"+suffix,stage+"SL −"+Cash(g_legs[i].risk)+" | "+DistanceText(MathAbs(g_legs[i].entry-g_legs[i].sl)),anchor,CaptionPrice(anchorx,g_legs[i].sl),slcolor);
      LineCaption("TP_LABEL"+suffix,stage+"TP +"+Cash(g_legs[i].profit)+" | "+DistanceText(MathAbs(g_legs[i].tp-g_legs[i].entry)),anchor,CaptionPrice(anchorx,g_legs[i].tp),tpcolor);
      LineCaption("ENTRY_LABEL"+suffix,stage+LegCaption(i,quote)+" | "+N(g_legs[i].volume,3)+" lot | "+N(g_legs[i].entry,_Digits),anchor,CaptionPrice(anchorx,g_legs[i].entry),entrycolor);
   }
   if(!valid)for(int i=0;i<ArraySize(preview_nodes);i++)if((StringFind(preview_nodes[i].key,"SL_LABEL")==0||StringFind(preview_nodes[i].key,"TP_LABEL")==0)){ObjectDelete(0,LINE_PREFIX+preview_nodes[i].key);preview_nodes[i].created=false;preview_nodes[i].text="";}
   ChartRedraw();
}
#endif
