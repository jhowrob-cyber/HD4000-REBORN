Texture2D<float4> Current:register(t0); Texture2D<float4> Previous:register(t1); SamplerState S:register(s0);
cbuffer Settings:register(b0){float2 Texel;float Strength;float Padding;};
float lum(float3 c){return dot(c,float3(.299,.587,.114));}
float4 main(float4 pos:SV_Position,float2 uv:TEXCOORD0):SV_Target{
 float2 center=(floor(uv/Texel/8)*8+4)*Texel; float best=1e9;float2 mv=0;
 [unroll] for(int y=-1;y<=1;y++) [unroll] for(int x=-1;x<=1;x++){
 float2 off=float2(x,y)*4*Texel;float e=0;
 [unroll] for(int j=-1;j<=1;j+=2) [unroll] for(int i=-1;i<=1;i+=2){float2 q=center+float2(i,j)*2*Texel;e+=abs(lum(Current.SampleLevel(S,q,0).rgb)-lum(Previous.SampleLevel(S,q+off,0).rgb));}
 e+=.002*(abs(x)+abs(y));if(e<best){best=e;mv=off;}}
 float4 a=Previous.SampleLevel(S,uv+mv*.5,0),b=Current.SampleLevel(S,uv-mv*.5,0);float4 cur=Current.SampleLevel(S,uv,0);
 float confidence=1-smoothstep(.12,.45,best); confidence*=1-smoothstep(.12,.35,abs(lum(a.rgb)-lum(b.rgb)));
 float3 diff=abs(a.rgb-b.rgb);
 float mismatch=max(diff.r,max(diff.g,diff.b));
 confidence*=1-smoothstep(.10,.30,mismatch);
 float2 q=uv+mv*.5; float2 r=uv-mv*.5;
 if(any(q<0)||any(q>1)||any(r<0)||any(r>1)) confidence=0;
 return float4(lerp(cur.rgb,(a.rgb+b.rgb)*.5,confidence),1);}
