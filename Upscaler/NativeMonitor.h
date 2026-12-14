#pragma once
#include <windows.h>
#include <evntrace.h>
#include <evntcons.h>
#include <objbase.h>
#include <atomic>
#include <thread>
#include <map>
#include <vector>
#include <string>
#include <cstring>
#include <cstdio>
#include <cwchar>
#include <cstdlib>
#include <tlhelp32.h>
// Independent DXGI ETW monitor. Counts application Present calls, not displayed frames.
struct NativeMonitor {
 struct Sample { LONGLONG first=0,last=0; unsigned count=0; };
 TRACEHANDLE session=0, consumer=INVALID_PROCESSTRACE_HANDLE;
 std::wstring name; std::vector<unsigned char> props; EVENT_TRACE_LOGFILEW traceLog{}; LARGE_INTEGER frequency{}; unsigned long long presentEvents=0;
 std::thread worker; std::atomic<double> fps{-1}; std::atomic<ULONGLONG> updated{0};
 std::map<DWORD,unsigned long long> allPids; unsigned long long total=0, targetEvents=0;
 std::atomic<unsigned long long> buffers{0}; std::atomic<ULONGLONG> workerStart{0},workerEnd{0}; ULONG filterResult=0,startResult=0,enableResult=0,openError=0,traceResult=0,queryResult=0,lost=0,realTimeLost=0;
 DWORD pid=0; LONGLONG epoch=0; std::map<unsigned long long,Sample> samples;
 static ULONG WINAPI buffer(PEVENT_TRACE_LOGFILEW log){auto* self=static_cast<NativeMonitor*>(log->Context); if(self)++self->buffers; return TRUE;}
 static void WINAPI event(PEVENT_RECORD e) {
  auto* self=static_cast<NativeMonitor*>(e->UserContext);
  if(!self)return; ++self->total; if(e->EventHeader.EventDescriptor.Id==42) ++self->allPids[e->EventHeader.ProcessId]; if(e->EventHeader.ProcessId!=self->pid)return; ++self->targetEvents; if(e->EventHeader.EventDescriptor.Id!=42)return;
  const GUID dxgi={0xca11c036,0x0102,0x4a2d,{0xa6,0xad,0xf0,0x3c,0xfe,0xd5,0xd3,0xc9}};
  if(!IsEqualGUID(e->EventHeader.ProviderId,dxgi))return;
  unsigned ptr=(e->EventHeader.Flags&EVENT_HEADER_FLAG_32_BIT_HEADER)?4:8;
  if(e->UserDataLength<ptr)return;
  unsigned long long chain=0; memcpy(&chain,e->UserData,ptr);
  if(!chain)return; ++self->presentEvents;
  auto t=e->EventHeader.TimeStamp.QuadPart;
  if(!self->epoch)self->epoch=t;
  auto &s=self->samples[chain];if(!s.count)s.first=t;s.last=t;++s.count;
  if(t-self->epoch>=self->frequency.QuadPart){unsigned best=0;double value=-1;
   for(auto &kv:self->samples){auto &a=kv.second;if(a.count>best&&a.count>=2&&a.last>a.first){best=a.count;value=double(self->frequency.QuadPart)*(a.count-1)/(a.last-a.first);}}
   self->fps=value;self->updated=GetTickCount64();self->samples.clear();self->epoch=t;
  }
 }
 // Only stop our own sessions whose encoded owner PID no longer exists.
 static void cleanupAbandoned(){
  constexpr ULONG count=128, bytes=sizeof(EVENT_TRACE_PROPERTIES)+4096;
  std::vector<std::vector<unsigned char>> storage(count,std::vector<unsigned char>(bytes));
  std::vector<PEVENT_TRACE_PROPERTIES> entries(count);
  for(ULONG i=0;i<count;++i){auto* p=reinterpret_cast<PEVENT_TRACE_PROPERTIES>(storage[i].data());p->Wnode.BufferSize=bytes;p->LoggerNameOffset=sizeof(EVENT_TRACE_PROPERTIES);p->LogFileNameOffset=sizeof(EVENT_TRACE_PROPERTIES)+2048;entries[i]=p;}
  ULONG found=0; ULONG result=QueryAllTracesW(entries.data(),count,&found);
  if(result!=ERROR_SUCCESS && result!=ERROR_MORE_DATA)return;
  for(ULONG i=0;i<found&&i<count;++i){auto* p=entries[i];if(p->LoggerNameOffset!=sizeof(EVENT_TRACE_PROPERTIES))continue;
   const wchar_t* n=reinterpret_cast<const wchar_t*>(storage[i].data()+p->LoggerNameOffset);
   const std::wstring prefix=L"CHEFIM-DXGI-";std::wstring label(n);if(label.compare(0,prefix.size(),prefix)!=0)continue;
   wchar_t* end=nullptr;unsigned long owner=wcstoul(label.c_str()+prefix.size(),&end,10);if(!owner||(*end&&*end!=L'-'))continue;
   HANDLE h=OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION,FALSE,owner);if(h){CloseHandle(h);continue;}if(GetLastError()!=ERROR_INVALID_PARAMETER)continue;
   ULONG stopped=ControlTraceW(0,label.c_str(),p,EVENT_TRACE_CONTROL_STOP);printf("ETW abandoned session %ls: %lu\n",label.c_str(),(unsigned long)stopped);
  }
 }
 NativeMonitor(HWND target){GetWindowThreadProcessId(target,&pid);if(!pid)return; if(!QueryPerformanceFrequency(&frequency))return; printf("Target PID: %lu\n",(unsigned long)pid); HANDLE proc=OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION,FALSE,pid); if(proc){wchar_t path[1024]; DWORD n=1024; if(QueryFullProcessImageNameW(proc,0,path,&n))printf("Target executable: %ls\n",path); CloseHandle(proc);}
  cleanupAbandoned();
  HANDLE snapshot=CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS,0);if(snapshot!=INVALID_HANDLE_VALUE){PROCESSENTRY32W entry{};entry.dwSize=sizeof(entry);if(Process32FirstW(snapshot,&entry)){do{if(_wcsicmp(entry.szExeFile,L"RTSS.exe")==0||_wcsicmp(entry.szExeFile,L"RTSSHooksLoader64.exe")==0){puts("ETW aviso: RivaTuner ativo; feche manualmente se FPS N/D.");break;}}while(Process32NextW(snapshot,&entry));}CloseHandle(snapshot);}
  name=L"CHEFIM-DXGI-"+std::to_wstring(GetCurrentProcessId())+L"-"+std::to_wstring(GetTickCount64());
  props.resize(sizeof(EVENT_TRACE_PROPERTIES)+(name.size()+1)*sizeof(wchar_t));
  auto* p=reinterpret_cast<EVENT_TRACE_PROPERTIES*>(props.data());
  p->Wnode.BufferSize=static_cast<ULONG>(props.size());p->Wnode.Flags=WNODE_FLAG_TRACED_GUID;p->Wnode.ClientContext=1; if(FAILED(CoCreateGuid(&p->Wnode.Guid)))return;
  p->LogFileMode=EVENT_TRACE_REAL_TIME_MODE;p->LoggerNameOffset=sizeof(EVENT_TRACE_PROPERTIES);p->FlushTimer=1;p->BufferSize=64;p->MinimumBuffers=16;p->MaximumBuffers=64;
  memcpy(props.data()+p->LoggerNameOffset,name.c_str(),(name.size()+1)*sizeof(wchar_t));
  ULONG r=StartTraceW(&session,name.c_str(),p);startResult=r;if(r!=ERROR_SUCCESS){session=0;printf("Native ETW StartTrace: %lu (N/D; tente administrador)\n",(unsigned long)r);return;}
  GUID dxgi={0xca11c036,0x0102,0x4a2d,{0xa6,0xad,0xf0,0x3c,0xfe,0xd5,0xd3,0xc9}};
  auto& log=traceLog;log.LoggerName=const_cast<LPWSTR>(name.c_str());log.ProcessTraceMode=PROCESS_TRACE_MODE_REAL_TIME|PROCESS_TRACE_MODE_EVENT_RECORD|PROCESS_TRACE_MODE_RAW_TIMESTAMP;log.EventRecordCallback=&event;log.Context=this;log.BufferCallback=&buffer;
  consumer=OpenTraceW(&log);if(consumer==INVALID_PROCESSTRACE_HANDLE){openError=GetLastError();printf("Native ETW OpenTrace: %lu\n",(unsigned long)openError);shutdown();return;}
  worker=std::thread([this](){workerStart=GetTickCount64();auto h=consumer;ULONG result=ProcessTrace(&h,1,nullptr,nullptr);traceResult=result;workerEnd=GetTickCount64();fps=-1;printf("Native ETW encerrado: %lu\n",(unsigned long)result);});
  // Start with the unfiltered provider to isolate delivery from filtering.
  r=EnableTraceEx2(session,&dxgi,EVENT_CONTROL_CODE_ENABLE_PROVIDER,TRACE_LEVEL_VERBOSE,0,0,0,nullptr);
  filterResult=r;
  enableResult=r;if(r!=ERROR_SUCCESS){printf("Native ETW Enable: %lu\n",(unsigned long)r);shutdown();return;}
  printf("Native ETW integrado: PID %lu; aguardando eventos DXGI\n",(unsigned long)pid);
 }
 double get()const{return GetTickCount64()-updated.load()>3000?-1:fps.load();}
 void shutdown(){ULONG stopResult=ERROR_SUCCESS;if(session){auto* p=reinterpret_cast<EVENT_TRACE_PROPERTIES*>(props.data());queryResult=ControlTraceW(session,name.c_str(),p,EVENT_TRACE_CONTROL_QUERY);if(queryResult==ERROR_SUCCESS){lost=p->EventsLost;realTimeLost=p->RealTimeBuffersLost;}stopResult=ControlTraceW(session,name.c_str(),reinterpret_cast<EVENT_TRACE_PROPERTIES*>(props.data()),EVENT_TRACE_CONTROL_STOP);session=0;}if(stopResult!=ERROR_SUCCESS&&consumer!=INVALID_PROCESSTRACE_HANDLE){CloseTrace(consumer);consumer=INVALID_PROCESSTRACE_HANDLE;}if(worker.joinable())worker.join();if(consumer!=INVALID_PROCESSTRACE_HANDLE){CloseTrace(consumer);}consumer=INVALID_PROCESSTRACE_HANDLE;}
 ~NativeMonitor(){shutdown(); FILE* f=nullptr; if(fopen_s(&f,"native-monitor.log","w")==0&&f){fprintf(f,"Target PID: %lu\nTotal ETW events: %llu\nTarget events: %llu\n",(unsigned long)pid,total,targetEvents); fprintf(f,"StartTrace: %lu\nEnableTrace: %lu\nOpenTrace error: %lu\nProcessTrace: %lu\nQuery session: %lu\nBuffers delivered: %llu\nEvents lost: %lu\nRealtime buffers lost: %lu\n",(unsigned long)startResult,(unsigned long)enableResult,(unsigned long)openError,(unsigned long)traceResult,(unsigned long)queryResult,buffers.load(),(unsigned long)lost,(unsigned long)realTimeLost); fprintf(f,"Provider enable result: %lu\nConfigured buffers: 16-64 x 64 KiB\n",(unsigned long)filterResult); fprintf(f,"Accepted target presents: %llu\nQPC frequency: %lld\n",presentEvents,(long long)frequency.QuadPart); fprintf(f,"Worker start: %llu\nWorker end: %llu\n",(unsigned long long)workerStart.load(),(unsigned long long)workerEnd.load()); for(auto &kv:allPids)fprintf(f,"Present PID %lu: %llu\n",(unsigned long)kv.first,kv.second); fclose(f);}}
};
