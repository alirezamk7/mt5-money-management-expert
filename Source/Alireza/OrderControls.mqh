void Segments(string id,string title,string options,int selected)
{
   string names[];int n=StringSplit(options,'|',names);int x=FormX(),width=(ControlWidth()-UI_GAP*(n-1))/n;ControlY(id,title);
   for(int i=0;i<n;i++){color active=id=="side"?(i==0?C_GREEN:C_RED):C_ACCENT;Button("choice:"+id+":"+(string)i,names[i],x+(IsRTL()?n-1-i:i)*(width+UI_GAP),g_cy,width,34,i==selected?active:C_CARD,C_TEXT);}
   g_cy+=34+UI_GAP+3;
}
void UpdateQuickQuotes()
{
   if(g_tab!=1||g_risk_tab!=2||g_settings>=0||g_collapsed)return;
   static double bid=0,ask=0;MqlTick q={};if(!SymbolInfoTick(_Symbol,q)||(bid==q.bid&&ask==q.ask))return;
   bid=q.bid;ask=q.ask;
   int width=MathMax(8,(g_width-36-2*UI_GAP)/3-20);
   string sell="SELL  "+N(bid,_Digits),buy="BUY  "+N(ask,_Digits);
   ObjectSetString(0,UI_PREFIX+"buttonText:quickSell",OBJPROP_TEXT,FitText(sell,width,FontSize()));
   ObjectSetString(0,UI_PREFIX+"buttonText:quickBuy",OBJPROP_TEXT,FitText(buy,width,FontSize()));
   ObjectSetString(0,UI_PREFIX+"buttonText:quickSell",OBJPROP_TOOLTIP,sell);
   ObjectSetString(0,UI_PREFIX+"buttonText:quickBuy",OBJPROP_TOOLTIP,buy);
}
void DrawQuick()
{
   TitleRow("quickTitle","Quick order - "+_Symbol);
   MqlTick q={};SymbolInfoTick(_Symbol,q);
   int x=g_x+18,w=(g_width-36-2*UI_GAP)/3;
   Button("quickSell","SELL  "+N(q.bid,_Digits),x,g_cy,w,45,C_RED,C_TEXT);
   int arrow=MathMin(34,w/4);
   Button("quickLotMinus","−",x+w+UI_GAP,g_cy,arrow,45,C_CARD,C_TEXT);
   Edit("quickLot",N(g_quick_lots,MathMax(2,LotDigits())),x+w+2*UI_GAP+arrow,g_cy,w-2*(arrow+UI_GAP),45);
   Button("quickLotPlus","+",x+2*w+UI_GAP-arrow,g_cy,arrow,45,C_CARD,C_TEXT);
   Button("quickBuy","BUY  "+N(q.ask,_Digits),x+2*(w+UI_GAP),g_cy,w,45,C_GREEN,C_TEXT);g_cy+=54;
   Segments("quickStop","Stop loss","Recent swing|ATR x 1.5",g_quick_atr?1:0);
   Field("quickBuffer","Stop buffer in points",N(g_quick_buffer,0));
   Field("quickRR","Reward / risk",N(g_quick_rr,2));
   TitleRow("quickCloseSection","Close positions");
   WideButton("closeAll","Close all open account positions",C_RED);
   WideButton("closeSymbol","Close all positions for this symbol - "+_Symbol,C_ORANGE);
   TitleRow("autoCloseTitle","Automatically close open account positions");
   TextRow("openNet","Open net: "+Cash(g_open_net),C_MUTED);
   Check("autoGain","Close at profit",close_gain_toggle_edited?close_gain_toggle:g_close_gain_on);
   Field("closeGain","Zero = estimated break-even",close_gain_edited?close_gain_draft:N(g_close_gain));
   Check("autoLoss","Close at loss",close_loss_toggle_edited?close_loss_toggle:g_close_loss_on);
   Field("closeLoss","Use a negative number",close_loss_edited?close_loss_draft:N(g_close_loss));
   int confirmX=FormX(),confirmWidth=FormWidth();
   bool draft=HasCloseDraft();
   Button("autoConfirm","Confirm",confirmX+confirmWidth-104,g_cy,104,34,draft?C_ACCENT:C_CARD,C_TEXT);
   BoxText("autoConfirmation",draft?"Awaiting confirmation":(close_settings_saved?"Saved":""),confirmX,g_cy,confirmWidth-104-UI_GAP,34,draft?C_MUTED:C_GREEN);
   g_cy+=34+UI_GAP+3;
   if(g_rule_closing>0)WrapRow("closeProgress","Tracking position closure | "+g_bulk_status,C_ORANGE);
   if(g_quick_unknown)WideButton("quickAck","I checked quick-order history",C_ORANGE);
}
int LotDigits(){
   double step=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   for(int n=0;n<8;n++)if(MathAbs(NormalizeDouble(step,n)-step)<1e-10)return n;
   return 8;
}
double RiskStep(){return cfg.risk_mode==0?0.1:(cfg.risk_mode==1?1.0:SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP));}
void DrawRiskValue()
{
   NumberField("risk",cfg.risk_mode==0?"Order risk (%)":(cfg.risk_mode==1?"Risk amount":"Total volume (lots)"),
      N(cfg.risk_value,MathMax(2,cfg.risk_mode==2?LotDigits():2)));
}
void DrawRemaining()
{
   TitleRow("remaining","Remaining stage preview");
   WrapRow("remainingHelp","Adjust entry, stop and target lines on the chart.",C_MUTED);
   MqlTick quote={};SymbolInfoTick(_Symbol,quote);
   double v,r,p,m;string error;bool valid=CalculateBatch(v,r,p,m,error);
   Field("orderBuffer","Stage buffer (points)",N(g_order_buffer,1));
   for(int i=g_next_leg;i<g_leg_count;i++){
      TextRow("tail"+(string)i,"Stage "+(string)(i+1)+" | "+LegCaption(i,quote)+" | "+N(g_legs[i].entry,_Digits),C_TEXT);
      if(cfg.risk_mode==2)Field("tailBudget"+(string)i,"Selected stage volume",N(g_leg_budget[i],MathMax(2,LotDigits())));
      else TextRow("tailBudget"+(string)i,"Stage risk allocation "+Cash(g_leg_budget[i]),C_MUTED);
      if(g_leg_error[i]!="")WrapRow("tailIssue"+(string)i,g_leg_error[i],C_ORANGE);
      else if(g_legs[i].volume>0)TextRow("tailLot"+(string)i,N(g_legs[i].volume,MathMax(2,LotDigits()))+" lot | "+Cash(g_legs[i].risk),C_MUTED);
   }
   if(!valid)WrapRow("tailError",error,C_ORANGE);
   if(g_submission==4)WideButton("ackUnknown","I checked history; finish this preview",C_ORANGE);
   else WideButton("sendRemaining","Submit remaining stages",C_CONFIRM);
   WideButton("cancelPreview","Cancel remaining stage preview",C_CANCEL);
}

