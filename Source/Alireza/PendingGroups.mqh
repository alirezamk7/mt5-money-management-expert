#ifndef ALIREZA_PENDING_GROUPS
#define ALIREZA_PENDING_GROUPS
struct GroupLeg { string group,symbol; ulong ticket; };
GroupLeg g_group_legs[];
bool PendingType(ENUM_ORDER_TYPE type)
{
   return type==ORDER_TYPE_BUY_LIMIT||type==ORDER_TYPE_SELL_LIMIT||type==ORDER_TYPE_BUY_STOP||type==ORDER_TYPE_SELL_STOP||type==ORDER_TYPE_BUY_STOP_LIMIT||type==ORDER_TYPE_SELL_STOP_LIMIT;
}
string GroupFromComment(string comment)
{
   if(StringFind(comment,"A13-")!=0&&StringFind(comment,"A14-")!=0)return "";
   int slash=StringFind(comment,"/");return slash>4?StringSubstr(comment,0,slash):"";
}
void AddGroupLeg(string group,string symbol,ulong ticket)
{
   for(int i=0;i<ArraySize(g_group_legs);i++)if(g_group_legs[i].ticket==ticket)return;
   int n=ArraySize(g_group_legs);ArrayResize(g_group_legs,n+1);g_group_legs[n].group=group;g_group_legs[n].symbol=symbol;g_group_legs[n].ticket=ticket;
}
void RegisterPendingLeg(string group,string symbol,ulong ticket)
{
   if(group==""||ticket==0)return;AddGroupLeg(group,symbol,ticket);g_last_pending_group=group;
   int f=FileOpen(g_root+"\\pending_groups.csv",FILE_READ|FILE_WRITE|FILE_CSV|FILE_COMMON|FILE_ANSI|FILE_SHARE_READ,';',CP_UTF8);
   if(f==INVALID_HANDLE){Notify("Order group saved in memory; file save failed");return;}
   FileSeek(f,0,SEEK_END);FileWrite(f,group,symbol,U(ticket));FileClose(f);
}
void LoadPendingGroups()
{
   ArrayResize(g_group_legs,0);int f=FileOpen(g_root+"\\pending_groups.csv",FILE_READ|FILE_CSV|FILE_COMMON|FILE_ANSI|FILE_SHARE_READ,';',CP_UTF8);
   if(f!=INVALID_HANDLE){while(!FileIsEnding(f)){string group=FileReadString(f),symbol=FileReadString(f);ulong ticket=(ulong)StringToInteger(FileReadString(f));if(ticket>0&&group!="")AddGroupLeg(group,symbol,ticket);}FileClose(f);}
   long latest=0;
   for(int i=0;i<OrdersTotal();i++){
      ulong ticket=OrderGetTicket(i);if(ticket==0||OrderGetString(ORDER_SYMBOL)!=_Symbol||OrderGetInteger(ORDER_MAGIC)!=InpMagic||!PendingType((ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE)))continue;
      string group="";for(int j=0;j<ArraySize(g_group_legs);j++)if(g_group_legs[j].ticket==ticket&&g_group_legs[j].symbol==_Symbol){group=g_group_legs[j].group;break;}
      if(group=="")group=GroupFromComment(OrderGetString(ORDER_COMMENT));
      if(group=="")continue;AddGroupLeg(group,_Symbol,ticket);long time=OrderGetInteger(ORDER_TIME_SETUP_MSC);
      if(time>=latest){latest=time;g_last_pending_group=group;g_last_pending=ticket;}
   }
}
bool SamePendingGroup(string wanted,string current_symbol,string recorded_group,string recorded_symbol)
{
   return wanted!=""&&wanted==recorded_group&&current_symbol==recorded_symbol;
}
int PendingGroupCount()
{
   int n=0;for(int i=0;i<ArraySize(g_group_legs);i++)if(SamePendingGroup(g_last_pending_group,_Symbol,g_group_legs[i].group,g_group_legs[i].symbol)&&OrderSelect(g_group_legs[i].ticket)&&OrderGetString(ORDER_SYMBOL)==_Symbol&&PendingType((ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE)))n++;
   return n;
}
void CancelPendingGroup()
{
   string group=g_last_pending_group;int attempted=0,accepted=0;
   for(int i=0;i<ArraySize(g_group_legs);i++){
      if(!SamePendingGroup(group,_Symbol,g_group_legs[i].group,g_group_legs[i].symbol))continue;
      ulong ticket=g_group_legs[i].ticket;
      if(!OrderSelect(ticket)||OrderGetString(ORDER_SYMBOL)!=_Symbol||!PendingType((ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE)))continue;
      attempted++;if(CancelPending(ticket))accepted++;
   }
   int left=PendingGroupCount();g_reconcile=true;
   Notify("Group cancellation "+_Symbol+": "+(string)accepted+" of "+(string)attempted+" accepted | Pending remaining "+(string)left+"; other orders retained");
   Audit("Pending-group cancellation",0,group+" | "+_Symbol+" | Accepted="+(string)accepted+" | Remaining="+(string)left);
}
#endif
