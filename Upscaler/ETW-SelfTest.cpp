#include "NativeMonitor.h"
#include <d3d11.h>
#include <dxgi.h>
#include <wrl/client.h>
using Microsoft::WRL::ComPtr;
int main(){
 HWND w=CreateWindowExW(0,L"STATIC",L"CHEFIM ETW self test",WS_OVERLAPPEDWINDOW|WS_VISIBLE,100,100,480,320,nullptr,nullptr,GetModuleHandleW(nullptr),nullptr);
 if(!w)return 1;
 DXGI_SWAP_CHAIN_DESC sd{};sd.BufferDesc.Width=480;sd.BufferDesc.Height=320;sd.BufferDesc.Format=DXGI_FORMAT_R8G8B8A8_UNORM;sd.SampleDesc.Count=1;sd.BufferUsage=DXGI_USAGE_RENDER_TARGET_OUTPUT;sd.BufferCount=1;sd.OutputWindow=w;sd.Windowed=TRUE;
 ComPtr<ID3D11Device> dev;ComPtr<ID3D11DeviceContext> ctx;ComPtr<IDXGISwapChain> sc;
 HRESULT hr=D3D11CreateDeviceAndSwapChain(nullptr,D3D_DRIVER_TYPE_HARDWARE,nullptr,0,nullptr,0,D3D11_SDK_VERSION,&sd,&sc,&dev,nullptr,&ctx);
 if(FAILED(hr)){printf("D3D11 failed: %08lx\n",(unsigned long)hr);return 2;}
 {NativeMonitor monitor(w); auto start=GetTickCount64();unsigned count=0;MSG msg{};
 while(GetTickCount64()-start<15000){while(PeekMessageW(&msg,nullptr,0,0,PM_REMOVE)){TranslateMessage(&msg);DispatchMessageW(&msg);}if(GetAsyncKeyState(VK_ESCAPE)&0x8000)break;hr=sc->Present(0,0);if(FAILED(hr))break;if(hr==S_OK)++count;Sleep(33);}
 printf("Self-test successful Present calls: %u; ETW FPS: %.2f\n",count,monitor.get());}
 MoveFileExW(L"native-monitor.log",L"native-monitor-selftest.log",MOVEFILE_REPLACE_EXISTING);DestroyWindow(w);return 0;
}
