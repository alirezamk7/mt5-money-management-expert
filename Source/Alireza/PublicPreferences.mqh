#ifndef ALIREZA_PUBLIC_PREFERENCES
#define ALIREZA_PUBLIC_PREFERENCES
string MoodName(int i){string names[]={"Focused","Tired","Rushed","Greed","Revenge trading","Fear of missing out"};return i>=0&&i<6?names[i]:"";}
string MarketLabel(int i){return g_market_labels[i]==""?"Context field "+(string)(i+1):((g_market_labels[i]=="Channel"||g_market_labels[i]=="RSI"||g_market_labels[i]=="Trend")?g_market_labels[i]:"\x02"+g_market_labels[i]);}
string ConditionLabel(int i){return g_check_labels[i]==""?"Condition "+(string)(i+1)+" (configure in Settings)":"\x02"+g_check_labels[i];}
void LoadPublicPreferences(){
 for(int i=0;i<7;i++)g_check_labels[i]="";
 g_market_labels[0]="Channel";g_market_labels[1]="RSI";g_market_labels[2]="Trend";
 int f=FileOpen(g_root+"\\checklist.v1.csv",FILE_READ|FILE_CSV|FILE_COMMON|FILE_ANSI|FILE_SHARE_READ,';',CP_UTF8);if(f==INVALID_HANDLE)return;
 while(!FileIsEnding(f)){string kind=FileReadString(f);if(kind==""&&FileIsEnding(f))break;int i=(int)StringToInteger(FileReadString(f));string text=Dec(FileReadString(f));
 if(kind=="condition"&&i>=0&&i<7)g_check_labels[i]=StringSubstr(text,0,160);
 if(kind=="context"&&i>=0&&i<3)g_market_labels[i]=StringSubstr(text,0,64);
 }FileClose(f);
}
void SavePublicPreferences(){
 int f=FileOpen(g_root+"\\checklist.v1.csv",FILE_WRITE|FILE_CSV|FILE_COMMON|FILE_ANSI|FILE_SHARE_READ,';',CP_UTF8);
 if(f==INVALID_HANDLE){Print("Checklist settings could not be saved: ",GetLastError());return;}
 for(int i=0;i<7;i++)FileWrite(f,"condition",i,Enc(g_check_labels[i]));for(int i=0;i<3;i++)FileWrite(f,"context",i,Enc(g_market_labels[i]));FileFlush(f);FileClose(f);
}
bool HandlePublicPreferenceEdit(string id,string text){
 StringReplace(text,"\r"," ");StringReplace(text,"\n"," ");text=Trim(text);
 if(StringFind(id,"condition")==0){int i=(int)StringToInteger(StringSubstr(id,9));if(i<0||i>=7)return true;text=StringSubstr(text,0,160);if(g_check_labels[i]!=text){g_check_labels[i]=text;g_entry[i]=false;}}
 else if(StringFind(id,"marketLabel")==0){int i=(int)StringToInteger(StringSubstr(id,11));if(i<0||i>=3)return true;text=StringSubstr(text,0,64);if(g_market_labels[i]!=text){g_market_labels[i]=text;for(int t=0;t<3;t++)g_context[t][i]=0;}}
 else return false;
 SavePublicPreferences();MarkSettingsDirty();Dirty();return true;
}
#endif
