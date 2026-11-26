#ifndef ALIREZA_CHECKLIST_HELPERS
#define ALIREZA_CHECKLIST_HELPERS
string ContextHint(int tf){return "Manual context observations";}
string ReferenceWarning(){return "";}
int PieceWidth(string text,int size,bool latin=false)
{
   uint w=0,h=0;TextSetFont(latin?"Tahoma":PanelFont(),-size*10);TextGetSize(text,w,h);return (int)w+7;
}
void MixedCheck(string id,string before,string latin,string after,bool checked)
{
   int y=g_cy;Check(id,"",checked);if(!Visible(y,32))return;
   int size=FontSize(),left=g_x+28,available=g_width-88;
   int bw=before==""?0:PieceWidth(before,size),lw=PieceWidth(latin,size,true);
   string tail=FitText(after,MathMax(8,available-bw-lw-7),size);
   int aw=tail==""?0:PieceWidth(tail,size),total=bw+lw+aw;
   int right=left+(available+total)/2;
   if(bw>0){BoxText("mixedBefore:"+id,before,right-bw,y,bw,32,C_TEXT,size,"",0);right-=bw;}
   BoxText("mixedLatin:"+id,latin,right-lw,y,lw,32,C_TEXT,size,"Tahoma",0);right-=lw;
   if(aw>0)BoxText("mixedAfter:"+id,tail,right-aw,y,aw,32,C_TEXT,size,"",0);
}
void DrawPhotoChoice()
{
   string options="No position / before entry";ArrayResize(g_photo_choices,1);g_photo_choices[0]=0;int selected=0;
   for(int i=0;i<PositionsTotal();i++){
      ulong ticket=PositionGetTicket(i);if(ticket==0||PositionGetString(POSITION_SYMBOL)!=_Symbol)continue;
      int n=ArraySize(g_photo_choices);ArrayResize(g_photo_choices,n+1);g_photo_choices[n]=ticket;options+="|#"+U(ticket)+" "+_Symbol;if(ticket==g_selected)selected=n;
   }
   if(ArraySize(g_photo_choices)>1)Drop("photoPosition","Position linked to screenshot",options,selected);
}
void CountdownValues(int seconds,int &hours,int &minutes)
{
   int total=(int)MathMax(0,MathCeil(seconds/60.0));hours=(int)MathFloor(total/60.0);minutes=total%60;
}
void DrawCountdown(string id,int seconds,int y)
{
   if(seconds<=0){Label(id,"Scheduled release time has passed",g_x+34,y,g_width-84,C_MUTED,FontSize()-2);return;}
   int hours,minutes;CountdownValues(seconds,hours,minutes);int size=MathMax(8,FontSize()-2),right=g_x+g_width-50;
   string pieces[4]={(string)hours,"hours and",(string)minutes,"minutes until release"};
   for(int j=0;j<4;j++){
      bool latin=j==0||j==2;int w=PieceWidth(pieces[j],size,latin);
      Label(id+(string)j,pieces[j],right-w,y,w,C_MUTED,size);
      if(latin)UISetS(UI_PREFIX+id+(string)j,OBJPROP_FONT,"Tahoma");right-=w;
   }
}
#endif
