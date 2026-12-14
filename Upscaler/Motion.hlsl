Texture2D<float4> Current : register(t0);
Texture2D<float4> Previous : register(t1);
SamplerState S : register(s0);
cbuffer Settings : register(b0) { float2 Texel; float Strength; float Padding; };
float lum(float3 c){return dot(c,float3(.299,.587,.114));}
float4 main(float4 pos:SV_Position,float2 uv:TEXCOORD0):SV_Target {
 float2 center=(floor(uv/Texel/8)*8+4)*Texel;
 float best=1e9; float2 mv=0;
 [unroll] for(int y=-1;y<=1;y++) [unroll] for(int x=-1;x<=1;x++){
 float2 off=float2(x,y)*4*Texel; float e=0;
 [unroll] for(int j=-1;j<=1;j+=2) [unroll] for(int i=-1;i<=1;i+=2){float2 q=center+float2(i,j)*2*Texel;e+=abs(lum(Current.SampleLevel(S,q,0).rgb)-lum(Previous.SampleLevel(S,q+off,0).rgb));}
 e+=.002*(abs(x)+abs(y));if(e<best){best=e;mv=float2(x,y);}}
 float3 c=Current.SampleLevel(S,uv,0).rgb;return float4(lerp(c,float3(.5+.5*mv.x,.5+.5*mv.y,saturate(best)),.65),1);
}