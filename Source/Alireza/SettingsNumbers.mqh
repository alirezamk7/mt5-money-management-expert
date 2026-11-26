struct SettingNumberControl
{
   string id;
   double value,step,minimum,maximum;
   bool whole;
};

SettingNumberControl setting_numbers[];

void NumberField(string id,string title,string text,int buttonWidth=34)
{
   ControlY(id,title);
   int x=FormX(),w=ControlWidth();
   Button(id+"Minus","−",x,g_cy,buttonWidth,34,C_CARD,C_TEXT);
   Edit(id,text,x+buttonWidth+UI_GAP,g_cy,w-2*(buttonWidth+UI_GAP),34);
   Button(id+"Plus","+",x+w-buttonWidth,g_cy,buttonWidth,34,C_CARD,C_TEXT);
   g_cy+=34+UI_GAP+3;
}

void SettingsNumber(string id,string title,double value,double step,double minimum,double maximum,int decimals=0,bool whole=false)
{
   int i=ArraySize(setting_numbers);
   ArrayResize(setting_numbers,i+1,48);
   setting_numbers[i].id=id;
   setting_numbers[i].value=value;
   setting_numbers[i].step=step;
   setting_numbers[i].minimum=minimum;
   setting_numbers[i].maximum=maximum;
   setting_numbers[i].whole=whole;
   NumberField(id,title,N(value,decimals));
}

int FindSettingNumber(string id)
{
   for(int i=0;i<ArraySize(setting_numbers);i++)if(setting_numbers[i].id==id)return i;
   return -1;
}

double AdjustSettingNumber(double value,double step,double minimum,double maximum,int direction)
{
   return MathMax(minimum,MathMin(maximum,NormalizeDouble(value+direction*step,8)));
}

bool ApplySettingNumber(int idx,double value)
{
   if(idx<0||idx>=ArraySize(setting_numbers))return false;
   if(value<setting_numbers[idx].minimum||value>setting_numbers[idx].maximum
      ||(setting_numbers[idx].whole&&value!=MathFloor(value))){
      Notify("Value is outside the permitted range");
      return false;
   }
   string id=setting_numbers[idx].id;
   if(id=="fontSize"){
      ui_font_size=(int)value;
      g_dropdown="";
      SetSaved("fontSize",value);
   }
   else if(id=="scoreThreshold")cfg.score_threshold=value;
   else if(id=="goldLimit")cfg.gold_lots=value;
   else if(id=="countWarning")cfg.daily_entry_warning=(int)value;
   else if(id=="pipSize"){g_pip_size=value;SetSaved("pip."+_Symbol,value);}
   else if(id=="fee")cfg.close_fee_per_lot=value;
   else if(id=="beBuffer")cfg.be_buffer=value;
   else if(id=="beCash")cfg.be_cash=value;
   else if(id=="stageGap"){cfg.stage_gap=value;InvalidateLegs();}
   else if(id=="swingBuffer"||id=="swingGeneral")cfg.swing_buffer=value;
   else if(id=="rsiPeriod")cfg.rsi_period=(int)value;
   else if(id=="rsiMA")cfg.rsi_ma=(int)value;
   else if(id=="utc")cfg.news_utc_hours=value;
   else if(id=="newsBefore")cfg.news_before_minutes=(int)value;
   else if(id=="atrPeriod")cfg.atr_period=(int)value;
   else if(id=="atrMult")cfg.atr_mult=value;
   else if(id=="trailStart")cfg.trail_start_r=value;
   else if(id=="step")cfg.step_r=value;
   else if(id=="distance")cfg.distance_r=value;
   else if(id=="pivotLeft")cfg.pivot_left=(int)value;
   else if(id=="pivotRight")cfg.pivot_right=(int)value;
   else if(StringFind(id,"stage2")==0)cfg.stage_w2[(int)StringToInteger(StringSubstr(id,6))]=value;
   else if(StringFind(id,"stage3")==0)cfg.stage_w3[(int)StringToInteger(StringSubstr(id,6))]=value;
   else if(StringFind(id,"emaPeriod")==0){
      int i=(int)StringToInteger(StringSubstr(id,9));
      for(int j=0;j<ArraySize(tool_periods);j++){
         if(j!=i&&tool_periods[j]==value){Notify("Duplicate EMA period");return false;}
      }
      if(tool_periods[i]==value)return true;
      for(int slot=0;slot<tool_slots;slot++){
         if(ema_handles[slot][i]!=INVALID_HANDLE)IndicatorRelease(ema_handles[slot][i]);
         ema_handles[slot][i]=INVALID_HANDLE;
         if(ema_choice[slot]==i){
            ClearLiveEMA(slot);
            tool_layers[TK_EMA][slot].dirty=true;
         }
      }
      tool_periods[i]=(int)value;
      SaveToolPeriods();
   }
   else return false;
   setting_numbers[idx].value=value;
   MarkSettingsDirty();
   Dirty();
   return true;
}

bool StepSettingNumber(string id)
{
   if(g_settings<0||StringLen(id)<=4)return false;
   int length=StringLen(id),direction=0;
   if(StringSubstr(id,length-4)=="Plus")direction=1;
   else if(length>5&&StringSubstr(id,length-5)=="Minus")direction=-1;
   if(direction==0)return false;
   int idx=FindSettingNumber(StringSubstr(id,0,length-(direction>0?4:5)));
   if(idx<0)return false;
   double value=AdjustSettingNumber(setting_numbers[idx].value,setting_numbers[idx].step,
      setting_numbers[idx].minimum,setting_numbers[idx].maximum,direction);
   ApplySettingNumber(idx,value);
   return true;
}
