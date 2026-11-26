#ifndef ALIREZA_REPORT_FILES018
#define ALIREZA_REPORT_FILES018
#ifndef ALIREZA_NO_WINDOWS_OPEN
#import "shell32.dll"
long ShellExecuteW(long hwnd,string operation,string file,string parameters,string directory,int show);
#import
#endif

string g_report_export_dir="";
bool g_report_write_failed=false;
int g_report_missing_photos=0;
string EpochSeconds(datetime value){return IntegerToString((long)value);}
int UTF8Bytes(string text)
{
   uchar bytes[];
   return MathMax(0,StringToCharArray(text,bytes,0,WHOLE_ARRAY,CP_UTF8)-1);
}
string LastReportFullPath()
{
   return TerminalInfoString(TERMINAL_COMMONDATA_PATH)+"\\Files\\"+
          (g_report_last_dir==""?g_root+"\\reports":g_report_last_dir);
}
bool SafeReportDir(string dir)
{
   if(dir==g_root)return true;
   string prefix=g_root+"\\reports\\Report_";
   if(StringFind(dir,prefix)!=0||StringFind(dir,"..")>=0)return false;
   string tail=StringSubstr(dir,StringLen(prefix));
   if(tail=="")return false;
   for(int i=0;i<StringLen(tail);i++)
   {
      ushort c=StringGetCharacter(tail,i);
      if(!((c>=48&&c<=57)||c==45||c==95))return false;
   }
   return true;
}
void LoadLastReport()
{
   int f=FileOpen(g_root+"\\last_report.txt",FILE_READ|FILE_TXT|FILE_COMMON|FILE_ANSI,0,CP_UTF8);
   if(f!=INVALID_HANDLE)
   {
      string dir=FileReadString(f);FileClose(f);
      if(SafeReportDir(dir)&&FileIsExist(dir+"\\report.html",FILE_COMMON))g_report_last_dir=dir;
   }
   if(g_report_last_dir==""&&FileIsExist(g_root+"\\report.html",FILE_COMMON))g_report_last_dir=g_root;
}
string AllocateReportFolder()
{
   FolderCreate(g_root+"\\reports",FILE_COMMON);
   string stamp=TimeToString(TimeLocal(),TIME_DATE|TIME_SECONDS);
   StringReplace(stamp,".","-");StringReplace(stamp,":","-");StringReplace(stamp," ","_");
   string base=g_root+"\\reports\\Report_"+stamp;
   for(int i=0;i<1000;i++)
   {
      string dir=base+(i==0?"":"_"+IntegerToString(i));
      if(FolderCreate(dir,FILE_COMMON))return dir;
   }
   return "";
}
string CSVCell(string value)
{
   double number=0;
   if(StringLen(value)>0)
   {
      ushort first=StringGetCharacter(value,0);
      if((first==61||first==43||first==45||first==64)&&!ReadNumber(value,number))value="'"+value;
   }
   StringReplace(value,"\"","\"\"");
   return "\""+value+"\"";
}
void WriteCSVRow(int file,string &cells[])
{
   string row="";
   for(int i=0;i<ArraySize(cells);i++)row+=(i==0?"":";")+CSVCell(cells[i]);
   StringReplace(row,"\r\n","\n");StringReplace(row,"\n","\r\n");row+="\r\n";
   if(FileWriteString(file,row)!=(uint)UTF8Bytes(row))g_report_write_failed=true;
}
int OpenReportCSV(string name)
{
   int f=FileOpen(g_report_export_dir+"\\"+name,FILE_WRITE|FILE_TXT|FILE_COMMON|FILE_ANSI,0,CP_UTF8);
   if(f==INVALID_HANDLE){g_report_write_failed=true;return f;}
   string prefix=ShortToString(0xFEFF)+"sep=;\r\n";
   if(FileWriteString(f,prefix)!=(uint)UTF8Bytes(prefix))g_report_write_failed=true;
   return f;
}
bool SafeExportPhoto(string shot)
{
   if(!SafePhotoLink(shot)||StringFind(shot,"\\")>=0)return false;
   string name=StringSubstr(shot,6);
   if(StringFind(name,"/")>=0||StringLen(name)<5)return false;
   for(int i=0;i<StringLen(name);i++)
   {
      ushort c=StringGetCharacter(name,i);
      if(!((c>=48&&c<=57)||(c>=65&&c<=90)||(c>=97&&c<=122)||c==45||c==46||c==95))return false;
   }
   return StringSubstr(name,StringLen(name)-4)==".png";
}
bool ReportContainsPosition(ulong id)
{
   for(int i=0;i<ArraySize(g_meta017);i++)if(g_meta017[i].id==id&&g_meta017[i].in_range)return true;
   return false;
}
bool CopyReportPhoto(string shot)
{
   if(!SafeExportPhoto(shot))return false;
   string name=StringSubstr(shot,6),destination=g_report_export_dir+"\\shots\\"+name;
   if(FileIsExist(destination,FILE_COMMON))return true;
   if(FileCopy(g_root+"\\shots\\"+name,FILE_COMMON,destination,FILE_COMMON|FILE_REWRITE))return true;
   g_report_missing_photos++;return false;
}
bool ReportPhotoAvailable(string shot)
{
   return SafeExportPhoto(shot)&&FileIsExist(g_report_export_dir+"\\shots\\"+StringSubstr(shot,6),FILE_COMMON);
}
bool PrepareReportAssets(datetime from,datetime through)
{
   FolderCreate(g_report_export_dir+"\\shots",FILE_COMMON);
   int f=OpenReportCSV("export_shots.csv");if(f==INVALID_HANDLE)return false;
   string header[]={"Screenshot ID","Position ID","Position ticket","Order ID","Server time","Symbol","Capture type","File status"};
   WriteCSVRow(f,header);
   for(int i=0;i<ArraySize(g_meta017);i++)
      if(g_meta017[i].in_range&&g_meta017[i].shot!="")CopyReportPhoto(g_meta017[i].shot);
   for(int i=0;i<ArraySize(g_photos);i++)
   {
      PhotoLink p=g_photos[i];
      if(!ReportContainsPosition(p.position)&&!(p.position==0&&p.time>=from&&p.time<=through))continue;
      if(!SafeExportPhoto(p.shot)||(p.position==0&&PhotoHasPosition(p.shot)))continue;
      bool exists=CopyReportPhoto(p.shot);
      string row[]={PhotoID(p.shot),U(p.position),U(p.ticket),U(p.order),TimeToString(p.time,TIME_DATE|TIME_SECONDS),p.symbol,p.source,exists?"Saved":"File unavailable"};
      WriteCSVRow(f,row);
   }
   FileFlush(f);FileClose(f);
   // Optional raw history is a copy; the live journal files remain in their original location.
   FileCopy(g_root+"\\deals.csv",FILE_COMMON,g_report_export_dir+"\\deals.csv",FILE_COMMON|FILE_REWRITE);
   FileCopy(g_root+"\\actions.csv",FILE_COMMON,g_report_export_dir+"\\actions.csv",FILE_COMMON|FILE_REWRITE);
   return !g_report_write_failed;
}
bool RememberReportFolder(string dir)
{
   if(!SafeReportDir(dir)||!FileIsExist(dir+"\\report.html",FILE_COMMON))return false;
   int f=FileOpen(g_root+"\\last_report.txt",FILE_WRITE|FILE_TXT|FILE_COMMON|FILE_ANSI,0,CP_UTF8);
   if(f==INVALID_HANDLE)return false;
   uint written=FileWriteString(f,dir);FileFlush(f);FileClose(f);
   if(written!=(uint)StringLen(dir))return false;
   g_report_last_dir=dir;return true;
}
void OpenReportFolder()
{
   if(g_report_last_dir=="")LoadLastReport();
   if(g_report_last_dir==""||!SafeReportDir(g_report_last_dir))
   {Notify("Generate a report first; its path appears below the button");return;}
   string path=LastReportFullPath();
#ifndef ALIREZA_NO_WINDOWS_OPEN
   ResetLastError();
   long result=ShellExecuteW(0,"open",path,"","",1);
   if(result>32){Notify("Report folder opened in Windows");return;}
   int error=GetLastError();
   Notify("Could not open folder; Windows "+IntegerToString(result)+" / MQL "+IntegerToString(error)+"; copy the path from the field");
   Print("Alireza report folder: ",path," Windows=",result," MQL=",error);
#else
   Notify("DLL-free mode: copy the path below the button into Windows File Explorer");
#endif
}
#endif
