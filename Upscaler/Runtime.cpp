#include <cstring>
#include <windows.h>
#include <d3d11.h>
#include <d3dcompiler.h>
#include <wrl/client.h>
#include <cstdio>
#include <vector>
#include <stdexcept>
using Microsoft::WRL::ComPtr;
void ck(HRESULT h){if(FAILED(h)){printf("HRESULT 0x%08lx\n",(unsigned long)h);throw std::runtime_error("Direct3D failure");}}
LRESULT CALLBACK wnd(HWND h,UINT m,WPARAM w,LPARAM l){if(m==WM_DESTROY){PostQuitMessage(0);return 0;}return DefWindowProcW(h,m,w,l);}
int main(){try{
 WNDCLASSW wc={};wc.lpfnWndProc=wnd;wc.hInstance=GetModuleHandleW(nullptr);wc.lpszClassName=L"ChefimRuntime";RegisterClassW(&wc);
 HWND win=CreateWindowW(wc.lpszClassName,L"CHEFIM DX11 - 1: linear / 2: nitidez / Esc: sair",WS_OVERLAPPED|WS_CAPTION|WS_SYSMENU,0,0,1300,760,nullptr,nullptr,wc.hInstance,nullptr);if(!win)throw std::runtime_error("Window failure");
 DXGI_SWAP_CHAIN_DESC sd={};sd.BufferDesc.Width=1280;sd.BufferDesc.Height=720;sd.BufferDesc.Format=DXGI_FORMAT_R8G8B8A8_UNORM;sd.SampleDesc.Count=1;sd.BufferUsage=DXGI_USAGE_RENDER_TARGET_OUTPUT;sd.BufferCount=1;sd.OutputWindow=win;sd.Windowed=TRUE;
 ComPtr<ID3D11Device> d;ComPtr<ID3D11DeviceContext> c;ComPtr<IDXGISwapChain> sc;D3D_FEATURE_LEVEL fl=D3D_FEATURE_LEVEL_11_0,out;
 ck(D3D11CreateDeviceAndSwapChain(nullptr,D3D_DRIVER_TYPE_HARDWARE,nullptr,0,&fl,1,D3D11_SDK_VERSION,&sd,&sc,&d,&out,&c));
 ComPtr<IDXGIDevice> dx;ck(d.As(&dx));ComPtr<IDXGIAdapter> ad;ck(dx->GetAdapter(&ad));DXGI_ADAPTER_DESC desc={};ck(ad->GetDesc(&desc));wprintf(L"GPU: %ls | Feature level: %x\n",desc.Description,out);
 ComPtr<ID3D11Texture2D> back;ck(sc->GetBuffer(0,IID_PPV_ARGS(&back)));ComPtr<ID3D11RenderTargetView> rt;ck(d->CreateRenderTargetView(back.Get(),nullptr,&rt));
 const char* vs="struct O{float4 p:SV_Position;float2 uv:TEXCOORD0;}; O main(uint i:SV_VertexID){O o; o.uv=float2((i<<1)&2,i&2);o.p=float4(o.uv*float2(2,-2)+float2(-1,1),0,1);return o;}";
 ComPtr<ID3DBlob> vb,pb,err;ck(D3DCompile(vs,strlen(vs),nullptr,nullptr,nullptr,"main","vs_5_0",0,0,&vb,&err));
 HRESULT hr=D3DCompileFromFile(L"Spatial.hlsl",nullptr,nullptr,"main","ps_5_0",0,0,&pb,&err);if(FAILED(hr)&&err)printf("%s\n",(char*)err->GetBufferPointer());ck(hr);
 ComPtr<ID3D11VertexShader> v;ComPtr<ID3D11PixelShader> p;ck(d->CreateVertexShader(vb->GetBufferPointer(),vb->GetBufferSize(),nullptr,&v));ck(d->CreatePixelShader(pb->GetBufferPointer(),pb->GetBufferSize(),nullptr,&p));
 const UINT W=960,H=540;std::vector<unsigned> pixels(W*H);for(UINT y=0;y<H;y++)for(UINT x=0;x<W;x++){unsigned a=((x/12+y/12)%2)?220:35;pixels[y*W+x]=0xff000000u|(a<<16)|((x*255/W)<<8)|(y*255/H);}
 D3D11_TEXTURE2D_DESC td={};td.Width=W;td.Height=H;td.MipLevels=td.ArraySize=1;td.Format=DXGI_FORMAT_R8G8B8A8_UNORM;td.SampleDesc.Count=1;td.BindFlags=D3D11_BIND_SHADER_RESOURCE;td.Usage=D3D11_USAGE_IMMUTABLE;D3D11_SUBRESOURCE_DATA init={pixels.data(),W*4,0};ComPtr<ID3D11Texture2D> tex;ck(d->CreateTexture2D(&td,&init,&tex));ComPtr<ID3D11ShaderResourceView> srv;ck(d->CreateShaderResourceView(tex.Get(),nullptr,&srv));
 D3D11_SAMPLER_DESC ss={};ss.Filter=D3D11_FILTER_MIN_MAG_MIP_LINEAR;ss.AddressU=ss.AddressV=ss.AddressW=D3D11_TEXTURE_ADDRESS_CLAMP;ss.MaxLOD=D3D11_FLOAT32_MAX;ss.ComparisonFunc=D3D11_COMPARISON_NEVER;ComPtr<ID3D11SamplerState> samp;ck(d->CreateSamplerState(&ss,&samp));
 D3D11_BUFFER_DESC bd={};bd.ByteWidth=16;bd.Usage=D3D11_USAGE_DEFAULT;bd.BindFlags=D3D11_BIND_CONSTANT_BUFFER;ComPtr<ID3D11Buffer> cb;ck(d->CreateBuffer(&bd,nullptr,&cb));
 D3D11_VIEWPORT vp={0,0,1280,720,0,1};c->RSSetViewports(1,&vp);c->OMSetRenderTargets(1,rt.GetAddressOf(),nullptr);c->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST);c->VSSetShader(v.Get(),nullptr,0);c->PSSetShader(p.Get(),nullptr,0);c->PSSetShaderResources(0,1,srv.GetAddressOf());c->PSSetSamplers(0,1,samp.GetAddressOf());c->PSSetConstantBuffers(0,1,cb.GetAddressOf());
 ShowWindow(win,SW_SHOW);float strength=0;MSG msg={};unsigned frames=0;ULONGLONG start=GetTickCount64();FILE* log=nullptr;fopen_s(&log,"runtime.csv","a");if(log)fprintf(log,"strength,frames,elapsed_ms,present_fps\n");
 while(true){while(PeekMessageW(&msg,nullptr,0,0,PM_REMOVE)){if(msg.message==WM_QUIT){if(log)fclose(log);return 0;}TranslateMessage(&msg);DispatchMessageW(&msg);}if(GetAsyncKeyState(VK_ESCAPE)&0x8000){if(log)fclose(log);return 0;}float next=strength;if(GetAsyncKeyState('1')&0x8000)next=0;if(GetAsyncKeyState('2')&0x8000)next=.5f;if(next!=strength){strength=next;frames=0;start=GetTickCount64();}float settings[]={1.f/W,1.f/H,strength,0};c->UpdateSubresource(cb.Get(),0,nullptr,settings,0,0);c->Draw(3,0);ck(sc->Present(1,0));frames++;auto elapsed=GetTickCount64()-start;if(elapsed>=5000){double fps=frames*1000.0/elapsed;printf("Nitidez %.1f | Present FPS %.2f\n",strength,fps);if(log){fprintf(log,"%.1f,%u,%llu,%.2f\n",strength,frames,(unsigned long long)elapsed,fps);fflush(log);}frames=0;start=GetTickCount64();}}
 }catch(const std::exception& e){printf("Erro: %s\n",e.what());return 1;}}
