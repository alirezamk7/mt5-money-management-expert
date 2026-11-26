#ifndef ALIREZA_LOCALIZATION
#define ALIREZA_LOCALIZATION
#define LANGUAGE_CHOICES "English|فارسی|العربية|简体中文|Français|हिन्दी|Español"
int g_language=0;
string locale_cache_keys[],locale_cache_values[];
#include "TranslationCatalog.mqh"
bool IsRTL(){return g_language==1||g_language==2;}
void SetLanguage(int language){g_language=MathMax(0,MathMin(6,language));ArrayResize(locale_cache_keys,0);ArrayResize(locale_cache_values,0);}
string TranslationValue(int i){if(g_language==1)return translations[i].fa;if(g_language==2)return translations[i].ar;if(g_language==3)return translations[i].zh;if(g_language==4)return translations[i].fr;if(g_language==5)return translations[i].hi;if(g_language==6)return translations[i].es;return translations[i].en;}
bool LatinLetter(ushort c){return (c>=65&&c<=90)||(c>=97&&c<=122);}
string LocalizeText(string text)
{
   // A user-authored suffix is opaque: never translate their rule or notes.
   int opaque=StringFind(text,"\x02");if(opaque>=0)return LocalizeText(StringSubstr(text,0,opaque))+StringSubstr(text,opaque+1);
   if(g_language==0||text=="")return text;
   for(int k=0;k<ArraySize(locale_cache_keys);k++)if(locale_cache_keys[k]==text)return locale_cache_values[k];
   string out="";int length=StringLen(text),position=0;
   while(position<length){bool matched=false;
      for(int i=0;i<ArraySize(translations);i++){
         int n=StringLen(translations[i].en);if(n==0||position+n>length||StringSubstr(text,position,n)!=translations[i].en)continue;
         if(position>0&&LatinLetter(StringGetCharacter(text,position-1))&&LatinLetter(StringGetCharacter(text,position)))continue;
         if(position+n<length&&LatinLetter(StringGetCharacter(text,position+n))&&LatinLetter(StringGetCharacter(text,position+n-1)))continue;
         out+=TranslationValue(i);position+=n;matched=true;break;
      }
      if(!matched){out+=StringSubstr(text,position,1);position++;}
   }
   int k=ArraySize(locale_cache_keys);if(k>=512){ArrayResize(locale_cache_keys,0);ArrayResize(locale_cache_values,0);k=0;}
   ArrayResize(locale_cache_keys,k+1);ArrayResize(locale_cache_values,k+1);locale_cache_keys[k]=text;locale_cache_values[k]=out;return out;
}
#endif
