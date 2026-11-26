#property strict
void OnStart(){
 const string symbol="ARPublicDemo";CustomSymbolCreate(symbol,"Public documentation");
 CustomSymbolSetInteger(symbol,SYMBOL_DIGITS,5);CustomSymbolSetDouble(symbol,SYMBOL_POINT,0.00001);
 CustomSymbolSetDouble(symbol,SYMBOL_TRADE_TICK_SIZE,0.00001);CustomSymbolSetDouble(symbol,SYMBOL_TRADE_TICK_VALUE,1);
 CustomSymbolSetDouble(symbol,SYMBOL_TRADE_CONTRACT_SIZE,100000);CustomSymbolSetDouble(symbol,SYMBOL_VOLUME_MIN,0.01);CustomSymbolSetDouble(symbol,SYMBOL_VOLUME_MAX,100);CustomSymbolSetDouble(symbol,SYMBOL_VOLUME_STEP,0.01);
 CustomSymbolSetString(symbol,SYMBOL_CURRENCY_BASE,"EUR");CustomSymbolSetString(symbol,SYMBOL_CURRENCY_PROFIT,"USD");CustomSymbolSetString(symbol,SYMBOL_CURRENCY_MARGIN,"EUR");
 CustomSymbolSetInteger(symbol,SYMBOL_TRADE_MODE,SYMBOL_TRADE_MODE_FULL);CustomSymbolSetInteger(symbol,SYMBOL_TRADE_CALC_MODE,SYMBOL_CALC_MODE_FOREX);
 CustomSymbolSetString(symbol,SYMBOL_DESCRIPTION,"Illustrative synthetic prices - documentation only");
 MqlRates rates[];ArrayResize(rates,1800);datetime start=StringToTime("2026.11.24 00:00");
 for(int i=0;i<1800;i++){rates[i].time=start+i*60;rates[i].open=1.10+0.002*MathSin(i/31.0)+i*0.000002;rates[i].close=rates[i].open+0.00012*MathSin(i*1.7);rates[i].high=MathMax(rates[i].open,rates[i].close)+0.00015;rates[i].low=MathMin(rates[i].open,rates[i].close)-0.00015;rates[i].tick_volume=80+i%50;rates[i].real_volume=0;rates[i].spread=10;}
 int count=CustomRatesUpdate(symbol,rates);SymbolSelect(symbol,true);MqlTick ticks[];ArrayResize(ticks,1);ticks[0].time=rates[1799].time+59;ticks[0].time_msc=(long)ticks[0].time*1000;ticks[0].bid=rates[1799].close;ticks[0].ask=ticks[0].bid+0.00010;ticks[0].last=ticks[0].bid;ticks[0].flags=TICK_FLAG_BID|TICK_FLAG_ASK|TICK_FLAG_LAST;CustomTicksAdd(symbol,ticks);
 FolderCreate("Public030");int f=FileOpen("Public030\\seed-result.txt",FILE_WRITE|FILE_TXT);if(f!=INVALID_HANDLE){FileWriteString(f,"Synthetic bars="+(string)count);FileClose(f);}
}
