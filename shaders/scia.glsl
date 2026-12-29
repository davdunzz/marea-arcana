#[compute]
#version 450
// La scia del movimento, come l'otturatore di una cinepresa: ogni punto si allunga lungo la strada che ha fatto dal fotogramma di prima.
layout(local_size_x=8,local_size_y=8,local_size_z=1) in;
layout(set=0,binding=0) uniform sampler2D colore;
layout(set=0,binding=1) uniform sampler2D prof;
layout(set=0,binding=2) uniform sampler2D vel;
layout(rgba16f,set=0,binding=3) uniform restrict writeonly image2D fuori;
layout(push_constant,std430) uniform P{mat4 ri;vec2 dim;float forza;float modo;}p;
vec2 corsa(ivec2 q,out float d){
	d=texelFetch(prof,q,0).r;vec2 uv=(vec2(q)+.5)/p.dim;
	vec4 c=p.ri*vec4(uv.x*2.-1.,1.-uv.y*2.,1.-2.*d,1.);vec2 u0=vec2(c.x/c.w*.5+.5,.5-c.y/c.w*.5);vec2 v=uv-u0;
	if(p.modo>.5&&d>0.){vec2 m=texelFetch(vel,q,0).xy;if(abs(m.x)<.9&&abs(m.y)<.9)v=-m;}
	return v;
}
void main(){
	ivec2 q=ivec2(gl_GlobalInvocationID.xy);if(q.x>=int(p.dim.x)||q.y>=int(p.dim.y))return;
	float d;vec2 v=corsa(q,d)*p.forza;float l=length(v*p.dim);vec2 uv=(vec2(q)+.5)/p.dim;
	// il vicino piu' svelto trascina anche chi gli sta attorno: i bordi di chi corre non restano netti
	vec2 vm=v;float lm=l;for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){if(i==0&&j==0)continue;ivec2 r=clamp(q+ivec2(i,j)*9,ivec2(0),ivec2(p.dim)-1);float e;vec2 w=corsa(r,e)*p.forza;float k=length(w*p.dim);if(k>lm&&e>=d*.9){lm=k;vm=w;}}
	if(lm<.6){imageStore(fuori,q,texelFetch(colore,q,0));return;}
	float mx=p.dim.x*.045;if(lm>mx)vm*=mx/lm;
	float n=fract(52.9829189*fract(dot(vec2(q),vec2(.06711056,.00583715))));vec3 s=vec3(0.);float t=0.;const int N=18;
	for(int i=0;i<N;i++){
		float k=(float(i)+n)/float(N)-.5;vec2 u=clamp(uv+vm*k,vec2(.0005),vec2(.9995));ivec2 r=ivec2(u*p.dim);float e;vec2 w=corsa(r,e)*p.forza;
		float g=1.;if(e>d*1.25&&length(w*p.dim)<abs(k)*lm*.8)g=0.;          // chi sta davanti ed e' fermo (la mano, chi e' inquadrato) non sporca lo sfondo
		if(e<d*.8&&l<abs(k)*lm*.8)g=.0;                                       // e lo sfondo non sporca lui
		s+=min(textureLod(colore,u,0.).rgb,vec3(40.))*g;t+=g;
	}
	imageStore(fuori,q,t>0.?vec4(s/t,1.):texelFetch(colore,q,0));
}
