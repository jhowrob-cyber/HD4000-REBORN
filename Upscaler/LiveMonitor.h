#pragma once
#include <windows.h>
#include <cwchar>
class LiveMonitor {
 HWND h=nullptr; HFONT font=nullptr; double out[120]{},native[120]{}; unsigned count=0; bool stop=false; wchar_t info[160]{};
 static LRESULT CALLBACK proc(HWND h,UINT m,WPARAM w,LPARAM l){
  if(m==WM_NCCREATE){auto* cs=(CREATESTRUCTW*)l;SetWindowLongPtrW(h,GWLP_USERDATA,(LONG_PTR)cs->lpCreateParams);}
  auto* self=(LiveMonitor*)GetWindowLongPtrW(h,GWLP_USERDATA);if(!self)return DefWindowProcW(h,m,w,l);
  if(m==WM_CLOSE||(m==WM_COMMAND&&LOWORD(w)==1)){self->stop=true;ShowWindow(h,SW_HIDE);return 0;}
  if(m==WM_ERASEBKGND)return 1;
  if(m==WM_PAINT){PAINTSTRUCT ps{};HDC dc=BeginPaint(h,&ps);RECT r{};GetClientRect(h,&r);auto brush=CreateSolidBrush(RGB(17,29,43));FillRect(dc,&r,brush);DeleteObject(brush);auto old=SelectObject(dc,self->font);SetBkMode(dc,TRANSPARENT);wchar_t text[96];
   SetTextColor(dc,RGB(70,237,69));if(self->count)swprintf(text,96,L"FPS saida: %.1f",self->out[self->count-1]);else wcscpy_s(text,L"FPS saida: --");TextOutW(dc,16,12,text,(int)wcslen(text));
   SetTextColor(dc,RGB(70,160,255));if(self->count&&self->native[self->count-1]>=0)swprintf(text,96,L"FPS nativo: %.1f",self->native[self->count-1]);else wcscpy_s(text,L"FPS nativo: N/D");TextOutW(dc,16,38,text,(int)wcslen(text));
   double scale=60;for(unsigned i=0;i<self->count;i++){if(self->out[i]>scale)scale=self->out[i];if(self->native[i]>scale)scale=self->native[i];}
   for(int k=0;k<2;k++){auto pen=CreatePen(PS_SOLID,2,k?RGB(70,160,255):RGB(70,237,69));auto prev=SelectObject(dc,pen);bool valid=false;for(unsigned i=0;i<self->count;i++){double v=k?self->native[i]:self->out[i];if(v<0){valid=false;continue;}int x=16+int(i*278/119),y=184-int(v*112/scale);if(valid)LineTo(dc,x,y);else MoveToEx(dc,x,y,nullptr);valid=true;}SelectObject(dc,prev);DeleteObject(pen);}
   SetTextColor(dc,RGB(225,235,248));TextOutW(dc,16,198,self->info,(int)wcslen(self->info));SelectObject(dc,old);EndPaint(h,&ps);return 0;}
  return DefWindowProcW(h,m,w,l);
 }
public:
 explicit LiveMonitor(bool enabled){if(!enabled)return;auto inst=GetModuleHandleW(nullptr);WNDCLASSW wc{};wc.lpfnWndProc=proc;wc.hInstance=inst;wc.hCursor=LoadCursor(nullptr,IDC_ARROW);wc.lpszClassName=L"ChefimLive28";RegisterClassW(&wc);font=CreateFontW(-14,0,0,0,FW_NORMAL,FALSE,FALSE,FALSE,DEFAULT_CHARSET,0,0,CLEARTYPE_QUALITY,0,L"Segoe UI");h=CreateWindowExW(0,wc.lpszClassName,L"CHEFIM - Monitoramento",WS_OVERLAPPED|WS_CAPTION|WS_SYSMENU|WS_MINIMIZEBOX,CW_USEDEFAULT,CW_USEDEFAULT,330,310,nullptr,nullptr,inst,this);if(h){auto b=CreateWindowW(L"BUTTON",L"Parar captura",WS_CHILD|WS_VISIBLE|BS_PUSHBUTTON,16,230,278,30,h,(HMENU)1,inst,nullptr);SendMessageW(b,WM_SETFONT,(WPARAM)font,TRUE);ShowWindow(h,SW_SHOWNOACTIVATE);}}
 ~LiveMonitor(){if(h)DestroyWindow(h);if(font)DeleteObject(font);UnregisterClassW(L"ChefimLive28",GetModuleHandleW(nullptr));}
 bool requested()const{return stop;}
 void sample(double a,double b,const wchar_t* backend,unsigned stage,double generated){if(!h)return;if(count==120){for(unsigned i=1;i<120;i++){out[i-1]=out[i];native[i-1]=native[i];}--count;}out[count]=a;native[count++]=b;swprintf(info,160,L"%ls | Protecao %u | FG %.1f/s",backend,stage,generated);if(!IsIconic(h))InvalidateRect(h,nullptr,FALSE);}
};
