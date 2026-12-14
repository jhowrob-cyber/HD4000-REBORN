#pragma once
#include <string>
#include <vector>
#include <cstdio>
#include <cstring>
#include <cstdint>
#include <chrono>
#include <windows.h>
#include <d3dcompiler.h>
// DXBC cache: exact source/profile comparison; no driver-native binaries.
namespace ChefShader {
inline HRESULT compile(const void* src,size_t size,const char* profile,ID3DBlob** out,ID3DBlob** err){
 if(!out)return E_POINTER;
 auto start=std::chrono::steady_clock::now();
 std::string key="CHEFIM-DXBC-v1|main|flags0|"; key+=profile;key+='|';key.append(static_cast<const char*>(src),size);
 uint64_t hash=14695981039346656037ULL;for(unsigned char b:key){hash^=b;hash*=1099511628211ULL;}
 wchar_t path[128]{};swprintf(path,128,L"shader-cache\\%016llx.bin",(unsigned long long)hash);
 bool enabled=GetEnvironmentVariableW(L"CHEFIM_NO_SHADER_CACHE",nullptr,0)==0;
 auto report=[&](const char* status){printf("Shader cache %s | %s | %.3f ms\n",status,profile,std::chrono::duration<double,std::milli>(std::chrono::steady_clock::now()-start).count());};
 if(enabled){FILE* f=nullptr;if(_wfopen_s(&f,path,L"rb")==0){uint32_t k=0,n=0;bool valid=fread(&k,4,1,f)==1&&fread(&n,4,1,f)==1&&k==key.size()&&n>=32&&n<=16*1024*1024; if(valid){std::string stored(k,'\0');valid=fread(stored.data(),1,k,f)==k&&stored==key;if(valid){ID3DBlob* blob=nullptr;if(SUCCEEDED(D3DCreateBlob(n,&blob))){valid=fread(blob->GetBufferPointer(),1,n,f)==n&&memcmp(blob->GetBufferPointer(),"DXBC",4)==0&&fgetc(f)==EOF;if(valid){fclose(f);*out=blob;report("HIT");return S_OK;}blob->Release();}}}fclose(f);}}
 HRESULT hr=D3DCompile(src,size,nullptr,nullptr,nullptr,"main",profile,0,0,out,err);
 if(enabled&&SUCCEEDED(hr)&&*out&&key.size()<=UINT32_MAX&&(*out)->GetBufferSize()<=16*1024*1024){CreateDirectoryW(L"shader-cache",nullptr);wchar_t tmp[160]{};swprintf(tmp,160,L"%ls.%lu.tmp",path,GetCurrentProcessId());FILE* f=nullptr;if(_wfopen_s(&f,tmp,L"wb")==0){uint32_t k=(uint32_t)key.size(),n=(uint32_t)(*out)->GetBufferSize();bool ok=fwrite(&k,4,1,f)==1&&fwrite(&n,4,1,f)==1&&fwrite(key.data(),1,k,f)==k&&fwrite((*out)->GetBufferPointer(),1,n,f)==n;ok=fclose(f)==0&&ok;if(ok)MoveFileExW(tmp,path,MOVEFILE_REPLACE_EXISTING);DeleteFileW(tmp);}}
 report(FAILED(hr)?"ERROR":enabled?"MISS":"BYPASS");return hr;
}
inline HRESULT file(const wchar_t* path,ID3DBlob** out,ID3DBlob** err){FILE* f=nullptr;if(_wfopen_s(&f,path,L"rb")==0){if(fseek(f,0,SEEK_END)==0){long n=ftell(f);if(n>0&&n<=1024*1024&&fseek(f,0,SEEK_SET)==0){std::vector<char> bytes(n);bool ok=fread(bytes.data(),1,n,f)==(size_t)n;fclose(f);if(ok)return compile(bytes.data(),bytes.size(),"ps_5_0",out,err);return D3DCompileFromFile(path,nullptr,nullptr,"main","ps_5_0",0,0,out,err);}}fclose(f);}return D3DCompileFromFile(path,nullptr,nullptr,"main","ps_5_0",0,0,out,err);}
}
