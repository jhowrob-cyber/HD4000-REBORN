#pragma once
#if defined(_MSC_VER) && __has_include(<winrt/Windows.Graphics.Capture.h>)
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Foundation.Metadata.h>
#include <winrt/Windows.Graphics.Capture.h>
#include <winrt/Windows.Graphics.DirectX.Direct3D11.h>
#include <windows.graphics.capture.interop.h>
#include <dwmapi.h>
#include <windows.graphics.directx.direct3d11.interop.h>
struct WgcCapture {
 using Pool=winrt::Windows::Graphics::Capture::Direct3D11CaptureFramePool;
 Pool pool{nullptr}; winrt::Windows::Graphics::Capture::GraphicsCaptureSession session{nullptr};
 winrt::Windows::Graphics::Capture::Direct3D11CaptureFrame frame{nullptr};
 winrt::com_ptr<ID3D11Texture2D> source; bool apartment=false; UINT x=0,y=0,w=0,h=0;
 bool active()const{return bool(session);}
 void close(){source=nullptr;frame=nullptr;try{if(session)session.Close();}catch(...){}session=nullptr;try{if(pool)pool.Close();}catch(...){}pool=nullptr;}
 ~WgcCapture(){close();if(apartment)winrt::uninit_apartment();}
  bool open(HWND hwnd,ID3D11Device* device){close();try{if(!apartment){winrt::init_apartment(winrt::apartment_type::single_threaded);apartment=true;}using namespace winrt::Windows::Graphics::Capture;using namespace winrt::Windows::Graphics::DirectX; if(!GraphicsCaptureSession::IsSupported())return false;
 winrt::com_ptr<IDXGIDevice> dx;winrt::check_hresult(device->QueryInterface(__uuidof(IDXGIDevice),dx.put_void()));winrt::com_ptr<IInspectable> inspect;winrt::check_hresult(CreateDirect3D11DeviceFromDXGIDevice(dx.get(),inspect.put()));auto wd=inspect.as<Direct3D11::IDirect3DDevice>();
 auto interop=winrt::get_activation_factory<GraphicsCaptureItem,IGraphicsCaptureItemInterop>();GraphicsCaptureItem item{nullptr};winrt::check_hresult(interop->CreateForWindow(hwnd,winrt::guid_of<GraphicsCaptureItem>(),winrt::put_abi(item)));
 RECT cr{},wr{};POINT pt{};GetClientRect(hwnd,&cr);ClientToScreen(hwnd,&pt);if(FAILED(DwmGetWindowAttribute(hwnd,DWMWA_EXTENDED_FRAME_BOUNDS,&wr,sizeof(wr))))return false;if(pt.x<wr.left||pt.y<wr.top)return false;x=pt.x-wr.left;y=pt.y-wr.top;w=cr.right;h=cr.bottom;
  pool=Pool::CreateFreeThreaded(wd,DirectXPixelFormat::B8G8R8A8UIntNormalized,2,item.Size());session=pool.CreateCaptureSession(item);if(winrt::Windows::Foundation::Metadata::ApiInformation::IsPropertyPresent(L"Windows.Graphics.Capture.GraphicsCaptureSession",L"IsCursorCaptureEnabled"))session.IsCursorCaptureEnabled(false);session.StartCapture();return true;}catch(...){close();puts("WGC init failed; GDI mantido");return false;}}
 bool take(UINT W,UINT H){try{auto f=pool.TryGetNextFrame();if(!f)return false;auto access=f.Surface().as<::Windows::Graphics::DirectX::Direct3D11::IDirect3DDxgiInterfaceAccess>();winrt::com_ptr<ID3D11Texture2D> t;winrt::check_hresult(access->GetInterface(__uuidof(ID3D11Texture2D),t.put_void()));D3D11_TEXTURE2D_DESC desc{};t->GetDesc(&desc);auto sz=f.ContentSize();if(W!=w||H!=h||x+W>desc.Width||y+H>desc.Height||x+W>UINT(sz.Width)||y+H>UINT(sz.Height))return false;frame=f;source=t;return true;}catch(...){return false;}}
 void copy(ID3D11DeviceContext* c,ID3D11Texture2D* dest){D3D11_BOX box{x,y,0,x+w,y+h,1};c->CopySubresourceRegion(dest,0,0,0,0,source.get(),0,&box);source=nullptr;frame=nullptr;}
};
#else
struct WgcCapture {bool active()const{return false;}void close(){}bool open(HWND,ID3D11Device*){puts("WGC indisponivel nesta compilacao; GDI mantido");return false;}bool take(UINT,UINT){return false;}void copy(ID3D11DeviceContext*,ID3D11Texture2D*){}};
#endif
