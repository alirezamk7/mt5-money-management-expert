#ifndef ALIREZA_PHOTOS
#define ALIREZA_PHOTOS
struct PhotoLink { string shot,symbol,source; ulong position,ticket,order; datetime time; };
PhotoLink g_photos[];
ulong g_photo_choices[];
string PhotoID(string shot){StringReplace(shot,"shots/","");return shot;}
bool SafePhotoLink(string shot){return StringFind(shot,"shots/")==0&&StringFind(shot,"..")==-1&&StringFind(shot,":")==-1;}
bool SafePhotoFolder(string folder)
{
   if(StringLen(folder)>180||StringFind(folder,"..")>=0||StringFind(folder,":")>=0)return false;
   if(StringLen(folder)>0&&(StringGetCharacter(folder,0)==92||StringGetCharacter(folder,0)==47))return false;
   for(int i=0;i<StringLen(folder);i++){int c=StringGetCharacter(folder,i);if(c<32||c==34||c==42||c==60||c==62||c==63||c==124)return false;}
   return true;
}
void LoadShotPreferences()
{
   int f=FileOpen(g_root+"\\photo_folder.txt",FILE_READ|FILE_TXT|FILE_COMMON|FILE_ANSI,0,CP_UTF8);
   if(f!=INVALID_HANDLE){string value=FileReadString(f);FileClose(f);if(SafePhotoFolder(value))g_shot_extra=value;}
}
bool SetPhotoFolder(string value)
{
   value=Trim(value);StringReplace(value,"/","\\");
   string root=TerminalInfoString(TERMINAL_COMMONDATA_PATH)+"\\Files\\";
   string lower=value,lowerroot=root;StringToLower(lower);StringToLower(lowerroot);
   if(StringFind(lower,lowerroot)==0)value=StringSubstr(value,StringLen(root));
   if(!SafePhotoFolder(value)){Notify("Folder must stay inside Common Files; parent paths and other drives are not allowed");return false;}
   if(value!=""){
      string parts[];StringSplit(value,92,parts);string path="";
      for(int i=0;i<ArraySize(parts);i++){if(parts[i]=="")continue;path+=(path==""?"":"\\")+parts[i];FolderCreate(path,FILE_COMMON);}
   }
   int f=FileOpen(g_root+"\\photo_folder.txt",FILE_WRITE|FILE_TXT|FILE_COMMON|FILE_ANSI,0,CP_UTF8);
   if(f==INVALID_HANDLE){Notify("Could not save the folder preference");return false;}FileWriteString(f,value);FileClose(f);g_shot_extra=value;Notify("Screenshot folder saved; primary journal remains in its current location");return true;
}
string PhotoFolderFull(){return TerminalInfoString(TERMINAL_COMMONDATA_PATH)+"\\Files\\"+(g_shot_extra==""?g_root+"\\shots":g_shot_extra);}
void AddPhotoMemory(PhotoLink &p)
{
   for(int i=0;i<ArraySize(g_photos);i++)if(g_photos[i].shot==p.shot&&g_photos[i].position==p.position&&g_photos[i].order==p.order)return;
   int n=ArraySize(g_photos);ArrayResize(g_photos,n+1);g_photos[n]=p;
}
void LoadShotIndex()
{
   int f=FileOpen(g_root+"\\shots_index.csv",FILE_READ|FILE_CSV|FILE_COMMON|FILE_ANSI|FILE_SHARE_READ,';',CP_UTF8);if(f==INVALID_HANDLE)return;
   ArrayResize(g_photos,0);
   while(!FileIsEnding(f)){
      PhotoLink p;p.shot=FileReadString(f);p.position=(ulong)StringToInteger(FileReadString(f));p.ticket=(ulong)StringToInteger(FileReadString(f));p.order=(ulong)StringToInteger(FileReadString(f));p.time=(datetime)StringToInteger(FileReadString(f));p.symbol=FileReadString(f);p.source=FileReadString(f);
      if(StringFind(p.shot,"shots/")==0&&StringFind(p.shot,"..")==-1)AddPhotoMemory(p);
   }FileClose(f);
}
bool RegisterPhoto(string shot,ulong position,ulong ticket,ulong order,string source,string symbol="")
{
   if(shot=="")return false;
   for(int i=0;i<ArraySize(g_photos);i++)if(g_photos[i].shot==shot&&g_photos[i].position==position&&g_photos[i].order==order)return true;
   PhotoLink p;p.shot=shot;p.position=position;p.ticket=ticket;p.order=order;p.time=TimeCurrent();p.symbol=symbol==""?_Symbol:symbol;p.source=source;
   int f=FileOpen(g_root+"\\shots_index.csv",FILE_READ|FILE_WRITE|FILE_CSV|FILE_COMMON|FILE_ANSI|FILE_SHARE_READ,';',CP_UTF8);
   if(f==INVALID_HANDLE){Notify("Screenshot captured; could not record the journal link");return false;}
   FileSeek(f,0,SEEK_END);uint written=FileWrite(f,shot,U(position),U(ticket),U(order),(long)p.time,p.symbol,source);FileClose(f);
   if(written==0){Notify("Could not write the screenshot link");return false;}AddPhotoMemory(p);return true;
}
void BindOrderPhotos(ulong order,ulong position)
{
   int n=ArraySize(g_photos);for(int i=0;i<n;i++)if(g_photos[i].order==order&&order>0&&g_photos[i].position==0)RegisterPhoto(g_photos[i].shot,position,0,order,"Execution screenshot link",g_photos[i].symbol);
}
void RegisterSelectedPhoto(string shot,string source)
{
   ulong position=0,ticket=0;if(g_selected>0&&PositionSelectByTicket(g_selected)&&PositionGetString(POSITION_SYMBOL)==_Symbol){position=(ulong)PositionGetInteger(POSITION_IDENTIFIER);ticket=g_selected;}
   if(!RegisterPhoto(shot,position,ticket,0,source)){g_shot_feedback="Could not record the screenshot link in the journal";return;}
   if(shot!="")g_shot_feedback="Screenshot ID: "+PhotoID(shot)+(position>0?" | Position "+U(position):" | Not linked to a position");
}
void PhotoSaved(string name)
{
   string result="Screenshot saved: "+name;
   bool indexed=false;for(int i=0;i<ArraySize(g_photos);i++)if(g_photos[i].shot=="shots/"+name){indexed=true;break;}
   if(!indexed)result+=" | Journal link was not saved";
   if(g_shot_extra!=""){
      if(FileCopy("AlirezaPublic\\shots\\"+name,0,g_shot_extra+"\\"+name,FILE_COMMON|FILE_REWRITE))result+=" | Extra folder copy saved";
      else result+=" | Journal copy saved; extra folder copy failed";
   }
   g_shot_feedback=result;Notify(result);Audit("Save screenshot",0,name);
}
string PhotoLinksHTML(ulong position,string primary)
{
   string out="",seen="|";
   if(SafePhotoLink(primary)){out="<a href='"+Html(primary)+"'>Screenshot "+Html(PhotoID(primary))+"</a><br>";seen+=primary+"|";}
   for(int i=0;i<ArraySize(g_photos);i++)if(g_photos[i].position==position&&position>0&&SafePhotoLink(g_photos[i].shot)&&StringFind(seen,"|"+g_photos[i].shot+"|")<0){string shot=g_photos[i].shot;out+="<a href='"+Html(shot)+"'>Screenshot "+Html(PhotoID(shot))+"</a><br>";seen+=shot+"|";}
   return out;
}
string PhotoIDs(ulong position,string primary="")
{
   string out=SafePhotoLink(primary)?PhotoID(primary):"",seen="|"+(out==""?"":primary+"|");for(int i=0;i<ArraySize(g_photos);i++)if(position>0&&g_photos[i].position==position&&StringFind(seen,"|"+g_photos[i].shot+"|")<0){out+=(out==""?"":" | ")+PhotoID(g_photos[i].shot);seen+=g_photos[i].shot+"|";}return out;
}
bool PhotoHasPosition(string shot)
{
   for(int i=0;i<ArraySize(g_photos);i++)if(g_photos[i].shot==shot&&g_photos[i].position>0)return true;return false;
}
string PhotoRegistryHTML()
{
   string out="<h2>Screenshot index</h2><p>Filenames identify screenshots. Unlinked screenshots are not assigned to positions.</p><table><thead><tr><th>Screenshot ID</th><th>Time and symbol</th><th>Position / order</th><th>Capture type</th></tr></thead><tbody>";
   int f=FileOpen(g_root+"\\export_shots.csv",FILE_WRITE|FILE_CSV|FILE_COMMON|FILE_ANSI,';',CP_UTF8);
   if(f!=INVALID_HANDLE){FileWriteString(f,ShortToString(0xFEFF));FileWrite(f,"Screenshot ID","Position ID","Position ticket","Order ID","Server time","Symbol","Capture type");}
   for(int i=0;i<ArraySize(g_photos);i++){
      PhotoLink p=g_photos[i];if(!SafePhotoLink(p.shot)||(p.position==0&&PhotoHasPosition(p.shot)))continue;
      out+="<tr><td><a href='"+Html(p.shot)+"'>"+Html(PhotoID(p.shot))+"</a></td><td>"+TimeToString(p.time)+"<br>"+Html(p.symbol)+"</td><td>"+(p.position>0?"Position "+U(p.position):"Position not specified")+"<br>Order "+U(p.order)+"</td><td>"+Html(p.source)+"</td></tr>";
      if(f!=INVALID_HANDLE)FileWrite(f,PhotoID(p.shot),U(p.position),U(p.ticket),U(p.order),TimeToString(p.time),p.symbol,p.source);
   }
   if(f!=INVALID_HANDLE)FileClose(f);return out+"</tbody></table><p><a href='export_shots.csv'>Export screenshot index</a></p>";
}
#endif
