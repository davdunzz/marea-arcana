#[compute]
#version 450
// Un pixel senza senso (un triangolo visto di taglio, lontanissimo: il suo colore diventa infinito) basta a far esplodere il bagliore.
// Qui, prima del bagliore, lo si sostituisce con la media dei vicini sani.
layout(local_size_x=8,local_size_y=8,local_size_z=1) in;
layout(rgba16f,set=0,binding=0) uniform image2D colore;
const float TETTO=600.;
bool rotto(float x){return (floatBitsToUint(x)&0x7fffffffu)>=0x7f800000u;}
bool male(vec3 c){return rotto(c.r)||rotto(c.g)||rotto(c.b)||c.r>TETTO||c.g>TETTO||c.b>TETTO||c.r<-1.||c.g<-1.||c.b<-1.;}
void main(){
	ivec2 p=ivec2(gl_GlobalInvocationID.xy),s=imageSize(colore);if(p.x>=s.x||p.y>=s.y)return;
	vec4 c=imageLoad(colore,p);if(!male(c.rgb))return;
	vec3 t=vec3(0.);float n=0.;
	for(int y=-2;y<=2;y++)for(int x=-2;x<=2;x++){vec3 v=imageLoad(colore,clamp(p+ivec2(x,y),ivec2(0),s-1)).rgb;if(!male(v)){t+=v;n+=1.;}}
	imageStore(colore,p,vec4(n>0.?t/n:vec3(0.),1.));
}
