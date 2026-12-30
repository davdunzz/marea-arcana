shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;
#include "comune.gdshaderinc"
// Sedici suoli scansionati, mescolati per altezza. Vicino: pietre e ciottoli in rilievo vero (parallasse). Quando piove: pozzanghere.
uniform sampler2D altezze : filter_linear, repeat_disable;
uniform sampler2D controllo : filter_linear_mipmap, repeat_disable;
uniform sampler2D bioma : filter_linear_mipmap, repeat_disable;
uniform sampler2D campi : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform sampler2DArray strati_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // colore, altezza
uniform sampler2DArray strati_n : filter_linear_mipmap_anisotropic, repeat_enable;                 // normale xy, ruvidita', ombra
uniform float meta=1024.;   // meta' lato mappa
uniform float cella=2.;
uniform float lod_base=120.;
uniform float foglia=64.;
uniform float riva_y=2.3;
uniform int rilievo=0;              // passi della parallasse: 0 spenta
uniform float chiara=0.;            // 1: sabbia bianca dei mari caldi
uniform vec4 vulcano=vec4(0.,0.,-1.,0.); // centro, raggio pieno, raggio nullo: sabbia nera e lava spenta
global uniform vec3 occhio;
global uniform float bagnato;
global uniform float notte;
global uniform float orologio;
varying vec3 wp;
varying float dcam;
// quante volte al metro si ripete ogni suolo
const float SC[16]=float[](.42,.50,.38,.34,.62,.21,.30,.50,.42,.50,.13,.48,.62,.40,.17,.50);
const float AL[16]=float[](.02,.05,.05,.09,.02,.0,.03,.07,.05,.04,.0,.06,.055,.05,.0,.02);   // altezza vera delle pietre, in metri
float alt(vec2 p){return textureLod(altezze,(p+meta+cella*.5)/(2.*meta+cella),0.).r;}
uniform float ombra_bosco=0.;
uniform float specchiato=0.;       // 1: c'e' uno specchio d'acqua acceso, e la sua cinepresa sta sotto il mare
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
	if(specchiato>.5&&CAMERA_POSITION_WORLD.y<0.)y=max(y,0.);      // per lei il fondale non deve esserci: si appiattisce sul pelo dell'acqua, e da sotto non si disegna
	VERTEX=vec3(g.x/32.,y,g.y/32.);wp=vec3(w.x,y,w.z);
	NORMAL=vec3(0.,1.,0.);TANGENT=vec3(1.,0.,0.);BINORMAL=vec3(0.,0.,1.);
}
vec3 norm_at(vec2 p,float e){float a=alt(p-vec2(e,0.)),b=alt(p+vec2(e,0.)),c=alt(p-vec2(0.,e)),d=alt(p+vec2(0.,e));return normalize(vec3(a-b,2.*e,c-d));}
void strato(int i,float w,vec2 q,vec2 dx,vec2 dy,float cont,inout vec4 A,inout vec4 N,inout float T){
	if(w<.015)return;
	vec3 uv=vec3(q,float(i));vec4 a=textureGrad(strati_d,uv,dx,dy);
	float k=w*(.22+a.a*cont+w*.6);k*=k*k;
	A+=a*k;N+=textureGrad(strati_n,uv,dx,dy)*k;T+=k;
}
void roccia_tri(int i,float s,vec3 bl,float k,inout vec4 a,inout vec2 n,inout vec3 m){
	vec2 u1=wp.zy*s,u2=wp.xz*s,u3=wp.xy*s;vec2 d1x=dFdx(u1),d1y=dFdy(u1),d2x=dFdx(u2),d2y=dFdy(u2),d3x=dFdx(u3),d3y=dFdy(u3);float l=float(i);vec4 q;vec2 t;
	if(bl.x>.001){a+=textureGrad(strati_d,vec3(u1,l),d1x,d1y)*bl.x*k;q=textureGrad(strati_n,vec3(u1,l),d1x,d1y)*bl.x*k;t=q.xy*2.-bl.x*k;n+=q.zw;m+=vec3(0.,-t.y,t.x);}
	if(bl.y>.001){a+=textureGrad(strati_d,vec3(u2,l),d2x,d2y)*bl.y*k;q=textureGrad(strati_n,vec3(u2,l),d2x,d2y)*bl.y*k;t=q.xy*2.-bl.y*k;n+=q.zw;m+=vec3(t.x,0.,-t.y);}
	if(bl.z>.001){a+=textureGrad(strati_d,vec3(u3,l),d3x,d3y)*bl.z*k;q=textureGrad(strati_n,vec3(u3,l),d3x,d3y)*bl.z*k;t=q.xy*2.-bl.z*k;n+=q.zw;m+=vec3(t.x,-t.y,0.);}
}
// le gocce nelle pozze: anelli che si allargano e svaniscono, ognuno al suo momento
vec2 cerchi(vec2 p){
	vec2 n=vec2(0.);
	for(int k=0;k<2;k++){vec2 q=p*(k==0?1.7:2.6)+float(k)*17.3,c=floor(q);float h=h21(c),ti=orologio*(.8+h*.5)+h*9.,t=fract(ti);float a=h21(c+floor(ti)*7.13),b=h21(c+floor(ti)*3.71+5.);
		vec2 d=q-c-(.28+.44*vec2(a,b));float r=length(d)+1e-4,x=r-t*.30;n+=d/r*sin(x*60.)*smoothstep(.085,0.,abs(x))*(1.-t);}
	return n;
}
void fragment(){
	vec2 p=wp.xz;vec2 mu=(p+meta)/(2.*meta);
	vec4 ct=texture(controllo,mu),bio=texture(bioma,mu);float cp=texture(campi,mu).r;
	vec3 gn=norm_at(p,max(cella,dcam*.009));float sl=1.-gn.y;
	float n1=vn(p*.11),n2=vn(p*.9+3.),nb=fbm2(p*.035),n3=vn(p*.37+21.);
	// quanto di ogni suolo
	float roccia=smoothstep(.15,.29,sl+(n1-.5)*.10+(n2-.5)*.04);
	float sabbia=(1.-smoothstep(riva_y-.9,riva_y+.7,wp.y+(nb-.5)*2.2))*(1.-bio.g*.85);
	float neve=bio.b*smoothstep(.42,.2,sl+(n1-.5)*.16)*smoothstep(.12,.5,bio.b+(nb-.5)*.5);
	float bosco=smoothstep(.25,.75,ct.b+(nb-.5)*.6);
	float fango=bio.g*smoothstep(1.3,.3,wp.y+(n1-.5)*1.4);
	float strada=smoothstep(.35,.65,ct.r+(n2-.5)*.35),ciot=smoothstep(.30,.50,ct.g+(n2-.5)*.22);
	float riva=smoothstep(.40,.72,vn(p*.032+61.)*.7+n1*.3)*smoothstep(1.25,.55,wp.y)*smoothstep(-2.4,-.4,wp.y);
	float w[16];for(int i=0;i<16;i++)w[i]=0.;
	float r=1.-roccia;
	w[6]=neve*r;r*=1.-neve;
	float bordo=smoothstep(.86,.52,ct.g+(n3-.5)*.42)+smoothstep(.62,.80,n1*.6+n3*.4)*.8;bordo=clamp(bordo,0.,1.);
	// il selciato del porto e dei paesi: fango fra le pietre dove passano i carri, sempre un po' d'acqua ferma
	float sporco=ciot*smoothstep(.46,.74,vn(p*.135+9.)*.62+n1*.26+n2*.12);
	w[7]=ciot*r*(1.-bordo);w[12]=ciot*r*bordo;w[2]=sporco*r*.42;r*=1.-ciot;
	w[13]=cp*r;r*=1.-cp;w[2]+=strada*r;r*=1.-strada;
	w[11]=sabbia*riva*r;w[0]=sabbia*(1.-riva)*r;r*=1.-sabbia;w[8]=fango*r;r*=1.-fango;
	// le strade di terra: due solchi dove passano i carri, a tratti, e in mezzo l'erba che nessuno calpesta
	float solco=0.;vec2 so_v=vec2(0.);
	if(strada>.05&&ciot<.9&&dcam<60.){float lt=(textureLod(campi,mu,0.).b-.5)*16.,la=abs(lt+(n3-.5)*.55)-.76,l2=abs(lt+(n1-.5)*1.3+.38)-.74,tr=smoothstep(.30,.58,vn(p*.045+13.)*.7+n1*.3)*strada*(1.-ciot)*smoothstep(60.,38.,dcam);
		float ro_=.45+.75*smoothstep(.25,.70,n2);solco=max(exp(-la*la*mix(70.,24.,n2)),exp(-l2*l2*42.)*.55*smoothstep(.48,.62,n3))*tr*ro_;float e=.5/meta;so_v=vec2(textureLod(campi,mu+vec2(e*2.,0.),0.).b-textureLod(campi,mu-vec2(e*2.,0.),0.).b,textureLod(campi,mu+vec2(0.,e*2.),0.).b-textureLod(campi,mu-vec2(0.,e*2.),0.).b);
		so_v=so_v/max(length(so_v),1e-4)*solco*la*sign(lt)*6.5;float mz_=exp(-lt*lt*9.)*tr*smoothstep(.35,.62,n2*.5+n3*.5)*.9;w[4]+=w[2]*mz_;w[2]*=1.-mz_;}
	w[1]=bosco*r*.85;float pr_=r*(1.-bosco*.85),se=secchezza(p,bio);
	float mz=smoothstep(.38,.72,vn(p*.071+5.)*.6+n3*.4);
	w[9]=pr_*mz*.85;w[15]=pr_*(1.-mz*.6)*se*.75;w[4]=pr_*(1.-mz*.85)*(1.-se*.75);
	w[3]=smoothstep(.08,.19,sl+(n2-.5)*.06)*(1.-roccia)*.55*(1.-neve)*(1.-ciot);
	// rilievo vero: si cammina lungo lo sguardo finche' si entra nella pietra
	vec2 pp=p;float fondo=0.;
	if(rilievo>0&&dcam<16.){
		int im=0;float wm=0.;for(int i=0;i<16;i++)if(i!=5&&i!=10&&i!=14&&w[i]>wm){wm=w[i];im=i;}
		float am=AL[im]*smoothstep(.30,.65,wm)*smoothstep(16.,9.,dcam)*(1.-roccia);
		if(am>.004){
			vec3 v=normalize(CAMERA_POSITION_WORLD-wp);float s=SC[im];vec2 gx=dFdx(p)*s,gy=dFdy(p)*s;vec2 st=-v.xz/max(dot(v,gn),.22)*am/float(rilievo);
			float h=1.,dh=1./float(rilievo),hp=1.,tp=1.;vec2 q=p+st*float(rilievo)*.0;
			for(int k=0;k<rilievo;k++){float t=textureGrad(strati_d,vec3(q*s,float(im)),gx,gy).a;if(t>=h){float d0=hp-tp,d1=t-h;q-=st*(d1/max(d0+d1,1e-3));break;}hp=h;tp=t;h-=dh;q+=st;}
			pp=q;fondo=am;
		}
	}
	// due scale, con rotazione, contro la ripetizione
	float far=smoothstep(16.,64.,dcam);
	mat2 R=mat2(vec2(.8,.6),vec2(-.6,.8));vec2 pr2=R*p*.26;
	vec2 ax=dFdx(p),ay=dFdy(p),bx=dFdx(pr2),by=dFdy(pr2);
	vec4 A=vec4(0.);vec4 N=vec4(0.);float Tt=0.;
	if(far<.99){vec4 a=vec4(0.);vec4 n=vec4(0.);float t=0.;for(int i=0;i<16;i++){if(i==5||i==10||i==14)continue;float s=SC[i];strato(i,w[i],pp*s,ax*s,ay*s,1.5,a,n,t);}A+=a*(1.-far);N+=n*(1.-far);Tt+=t*(1.-far);}
	if(far>.01){vec4 a=vec4(0.);vec4 n=vec4(0.);float t=0.;for(int i=0;i<16;i++){if(i==5||i==10||i==14)continue;float s=SC[i];bool ci=i==7||i==12;
		if(ci)strato(i,w[i],p*s,ax*s,ay*s,.7,a,n,t);else strato(i,w[i],pr2*s,bx*s,by*s,.7,a,n,t);}A+=a*far;N+=n*far;Tt+=t*far;}
	float quieta=mix(1.,.55,far);
	// roccia: bruna vicino al mare, grigia in montagna, nera attorno al vulcano
	float vu=vulcano.z>0.?1.-smoothstep(vulcano.z,vulcano.w,distance(p,vulcano.xy)+(nb-.5)*46.):0.;
	vec3 nr=vec3(0.);float kr=0.;
	if(roccia>.015){
		vec3 bl=pow(abs(gn),vec3(4.));bl/=bl.x+bl.y+bl.z;bl=max(bl-.05,0.);bl/=bl.x+bl.y+bl.z;
		float gri=smoothstep(.34,.66,fbm2(p*.011+7.)*.8+clamp((wp.y-30.)/260.,0.,.35)+bio.b*.2);
		int i1=gri>.5?10:5,i2=gri>.5?5:10;float m2=1.-abs(gri*2.-1.);m2=smoothstep(.15,1.,m2)*.5;if(vu>.5){i1=14;m2=0.;}
		vec4 a=vec4(0.);vec2 n=vec2(0.);
		if(far<.99)roccia_tri(i1,SC[i1],bl,(1.-far)*(1.-m2),a,n,nr);if(far>.01)roccia_tri(i1,SC[i1]*.30,bl,far*(1.-m2),a,n,nr);
		if(m2>.02)roccia_tri(i2,SC[i2]*mix(1.,.30,step(.5,far)),bl,m2,a,n,nr);
		// la stessa roccia dodici volte piu' grande: gobbe, spacchi e cenge che si leggono da lontano
		vec4 g4=vec4(0.);vec2 g2=vec2(0.);vec3 g3=vec3(0.);roccia_tri(i1,SC[i1]*.083,bl,m2>.02?1.-m2:1.,g4,g2,g3);if(m2>.02)roccia_tri(i2,SC[i2]*.083,bl,m2,g4,g2,g3);      // tutt'e due le rocce, sfumate: con una sola restava una riga dove si passa dall'una all'altra
		nr+=g3*mix(.90,1.70,far);a.rgb*=mix(.40,1.22,smoothstep(.14,.76,g4.a));
		float str=mix(.5+.5*sin(wp.y*.55+nb*7.+n1*2.),.35+.5*nb,smoothstep(120.,420.,dcam));a.rgb*=mix(vec3(.80,.79,.80),vec3(1.10,1.06,1.),str);
		// licheni e muschio dove l'acqua ristagna
		a.rgb=mix(a.rgb,a.rgb*vec3(.60,.70,.42),smoothstep(.42,.75,nb+gn.y*.25)*.65*(1.-bio.b)*(1.-vu));
		float k=roccia*(.3+a.a+roccia*.6);k*=k*k;A+=a*k;N+=vec4(.5,.5,n)*k;Tt+=k;kr=k;
	}
	A/=max(Tt,1e-4);N/=max(Tt,1e-4);kr/=max(Tt,1e-4);
	vec3 col=A.rgb;vec2 nn=N.rg*2.-1.;
	// il prato prende il colore dell'erba che ci cresce sopra
	float tot=1e-4;for(int i=0;i<16;i++)tot+=w[i];tot+=roccia;
	float verde=(w[4]+w[9]*mix(.62,.95,far)+w[15]*mix(.55,.85,far))/tot;vec3 pr=tinta_prato(p,bio);float lum=dot(col,vec3(.33));
	col*=mix(1.,.72,(w[9]+w[15])/tot);lum=mix(lum,.088,far*.66);col=mix(col,pr*(.42+lum*6.2),clamp(verde*mix(.80,.94,far),0.,1.));col*=mix(1.,.62,ct.a*verde*(1.-smoothstep(28.,64.,dcam)));
	col=mix(col,col*vec3(1.22,.94,.72),bio.r*w[1]*.6);
	if(cp>.05){float so=.5+.5*sin(dot(p,vec2(.94,.34))*4.2);col*=mix(1.,.62+so*.62,cp);nn+=vec2(.94,.34)*cos(dot(p,vec2(.94,.34))*4.2)*-.55*cp*(1.-far*.7);}
	col=mix(col,col*vec3(1.34,1.36,1.38)+vec3(.02),w[0]*chiara);
	if(vu>0.){float g_=dot(col,vec3(.36,.42,.22));col=mix(col,mix(vec3(g_)*vec3(.23,.215,.22),vec3(g_)*vec3(.42,.27,.20),smoothstep(.42,.75,n1*.5+nb*.55)*w[5]),vu*.94*(1.-kr));}
	float cio=(w[7]+w[12])/tot;float unto=vn(p*.052+33.)*.55+nb*.45;col*=mix(vec3(1.),vec3(.60,.575,.56)*mix(1.12,.62,smoothstep(.36,.68,unto))*mix(1.,.72,sporco),cio);
	if(solco>.01){col=mix(col,col*vec3(.60,.55,.50),solco*.85);nn+=vec2(-so_v.x,so_v.y);}
	col*=1.-.48*ombra_bosco*bosco;      // qualita' minima: niente ombre degli alberi, il sottobosco si scurisce da solo
	col*=.80+.40*nb;col*=mix(1.,.90+.20*n3,1.-far);
	// bagnasciuga: la sabbia si scurisce e luccica dove arriva l'onda; con la pioggia si riempiono le pozze
	float ond=.10*sin(orologio*.55+p.x*.045+p.y*.03+n1*3.);
	float bagna=clamp((1.-smoothstep(.04,.52+ond,wp.y+(n1-.5)*.22))+bagnato*.80*(1.-w[6]),0.,1.);
	float piano=smoothstep(.06,.015,sl);
	float um=max(bagnato,ciot*.62*smoothstep(3.4,1.9,wp.y));
	float pozza=um*piano*(1.-w[6])*smoothstep(.52-.09*bagnato,.70-.11*bagnato,vn(p*.23+2.)*.62+vn(p*.9)*.38-A.a*.30+(w[2]+w[7]+w[12]+w[8])*.16+solco*.20);
	col*=mix(vec3(1.),vec3(.52,.49,.46),bagna*(1.-kr*.4));
	float rg=mix(N.b,mix(.34,.16,1.-A.a),bagna*.80);float ao=N.a;
	col=mix(col,col*.55,pozza);rg=mix(rg,.045,pozza);nn*=1.-pozza*.96;
	if(bagnato>.25&&pozza>.05&&dcam<18.)nn+=cerchi(p)*pozza*bagnato*.55*smoothstep(18.,7.,dcam);
	float sub=0.;
	if(wp.y<0.){float prof=-wp.y;sub=clamp(prof*1.4,0.,1.);rg=mix(rg,.92,sub);col*=mix(vec3(1.),vec3(.45,.8,.85),clamp(prof*.12,0.,1.));
		float t1=vn(p*1.1+vec2(TIME*.45,TIME*.3)),t2=vn(p*1.1-vec2(TIME*.35,-TIME*.42)+7.);float cau=pow(1.-abs(t1-t2),9.);col+=col*cau*3.0*exp(-prof*.10)*(1.-notte*.9);}
	vec3 wn=normalize(gn+(vec3(nn.x,0.,-nn.y)+nr*kr*1.25)*quieta*.95);
	ALBEDO=col;NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.)).xyz);ROUGHNESS=clamp(rg,.04,1.);SPECULAR=mix(mix(.12,.36,clamp(w[7]+w[12]+w[11]+w[6]+kr,0.,1.)),.5,max(bagna,pozza))*(1.-sub*.85);
	AO=mix(1.,ao*(.55+.45*A.a),.85*quieta);AO_LIGHT_AFFECT=.30;
}
