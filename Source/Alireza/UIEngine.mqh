#ifndef ALIREZA_UI_ENGINE
#define ALIREZA_UI_ENGINE
#define UI_GAP 7
#include <Canvas\Canvas.mqh>
#include "Appearance.mqh"
#include "Fonts023.mqh"

// Retained UI: one rounded bitmap surface, native text/edit controls and in-memory hit regions.
// No chart-wide enumeration or synchronous ObjectFind in the render path.
struct UIIntProp { ENUM_OBJECT_PROPERTY_INTEGER key; long value; };
struct UIStrProp { ENUM_OBJECT_PROPERTY_STRING key; string value; };
struct UINode { string name; ENUM_OBJECT kind; bool seen,visible; int bx,by,bw,bh; UIIntProp integers[]; UIStrProp strings[]; };
struct UIHit { string id; int x,y,w,h; };
UINode ui_nodes[];
UIHit ui_hits[];
class CPanelCanvas : public CCanvas
{
public:
   bool Commit(){return m_rcname!=NULL&&ResourceCreate(m_rcname,m_pixels,m_width,m_height,0,0,0,m_format);}
};
CPanelCanvas ui_surface,ui_backdrop;
#include "Cards023.mqh"
bool ui_rebuild_surface=false;
int ui_node=-1,ui_surface_w=0,ui_surface_h=0,ui_font_size=12;
int ui_chart_w=0,ui_chart_h=0;
bool g_clip=false,g_rendering=false,g_ui_dirty=true,g_settings_dirty=false,g_news_requested=false;
ulong g_last_interaction=0,g_last_pointer=0,g_last_flush=0,g_last_preview=0;
ulong ui_gesture=0,ui_last_dispatch=0;
int g_pointer_x=-999,g_pointer_y=-999;
double g_last_render_ms=0,g_last_click_ms=0;
string ui_popup_id="",ui_popup_options="";int ui_popup_x=0,ui_popup_y=0,ui_popup_w=0,ui_popup_selected=0;

bool ui_mouse_original=true,ui_hover=false;
void PanelCapture(int x,int y)
{
   bool inside=x>=g_x&&x<=g_x+g_width&&y>=g_y&&y<=UIY(g_y+(g_collapsed?132:g_height));
   if(inside!=ui_hover){ui_hover=inside;ChartSetInteger(0,CHART_MOUSE_SCROLL,inside?false:ui_mouse_original);}
}
double ui_scale=1;
string PanelFont(){return SelectedPanelFace();}
int FontSize() { return ui_font_size; }
int UIY(int y){return g_y+(int)MathRound((y-g_y)*ui_scale);}
int UIH(int h){return (int)MathRound(h*ui_scale);}
void UpdateUIScale()
{
   static int previous=0;static string face="";if(previous==FontSize()&&face==PanelFont())return;previous=FontSize();face=PanelFont();
   uint w=0,h=0;TextSetFont(face,-FontSize()*10);
   ui_scale=TextGetSize("Trade management 0123456789",w,h)?MathMax(1.0,(h+2)/23.0):MathMax(1.0,FontSize()/10.0);
}
bool Visible(int y,int h) { return !g_clip||(y>=g_top&&y+h<=g_bottom); }
bool IntersectsViewport(int y,int h){return !g_clip||(y<g_bottom&&y+h>g_top);}
void Dirty() { g_ui_dirty=true; }
void MarkSettingsDirty(){g_settings_dirty=true;}
void UIChartSize()
{
   ui_chart_w=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS);
   ui_chart_h=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS);
   g_chart_pixel_height=ui_chart_h;
   g_chart_price_min=ChartGetDouble(0,CHART_PRICE_MIN);g_chart_price_max=ChartGetDouble(0,CHART_PRICE_MAX);
   Dirty();
}
string Obj(string id,ENUM_OBJECT type)
{
   string name=UI_PREFIX+id;int n=ArraySize(ui_nodes);ui_node=-1;
   for(int i=0;i<n;i++)if(ui_nodes[i].name==name){ui_node=i;break;}
   if(ui_node<0){ui_node=n;ArrayResize(ui_nodes,n+1,64);ui_nodes[n].name=name;ui_nodes[n].kind=type;ui_nodes[n].visible=false;ObjectCreate(0,name,type,0,0,0);}
   ui_nodes[ui_node].seen=true;
   return name;
}
void UISetI(string name,ENUM_OBJECT_PROPERTY_INTEGER key,long value)
{
   if(ui_node<0)return;
   for(int i=0;i<ArraySize(ui_nodes[ui_node].integers);i++)if(ui_nodes[ui_node].integers[i].key==key){if(ui_nodes[ui_node].integers[i].value!=value){ObjectSetInteger(0,name,key,value);ui_nodes[ui_node].integers[i].value=value;}return;}
   int n=ArraySize(ui_nodes[ui_node].integers);ArrayResize(ui_nodes[ui_node].integers,n+1);ui_nodes[ui_node].integers[n].key=key;ui_nodes[ui_node].integers[n].value=value;ObjectSetInteger(0,name,key,value);
}
void UISetS(string name,ENUM_OBJECT_PROPERTY_STRING key,string value)
{
   if(ui_node<0)return;
   for(int i=0;i<ArraySize(ui_nodes[ui_node].strings);i++)if(ui_nodes[ui_node].strings[i].key==key){if(ui_nodes[ui_node].strings[i].value!=value){ObjectSetString(0,name,key,value);ui_nodes[ui_node].strings[i].value=value;}return;}
   int n=ArraySize(ui_nodes[ui_node].strings);ArrayResize(ui_nodes[ui_node].strings,n+1);ui_nodes[ui_node].strings[n].key=key;ui_nodes[ui_node].strings[n].value=value;ObjectSetString(0,name,key,value);
}
void UINative(string name)
{
   UISetI(name,OBJPROP_CORNER,CORNER_LEFT_UPPER);UISetI(name,OBJPROP_HIDDEN,true);UISetI(name,OBJPROP_TIMEFRAMES,OBJ_ALL_PERIODS);ui_nodes[ui_node].visible=true;
}
void BindBackdrop()
{
   string name=UI_PREFIX+"backdrop",resource=ui_backdrop.ResourceName();
   ObjectSetString(0,name,OBJPROP_BMPFILE,0,resource);ObjectSetString(0,name,OBJPROP_BMPFILE,1,resource);
   ObjectSetInteger(0,name,OBJPROP_STATE,false);ObjectSetInteger(0,name,OBJPROP_BACK,false);ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,name,OBJPROP_ZORDER,99);ObjectSetInteger(0,name,OBJPROP_TIMEFRAMES,OBJ_ALL_PERIODS);
   ObjectSetInteger(0,name,OBJPROP_XDISTANCE,g_x);ObjectSetInteger(0,name,OBJPROP_YDISTANCE,g_y);
}
void BindSurface()
{
   BindBackdrop();
   string n=UI_PREFIX+"surface",resource=ui_surface.ResourceName();
   ObjectSetString(0,n,OBJPROP_BMPFILE,0,resource);ObjectSetString(0,n,OBJPROP_BMPFILE,1,resource);
   ObjectSetInteger(0,n,OBJPROP_STATE,false);ObjectSetInteger(0,n,OBJPROP_BACK,false);
   ObjectSetInteger(0,n,OBJPROP_SELECTABLE,false);ObjectSetInteger(0,n,OBJPROP_ZORDER,100);
   ObjectSetInteger(0,n,OBJPROP_TIMEFRAMES,OBJ_ALL_PERIODS);
}
bool SurfaceBegin()
{
   int height=UIH(g_collapsed?132:g_height);
   if(ui_rebuild_surface||ui_surface_w==0){
      ui_surface.Destroy();ui_backdrop.Destroy();
      // Recreate native text AFTER a replacement surface, preserving actual draw order.
      for(int i=0;i<ArraySize(ui_nodes);i++)ObjectDelete(0,ui_nodes[i].name);
      ArrayResize(ui_nodes,0);
      if(!ui_backdrop.CreateBitmapLabel(0,0,UI_PREFIX+"backdrop",g_x,g_y,g_width,height,COLOR_FORMAT_ARGB_NORMALIZE)){ui_surface_w=0;ui_rebuild_surface=true;return false;}
      if(!ui_surface.CreateBitmapLabel(0,0,UI_PREFIX+"surface",g_x,g_y,g_width,height,COLOR_FORMAT_ARGB_NORMALIZE)){ui_surface_w=0;ui_rebuild_surface=true;Print("Alireza panel create failed ",GetLastError());return false;}
      ui_surface_w=g_width;ui_surface_h=height;ui_rebuild_surface=false;
   }else if(ui_surface_w!=g_width||ui_surface_h!=height){
      if(!ui_backdrop.Resize(g_width,height)||!ui_surface.Resize(g_width,height)){ui_rebuild_surface=true;return false;}
      ui_surface_w=g_width;ui_surface_h=height;
   }
   BindSurface();ObjectSetInteger(0,UI_PREFIX+"surface",OBJPROP_XDISTANCE,g_x);ObjectSetInteger(0,UI_PREFIX+"surface",OBJPROP_YDISTANCE,g_y);
   ui_surface.Erase(0);ui_backdrop.Erase(0);ArrayResize(ui_cards,0);ui_card_depth=0;ArrayResize(ui_hits,0);ui_popup_id="";
   for(int i=0;i<ArraySize(ui_nodes);i++)ui_nodes[i].seen=false;
   return true;
}
void SurfaceHealth()
{
   static ulong checked=0;ulong now=GetTickCount64();if(now-checked<2500)return;checked=now;
   if(ui_rebuild_surface||(ObjectFind(0,UI_PREFIX+"surface")<0||ObjectFind(0,UI_PREFIX+"backdrop")<0)){ui_rebuild_surface=true;Dirty();return;}
   // Both pressed/released images refer to the same live resource.
   BindSurface();
}
int RoundedInset(int row,int height,int radius)
{
   int corner=radius-MathMin(row,height-1-row)-1;
   if(corner<=0)return 0;
   return radius-(int)MathSqrt(radius*radius-corner*corner);
}
void Rounded(int x,int y,int w,int h,color fill,int radius=9,color border=clrNONE)
{
   if(w<=0||h<=0)return;
   int left=x-g_x,top=UIY(y)-g_y,height=UIY(y+h)-UIY(y);
   int r=MathMin(radius,MathMin(w,height)/2);
   uint inside=ColorToARGB(fill),edge=border==clrNONE?inside:ColorToARGB(border);
   int first=MathMax(0,-top),last=MathMin(height,ui_surface_h-top);
   for(int row=first;row<last;row++){
      int inset=RoundedInset(row,height,r);
      int a=left+inset,b=left+w-1-inset;
      ui_surface.FillRectangle(a,top+row,b,top+row,edge);
      if(edge==inside||row==0||row==height-1)continue;
      int inner=MathMax(inset+1,MathMax(RoundedInset(row-1,height,r),RoundedInset(row+1,height,r)));
      if(left+inner<=left+w-1-inner)
         ui_surface.FillRectangle(left+inner,top+row,left+w-1-inner,top+row,inside);
   }
}
void Rect(string id,int x,int y,int w,int h,color fill,color border)
{
   if(id=="panel"){PaintCard(x,y,w,h,fill,border,16);return;}
   if(!Visible(y,h))return;
   Rounded(x,y,w,h,fill,h<15?3:9,border);
}
void NewsCard(int x,int y,int w,int h,color fill,color border,int radius=9)
{
   if(!IntersectsViewport(y,h)||w<=0||h<=0)return;
   int left=x-g_x,top=UIY(y)-g_y,height=UIH(h),r=MathMin(radius,MathMin(w,height)/2);
   int first=MathMax(top,UIY(g_top)-g_y),last=MathMin(top+height,UIY(g_bottom)-g_y);
   uint edge=ColorToARGB(border),inside=ColorToARGB(fill);
   for(int row=first;row<last;row++)
   {
      int local=row-top,inset=0;
      int dy=local<r?r-local-1:(local>=height-r?local-(height-r):0);
      if(dy>0)inset=r-(int)MathSqrt(MathMax(0,r*r-dy*dy));
      int start=left+inset,end=left+w-inset-1;
      ui_surface.FillRectangle(start,row,end,row,edge);
      if(local>0&&local<height-1&&end-start>1)ui_surface.FillRectangle(start+1,row,end-1,row,inside);
   }
}
void Hit(string id,int x,int y,int w,int h)
{
   int n=ArraySize(ui_hits);ArrayResize(ui_hits,n+1,64);ui_hits[n].id=id;ui_hits[n].x=x;ui_hits[n].y=UIY(y);ui_hits[n].w=w;ui_hits[n].h=UIH(h);
}
string FitText(string text,int width,int font_size,string font="")
{
   // TextSetFont uses tenths of points. Native labels and this measurement use the same font.
   TextSetFont(font==""?PanelFont():font,-font_size*10);uint tw=0,th=0;TextGetSize(text,tw,th);
   if((int)tw<=width)return text;
   int lo=0,hi=StringLen(text);while(lo<hi){int mid=(lo+hi+1)/2;TextGetSize(StringSubstr(text,0,mid)+"…",tw,th);if((int)tw<=width)lo=mid;else hi=mid-1;}
   return StringSubstr(text,0,lo)+"…";
}
// Font size is never reduced to fit a fixed row; the row scales with measured font height.
void Label(string id,string txt,int x,int y,int w,color col,int size=0,bool right=true,string font="")
{
   txt=LocalizeText(txt);right=right&&IsRTL();
   if(StringLen(txt)==0||!Visible(y,23))return;int fs=size>0?size:FontSize();string name=Obj(id,OBJ_LABEL);UINative(name);ui_nodes[ui_node].bx=x;ui_nodes[ui_node].by=y;ui_nodes[ui_node].bw=w;ui_nodes[ui_node].bh=25;
   UISetI(name,OBJPROP_XDISTANCE,right?x+w:x);UISetI(name,OBJPROP_YDISTANCE,UIY(y));UISetI(name,OBJPROP_ANCHOR,right?ANCHOR_RIGHT_UPPER:ANCHOR_LEFT_UPPER);
   UISetI(name,OBJPROP_COLOR,col);UISetI(name,OBJPROP_FONTSIZE,fs);UISetI(name,OBJPROP_SELECTABLE,false);UISetI(name,OBJPROP_ZORDER,104);
   // Tahoma handles connected final heh and mixed paths consistently in these labels.
   if(font==""&&(StringFind(txt,"folder")>=0||StringFind(txt,"time")>=0))font="Tahoma";
   UISetS(name,OBJPROP_FONT,font==""?PanelFont():font);UISetS(name,OBJPROP_TEXT,font==""?FitText(txt,MathMax(8,w),fs):FitText(txt,MathMax(8,w),fs,font));
}
// Use the native label's actual text bounds for both axes, including RTL and mixed text.
void BoxText(string id,string text,int x,int y,int w,int h,color ink,int size=0,string font="",int padding=10)
{
   text=LocalizeText(text);
   if(text==""||w<=0||h<=0||!Visible(y,h))return;
   int fs=size>0?size:FontSize();
   if(font==""&&(StringFind(text,"folder")>=0||StringFind(text,"time")>=0))font="Tahoma";
   string face=font==""?PanelFont():font,name=Obj(id,OBJ_LABEL);UINative(name);
   ui_nodes[ui_node].bx=x;ui_nodes[ui_node].by=y;ui_nodes[ui_node].bw=w;ui_nodes[ui_node].bh=h;
   UISetI(name,OBJPROP_XDISTANCE,(int)MathRound(x+w/2.0));
   UISetI(name,OBJPROP_YDISTANCE,(int)MathRound((UIY(y)+UIY(y+h))/2.0));
   UISetI(name,OBJPROP_ANCHOR,ANCHOR_CENTER);UISetI(name,OBJPROP_COLOR,ink);
   UISetI(name,OBJPROP_FONTSIZE,fs);UISetI(name,OBJPROP_SELECTABLE,false);UISetI(name,OBJPROP_ZORDER,104);
   UISetS(name,OBJPROP_FONT,face);UISetS(name,OBJPROP_TEXT,FitText(text,MathMax(8,w-2*padding),fs,face));
   UISetS(name,OBJPROP_TOOLTIP,text);
}
void Button(string id,string text,int x,int y,int w,int h,color fill,color col)
{
   fill=ControlFill(fill);
   if(fill!=C_CARD&&fill!=C_BG)col=ButtonInk(fill);
   if(!Visible(y,h))return;Rect("button:"+id,x,y,w,h,fill,ButtonBorder(fill));
   if(id=="scrollUp"||id=="scrollDown"||id=="collapse"||id=="newsDay:-1"||id=="newsDay:1"){
      int xx=x-g_x+w/2,yy=UIY(y+h/2)-g_y;uint c=ColorToARGB(col);
      if(id=="scrollUp"||id=="scrollDown"){int d=id=="scrollUp"?-1:1;ui_surface.Line(xx-6,yy-d*3,xx,yy+d*3,c);ui_surface.Line(xx,yy+d*3,xx+6,yy-d*3,c);}
      else if(id=="collapse"){ui_surface.Line(xx-6,yy,xx+6,yy,c);if(g_collapsed)ui_surface.Line(xx,yy-6,xx,yy+6,c);}
      else {int d=id=="newsDay:-1"?-1:1;ui_surface.Line(xx-d*3,yy-6,xx+d*3,yy,c);ui_surface.Line(xx+d*3,yy,xx-d*3,yy+6,c);}
   }else BoxText("buttonText:"+id,text,x,y,w,h,col);
   Hit(id,x,y,w,h);
}
void Edit(string id,string value,int x,int y,int w,int h=32)
{
   if(!Visible(y,h))return;Rect("editBg:"+id,x,y,w,h,C_BG,C_EDGE);string name=Obj("edit:"+id,OBJ_EDIT);UINative(name);ui_nodes[ui_node].bx=x;ui_nodes[ui_node].by=y;ui_nodes[ui_node].bw=w;ui_nodes[ui_node].bh=h;
   UISetI(name,OBJPROP_XDISTANCE,x+3);UISetI(name,OBJPROP_YDISTANCE,UIY(y+2));UISetI(name,OBJPROP_XSIZE,w-6);UISetI(name,OBJPROP_YSIZE,UIH(h-4));
   UISetI(name,OBJPROP_BGCOLOR,C_BG);UISetI(name,OBJPROP_COLOR,C_TEXT);UISetI(name,OBJPROP_BORDER_COLOR,C_BG);UISetI(name,OBJPROP_FONTSIZE,FontSize());
   UISetI(name,OBJPROP_ALIGN,(id=="note"||id=="shotFolder"||StringFind(id,"condition")==0||StringFind(id,"marketLabel")==0)?(IsRTL()?ALIGN_RIGHT:ALIGN_LEFT):ALIGN_CENTER);UISetI(name,OBJPROP_READONLY,false);UISetI(name,OBJPROP_ZORDER,115);UISetS(name,OBJPROP_FONT,PanelFont());
   if(g_editing!=name)UISetS(name,OBJPROP_TEXT,value);
}
void TextRow(string id,string text,color col=clrNONE){Label(id,text,g_x+18,g_cy,g_width-40,col==clrNONE?C_TEXT:col);g_cy+=28;}
void WrapRow(string id,string text,color col=clrNONE)
{
   text=LocalizeText(text);TextSetFont(PanelFont(),-FontSize()*10);string line="";int row=0,last_space=-1;uint w,h;
   for(int i=0;i<StringLen(text);i++){
      string character=StringSubstr(text,i,1),next=line+character;TextGetSize(next,w,h);
      if((int)w>g_width-44&&line!=""){
         if(last_space>0){TextRow(id+(string)row++,StringSubstr(line,0,last_space),col);line=StringSubstr(line,last_space+1)+character;}
         else {TextRow(id+(string)row++,line,col);line=character;}
         last_space=-1;for(int j=0;j<StringLen(line);j++)if(StringGetCharacter(line,j)==32)last_space=j;
      }else {line=next;if(character==" ")last_space=StringLen(line)-1;}
   }
   if(line!="")TextRow(id+(string)row,line,col);
}
void TitleRow(string id,string text){Section(id,text);}
void Field(string id,string title,string value)
{
   ControlY(id,title);Edit(id,value,FormX(),g_cy,ControlWidth(),34);g_cy+=34+UI_GAP+3;
}
void ReadOnlyPath(string id,string title,string value)
{
   TextRow(id+"Title",title,C_MUTED);
   Edit(id,value,g_x+18,g_cy,g_width-40,32);
   if(Visible(g_cy,32))
   {
      UISetI(UI_PREFIX+"edit:"+id,OBJPROP_READONLY,true);
      UISetI(UI_PREFIX+"edit:"+id,OBJPROP_ALIGN,ALIGN_LEFT);
      UISetS(UI_PREFIX+"edit:"+id,OBJPROP_FONT,"Tahoma");
   }
   g_cy+=39;
}
void Check(string id,string text,bool checked,color yes=clrNONE)
{
   if(Visible(g_cy,32)){
      color accent=SelectedFill(yes==clrNONE?C_ACCENT:yes);Rect("checkBg:"+id,g_x+18,g_cy,g_width-40,32,C_CARD,ButtonBorder(C_CARD));
      int boxx=IsRTL()?g_x+g_width-48:g_x+28,boxy=g_cy+8;Rounded(boxx,boxy,16,16,checked?accent:C_EDGE,4);
      if(checked){int xx=boxx-g_x,yy=UIY(boxy)-g_y;ui_surface.Line(xx+3,yy+UIH(8),xx+7,yy+UIH(12),ColorToARGB(ButtonInk(accent)));ui_surface.Line(xx+7,yy+UIH(12),xx+13,yy+UIH(4),ColorToARGB(ButtonInk(accent)));}
      if(text!="")BoxText("checkText:"+id,text,IsRTL()?g_x+28:g_x+55,g_cy,g_width-88,32,C_TEXT);Hit(id,g_x+18,g_cy,g_width-40,32);
   }g_cy+=32+UI_GAP;
}
void Drop(string id,string title,string options,int selected)
{
   string a[];int n=StringSplit(options,124,a);selected=MathMax(0,MathMin(n-1,selected));int w=ControlWidth(),x=FormX();ControlY(id,title);
   if(Visible(g_cy,34)){
      Rect("dropBg:"+id,x,g_cy,w,34,C_BG,C_EDGE);BoxText("dropText:"+id,a[selected],x+9,g_cy,w-40,34,C_TEXT);
      int ax=x-g_x+w-16,ay=UIY(g_cy+17)-g_y;uint arrow=ColorToARGB(C_MUTED);ui_surface.Line(ax-4,ay-2,ax,ay+2,arrow);ui_surface.Line(ax,ay+2,ax+4,ay-2,arrow);
      Hit("drop:"+id,x,g_cy,w,34);
      if(g_dropdown==id){ui_popup_id=id;ui_popup_options=options;ui_popup_x=x;ui_popup_y=g_cy+37;ui_popup_w=w;ui_popup_selected=selected;}
   }g_cy+=34+UI_GAP+3;
}
int ui_popup_start=0,ui_popup_rows=0;string ui_popup_key="";
void ScrollPopup(int direction){ui_popup_start=MathMax(0,ui_popup_start+direction);Dirty();}
void Popup()
{
   if(ui_popup_id=="")return;string a[];int n=StringSplit(ui_popup_options,124,a);
   int stride=30+UI_GAP;
   int rows=MathMax(1,MathMin(n,(int)MathFloor((double)(g_bottom-g_top-48)/stride)));bool paging=n>rows;
   if(ui_popup_key!=ui_popup_id){ui_popup_key=ui_popup_id;ui_popup_start=MathMax(0,ui_popup_selected-rows+1);}
   ui_popup_start=MathMax(0,MathMin(MathMax(0,n-rows),ui_popup_start));ui_popup_rows=rows;
   int height=rows*stride+8+(paging?34:0),y=MathMax(g_top,MathMin(ui_popup_y,g_bottom-height)),x=ui_popup_x;
   g_clip=false;
   for(int j=0;j<ArraySize(ui_nodes);j++)if(ui_nodes[j].seen&&ui_nodes[j].bx<x+ui_popup_w&&ui_nodes[j].bx+ui_nodes[j].bw>x&&ui_nodes[j].by<y+height&&ui_nodes[j].by+ui_nodes[j].bh>y)ui_nodes[j].seen=false;
   Rect("popupShadow",x-3,y-3,ui_popup_w+6,height+6,C_BG,C_BG);Rect("popup",x,y,ui_popup_w,height,C_CARD,C_EDGE);Hit("popupNoop",x,y,ui_popup_w,height);
   for(int row=0;row<rows;row++){int i=ui_popup_start+row;Button("option:"+ui_popup_id+":"+(string)i,a[i],x+4,y+4+row*stride,ui_popup_w-8,30,i==ui_popup_selected?C_ACCENT:C_CARD,C_TEXT);}
   if(paging){int half=(ui_popup_w-8-UI_GAP)/2;Button("popupUp","Previous",x+4,y+4+rows*stride,half,29,C_BG,C_TEXT);Button("popupDown","Next",x+4+half+UI_GAP,y+4+rows*stride,half,29,C_BG,C_TEXT);}
}
void WideButton(string id,string text,color fill=clrNONE){Button(id,text,g_x+18,g_cy,g_width-40,33,fill==clrNONE?C_CARD:fill,C_TEXT);g_cy+=33+UI_GAP;}
void SurfaceEnd()
{
   for(int i=0;i<ArraySize(ui_nodes);i++)if(!ui_nodes[i].seen&&ui_nodes[i].visible){ui_node=i;UISetI(ui_nodes[i].name,OBJPROP_TIMEFRAMES,OBJ_NO_PERIODS);ui_nodes[i].visible=false;}
   PaintSections();if(!ui_backdrop.Commit()){ui_rebuild_surface=true;Dirty();}
   if(!ui_surface.Commit()){ui_rebuild_surface=true;Dirty();Print("Alireza panel update failed ",GetLastError());}
   BindSurface();ChartRedraw();
}
void HandlePointer(int x,int y)
{
   if(ui_gesture>0&&ui_last_dispatch==ui_gesture)return;
   ui_last_dispatch=ui_gesture;
   ulong now=GetTickCount64();if(ui_gesture==0&&now-g_last_pointer<100&&x==g_pointer_x&&y==g_pointer_y)return;
   g_last_pointer=now;g_pointer_x=x;g_pointer_y=y;g_last_interaction=now;
   if(g_editing!=""){HandleEdit(g_editing);UIInvalidateText(g_editing);g_editing="";MarkSettingsDirty();}
   for(int i=ArraySize(ui_hits)-1;i>=0;i--)if(x>=ui_hits[i].x&&x<ui_hits[i].x+ui_hits[i].w&&y>=ui_hits[i].y&&y<ui_hits[i].y+ui_hits[i].h){HandleClick(UI_PREFIX+ui_hits[i].id);return;}
   if(g_dropdown!=""){g_dropdown="";Dirty();Render();}
   if(g_pick!="")PickChartPrice(x,y);
}
void UIDestroy(){ui_surface.Destroy();ui_backdrop.Destroy();ui_card_depth=0;ArrayResize(ui_cards,0);ui_surface_w=0;ui_surface_h=0;ui_rebuild_surface=true;g_editing="";g_rendering=false;g_chart_mouse_down=false;ui_hover=false;ObjectsDeleteAll(0,UI_PREFIX);ArrayResize(ui_nodes,0);}
void UIInvalidateText(string name)
{
   for(int i=0;i<ArraySize(ui_nodes);i++)if(ui_nodes[i].name==name)for(int j=0;j<ArraySize(ui_nodes[i].strings);j++)if(ui_nodes[i].strings[j].key==OBJPROP_TEXT)ui_nodes[i].strings[j].value="\x01";
}
void RenderStatusOnly()
{
   if(g_rendering||ui_surface_w<=0)return;bool oldclip=g_clip;g_clip=false;int cardy=g_y+48;
   Label("dailyNet","Today's net: "+Cash(g_daily_net)+" | Entries: "+(string)g_today_entries+" | Open: "+(string)PositionsTotal(),g_x+25,cardy+8,g_width-50,g_daily_net>=0?C_GREEN:C_RED);
   Label("dailyLimit",g_day_locked?"Daily-loss threshold reached - acknowledge new entries":(cfg.daily_limit>0?"Daily loss: "+Cash(cfg.daily_limit)+" | Risk: "+N(cfg.risk_value)+(cfg.risk_mode==0?"%":"") :"Daily-loss threshold disabled"),g_x+25,cardy+37,g_width-50,g_day_locked?C_RED:C_MUTED,FontSize()-1);
   g_clip=oldclip;ChartRedraw();
}
#endif
