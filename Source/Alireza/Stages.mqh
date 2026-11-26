#ifndef ALIREZA_STAGES
#define ALIREZA_STAGES
int StageCount(){return MathMax(1,MathMin(3,cfg.stage_count));}
double SwingBuffer(string symbol)
{
   if(cfg.swing_buffer>0)return cfg.swing_buffer*PointOf(symbol);
   if(StringFind(symbol,"XAU")>=0||StringFind(symbol,"GOLD")>=0)return 0.20;
   double pip=PipSize(symbol);return pip>0?2*pip:10*PointOf(symbol);
}
double StageWeight(int i,int count){return count==1?1:(count==2?cfg.stage_w2[i]:cfg.stage_w3[i])/100.0;}
double StageGap()
{
   if(cfg.stage_gap>0)return cfg.stage_gap;
   if(StringFind(_Symbol,"XAU")>=0||StringFind(_Symbol,"GOLD")>=0)return 5.0;
   double pip=PipSize(_Symbol);return pip>0?50*pip:200*PointOf(_Symbol);
}
int PhaseEnd(){return cfg.order_type==0 && g_next_leg==0 ? 1 : g_leg_count;}
double PlanBudget(){return cfg.risk_mode==0?AccountInfoDouble(ACCOUNT_BALANCE)*cfg.risk_value/100.0:cfg.risk_value;}
ENUM_ORDER_TYPE LegType(int i,const MqlTick &q)
{
   bool buy=g_direction==0;
   if(cfg.order_type==0 && i==0)return buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL;
   bool limit=cfg.order_type==1 || (cfg.order_type==0 && (buy?g_legs[i].entry<q.ask:g_legs[i].entry>q.bid));
   return buy?(limit?ORDER_TYPE_BUY_LIMIT:ORDER_TYPE_BUY_STOP):(limit?ORDER_TYPE_SELL_LIMIT:ORDER_TYPE_SELL_STOP);
}
string LegCaption(int i,const MqlTick &q)
{
   string s=EnumToString(LegType(i,q));StringReplace(s,"ORDER_TYPE_","");StringReplace(s,"_"," ");return s;
}
void ArmPlan()
{
   if(g_submission==2||g_submission==4)return;
   g_submission=1;g_draft_serial++;
   g_plan_tag="A14-"+(string)(ChartID()%100000)+"-"+(string)(GetTickCount64()%100000000)+"-"+(string)(g_draft_serial%100);
}
void InvalidateLegs(){if(g_next_leg>0)return;g_legs_initialized=false;InvalidatePreview();}
bool InitializeLegs()
{
   if(g_legs_initialized&&g_leg_count==StageCount())return true;
   MqlTick q;if(!SymbolInfoTick(_Symbol,q)||q.bid<=0||q.ask<=0)return false;
   g_leg_count=StageCount();double side=g_direction==0?1:-1,gap=StageGap();
   double entry=cfg.order_type==0?(g_direction==0?q.ask:q.bid):g_entry_price;
   if(entry<=0)entry=g_direction==0?q.ask:q.bid;
   double target=cfg.tp_mode==1?entry+side*MathAbs(entry-g_sl)*cfg.rr:g_tp;
   for(int i=0;i<g_leg_count;i++){
      g_legs[i].entry=Price(_Symbol,entry+i*gap*side*(cfg.order_type==2?1:-1));
      g_legs[i].sl=Price(_Symbol,g_sl-i*gap*side,g_direction==0?-1:1);
      g_legs[i].tp=Price(_Symbol,target+i*gap*side*(cfg.order_type==0?-1:1),g_direction==0?1:-1);
   }
   g_entry_price=g_legs[0].entry;g_tp=g_legs[0].tp;g_preview_frozen_tp=true;g_legs_initialized=true;return true;
}
string CalculateLeg(int i,double budget,double fee)
{
   g_legs[i].volume=0;g_legs[i].risk=0;g_legs[i].profit=0;g_legs[i].margin=0;
   double entry=g_legs[i].entry,sl=g_legs[i].sl,tp=g_legs[i].tp;
   if(entry<=0||sl<=0||tp<=0||(g_direction==0?(sl>=entry||tp<=entry):(sl<=entry||tp>=entry))){
      return "Invalid stop or target direction";
   }
   double unit=StopLossCash(_Symbol,g_direction,1,entry,sl);
   if(unit<=0){return "Risk cannot be calculated";}
   double allocation=g_next_leg>0?g_leg_budget[i]:budget*StageWeight(i,g_leg_count);
   double wanted=cfg.risk_mode==2?allocation:allocation/(unit+fee);
   g_legs[i].volume=Volume(_Symbol,wanted);
   if(g_legs[i].volume<=0){return "Volume is below the broker minimum";}
   g_legs[i].risk=StopLossCash(_Symbol,g_direction,g_legs[i].volume,g_legs[i].entry,g_legs[i].sl)+fee*g_legs[i].volume;
   double profit=0,margin=0;
   if(!OrderCalcProfit(g_direction==0?ORDER_TYPE_BUY:ORDER_TYPE_SELL,_Symbol,g_legs[i].volume,g_legs[i].entry,g_legs[i].tp,profit)||!OrderCalcMargin(g_direction==0?ORDER_TYPE_BUY:ORDER_TYPE_SELL,_Symbol,g_legs[i].volume,g_legs[i].entry,margin)){return "Could not calculate profit or margin";}
   g_legs[i].profit=profit-fee*g_legs[i].volume;g_legs[i].margin=margin;
   return "";
}
bool CalculateBatch(double &totalvol,double &totalrisk,double &totalprofit,double &totalmargin,string &error)
{
   totalvol=0;totalrisk=0;totalprofit=0;totalmargin=0;error="";for(int i=0;i<3;i++)g_leg_error[i]="";
   if(!InitializeLegs()){error="Valid price not received";return false;}
   if(g_leg_count>1&&AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING){error="Independent stage stops require a hedging account";return false;}
   MqlTick tick;if(!SymbolInfoTick(_Symbol,tick))return false;
   if(cfg.order_type==0&&g_next_leg==0)g_legs[0].entry=Price(_Symbol,g_direction==0?tick.ask:tick.bid);
   double sum=0,fee=2*cfg.close_fee_per_lot,budget=PlanBudget();
   for(int i=0;i<g_leg_count;i++){
      double weight=StageWeight(i,g_leg_count);
      if(weight<=0||!Finite(weight)){error="Each stage allocation must be positive";return false;}
      sum+=weight;
   }
   if(MathAbs(sum-1)>0.00001){error="Stage allocations must total 100 percent";return false;}
   for(int i=g_next_leg;i<PhaseEnd();i++){
      g_leg_error[i]=CalculateLeg(i,budget,fee);
      if(g_leg_error[i]!=""){if(error=="")error="Stage "+(string)(i+1)+" | "+g_leg_error[i];continue;}
      totalvol+=g_legs[i].volume;totalrisk+=g_legs[i].risk;totalprofit+=g_legs[i].profit;totalmargin+=g_legs[i].margin;
   }
   if(error!="")return false;
   if(g_next_leg==0&&cfg.risk_mode!=2&&totalrisk>budget+0.00001){error="Combined stage risk exceeds the selected limit";return false;}
   if(totalmargin>AccountInfoDouble(ACCOUNT_MARGIN_FREE)){error="Insufficient free margin for all stages";return false;}
   return true;
}
void ApplyCommonStop(double sl)
{
   g_sl=Price(_Symbol,sl,g_direction==0?-1:1);
   if(InitializeLegs())for(int i=g_next_leg;i<g_leg_count;i++){g_legs[i].sl=g_sl;RefreshLegReward(i);}
   InvalidatePreview();UpdatePlanLines();
}
#endif
