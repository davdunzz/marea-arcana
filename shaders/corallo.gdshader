shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Coralli e spugne: il colore sta nei vertici, qui i polipi (puntini fitti) e la porosita'
uniform sampler2D rumore : filter_linear_mipmap,repeat_enable;
uniform float fitto=1.;
varying vec3 lp;varying vec3 ln;
void vertex(){lp=VERTEX;ln=NORMAL;}
float punti(vec2 p){vec2 i=floor(p),f=fract(p)-.5;vec2 h=fract(sin(vec2(dot(i,vec2(127.1,311.7)),dot(i,vec2(269.5,183.3))))*43758.5)-.5;return smoothstep(.34,.10,length(f-h*.35));}
void fragment(){
	vec3 w=pow(abs(normalize(ln)),vec3(4.));w/=w.x+w.y+w.z;vec3 q=lp*95.*fitto;float vic=1.-smoothstep(2.,9.,length(VERTEX));
	float p=(punti(q.zy)*w.x+punti(q.xz)*w.y+punti(q.xy)*w.z)*vic,g=texture(rumore,lp.xy*1.7+lp.z).r,f=texture(rumore,lp.zy*9.+lp.x*4.).r;
	vec3 c=COLOR.rgb*(.72+.5*g)*(.85+.3*f)*mix(1.,1.35,p);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);float h=p*.0016+f*.0012*vic;float hx=dFdx(h),hy=dFdy(h);vec3 r1=cross(dy,NORMAL),r2=cross(NORMAL,dx);float dt=dot(dx,r1);vec3 gr=sign(dt)*(hx*r1+hy*r2);NORMAL=normalize(abs(dt)*NORMAL-gr);
	ALBEDO=c;ROUGHNESS=.72;SPECULAR=.35;BACKLIGHT=c*.35;
}
