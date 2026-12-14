Texture2D<float4> Current:register(t0); Texture2D<float4> Previous:register(t1); Texture2D<float4> Vectors:register(t2); SamplerState S:register(s0);
cbuffer Settings:register(b0){float2 Texel;float Strength;float Padding;};
float lum(float3 c){return dot(c,float3(.299,.587,.114));}
float4 main(float4 pos:SV_Position,float2 uv:TEXCOORD0):SV_Target{
 uint w,h; Vectors.GetDimensions(w,h); int2 block=clamp(int2(floor(uv/Texel/8)),int2(0,0),int2(w-1,h-1));
 float4 m=Vectors.Load(int3(block,0)); float2 mv=m.xy;
 float4 a=Previous.SampleLevel(S,uv+mv*.5,0),b=Current.SampleLevel(S,uv-mv*.5,0),cur=Current.SampleLevel(S,uv,0);
 float confidence=m.z*(1-smoothstep(.12,.35,abs(lum(a.rgb)-lum(b.rgb))));
 float3 diff=abs(a.rgb-b.rgb);
 float mismatch=max(diff.r,max(diff.g,diff.b));
 confidence*=1-smoothstep(.10,.30,mismatch);
 float2 q=uv+mv*.5; float2 r=uv-mv*.5;
 if(any(q<0)||any(q>1)||any(r<0)||any(r>1)) confidence=0;
 // Reject warped samples that disagree with the unwarped current image.
 float3 delta=abs(b.rgb-cur.rgb);
 float edge=max(delta.r,max(delta.g,delta.b));
 float motion=saturate(length(mv/Texel)*.25);
 // Balanced: retain color rejection, omit additional motion-edge penalty.
 return float4(lerp(cur.rgb,(a.rgb+b.rgb)*.5,confidence),1);
}