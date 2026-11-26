#ifndef ALIREZA_CHART_MATH019
#define ALIREZA_CHART_MATH019
// Independent, closed-bar algorithms. Arrays are chronological: oldest at index 0.
// These rules were authored for Alireza; no ABF source was recovered or copied.
struct TAZone { int born,confirmed,side,touches,family; double low,high; bool broken,combined; int grade; };
struct TABreak { int pivot,bar,side; bool change; double price; };

bool TAPivot(MqlRates &r[],int p,int radius,bool high)
{
   int n=ArraySize(r);if(radius<1||p<radius||p+radius>=n)return false;
   double v=high?r[p].high:r[p].low;
   for(int j=p-radius;j<=p+radius;j++)if(j!=p){if(high?r[j].high>=v:r[j].low<=v)return false;}
   return true;
}
void TAAppendZone(TAZone &z[],int born,int confirmed,int side,double lo,double hi,int touches,int family)
{
   if(!MathIsValidNumber(lo)||!MathIsValidNumber(hi)||hi<=lo)return;
   int n=ArraySize(z);ArrayResize(z,n+1);z[n].born=born;z[n].confirmed=confirmed;z[n].side=side;
   z[n].low=lo;z[n].high=hi;z[n].touches=touches;z[n].family=family;z[n].broken=false;z[n].combined=false;z[n].grade=0;
}
bool TAActiveZone(MqlRates &r[],int first,int side,double lo,double hi)
{
   for(int j=first;j<ArraySize(r);j++)if(side>0?r[j].close<lo:r[j].close>hi)return false;
   return true;
}
int TATouches(MqlRates &r[],int first,double lo,double hi)
{
   bool inside=false;int touches=0;
   for(int j=first;j<ArraySize(r);j++){
      bool hit=r[j].low<=hi&&r[j].high>=lo;
      if(hit&&!inside)touches++;inside=hit;
   }
   return touches;
}
void TAFairGaps(MqlRates &r[],bool inverted,double min_gap,TAZone &out[])
{
   ArrayResize(out,0);int n=ArraySize(r);
   for(int i=2;i<n;i++){
      int side=0;double lo=0,hi=0;
      if(r[i].low-r[i-2].high>min_gap){side=1;lo=r[i-2].high;hi=r[i].low;}
      else if(r[i-2].low-r[i].high>min_gap){side=-1;lo=r[i].high;hi=r[i-2].low;}
      if(side==0)continue;
      bool filled=false,expired=false;int inversion=-1;
      for(int j=i+1;j<n;j++){
         if(inversion<0){
            if(side>0?r[j].low<=lo:r[j].high>=hi)filled=true;
            if(side>0?r[j].close<lo:r[j].close>hi)inversion=j;
         }else if(side>0?r[j].close>hi:r[j].close<lo){expired=true;break;}
      }
      if(!inverted&&inversion<0&&!filled)TAAppendZone(out,i,i,side,lo,hi,TATouches(r,i+1,lo,hi),0);
      if(inverted&&inversion>=0&&!expired)TAAppendZone(out,i,inversion,-side,lo,hi,TATouches(r,inversion+1,lo,hi),1);
   }
}
void TAMarketStructure(MqlRates &r[],int radius,TABreak &out[])
{
   ArrayResize(out,0);int n=ArraySize(r),hp=-1,lp=-1,trend=0;bool used_h=true,used_l=true;
   for(int i=radius*2;i<n;i++){
      int p=i-radius;
      if(TAPivot(r,p,radius,true)){hp=p;used_h=false;}
      if(TAPivot(r,p,radius,false)){lp=p;used_l=false;}
      int side=0,pivot=-1;double price=0;
      if(hp>=0&&!used_h&&r[i].close>r[hp].high){side=1;pivot=hp;price=r[hp].high;used_h=true;}
      else if(lp>=0&&!used_l&&r[i].close<r[lp].low){side=-1;pivot=lp;price=r[lp].low;used_l=true;}
      if(side==0)continue;
      int k=ArraySize(out);ArrayResize(out,k+1);out[k].pivot=pivot;out[k].bar=i;out[k].side=side;
      out[k].price=price;out[k].change=trend!=0&&trend!=side;trend=side;
   }
}
void TAOrderBlocks(MqlRates &r[],TABreak &breaks[],TAZone &out[])
{
   ArrayResize(out,0);
   for(int k=0;k<ArraySize(breaks);k++){
      int b=breaks[k].bar,side=breaks[k].side;
      for(int j=b-1;j>=MathMax(0,b-12);j--){
         bool opposite=side>0?r[j].close<r[j].open:r[j].close>r[j].open;
         if(!opposite)continue;
         double atr=TAATR(r,b,14);
         if(atr<=0 || side*(r[b].close-r[j].close)<0.75*atr)break;
         double lo=r[j].low,hi=r[j].high;bool combined=false;
         for(int prev=ArraySize(out)-1;prev>=0;prev--){
            if(out[prev].side!=side||out[prev].high<=lo||out[prev].low>=hi)continue;
            bool live=true;for(int t=out[prev].confirmed+1;t<=b;t++)if(side>0?r[t].close<out[prev].low:r[t].close>out[prev].high){live=false;break;}
            if(!live)continue;
            lo=MathMin(lo,out[prev].low);hi=MathMax(hi,out[prev].high);ArrayRemove(out,prev,1);combined=true;
         }
         if(hi<=lo)break;
         TAAppendZone(out,j,b,side,lo,hi,TATouches(r,b+1,lo,hi),2);
         int idx=ArraySize(out)-1;out[idx].combined=combined;out[idx].broken=!TAActiveZone(r,b+1,side,lo,hi);
         double impulse=side*(r[b].close-r[j].close)/atr;
         out[idx].grade=impulse>=2?0:(impulse>=1.25?1:2);
         break;
      }
   }
}
bool TAEMA(MqlRates &r[],int period,double &out[])
{
   int n=ArraySize(r);ArrayResize(out,n);ArrayInitialize(out,EMPTY_VALUE);
   if(period<2||n<period)return false;
   double sum=0;for(int i=0;i<period;i++)sum+=r[i].close;
   out[period-1]=sum/period;double alpha=2.0/(period+1);
   for(int i=period;i<n;i++)out[i]=alpha*r[i].close+(1-alpha)*out[i-1];
   return true;
}
bool TARSI(MqlRates &r[],int period,double &out[])
{
   int n=ArraySize(r);ArrayResize(out,n);ArrayInitialize(out,EMPTY_VALUE);if(period<2||n<=period)return false;
   double gain=0,loss=0;
   for(int i=1;i<=period;i++){double d=r[i].close-r[i-1].close;gain+=MathMax(0,d);loss+=MathMax(0,-d);}
   gain/=period;loss/=period;
   for(int i=period;i<n;i++){
      if(i>period){double d=r[i].close-r[i-1].close;gain=(gain*(period-1)+MathMax(0,d))/period;loss=(loss*(period-1)+MathMax(0,-d))/period;}
      out[i]=loss==0?(gain==0?50:100):100-100/(1+gain/loss);
   }
   return true;
}
double TAATR(MqlRates &r[],int end,int period)
{
   if(period<2||end<period||end>=ArraySize(r))return 0;
   double sum=0;
   for(int i=end-period+1;i<=end;i++)sum+=MathMax(r[i].high-r[i].low,MathMax(MathAbs(r[i].high-r[i-1].close),MathAbs(r[i].low-r[i-1].close)));
   return sum/period;
}
void TASupplyDemand(MqlRates &r[],int radius,TAZone &out[])
{
   ArrayResize(out,0);int n=ArraySize(r);
   for(int p=MathMax(14,radius);p+radius<n;p++)for(int h=0;h<2;h++){
      bool high=h==1;if(!TAPivot(r,p,radius,high))continue;
      int confirmed=p+radius,side=high?-1:1;double atr=TAATR(r,p,14);if(atr<=0)continue;
      double move=side>0?r[confirmed].close-r[p].high:r[p].low-r[confirmed].close;
      if(move<atr*0.5)continue;
      double lo=side>0?r[p].low:MathMax(r[p].open,r[p].close);
      double hi=side>0?MathMin(r[p].open,r[p].close):r[p].high;
      if(TAActiveZone(r,confirmed+1,side,lo,hi))TAAppendZone(out,p,confirmed,side,lo,hi,TATouches(r,confirmed+1,lo,hi),3);
   }
}
bool TAThreePush(MqlRates &r[],double &rsi[],int a,int b,int c,bool high)
{
   if(a<0||a>=b||b>=c||c>=ArraySize(r)||ArraySize(rsi)!=ArraySize(r))return false;
   if(rsi[a]==EMPTY_VALUE||rsi[b]==EMPTY_VALUE||rsi[c]==EMPTY_VALUE)return false;
   if(high)return r[a].high<r[b].high&&r[b].high<r[c].high&&rsi[a]>rsi[b]&&rsi[b]>rsi[c];
   return r[a].low>r[b].low&&r[b].low>r[c].low&&rsi[a]<rsi[b]&&rsi[b]<rsi[c];
}
double TAMid(MqlRates &r[],int end,int period)
{
   if(period<1||end<period-1||end>=ArraySize(r))return EMPTY_VALUE;
   double hi=r[end].high,lo=r[end].low;
   for(int i=end-period+1;i<end;i++){hi=MathMax(hi,r[i].high);lo=MathMin(lo,r[i].low);}
   return (hi+lo)/2;
}
// Bar-volume approximation: each bar's volume is uniformly distributed over its range.
// Returns [POC, VAH, VAL, total volume, real-volume flag]. Never claims exchange VAP.
bool TAVolumeProfile(MqlRates &r[],int lookback,int bins,double &result[])
{
   ArrayResize(result,5);ArrayInitialize(result,0);int n=ArraySize(r),first=MathMax(0,n-lookback);
   if(n<2||lookback<2||bins<2||bins>128)return false;
   double lo=r[first].low,hi=r[first].high;bool real=true;
   for(int i=first;i<n;i++){lo=MathMin(lo,r[i].low);hi=MathMax(hi,r[i].high);if(r[i].real_volume<=0)real=false;}
   if(hi<=lo)return false;
   double v[];ArrayResize(v,bins);ArrayInitialize(v,0);double width=(hi-lo)/bins,total=0;
   for(int i=first;i<n;i++){
      double vol=(double)(real?r[i].real_volume:r[i].tick_volume);if(vol<=0)continue;total+=vol;
      if(r[i].high<=r[i].low){int k=(int)MathMax(0,MathMin(bins-1,MathFloor((r[i].close-lo)/width)));v[k]+=vol;continue;}
      for(int k=0;k<bins;k++){double overlap=MathMax(0,MathMin(r[i].high,lo+(k+1)*width)-MathMax(r[i].low,lo+k*width));v[k]+=vol*overlap/(r[i].high-r[i].low);}
   }
   if(total<=0)return false;
   int poc=0;for(int k=1;k<bins;k++)if(v[k]>v[poc])poc=k;
   int left=poc,right=poc;double area=v[poc];
   while(area<total*0.7&&(left>0||right<bins-1)){
      double l=left>0?v[left-1]:-1,h=right<bins-1?v[right+1]:-1;
      if(h>l){right++;area+=v[right];}else{left--;area+=v[left];}
   }
   result[0]=lo+(poc+0.5)*width;result[1]=lo+(right+1)*width;result[2]=lo+left*width;result[3]=total;result[4]=real?1:0;return true;
}
#endif
