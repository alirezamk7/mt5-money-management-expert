#ifndef ALIREZA_APPEARANCE
#define ALIREZA_APPEARANCE
color C_CONFIRM=C'42,116,92';
color C_CANCEL=C'211,136,140';
double ButtonChannel(int value)
{
   double channel=value/255.0;
   return channel<=0.04045?channel/12.92:MathPow((channel+0.055)/1.055,2.4);
}
color ButtonInk(color fill)
{
   int value=(int)fill;
   double luminance=0.2126*ButtonChannel(value&255)+0.7152*ButtonChannel((value>>8)&255)+0.0722*ButtonChannel((value>>16)&255);
   double dark=0.2126*ButtonChannel(14)+0.7152*ButtonChannel(22)+0.0722*ButtonChannel(31);
   double whiteRatio=1.05/(luminance+0.05),darkRatio=(luminance+0.05)/(dark+0.05);
   if(whiteRatio>=darkRatio&&whiteRatio>=4.5)return clrWhite;
   if(darkRatio>=4.5)return C'14,22,31';
   return C'0,0,0';
}
color SettingsBlend(color a,color b,double weight){
   int result=0;for(int i=0;i<3;i++){int x=((int)a>>(8*i))&255,y=((int)b>>(8*i))&255;result|=((int)MathRound(x*weight+y*(1-weight)))<<(8*i);}return (color)result;
}
color SelectedFill(color hue)
{
   int value=(int)hue,gray=(int)MathRound(((value&255)+((value>>8)&255)+((value>>16)&255))/3.0);
   color neutral=(color)(gray|(gray<<8)|(gray<<16));
   return SettingsBlend(SettingsBlend(hue,neutral,0.65),C_CARD,0.72);
}
color ControlFill(color fill)
{
   if(fill==C_ACCENT||fill==C_GREEN||fill==C_RED||fill==C_ORANGE)return SelectedFill(fill);
   return fill;
}
// Every option has a visible edge, including idle controls on a section card.
color ButtonBorder(color fill)
{
   if(fill==C_CARD||fill==C_BG)return SettingsBlend(C_EDGE,C_TEXT,0.82);
   return SettingsBlend(fill,ButtonInk(fill),0.78);
}
color SettingsIdle(){return SettingsBlend(SelectedFill(C_ACCENT),C_BG,0.16);}
color SettingsActive(){return SettingsBlend(SelectedFill(C_ACCENT),C_BG,0.70);}
void ApplyTheme(int theme)
{
   C_BG=C'13,22,38';C_CARD=C'24,38,59';C_EDGE=C'48,69,93';C_TEXT=C'232,239,246';C_MUTED=C'151,170,190';C_ACCENT=C'41,179,194';C_GREEN=C'54,197,143';C_RED=C'244,105,119';C_ORANGE=C'240,178,83';C_CONFIRM=C'42,116,92';
   if(theme==1){C_BG=C'21,25,31';C_CARD=C'33,40,49';C_EDGE=C'65,78,92';C_ACCENT=C'91,174,236';C_MUTED=C'164,180,194';C_CONFIRM=C'45,121,101';}
   if(theme==2){C_BG=C'19,26,38';C_CARD=C'31,40,53';C_EDGE=C'91,78,57';C_ACCENT=C'218,184,121';C_MUTED=C'188,180,164';C_ORANGE=C'224,151,83';C_CONFIRM=C'45,116,92';}
   if(theme==3){C_BG=C'244,247,250';C_CARD=clrWhite;C_EDGE=C'202,214,224';C_TEXT=C'28,43,57';C_MUTED=C'78,97,113';C_ACCENT=C'18,125,138';C_GREEN=C'27,125,88';C_RED=C'185,51,67';C_ORANGE=C'159,101,19';C_CONFIRM=C'37,119,90';}
   if(theme==4){C_BG=C'11,29,30';C_CARD=C'20,46,47';C_EDGE=C'54,89,86';C_ACCENT=C'201,181,127';C_MUTED=C'157,184,176';C_GREEN=C'76,193,150';C_ORANGE=C'219,167,91';C_CONFIRM=C'39,112,90';}
   if(theme==5){C_BG=C'202,209,216';C_CARD=C'221,226,230';C_EDGE=C'166,179,187';C_TEXT=C'24,40,51';C_MUTED=C'59,78,91';C_ACCENT=C'27,102,113';C_GREEN=C'23,107,75';C_RED=C'151,38,52';C_ORANGE=C'122,72,15';C_CONFIRM=C'29,105,77';}
   if(theme==7){C_BG=C'10,34,77';C_CARD=C'16,55,112';C_EDGE=C'43,85,145';C_TEXT=C'243,248,255';C_ACCENT=C'61,156,249';C_MUTED=C'168,199,231';C_CONFIRM=C'35,167,112';}
   if(theme==8){C_BG=C'245,225,184';C_CARD=C'233,210,167';C_EDGE=C'186,157,110';C_TEXT=C'44,38,30';C_MUTED=C'102,85,61';C_ACCENT=C'168,99,26';C_GREEN=C'42,115,80';C_RED=C'180,64,57';C_ORANGE=C'162,91,20';C_CONFIRM=C'54,119,84';}
   if(theme==9){C_BG=C'44,46,56';C_CARD=C'58,61,73';C_EDGE=C'91,93,106';C_TEXT=C'239,240,244';C_MUTED=C'181,183,195';C_ACCENT=C'219,131,49';C_GREEN=C'88,183,145';C_RED=C'225,107,113';C_ORANGE=C'229,165,85';C_CONFIRM=C'46,122,94';}
   if(theme==6){C_BG=C'12,13,15';C_CARD=C'25,25,29';C_EDGE=C'76,64,47';C_TEXT=C'241,233,220';C_MUTED=C'179,168,153';C_ACCENT=C'224,177,122';C_GREEN=C'92,198,150';C_RED=C'245,115,125';C_ORANGE=C'226,153,91';C_CONFIRM=C'42,116,92';}
}
#endif
