#ifndef ALIREZA_CLOSE_RULES
#define ALIREZA_CLOSE_RULES
double g_open_net=0,g_close_gain=0,g_close_loss=-100;
bool g_close_gain_on=false,g_close_loss_on=false;
int g_rule_closing=0;
ulong g_rule_ids[];
ulong g_rule_last_attempt=0;

string close_gain_draft="",close_loss_draft="";
bool close_gain_edited=false,close_loss_edited=false;
bool close_gain_toggle_edited=false,close_loss_toggle_edited=false;
bool close_gain_toggle=false,close_loss_toggle=false;
bool close_settings_saved=false;

bool HasCloseDraft()
{
   return close_gain_edited||close_loss_edited||close_gain_toggle_edited||close_loss_toggle_edited;
}

void ResetCloseDraft()
{
   close_gain_edited=false;
   close_loss_edited=false;
   close_gain_toggle_edited=false;
   close_loss_toggle_edited=false;
   close_settings_saved=false;
}

void ReadCloseOptions()
{
   g_close_gain=Saved("exitGain",0);g_close_loss=Saved("exitLoss",-100);
   g_close_gain_on=(bool)Saved("exitGainOn",0);g_close_loss_on=(bool)Saved("exitLossOn",0);
   g_rule_closing=(int)Saved("exitJob",0);
}

void ApplyCloseDraft()
{
   if(!HasCloseDraft())return;
   if(g_rule_closing>0){Notify("Automatic closing is in progress");return;}
   if(!Lease("closeRules")){Notify("An exit rule is active on another chart. Try again");return;}
   ReadCloseOptions();
   if(g_rule_closing>0){Notify("Automatic closing is in progress");return;}

   double gain=g_close_gain,loss=g_close_loss;
   if((close_gain_edited&&(!ReadNumber(close_gain_draft,gain)||gain<0))
      ||(close_loss_edited&&(!ReadNumber(close_loss_draft,loss)||loss>=0))){
      Notify("Profit: zero or positive | Loss: negative number");
      return;
   }
   bool gainOn=close_gain_toggle_edited?close_gain_toggle:g_close_gain_on;
   bool lossOn=close_loss_toggle_edited?close_loss_toggle:g_close_loss_on;
   string keys[4]={"exitGain","exitLoss","exitGainOn","exitLossOn"};
   double old[4],updated[4];
   old[0]=g_close_gain;old[1]=g_close_loss;old[2]=g_close_gain_on;old[3]=g_close_loss_on;
   updated[0]=gain;updated[1]=loss;updated[2]=gainOn;updated[3]=lossOn;
   for(int i=0;i<4;i++){
      if(GlobalVariableSet(g_key+"."+keys[i],updated[i])!=0)continue;
      for(int j=0;j<i;j++)SetSaved(keys[j],old[j]);
      Notify("Could not save the exit rule");
      return;
   }
   GlobalVariablesFlush();
   ReadCloseOptions();
   ResetCloseDraft();
   close_settings_saved=true;
   Dirty();
}

void LoadCloseRules()
{
   ReadCloseOptions();
   int n=(int)Saved("exitCount",0);
   if(g_rule_closing==0||n<1||n>8192){ArrayResize(g_rule_ids,0);return;}
   ArrayResize(g_rule_ids,n);
   for(int i=0;i<n;i++){
      ulong high=(ulong)Saved("exitHi"+(string)i,0),low=(ulong)Saved("exitLo"+(string)i,0);
      g_rule_ids[i]=(high<<32)|low;
   }
}
bool RuleHasID(ulong id)
{
   for(int i=0;i<ArraySize(g_rule_ids);i++)if(g_rule_ids[i]==id)return true;
   return false;
}
void FinishCloseRule()
{
   // Disable only after disappearance of every captured position identifier.
   if(g_rule_closing==2)SetSaved("exitGainOn",0);
   if(g_rule_closing==3)SetSaved("exitLossOn",0);
   SetSaved("exitJob",0);SetSaved("exitCount",0);
   g_rule_closing=0;ArrayResize(g_rule_ids,0);ReadCloseOptions();
   Notify("Automatic closing of captured positions completed");Audit("Automatic close completed",0,"Positions captured when the threshold was reached");
}
void DriveCloseRule()
{
   if(g_rule_closing==0||!Lease("closeRules"))return;
   int remain=0;
   for(int i=0;i<PositionsTotal();i++)if(PositionGetTicket(i)>0&&RuleHasID((ulong)PositionGetInteger(POSITION_IDENTIFIER)))remain++;
   if(remain==0){FinishCloseRule();return;}
   if(g_bulk_active||!CanTrade()||GetTickCount64()-g_rule_last_attempt<5000)return;
   g_rule_last_attempt=GetTickCount64();
   // Capture only the original identifiers, including after a restart or a partial close.
   // New positions and pending orders never expand this job.
   if(!Lease("bulkclose"))return;
   ArrayResize(g_bulk,0);
   for(int i=0;i<PositionsTotal();i++){
      ulong ticket=PositionGetTicket(i);if(ticket==0||!RuleHasID((ulong)PositionGetInteger(POSITION_IDENTIFIER)))continue;
      BulkCloseLeg leg={};leg.ticket=ticket;leg.position_id=(ulong)PositionGetInteger(POSITION_IDENTIFIER);
      leg.symbol=PositionGetString(POSITION_SYMBOL);leg.pair=-1;
      int n=ArraySize(g_bulk);ArrayResize(g_bulk,n+1);g_bulk[n]=leg;
   }
   if(ArraySize(g_bulk)==0)return;
   g_bulk_active=true;g_bulk_close_by_disabled=false;g_bulk_status="Tracking automatic close";BulkCloseTimer();
}
bool BeginCloseRule(int kind)
{
   if(g_rule_closing>0||g_bulk_active||!Lease("closeRules"))return false;
   ReadCloseOptions();
   if(g_rule_closing>0)return false;
   if(kind==2&&(!g_close_gain_on||g_open_net<g_close_gain))return false;
   if(kind==3&&(!g_close_loss_on||g_open_net>g_close_loss))return false;
   ArrayResize(g_rule_ids,0);
   for(int i=0;i<PositionsTotal();i++)if(PositionGetTicket(i)>0){
      int n=ArraySize(g_rule_ids);ArrayResize(g_rule_ids,n+1);g_rule_ids[n]=(ulong)PositionGetInteger(POSITION_IDENTIFIER);
   }
   if(ArraySize(g_rule_ids)==0)return false;
   for(int i=0;i<ArraySize(g_rule_ids);i++){
      SetSaved("exitHi"+(string)i,(double)(g_rule_ids[i]>>32));
      SetSaved("exitLo"+(string)i,(double)(g_rule_ids[i]&0xFFFFFFFF));
   }
   SetSaved("exitCount",ArraySize(g_rule_ids));SetSaved("exitJob",kind);GlobalVariablesFlush();
   g_rule_closing=kind;g_rule_last_attempt=0;DriveCloseRule();return true;
}
double OpenPositionNet()
{
   double net=0;
   for(int i=0;i<PositionsTotal();i++){
      if(PositionGetTicket(i)==0)continue;
      ulong id=(ulong)PositionGetInteger(POSITION_IDENTIFIER);
      double volume=PositionGetDouble(POSITION_VOLUME);
      net+=PositionGetDouble(POSITION_PROFIT)+PositionGetDouble(POSITION_SWAP)-volume*cfg.close_fee_per_lot;
      if(!HistorySelectByPosition(id))continue;
      double fees=0,entry_volume=0;
      for(int j=0;j<HistoryDealsTotal();j++){
         ulong deal=HistoryDealGetTicket(j);long entry=HistoryDealGetInteger(deal,DEAL_ENTRY);
         if(entry!=DEAL_ENTRY_IN&&entry!=DEAL_ENTRY_INOUT)continue;
         entry_volume+=HistoryDealGetDouble(deal,DEAL_VOLUME);
         fees+=HistoryDealGetDouble(deal,DEAL_COMMISSION)+HistoryDealGetDouble(deal,DEAL_FEE);
      }
      if(entry_volume>0)net+=fees*MathMin(1.0,volume/entry_volume);
   }
   return net;
}
void AutoCloseTimer()
{
   ReadCloseOptions();
   if(g_rule_closing>0){
      if(ArraySize(g_rule_ids)==0)LoadCloseRules();
      DriveCloseRule();return;
   }
   static ulong checked=0;ulong now=GetTickCount64();if(now-checked<750)return;checked=now;
   g_open_net=OpenPositionNet();
   if(PositionsTotal()==0)return;
   if(g_close_gain_on&&g_open_net>=g_close_gain)BeginCloseRule(2);
   else if(g_close_loss_on&&g_open_net<=g_close_loss)BeginCloseRule(3);
}
bool ConfirmDailyEntry()
{
   if(g_rule_closing>0){Notify("Automatic closing is in progress; try again when finished");return false;}
   if(cfg.daily_limit<=0||!g_day_locked)return true;
   return MessageBox(LocalizeText("The daily loss threshold has been reached.\nToday's result "+Cash(g_daily_net)+"\nSubmit this order after acknowledging the warning?"),"Alireza",MB_YESNO|MB_ICONWARNING)==IDYES;
}
#endif
