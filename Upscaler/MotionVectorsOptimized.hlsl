Texture2D<float4> Current:register(t0); Texture2D<float4> Previous:register(t1); SamplerState S:register(s0);
cbuffer Settings:register(b0){float2 Texel;float Strength;float Padding;};
float lum(float3 c){return dot(c,float3(.299,.587,.114));}
float4 main(float4 pos:SV_Position,float2 uv:TEXCOORD0):SV_Target{
 float2 center=(floor(pos.xy)*8+4)*Texel;
 float2 q0=center+float2(-2,-2)*Texel,q1=center+float2(2,-2)*Texel,q2=center+float2(-2,2)*Texel,q3=center+float2(2,2)*Texel;
 float4 a=float4(lum(Current.SampleLevel(S,q0,0).rgb),lum(Current.SampleLevel(S,q1,0).rgb),lum(Current.SampleLevel(S,q2,0).rgb),lum(Current.SampleLevel(S,q3,0).rgb));
 float best=1e9;float2 mv=0;
 [unroll] for(int y=-1;y<=1;y++) [unroll] for(int x=-1;x<=1;x++){
 float2 off=float2(x,y)*4*Texel;
 float4 b=float4(lum(Previous.SampleLevel(S,q0+off,0).rgb),lum(Previous.SampleLevel(S,q1+off,0).rgb),lum(Previous.SampleLevel(S,q2+off,0).rgb),lum(Previous.SampleLevel(S,q3+off,0).rgb));
 float4 d=abs(a-b); float e=((d.x+d.y)+d.z)+d.w; e+=.002*(abs(x)+abs(y));if(e<best){best=e;mv=off;}}
 return float4(mv,1-smoothstep(.12,.45,best),1);
}
