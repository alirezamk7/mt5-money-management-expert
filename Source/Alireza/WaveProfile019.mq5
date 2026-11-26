#property strict
#property indicator_chart_window
#property indicator_plots 2
#property indicator_buffers 2
#property indicator_type1 DRAW_NONE
#property indicator_type2 DRAW_NONE
input datetime WaveStart=0;
input datetime WaveEnd=0;
input double PriceLow=0;
input double PriceHigh=0;
input long ExpectedTicks=0;
input long ExpectedVolume=0;
double price_buffer[],mode_buffer[],quotes[48],trades[48];
ulong cursor=0;long seen=0;double volume=0,poc=0;int mode=0;
int OnInit(){
   if(WaveEnd<=WaveStart||PriceHigh<=PriceLow)return INIT_PARAMETERS_INCORRECT;
   SetIndexBuffer(0,price_buffer,INDICATOR_DATA);SetIndexBuffer(1,mode_buffer,INDICATOR_DATA);
   cursor=(ulong)WaveStart*1000;return INIT_SUCCEEDED;
}
int Bucket(double price){return (int)MathMax(0,MathMin(47,MathFloor((price-PriceLow)*48/(PriceHigh-PriceLow))));}
void ReadWindow()
{
   ulong stop=(ulong)WaveEnd*1000;
   // Read disjoint inclusive intervals. Equal timestamps never get split across batches.
   for(int j=0;j<4&&cursor<stop;j++){
      ulong last=MathMin(stop-1,cursor+600000-1);
      MqlTick ticks[];ResetLastError();int count=CopyTicksRange(_Symbol,ticks,COPY_TICKS_ALL,cursor,last);
      if(count<0||GetLastError()!=0)return;
      for(int i=0;i<count;i++){
         double bid=ticks[i].bid>0?ticks[i].bid:ticks[i].last;
         if(bid>0){quotes[Bucket(bid)]++;seen++;}
         if((ticks[i].flags&(TICK_FLAG_LAST|TICK_FLAG_VOLUME))==0||ticks[i].last<=0)continue;
         double qty=ticks[i].volume_real>0?ticks[i].volume_real:(double)ticks[i].volume;
         if(qty>0){trades[Bucket(ticks[i].last)]+=qty;volume+=qty;}
      }
      cursor=last+1;
   }
   if(cursor<stop)return;
   // Only replace the bar estimate when coverage agrees with the broker's bar history.
   if(ExpectedVolume>0&&volume>0&&MathAbs(volume-ExpectedVolume)<=MathMax(0.5,0.001*ExpectedVolume))mode=2;
   else if(ExpectedTicks>0&&seen==ExpectedTicks)mode=1;
   else {mode=-1;return;}
   int best=0;for(int i=1;i<48;i++)if(mode==2?trades[i]>trades[best]:quotes[i]>quotes[best])best=i;
   poc=PriceLow+(best+.5)*(PriceHigh-PriceLow)/48.0;
}
int OnCalculate(const int total,const int previous,const int begin,const double &price[])
{
   if(total<1)return 0;
   if(mode==0)ReadWindow();
   price_buffer[total-1]=poc;mode_buffer[total-1]=mode;return total;
}
