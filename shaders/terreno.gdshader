shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
#include "comune.gdshaderinc"
uniform sampler2D altezze : filter_linear, repeat_disable;
uniform sampler2D controllo : filter_linear_mipmap, repeat_disable;
uniform sampler2D bioma : filter_linear_mipmap, repeat_disable;
uniform sampler2D campi : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform sampler2DArray strati_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray strati_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float meta=1024.;   // meta' lato mappa
uniform float cella=2.;
uniform float lod_base=120.;
uniform float foglia=64.;
uniform float riva_y=2.3;
uniform vec4 vulcano=vec4(0.,0.,-1.,0.); // centro, raggio pieno, raggio nullo: sabbia nera e lava spenta
global uniform vec3 occhio;
global uniform float bagnato;
global uniform float notte;
varying vec3 wp;
varying float dcam;
float alt(vec2 p){return textureLod(altezze,(p+meta+cella*.5)/(2.*meta+cella),0.).r;}
void vertex(){
	float sz=MODEL_MATRIX[0][0];
	float r1=lod_base*sz/foglia,pa=1.;vec2 g=VERTEX.xz*32.;vec3 w=vec3(0.);
	// ogni vertice scivola sulla griglia piu' larga prima del confine col pezzo vicino. Due passi: il bordo lontano di un pezzo puo'
	// toccarne uno che si sta gia' allargando di nuovo, e con un passo solo restava un gradino (sulle spiagge si vedeva un taglio dritto)
	for(int k=0;k<2;k++){
		w=(MODEL_MATRIX*vec4(g.x/32.,0.,g.y/32.,1.)).xyz;float d=distance(vec3(w.x,alt(w.xz),w.z),occhio);if(k==0)dcam=d;
		g-=fract(g*.5/pa)*2.*pa*clamp((d-r1*.72)/(r1*.24),0.,1.);r1*=2.;pa*=2.;
	}
	w=(MODEL_MATRIX*vec4(g.x/32.,0.,g.y/32.,1.)).xyz;
	float y=alt(w.xz);
	y-=VERTEX.y*sz*.06; // gonne contro le fessure
	VERTEX=vec3(g.x/32.,y,g.y/32.);wp=vec3(w.x,y,w.z);
	NORMAL=vec3(0.,1.,0.);TANGENT=vec3(1.,0.,0.);BINORMAL=vec3(0.,0.,1.);
}
vec3 norm_at(vec2 p,float e){float a=alt(p-vec2(e,0.)),b=alt(p+vec2(e,0.)),c=alt(p-vec2(0.,e)),d=alt(p+vec2(0.,e));return normalize(vec3(a-b,2.*e,c-d));}
void strato(int i,float w,vec2 uv,vec2 dx,vec2 dy,inout vec4 A,inout vec3 N,inout float T,float cont){
	if(w<.015)return;
	vec4 a=textureGrad(strati_d,vec3(uv,float(i)),dx,dy);
	float k=w*(.25+a.a*cont+w*.6);k*=k;
	vec3 n=textureGrad(strati_n,vec3(uv,float(i)),dx,dy).rgb;
	A+=vec4(a.rgb,a.a)*k;N+=vec3(n.gb*2.-1.,n.r)*k;T+=k;
}
void roccia_tri(float s,vec3 bl,float k,inout vec4 a,inout vec3 n){
	vec2 u1=wp.zy*s,u2=wp.xz*s,u3=wp.xy*s;vec2 d1x=dFdx(u1),d1y=dFdy(u1),d2x=dFdx(u2),d2y=dFdy(u2),d3x=dFdx(u3),d3y=dFdy(u3);
	if(bl.x>.05){a+=textureGrad(strati_d,vec3(u1,5.),d1x,d1y)*bl.x*k;n+=textureGrad(strati_n,vec3(u1,5.),d1x,d1y).rgb*bl.x*k;}
	if(bl.y>.05){a+=textureGrad(strati_d,vec3(u2,5.),d2x,d2y)*bl.y*k;n+=textureGrad(strati_n,vec3(u2,5.),d2x,d2y).rgb*bl.y*k;}
	if(bl.z>.05){a+=textureGrad(strati_d,vec3(u3,5.),d3x,d3y)*bl.z*k;n+=textureGrad(strati_n,vec3(u3,5.),d3x,d3y).rgb*bl.z*k;}
}
void fragment(){
	vec2 p=wp.xz;vec2 mu=(p+meta)/(2.*meta);
	vec4 ct=texture(controllo,mu),bio=texture(bioma,mu);float cp=texture(campi,mu).r;
	vec3 gn=norm_at(p,max(cella,dcam*.009));float sl=1.-gn.y;
	float n1=vn(p*.11),n2=vn(p*.9+3.),nb=fbm2(p*.035);
	// pesi
	float roccia=smoothstep(.17,.31,sl+(n1-.5)*.10+(n2-.5)*.04);
	float sabbia=(1.-smoothstep(riva_y-.9,riva_y+.7,wp.y+(nb-.5)*2.2))*(1.-bio.g*.85);
	float neve=bio.b*smoothstep(.42,.2,sl+(n1-.5)*.16)*smoothstep(.12,.5,bio.b+(nb-.5)*.5);
	float bosco=smoothstep(.25,.75,ct.b+(nb-.5)*.6);
	float fango=bio.g*smoothstep(1.3,.3,wp.y+(n1-.5)*1.4);
	float strada=smoothstep(.35,.65,ct.r+(n2-.5)*.35),ciot=smoothstep(.3,.55,ct.g+(n2-.5)*.25);
	float w[9];
	w[5]=roccia;float r=1.-roccia;
	w[6]=neve*r;r*=1.-neve;w[7]=ciot*r;r*=1.-ciot;w[2]=max(strada,cp)*r;r*=1.-max(strada,cp);
	w[0]=sabbia*r;r*=1.-sabbia;w[8]=fango*r;r*=1.-fango;w[1]=bosco*r*.8;w[4]=r*(1.-bosco*.8);
	w[3]=smoothstep(.10,.20,sl+(n2-.5)*.06)*(1.-roccia)*.30*(1.-neve)*(1.-ciot);
	// due scale, con rotazione, contro la ripetizione
	float far=smoothstep(18.,70.,dcam);
	vec2 ua=p*.27,ub=mat2(vec2(.8,.6),vec2(-.6,.8))*p*.061;
	vec2 ax=dFdx(ua),ay=dFdy(ua),bx=dFdx(ub),by=dFdy(ub);
	vec4 A=vec4(0.);vec3 N=vec3(0.);float Tt=0.;
	if(far<.99){vec4 a=vec4(0.);vec3 n=vec3(0.);float t=0.;for(int i=0;i<9;i++){if(i==5)continue;strato(i,w[i],i==7?ua*.95:ua,ax,ay,a,n,t,1.2);}A+=a*(1.-far);N+=n*(1.-far);Tt+=t*(1.-far);}
	if(far>.01){vec4 a=vec4(0.);vec3 n=vec3(0.);float t=0.;for(int i=0;i<9;i++){if(i==5)continue;strato(i,w[i],i==7?ua*.95:ub,i==7?ax:bx,i==7?ay:by,a,n,t,.6);}A+=a*far;N+=n*far*.7;Tt+=t*far;}
	// roccia triplanare
	if(w[5]>.015){
		// due grane fisse che sfumano l'una nell'altra: cambiare la scala con la distanza strisciava la roccia fra i 18 e i 70 metri
		vec3 bl=pow(abs(gn),vec3(4.));bl/=bl.x+bl.y+bl.z;vec4 a=vec4(0.);vec3 n=vec3(0.);
		if(far<.99)roccia_tri(.16,bl,1.-far,a,n);if(far>.01)roccia_tri(.05,bl,far,a,n);
		float str=mix(.5+.5*sin(wp.y*.55+nb*7.+n1*2.),.35+.5*nb,smoothstep(120.,420.,dcam));a.rgb*=mix(vec3(.82,.80,.80),vec3(1.12,1.06,.98),str);
		a.rgb=mix(a.rgb,a.rgb*vec3(.62,.72,.5),smoothstep(.35,.7,nb)*.6*(1.-bio.b));
		float k=w[5]*(.3+a.a+w[5]*.6);k*=k;A+=a*k;N+=vec3(n.gb*2.-1.,n.r)*k*1.3;Tt+=k;
	}
	A/=max(Tt,1e-4);N/=max(Tt,1e-4);
	vec3 col=A.rgb;
	float verde=w[4]/(w[0]+w[1]+w[2]+w[3]+w[4]+w[5]+w[6]+w[7]+w[8]+1e-4);
	vec3 pr=tinta_prato(p,bio);float lum=dot(col,vec3(.33));
	col=mix(col,pr*(.55+lum*3.2),verde*.86);col*=mix(1.,.62,ct.a*verde*(1.-smoothstep(28.,64.,dcam)));
	col=mix(col,col*mix(vec3(1.),pr*5.,.35),w[1]*.5);
	col=mix(col,col*vec3(1.25,.92,.7),bio.r*w[1]*.6);
	if(cp>.05){float so=.5+.5*sin(dot(p,vec2(.94,.34))*4.2);col=mix(col,vec3(.17,.105,.055)*(.55+so*.7),cp);N.xy*=1.+so;}
	if(vulcano.z>0.){float vu=1.-smoothstep(vulcano.z,vulcano.w,distance(p,vulcano.xy)+(nb-.5)*46.);float g_=dot(col,vec3(.36,.42,.22));col=mix(col,mix(vec3(g_)*vec3(.23,.215,.22),vec3(g_)*vec3(.42,.27,.20),smoothstep(.42,.75,n1*.5+nb*.55)*w[5]),vu*.94);}
	col*=.86+.28*nb;
	// bagnasciuga e pioggia
	float bagna=clamp((1.-smoothstep(.02,.42,wp.y+(n1-.5)*.22))+bagnato*.75*(1.-w[6]),0.,1.);
	col*=mix(vec3(1.),vec3(.60,.55,.50),bagna);
	float rg=mix(N.z,.28,bagna*.75);
	float sub=0.;
	if(wp.y<0.){float prof=-wp.y;sub=clamp(prof*1.4,0.,1.);rg=mix(rg,.92,sub);col*=mix(vec3(1.),vec3(.45,.8,.85),clamp(prof*.12,0.,1.));
		float t1=vn(p*1.1+vec2(TIME*.45,TIME*.3)),t2=vn(p*1.1-vec2(TIME*.35,-TIME*.42)+7.);float cau=pow(1.-abs(t1-t2),9.);col+=col*cau*3.0*exp(-prof*.10)*(1.-notte*.9);}
	float fr_=mix(1.,.45,far);
	vec3 wn=normalize(gn+vec3(N.x*fr_,0.,-N.y*fr_)*.9);
	ALBEDO=col;NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.)).xyz);ROUGHNESS=clamp(rg,.18,1.);SPECULAR=mix(.25,.5,bagna)*(1.-sub*.85);
	AO=mix(1.,.55+.6*A.a,.65);AO_LIGHT_AFFECT=.35;
}
