#ifndef ALIREZA_FONTS023
#define ALIREZA_FONTS023
#define PANEL_FONT_CHOICES "Automatic|Tahoma|Segoe UI"
string panel_font_status="";
string FontChoiceFace(int choice){return choice==1?"Tahoma":(choice==2?"Segoe UI":(g_language==3?"Microsoft YaHei":(g_language==5?"Nirmala UI":(IsRTL()?"Tahoma":"Segoe UI"))));}
bool EnsurePanelFont(int choice){panel_font_status="";return choice>=-1&&choice<=2;}
void ReleasePanelFonts(){}
string SelectedPanelFace(){return g_panel_font<0&&InpFont!=""?InpFont:FontChoiceFace(g_panel_font);}
#endif
