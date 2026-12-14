#include <windows.h>
#include <evntrace.h>
#include <evntcons.h>
#include <evntprov.h>
#include <atomic>
#include <thread>
#include <cstdio>
#include <vector>
#include <string>
static const GUID provider={0x85d87f11,0x8c41,0x4b25,{0x91,0x72,0x12,0x33,0x54,0x76,0x98,0xab}};
static std::atomic<unsigned> received{0}, buffers{0};
static void WINAPI event(PEVENT_RECORD e){if(IsEqualGUID(e->EventHeader.ProviderId,provider))++received;}
static ULONG WINAPI buffer(PEVENT_TRACE_LOGFILEW){++buffers;return TRUE;}
int main(){
 FILE* f=nullptr; if(fopen_s(&f,"etw-toolkit.log","w")||!f)return 1;
 std::wstring name=L"CHEFIM-Probe-"+std::to_wstring(GetCurrentProcessId());
 std::vector<unsigned char> mem(sizeof(EVENT_TRACE_PROPERTIES)+2048); auto p=reinterpret_cast<EVENT_TRACE_PROPERTIES*>(mem.data());
 p->Wnode.BufferSize=(ULONG)mem.size();p->Wnode.Flags=WNODE_FLAG_TRACED_GUID;p->Wnode.ClientContext=1;p->LoggerNameOffset=sizeof(*p);p->LogFileMode=EVENT_TRACE_REAL_TIME_MODE;p->BufferSize=64;p->MinimumBuffers=8;p->MaximumBuffers=32;p->FlushTimer=1;
 TRACEHANDLE session=0; REGHANDLE reg=0; ULONG r=EventRegister(&provider,nullptr,nullptr,&reg);fprintf(f,"EventRegister: %lu\n",r);if(r){fclose(f);return 2;}
 r=StartTraceW(&session,name.c_str(),p);fprintf(f,"StartTrace: %lu\n",r);if(r){EventUnregister(reg);fclose(f);return 3;}
 EVENT_TRACE_LOGFILEW log{};log.LoggerName=const_cast<LPWSTR>(name.c_str());log.ProcessTraceMode=PROCESS_TRACE_MODE_REAL_TIME|PROCESS_TRACE_MODE_EVENT_RECORD;log.EventRecordCallback=event;log.BufferCallback=buffer;
 auto h=OpenTraceW(&log);if(h==INVALID_PROCESSTRACE_HANDLE){fprintf(f,"OpenTrace error: %lu\n",GetLastError());ControlTraceW(session,name.c_str(),p,EVENT_TRACE_CONTROL_STOP);EventUnregister(reg);fclose(f);return 4;}
 ULONG result=0;std::thread worker([&]{result=ProcessTrace(&h,1,nullptr,nullptr);});
 r=EnableTraceEx2(session,&provider,EVENT_CONTROL_CODE_ENABLE_PROVIDER,TRACE_LEVEL_VERBOSE,0,0,0,nullptr);fprintf(f,"EnableTrace: %lu\n",r);Sleep(1000);
 unsigned ok=0,fail=0,enabled=0;for(unsigned i=0;i<200;++i){if(EventProviderEnabled(reg,4,0))++enabled;ULONG s=EventWriteString(reg,4,0,L"CHEFIM diagnostic event");if(s==0)++ok;else ++fail;Sleep(20);}
 Sleep(2000);r=ControlTraceW(session,name.c_str(),p,EVENT_TRACE_CONTROL_QUERY);fprintf(f,"Query: %lu\nEventsLost: %lu\nRealtimeBuffersLost: %lu\n",r,p->EventsLost,p->RealTimeBuffersLost);
 r=ControlTraceW(session,name.c_str(),p,EVENT_TRACE_CONTROL_STOP);if(r)CloseTrace(h);worker.join();if(!r)CloseTrace(h);EventUnregister(reg);
 fprintf(f,"Stop: %lu\nProcessTrace: %lu\nProvider enabled samples: %u\nWrite success: %u\nWrite failure: %u\nReceived own events: %u\nBuffers: %u\n",r,result,enabled,ok,fail,received.load(),buffers.load());fclose(f);return 0;
}
