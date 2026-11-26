#ifndef ALIREZA_CARDS023
#define ALIREZA_CARDS023
struct SectionCard { string id; int y,h; };
SectionCard ui_cards[];int ui_card_stack[8],ui_card_depth=0;
void EndCard()
{
   if(ui_card_depth<=0)return;
   int index=ui_card_stack[--ui_card_depth];ui_cards[index].h=MathMax(40,g_cy-ui_cards[index].y+9);g_cy+=23;
}
void EndAllCards(){while(ui_card_depth>0)EndCard();}
void BeginCard(string id,string title)
{
   if(ui_card_depth>=8)return;
   int index=ArraySize(ui_cards);ArrayResize(ui_cards,index+1);ui_cards[index].id=id;ui_cards[index].y=g_cy;ui_cards[index].h=0;ui_card_stack[ui_card_depth++]=index;
   g_cy+=9;
   if(title!=""){Label(id,title,g_x+24,g_cy,g_width-48,C_ACCENT,FontSize()+1);g_cy+=29;Rect("sectionRule:"+id,g_x+24,g_cy,g_width-48,1,SettingsBlend(C_EDGE,C_ACCENT,0.78),C_EDGE);g_cy+=11;}
}
void Section(string id,string title){EndAllCards();BeginCard(id,title);}
void PaintCard(int x,int y,int w,int h,color fill,color border,int radius=10)
{
   if(h<=0||w<=0||!IntersectsViewport(y,h))return;
   int left=x-g_x,top=UIY(y)-g_y,height=UIH(h),r=MathMin(radius,MathMin(w,height)/2);
   int first=g_clip?MathMax(top,UIY(g_top)-g_y):MathMax(0,top);
   int last=g_clip?MathMin(top+height,UIY(g_bottom)-g_y):MathMin(ui_surface_h,top+height);
   for(int row=first;row<last;row++){
      int local=row-top,inset=0,dy=local<r?r-local-1:(local>=height-r?local-(height-r):0);
      if(dy>0)inset=r-(int)MathSqrt(MathMax(0,r*r-dy*dy));
      int a=left+inset,b=left+w-inset-1;
      ui_backdrop.FillRectangle(a,row,b,row,ColorToARGB(border));
      if(local>0&&local<height-1&&b>a+1)ui_backdrop.FillRectangle(a+1,row,b-1,row,ColorToARGB(fill));
   }
}
void PaintSections()
{
   bool previous=g_clip;g_clip=true;
   for(int i=0;i<ArraySize(ui_cards);i++)PaintCard(g_x+10,ui_cards[i].y,g_width-20,ui_cards[i].h,SettingsBlend(C_CARD,C_BG,0.88),SettingsBlend(C_EDGE,C_ACCENT,0.78));
   g_clip=previous;
}
int FormX(){return g_x+24+(IsRTL()||StackedFields()?0:FormWidth()-ControlWidth());}
int FormWidth(){return g_width-48;}
bool StackedFields(){return FontSize()>14||g_width<480;}
int ControlWidth(){return StackedFields()?FormWidth():(int)(FormWidth()*0.64);}
int ControlY(string id,string title)
{
   int x=FormX(),w=ControlWidth();
   if(StackedFields()){Label("fieldTitle:"+id,title,x,g_cy,FormWidth(),C_MUTED);g_cy+=28;}
   else Label("fieldTitle:"+id,title,IsRTL()?x+w+12:g_x+24,g_cy+4,FormWidth()-w-12,C_MUTED);
   return g_cy;
}
void CenterText(string id,string text,int x,int y,int w,color ink,int size=0)
{
   int fs=size>0?size:FontSize();uint tw=0,th=0;TextSetFont(PanelFont(),-fs*10);TextGetSize(text,tw,th);
   Label(id,text,x+MathMax(0,(w-(int)tw)/2),y,MathMin(w,(int)tw+3),ink,fs,false);
}
void LiveOrderCard(double volume,double risk,double profit,double margin,double entry)
{
   Section("calcTitle","Live order calculation");int x=FormX(),w=FormWidth();
   Rect("volumeHero",x,g_cy,w,59,SettingsBlend(C_CONFIRM,C_CARD,0.35),SettingsBlend(C_CONFIRM,C_EDGE,0.35));
   Label("volumeTitle","Volume",x+w-66,g_cy+7,52,C_MUTED,FontSize()-1);
   CenterText("volumeValue",N(volume,MathMax(2,LotDigits()))+" lot",x+12,g_cy+20,w-24,C_TEXT,FontSize()+3);g_cy+=68;
   string labels[]={"Risk","Target profit","R multiple"};string values[]={Cash(risk),Cash(profit),N(risk>0?profit/risk:0)};
   if(StackedFields()){
      for(int i=0;i<3;i++){Label("metricTitle"+(string)i,labels[i],x+w*2/3,g_cy+3,w/3,C_MUTED);Label("metricValue"+(string)i,values[i],x,g_cy,w*2/3-8,C_GREEN,FontSize()+1,false);g_cy+=34;}
   }else{
      int cell=w/3;
      for(int i=0;i<3;i++){int cx=x+(2-i)*cell;CenterText("metricTitle"+(string)i,labels[i],cx,g_cy,cell,C_MUTED,FontSize()-1);CenterText("metricValue"+(string)i,values[i],cx,g_cy+26,cell,C_GREEN,FontSize()+1);if(i<2)Rect("metricLine"+(string)i,cx-2,g_cy,1,61,C_EDGE,C_EDGE);}
      g_cy+=72;
   }
   TextRow("orderEntry","Entry: "+N(entry,_Digits),C_MUTED);TextRow("orderMargin","Margin: "+Cash(margin),C_MUTED);
}
#endif
