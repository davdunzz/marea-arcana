shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// pelle della Muta. I tentacoli sono modellati dritti lungo y e qui si piegano: stessa formula in game/muta.gd
uniform sampler2D rumore : filter_linear_mipmap,repeat_enable;
uniform vec3 pelle : source_color=vec3(.045,.050,.115);
uniform vec3 lume : source_color=vec3(.20,.85,1.);
uniform float punti=1.;
global uniform float orologio;
instance uniform float piega=0.;      // curva totale in radianti; 0 e onda 0 = rigido (testa)
instance uniform float onda=0.;
instance uniform float fase=0.;
instance uniform float colpo=0.;      // lampo quando viene ferita
instance uniform float calma=0.;      // 1 = spenta, quando si arrende
varying vec3 lp;varying vec3 ln;
void vertex(){
	lp=VERTEX;ln=NORMAL;
	if(abs(piega)+onda>.0001){
		const float L=18.;float t=clamp(VERTEX.y/L,0.,1.);vec3 c=vec3(0.);float ds=t*L/8.;float a=0.,b=0.;
		for(int i=0;i<8;i++){float s=(float(i)+.5)/8.*t;a=piega*pow(s,1.25)+onda*sin(orologio*1.7+fase+s*4.2)*s;b=onda*.8*cos(orologio*1.1+fase*1.7+s*3.1)*s;c+=vec3(sin(b),cos(a)*cos(b),sin(a)*cos(b))*ds;}
		a=piega*pow(t,1.25)+onda*sin(orologio*1.7+fase+t*4.2)*t;b=onda*.8*cos(orologio*1.1+fase*1.7+t*3.1)*t;
		vec3 T=vec3(sin(b),cos(a)*cos(b),sin(a)*cos(b)),Z=vec3(0.,-sin(a),cos(a)),X=normalize(cross(T,Z));
		vec3 n=NORMAL;VERTEX=c+X*VERTEX.x+Z*VERTEX.z+T*(VERTEX.y-t*L);NORMAL=normalize(X*n.x+T*n.y+Z*n.z);
	}
}
float tri(vec3 q,vec3 w){return texture(rumore,q.zy).r*w.x+texture(rumore,q.xz+.37).r*w.y+texture(rumore,q.xy+.71).r*w.z;}
vec3 h33(vec3 p){p=fract(p*vec3(.1031,.1030,.0973));p+=dot(p,p.yxz+33.33);return fract((p.xxy+p.yxx)*p.zyx);}
void fragment(){
	vec3 w=pow(abs(ln)+1e-3,vec3(3.));w/=w.x+w.y+w.z;
	const mat3 R=mat3(vec3(.36,.48,-.8),vec3(-.8,.6,0.),vec3(.48,.64,.6));vec3 lq=R*lp;
	float gr=tri(lq*.031,w);vec3 q=lp*.11+vec3(gr,-gr,gr*.5)*.55;float n=tri(q,w),g=tri(lq*.63,w),m=tri(lp*.047+.21,w);
	vec3 c=pelle*(.45+1.2*n)*(.70+.6*g);c=mix(c,c*vec3(1.7,.75,1.5),smoothstep(.45,.62,m)*.6*punti);c=mix(c,vec3(.30,.33,.42)*(.6+.6*g),calma*.55);
	if(punti<.5){float v=UV.y;c*=mix(1.,.20,smoothstep(.55,.82,v))*mix(.62,1.18,smoothstep(.12,.45,v))*(1.-.22*smoothstep(.45,.6,v)*(.5+.5*cos(UV.x*113.1)));}      // le ventose: orlo chiaro, coppa scura coi raggi
	// puntini di luce: uno per casella, a gruppi, ognuno col suo respiro
	vec3 z=lp*1.15,k=floor(z),h=h33(k);float d=length(fract(z)-.5-(h-.5)*.42);float gru=smoothstep(.47,.62,m+(gr-.5)*.5);float pu=smoothstep(.24*(.35+.65*h.x),.0,d)*step(1.-gru*.62,h.y)*punti;
	float ve=smoothstep(.022,.0,abs(n-.5))*smoothstep(.40,.60,gr)*punti;float bat=.5+.5*sin(orologio*(.8+h.z*1.4)+h.x*6.28),on=.5+.5*sin(orologio*1.1-lp.y*.33+gr*9.);
	// pelle bagnata: grinze fini che prendono la luce
	float f1=tri(lq*1.9,w),f2=tri(lp*4.3+.3,w),hb=(g*.045+f1*.022+f2*.009)*smoothstep(60.,14.,length(VERTEX));vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);float hx=dFdx(hb),hy=dFdy(hb);vec3 r1=cross(dy,NORMAL),r2=cross(NORMAL,dx);float dt=dot(dx,r1);NORMAL=normalize(abs(dt)*NORMAL-sign(dt)*(hx*r1+hy*r2));c*=.62+.75*f1*f1+.25*f2;
	ALBEDO=c;ROUGHNESS=mix(.2,.46,g);SPECULAR=.7;EMISSION=lume*(pu*(.6+2.6*bat)+ve*(.10+.85*on*on*on))*(1.-calma*.85)+vec3(1.,.55,.45)*colpo*.9;
	RIM=.55;RIM_TINT=.3;
}
