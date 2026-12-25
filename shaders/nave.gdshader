shader_type spatial;
render_mode diffuse_burley,cull_disabled;
// le navi di legno: fasciame, ponte calafatato, alberi legati di corda, vele cucite a ferzi. Coordinate del modello, in metri (z = prua, y = su)
uniform int parte=0;                  // 0 scafo, 1 ponte, 2 alberi e ringhiere, 3 vele
uniform vec4 colore : source_color=vec4(1.);
uniform sampler2D rumore : filter_linear_mipmap_anisotropic,repeat_enable;
global uniform float bagnato;
varying vec3 op;varying vec3 on;
float h1(float n){return fract(sin(n*12.9898)*4375.5453);}
void vertex(){op=VERTEX;on=NORMAL;}
// una fila di tavole: u corre lungo la tavola, v di traverso. x fuga nera, y tinta della tavola, z venatura
vec3 tavole(float u,float v,float larga,float lunga){
	float r=floor(v/larga),fv=fract(v/larga),o=h1(r*3.7+1.3)*lunga,s=floor((u+o)/lunga),fu=fract((u+o)/lunga);
	float ev=fwidth(v),eu=fwidth(u);float a=min(fv,1.-fv)*larga,b=min(fu,1.-fu)*lunga;
	float fuga=max((1.-smoothstep(.004,.014+ev,a))*(1.-smoothstep(larga*.35,larga*1.1,ev)),(1.-smoothstep(.004,.014+eu,b))*(1.-smoothstep(.1,.4,eu)));
	float t=h1(r*7.31+s*3.17+2.);vec2 g=vec2(u*.34+t*7.,v*3.1+h1(r+s*1.7)*9.);
	float ve=texture(rumore,g).r*.55+texture(rumore,g*vec2(2.7,4.3)+.37).r*.45;
	return vec3(fuga,t,ve);
}
void fragment(){
	vec3 n=normalize(on),a=abs(n);vec3 c=colore.rgb;float ru=.82,alt_=0.;float mac=texture(rumore,op.zy*.045+op.x*.03).r;
	if(parte==3){
		// vele: ferzi verticali cuciti, bande di terzaroli, macchie e pieghe
		vec2 q=a.x>a.z?op.zy:op.xy;float ex=fwidth(q.x),ey=fwidth(q.y);float f=abs(fract(q.x/.62)-.5)*.62,cu=(1.-smoothstep(.010,.024+ex,abs(f-.29)))*(1.-smoothstep(.12,.4,ex));
		float bz=abs(fract(q.y/2.3)-.5)*2.3,ba=1.-smoothstep(.10,.13+ey,bz),pu=ba*(1.-smoothstep(.012,.03+ex,abs(f)))*(1.-smoothstep(.08,.3,ex));
		float mc=texture(rumore,q*.09).r,tr=texture(rumore,q*vec2(1.7,.5)).r;c*=mix(.72,1.12,mc)*(.90+.2*tr);c=mix(c,c*vec3(.80,.72,.60),smoothstep(.52,.80,mc)*.55);c*=1.-.17*cu-.10*ba-.24*pu;
		BACKLIGHT=c*.62;ru=.95;alt_=tr*.25+mc*.5;
	}else if(parte==1){
		vec3 t=a.y>.55?tavole(op.z,op.x,.215,5.2):(a.z>a.x?tavole(op.x,op.y,.24,2.6):tavole(op.z,op.y,.24,3.4));
		float l=dot(c,vec3(.33));c=mix(c,vec3(l)*vec3(1.05,.98,.88),.38)*mix(.72,1.14,t.y)*(.52+.98*t.z);c*=mix(.78,1.10,mac);c=mix(c,vec3(.014,.012,.011),t.x*.88);ru=.78;alt_=t.z*.45-t.x*.35;
	}else if(parte==0){
		float sella=op.y-op.z*op.z*.0042;vec3 t=a.y>.72?tavole(op.z,op.x,.24,4.4):(a.z>a.x*1.25?tavole(op.x,op.y,.27,3.0):tavole(op.z,sella,.27,5.6));
		c*=mix(.70,1.16,t.y)*(.48+1.06*t.z)*mix(.76,1.14,mac);
		// una fascia dipinta e una cinta scura: basta questo perche' sembri una nave vera
		float cons=smoothstep(.30,.52,t.z*.6+mac*.5);float fa=smoothstep(4.02,4.05,sella)*(1.-smoothstep(4.56,4.59,sella))*step(a.y,.7),ci=(smoothstep(3.86,3.88,sella)*(1.-smoothstep(4.01,4.03,sella))+smoothstep(4.58,4.60,sella)*(1.-smoothstep(4.73,4.75,sella)))*step(a.y,.7);
		c=mix(c,vec3(.42,.235,.055)*(.5+.75*t.z),fa*cons*.9);c=mix(c,vec3(.022,.017,.015),ci*.92);
		float lin=2.35+(mac-.5)*.8;c=mix(c,c*vec3(.34,.42,.36)+vec3(.004,.010,.006),1.-smoothstep(lin-.35,lin+.25,op.y));
		c=mix(c,vec3(.010,.008,.007),t.x*.85);ru=.72;alt_=t.z*.5-t.x*.7;
	}else{
		vec2 q=a.y>.7?op.xz:(a.x>a.z?op.zy:op.xy);float g=texture(rumore,q.yx*vec2(.4,2.6)+op.x*.1).r*.6+texture(rumore,q.yx*vec2(1.1,7.)+.5).r*.4;c*=.62+.78*g;
		// legature di corda sugli alberi
		float al=step(8.2,op.y)*step(abs(op.x),.42),ey=fwidth(op.y),z=abs(fract(op.y/2.35)-.5)*2.35,co=al*(1.-smoothstep(.13,.15+ey,z));
		float tw=.5+.5*sin(op.y*95.+atan(op.x,op.z)*2.);c=mix(c,vec3(.30,.215,.115)*(.55+.55*tw*(1.-smoothstep(.01,.05,ey))),co*.9);ru=mix(.62,.92,co);alt_=g*.4;
	}
	// rilievo dalla stessa altezza, senza altre immagini
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);vec3 r1=cross(dy,NORMAL),r2=cross(NORMAL,dx);float det=dot(dx,r1);vec3 gr=(r1*dFdx(alt_)+r2*dFdy(alt_))*sign(det)*.010;float w=1.-smoothstep(8.,40.,length(VERTEX));
	NORMAL=normalize(abs(det)*NORMAL-gr*w);
	float ba=parte==3?bagnato*.35:bagnato*(.55+.45*a.y);
	ALBEDO=c*(1.-.42*ba);ROUGHNESS=clamp(mix(ru,.26,ba*(parte==3?.3:.85)),.2,1.);SPECULAR=.45;
}
