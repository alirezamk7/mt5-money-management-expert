#ifndef ALIREZA_POSITION_STORAGE
#define ALIREZA_POSITION_STORAGE

// Read legacy CSV in bounded slices after the panel has painted.
const int POSITION_READ_CHUNK=65536;
const int POSITION_MAX_ROW_BYTES=512;
bool g_position_loading=true,g_position_can_save=true,g_positions_synchronized=false;
string g_position_read_path="",g_position_last_row="";
ulong g_position_read_offset=0,g_position_file_size=0;
bool g_position_skip_row=false;

string PositionStatePath(bool legacy=false)
{
   return g_root+"\\positions_"+(string)ChartID()+(legacy?".csv":".v16.csv");
}

int PositionStateIndex(ulong id)
{
   for(int i=0;i<ArraySize(g_positions);i++)
      if(g_positions[i].id==id)return i;
   return -1;
}

void RecoverPositionRow(string row)
{
   if(StringLen(row)==0||row==g_position_last_row)return;
   g_position_last_row=row;
   row=Trim(row);
   string fields[];
   if(StringSplit(row,59,fields)!=9)return;
   // UTF-8 BOM, if present in an older CSV.
   if(StringGetCharacter(fields[0],0)==65279)fields[0]=StringSubstr(fields[0],1);
   long saved_id=StringToInteger(fields[0]),saved_ticket=StringToInteger(fields[1]);
   if(saved_id<=0||saved_ticket<=0||U((ulong)saved_id)!=fields[0]||U((ulong)saved_ticket)!=fields[1])return;
   if(StringLen(fields[2])==0||StringLen(fields[2])>64)return;
   int mode=(int)StringToInteger(fields[3]);
   if(mode<0||mode>3||(string)mode!=fields[3]||(fields[8]!="0"&&fields[8]!="1"))return;

   PositionState p;
   ZeroMemory(p);
   p.id=(ulong)saved_id;
   p.ticket=(ulong)saved_ticket;
   p.symbol=fields[2];
   string key="p."+U(p.id)+".";
   // Account-wide values can be newer than the copied state of this chart.
   p.mode=(int)Saved(key+"mode",mode);
   p.initial_entry=Saved(key+"entry",StringToDouble(fields[4]));
   p.initial_distance=Saved(key+"distance",StringToDouble(fields[5]));
   p.initial_risk=Saved(key+"risk",StringToDouble(fields[6]));
   p.initial_volume=Saved(key+"volume",StringToDouble(fields[7]));
   p.original_known=(bool)Saved(key+"known",fields[8]=="1");
   p.management_buffer=Saved(key+"buffer",LegacyManagedBufferPoints(p.symbol,p.mode));
   p.management_tf=(ENUM_TIMEFRAMES)(int)Saved(key+"tf",cfg.trail_tf);
   p.management_atr_period=(int)Saved(key+"atrp",cfg.atr_period);
   p.management_atr_mult=Saved(key+"atrm",cfg.atr_mult);

   int index=PositionStateIndex(p.id);
   if(index<0)
   {
      index=ArraySize(g_positions);
      if(index>=8192||ArrayResize(g_positions,index+1,64)!=index+1)
      {
         g_position_can_save=false;
         return;
      }
   }
   g_positions[index]=p;
}

bool ReadPositionBlock(int file)
{
   ulong remaining=g_position_file_size-g_position_read_offset;
   if(remaining==0)return true;
   int requested=(int)MathMin((double)remaining,POSITION_READ_CHUNK);
   uchar bytes[];
   if(!FileSeek(file,(long)g_position_read_offset,SEEK_SET))return false;
   int count=(int)FileReadArray(file,bytes,0,requested);
   if(count!=requested)return false;

   int start=0;
   for(int i=0;i<count;i++)
   {
      if(bytes[i]!=10)continue;
      if(!g_position_skip_row&&i>start&&i-start<=POSITION_MAX_ROW_BYTES)
         RecoverPositionRow(CharArrayToString(bytes,start,i-start,CP_UTF8));
      g_position_skip_row=false;
      start=i+1;
   }
   if(g_position_read_offset+(ulong)count==g_position_file_size)
   {
      if(!g_position_skip_row&&count>start&&count-start<=POSITION_MAX_ROW_BYTES)
         RecoverPositionRow(CharArrayToString(bytes,start,count-start,CP_UTF8));
      start=count;
   }
   else if(start==0)
   {
      // An overlong row without a newline cannot keep the reader at the same offset.
      g_position_skip_row=true;
      start=count;
   }
   g_position_read_offset+=(ulong)start;
   return true;
}

void FinishPositionRestore(bool ok)
{
   g_position_loading=false;
   g_position_can_save=g_position_can_save&&ok;
   if(StringLen(g_position_read_path)>0)
      PrintFormat("Alireza position restore: %I64u bytes read, %d unique states, complete=%s",
                  g_position_read_offset,ArraySize(g_positions),ok?"yes":"no");
}

bool ReadPositionSlice(int file)
{
   ulong started=GetMicrosecondCount();
   for(int block=0;block<16&&g_position_read_offset<g_position_file_size;block++)
   {
      if(!ReadPositionBlock(file))return false;
      if(GetMicrosecondCount()-started>=15000||IsStopped())break;
   }
   return true;
}

void LoadPositionStates()
{
   if(!g_position_loading)return;
   if(StringLen(g_position_read_path)==0)
   {
      g_position_read_path=PositionStatePath();
      if(!FileIsExist(g_position_read_path,FILE_COMMON))g_position_read_path=PositionStatePath(true);
      if(!FileIsExist(g_position_read_path,FILE_COMMON)){FinishPositionRestore(true);return;}
   }
   int file=FileOpen(g_position_read_path,FILE_READ|FILE_BIN|FILE_COMMON|FILE_SHARE_READ);
   if(file==INVALID_HANDLE){FinishPositionRestore(false);return;}
   ulong size=FileSize(file);
   if(g_position_read_offset==0)g_position_file_size=size;
   if(size!=g_position_file_size||size>64*1024*1024)
   {
      FileClose(file);
      FinishPositionRestore(false);
      return;
   }
   bool ok=ReadPositionSlice(file);
   FileClose(file);
   if(!ok||g_position_read_offset>=size)FinishPositionRestore(ok);
}

void SavePositionStates()
{
   if(g_position_loading||!g_position_can_save||!g_positions_synchronized)return;
   string path=PositionStatePath(),temp=path+".tmp";
   int f=FileOpen(temp,FILE_WRITE|FILE_CSV|FILE_COMMON|FILE_ANSI,';',CP_UTF8);
   if(f==INVALID_HANDLE)return;
   bool ok=true;
   for(int i=0;i<ArraySize(g_positions);i++)
   {
      PositionState p=g_positions[i];
      if(p.id==0||PositionStateIndex(p.id)!=i)continue;
      if(!FileWrite(f,U(p.id),U(p.ticket),p.symbol,p.mode,N(p.initial_entry,10),N(p.initial_distance,10),
                    N(p.initial_risk,8),N(p.initial_volume,8),p.original_known?1:0))
      {
         ok=false;
         break;
      }
   }
   FileFlush(f);
   FileClose(f);
   if(ok&&!FileMove(temp,FILE_COMMON,path,FILE_COMMON|FILE_REWRITE))
      PrintFormat("Alireza position state publish failed: %d",GetLastError());
}
#endif
