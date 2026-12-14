// Experimental D3D11 pixel shader, requires host integration.
Texture2D<float4> Source : register(t0);
SamplerState LinearClamp : register(s0);
cbuffer Settings : register(b0) { float2 Texel; float Strength; float Padding; };
float4 main(float4 pos : SV_Position, float2 uv : TEXCOORD0) : SV_Target {
 float4 c = Source.Sample(LinearClamp, uv);
 float3 n = Source.Sample(LinearClamp, uv + float2(0, -Texel.y)).rgb;
 float3 s = Source.Sample(LinearClamp, uv + float2(0, Texel.y)).rgb;
 float3 e = Source.Sample(LinearClamp, uv + float2(Texel.x, 0)).rgb;
 float3 w = Source.Sample(LinearClamp, uv - float2(Texel.x, 0)).rgb;
 float3 rgb = c.rgb + saturate(Strength) * (c.rgb - (n+s+e+w)*0.25);
 return float4(clamp(rgb,min(c.rgb,min(min(n,s),min(e,w))),max(c.rgb,max(max(n,s),max(e,w)))),c.a);
}
