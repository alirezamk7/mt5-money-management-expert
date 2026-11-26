#ifndef ALIREZA_STOP_BUFFERS023
#define ALIREZA_STOP_BUFFERS023
double DefaultStopBufferPoints(string symbol)
{
   double pt=PointOf(symbol);
   double fallback=cfg.swing_buffer>0?cfg.swing_buffer:(pt>0?SwingBuffer(symbol)/pt:0);
   return MathMax(0,Saved("manageBuffer."+symbol,fallback));
}
double BufferedStop(string symbol,bool buy,double base,double points)
{
   if(base<=0||!Finite(base)||!Finite(points)||points<0)return 0;
   return Price(symbol,base+(buy?-1:1)*points*PointOf(symbol),buy?-1:1);
}
double LegacyManagedBufferPoints(string symbol,int mode)
{
   // Earlier ATR/R-step management had no extra swing buffer. Retain that on upgrade.
   return mode==1||mode==2?0:DefaultStopBufferPoints(symbol);
}
double OrderBaseStop()
{
   return g_sl>0?g_sl+(g_direction==0?1:-1)*g_order_buffer*PointOf(_Symbol):0;
}
void ApplyOrderBaseStop(double base)
{
   double finalStop=BufferedStop(_Symbol,g_direction==0,base,g_order_buffer);
   if(finalStop<=0){Notify("Invalid stop loss or buffer");return;}
   ApplyCommonStop(finalStop);
}
bool ChangeOrderBuffer(double points)
{
   if(!Finite(points)||points<0||g_submission==2||g_submission==4)return false;
   double delta=(points-g_order_buffer)*PointOf(_Symbol)*(g_direction==0?-1:1);
   if(!Finite(delta))return false;
   if(g_legs_initialized){for(int i=g_next_leg;i<g_leg_count;i++)if(g_legs[i].sl>0&&g_legs[i].sl+delta<=0)return false;}
   else if(g_sl>0&&g_sl+delta<=0)return false;
   if(g_legs_initialized){
      for(int i=g_next_leg;i<g_leg_count;i++)if(g_legs[i].sl>0){
         g_legs[i].sl=Price(_Symbol,g_legs[i].sl+delta,g_direction==0?-1:1);
         if(cfg.tp_mode==1)g_legs[i].tp=Price(_Symbol,g_legs[i].entry+(g_direction==0?1:-1)*MathAbs(g_legs[i].entry-g_legs[i].sl)*cfg.rr,g_direction==0?1:-1);
      }
      if(g_next_leg==0){g_sl=g_legs[0].sl;g_tp=g_legs[0].tp;}
   }else if(g_sl>0)g_sl=Price(_Symbol,g_sl+delta,g_direction==0?-1:1);
   g_order_buffer=points;SetSaved("orderBuffer."+_Symbol,points);InvalidatePreview();
   return true;
}
void RefreshLegReward(int index)
{
   if(cfg.tp_mode!=1||index<g_next_leg||index>=g_leg_count)return;
   g_legs[index].tp=Price(_Symbol,g_legs[index].entry+(g_direction==0?1:-1)*MathAbs(g_legs[index].entry-g_legs[index].sl)*cfg.rr,g_direction==0?1:-1);
   if(index==0)g_tp=g_legs[0].tp;
}
#endif
