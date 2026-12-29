#[compute]
#version 450
// L'obiettivo: chi e' a fuoco resta nitido, il resto si scioglie in dischi di luce. Senza fuoco, copia e basta.
layout(local_size_x=8,local_size_y=8,local_size_z=1) in;
layout(set=0,binding=0) uniform sampler2D da;
layout(set=0,binding=1) uniform sampler2D prof;
layout(rgba16f,set=0,binding=2) uniform restrict writeonly image2D a;
layout(push_constant,std430) uniform P{vec4 q;vec4 f;}p;      // q: largo, alto, A, B della profondita'; f: a che distanza e' il fuoco, apertura in punti, massimo in punti
float lont(ivec2 r){return p.q.w/(texelFetch(prof,clamp(r,ivec2(0),ivec2(p.q.xy)-1),0).r+p.q.z);}
float disco(float z){return clamp(p.f.y*abs(1.-p.f.x/z)-1.1,0.,p.f.z);}
void main(){
	ivec2 q=ivec2(gl_GlobalInvocationID.xy);if(q.x>=int(p.q.x)||q.y>=int(p.q.y))return;vec4 c=texelFetch(da,q,0);
	if(p.f.x<=0.){imageStore(a,q,c);return;}
	float z=lont(q),c0=disco(z),R=c0;
	for(int i=0;i<16;i++){float r=p.f.z*(.25+.75*float(i%4)/3.),g=float(i)*1.63;float zs=lont(q+ivec2(r*vec2(cos(g),sin(g))));float cs=disco(zs);if(zs<z*.94&&zs<p.f.x&&cs>r*.8&&cs>R)R=cs;}
	if(R<.45){imageStore(a,q,c);return;}
	float n=fract(52.9829189*fract(dot(vec2(q),vec2(.06711056,.00583715))))*6.2832;vec3 s=min(c.rgb,vec3(60.));float t=1.;const int N=64;
	for(int i=0;i<N;i++){
		float r=sqrt((float(i)+.5)/float(N))*R,g=float(i)*2.39996+n;vec2 u=vec2(q)+.5+r*vec2(cos(g),sin(g));float zs=lont(ivec2(u)),cs=disco(zs);
		float w=smoothstep(r-1.,r+.6,zs<z*.985?cs:min(cs,c0));s+=min(textureLod(da,u/p.q.xy,0.).rgb,vec3(60.))*w;t+=w;
	}
	imageStore(a,q,vec4(s/t,c.a));
}
