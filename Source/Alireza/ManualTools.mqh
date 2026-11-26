string AnchorName(int kind,int slot,int edge)
{
   return TOOL_PREFIX+"ANCHOR_"+(string)kind+"_"+(string)slot+"_"+(string)edge;
}
string AnchorKey(int kind,int slot,int edge)
{
   return ToolPersistKey(kind,tool_tf[slot])+".a"+(string)edge;
}
bool ReadManualAnchor(int kind,int slot,int edge,datetime &a,double &p,datetime &b,double &q)
{
   string key=AnchorKey(kind,slot,edge);
   if(!GlobalVariableCheck(key+".set")||GlobalVariableGet(key+".set")!=1)return false;
   a=(datetime)GlobalVariableGet(key+".t1");b=(datetime)GlobalVariableGet(key+".t2");
   p=GlobalVariableGet(key+".p1");q=GlobalVariableGet(key+".p2");
   return a>0&&b>a&&p>0&&q>0;
}
void DrawAnchor(int kind,int slot,int edge,datetime a,double p,datetime b,double q,color ink)
{
   string name=AnchorName(kind,slot,edge);
   ObjectCreate(0,name,OBJ_TREND,0,a,p,b,q);
   ObjectSetInteger(0,name,OBJPROP_COLOR,ink);ObjectSetInteger(0,name,OBJPROP_STYLE,STYLE_DASH);
   ObjectSetInteger(0,name,OBJPROP_WIDTH,2);ObjectSetInteger(0,name,OBJPROP_SELECTABLE,true);
   ObjectSetInteger(0,name,OBJPROP_SELECTED,true);ObjectSetInteger(0,name,OBJPROP_RAY_RIGHT,kind==TK_TREND);
   ObjectSetInteger(0,name,OBJPROP_BACK,false);ObjectSetInteger(0,name,OBJPROP_ZORDER,8);
   ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
   ObjectSetString(0,name,OBJPROP_TOOLTIP,TfName(tool_tf[slot])+(kind==TK_FIB?" Fibonacci anchors — drag endpoints":" Trendline — drag endpoints"));
}
void RemoveAnchorObjects(int kind,int slot)
{
   for(int edge=0;edge<2;edge++)ObjectDelete(0,AnchorName(kind,slot,edge));
}
void ClearManualAnchor(int kind,int slot)
{
   for(int edge=0;edge<2;edge++)GlobalVariableDel(AnchorKey(kind,slot,edge)+".set");
}
void ResetManualAnchors()
{
   for(int slot=0;slot<tool_slots;slot++){
      ClearManualAnchor(TK_FIB,slot);ClearManualAnchor(TK_TREND,slot);
      tool_layers[TK_FIB][slot].dirty=true;tool_layers[TK_TREND][slot].dirty=true;
   }
   Notify("Tool anchors are recalculated from waves and swings");
}
void SaveDraggedAnchor(string name)
{
   string parts[];string suffix=StringSubstr(name,StringLen(TOOL_PREFIX+"ANCHOR_"));
   if(StringSplit(suffix,'_',parts)!=3)return;
   int kind=(int)StringToInteger(parts[0]),slot=(int)StringToInteger(parts[1]),edge=(int)StringToInteger(parts[2]);
   if((kind!=TK_TREND&&kind!=TK_FIB)||slot<0||slot>=tool_slots||edge<0||edge>1)return;
   datetime a=(datetime)ObjectGetInteger(0,name,OBJPROP_TIME,0),b=(datetime)ObjectGetInteger(0,name,OBJPROP_TIME,1);
   double p=ObjectGetDouble(0,name,OBJPROP_PRICE,0),q=ObjectGetDouble(0,name,OBJPROP_PRICE,1);
   if(a>b){datetime swap=a;a=b;b=swap;double value=p;p=q;q=value;}
   if(a==b||p<=0||q<=0){Notify("The two anchors need different times and valid prices");tool_layers[kind][slot].dirty=true;return;}
   string key=AnchorKey(kind,slot,edge);
   GlobalVariableSet(key+".t1",(double)a);GlobalVariableSet(key+".t2",(double)b);
   GlobalVariableSet(key+".p1",p);GlobalVariableSet(key+".p2",q);GlobalVariableSet(key+".set",1);
   tool_layers[kind][slot].dirty=true;GlobalVariablesFlush();
}
