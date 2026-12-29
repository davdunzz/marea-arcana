#[compute]
#version 450
// La scia del movimento, come l'otturatore di una cinepresa: ogni punto si allunga lungo la strada che ha fatto dal fotogramma di prima.
layout(local_size_x=8,local_size_y=8,local_size_z=1) in;
layout(set=0,binding=0) uniform sampler2D colore;
layout(set=0,binding=1) uniform sampler2D prof;
layout(rgba16f,set=0,binding=2) uniform restrict writeonly image2D fuori;
layout(set=0,binding=3,std430) restrict readonly buffer B{mat4 ip;mat4 pr;vec4 dim;vec4 altro;vec4 sog[16];}b;   // dim: largo, alto, forza, quanti soggetti; altro.x: sotto questa distanza e' la mano, sta ferma; yzw: dov'e' l'alto
vec2 corsa(ivec2 q,out float d){
	d=texelFetch(prof,q,0).r;vec2 uv=(vec2(q)+.5)/b.dim.xy;vec4 v=b.ip*vec4(uv*2.-1.,max(d,2e-6),1.);      // la proiezione arriva gia' capovolta e con la profondita' al contrario
	vec3 p=v.xyz/v.w;
	if(d>0.&&-p.z<b.altro.x)return vec2(0.);
	int n=int(b.dim.w);for(int i=0;i<n;i++)if(length(p-b.sog[i*2].xyz)<b.sog[i*2].w&&dot(p,b.altro.yzw)>b.sog[i*2+1].w){p-=b.sog[i*2+1].xyz;break;}
	vec4 c=b.pr*vec4(p,1.);if(c.w<=0.)return vec2(0.);return uv-(c.xy/c.w*.5+.5);
}
void main(){
	ivec2 q=ivec2(gl_GlobalInvocationID.xy),D=ivec2(b.dim.xy);if(q.x>=D.x||q.y>=D.y)return;
	float d;vec2 v=corsa(q,d)*b.dim.z;float l=length(v*b.dim.xy);vec2 uv=(vec2(q)+.5)/b.dim.xy;
	// il vicino piu' svelto, se sta davanti, trascina anche chi gli sta attorno: i bordi di chi corre non restano netti
	vec2 vm=v;float lm=l;for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){if(i==0&&j==0)continue;ivec2 r=clamp(q+ivec2(i,j)*11,ivec2(0),D-1);float e;vec2 w=corsa(r,e)*b.dim.z;float k=length(w*b.dim.xy);if(k>lm&&e>d*1.02){lm=k;vm=w;}}
	if(lm<.6){imageStore(fuori,q,texelFetch(colore,q,0));return;}
	float mx=b.dim.x*.045;if(lm>mx)vm*=mx/lm;
	float n=fract(52.9829189*fract(dot(vec2(q),vec2(.06711056,.00583715))));vec3 s=vec3(0.);float t=0.;const int N=20;
	for(int i=0;i<N;i++){
		float k=(float(i)+n)/float(N)-.5;vec2 u=clamp(uv+vm*k,vec2(.0005),vec2(.9995));ivec2 r=ivec2(u*b.dim.xy);float e;vec2 w=corsa(r,e)*b.dim.z;float lw=length(w*b.dim.xy),passo=abs(k)*lm;
		float g=1.;if(e>d*1.15&&lw<passo)g=0.;              // chi sta davanti ed e' fermo non sporca lo sfondo
		if(e<d*.87&&l<passo)g=max(g*.15,0.);                  // e lo sfondo non sporca chi sta fermo davanti
		s+=min(textureLod(colore,u,0.).rgb,vec3(40.))*g;t+=g;
	}
	imageStore(fuori,q,t>0.?vec4(s/t,1.):texelFetch(colore,q,0));
}
