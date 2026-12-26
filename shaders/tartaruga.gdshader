shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Pelle della tartaruga-isola. Le squame grandi sono forma vera; qui cuoio scansionato a due misure, muschio, corno del becco. Colore del vertice: r solco, g muschio, b tinta, a 0 = corno.
uniform sampler2DArray strati_d : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2DArray strati_n : filter_linear_mipmap,repeat_enable;
uniform sampler2DArray terra_d : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D rumore : filter_linear_mipmap,repeat_enable;
global uniform float bagnato;
varying vec3 lp;varying vec3 ln;varying float wy;
void vertex(){lp=VERTEX;ln=NORMAL;wy=(MODEL_MATRIX*vec4(VERTEX,1.)).y;}
// si leggono solo i piani che contano
vec3 col(sampler2DArray s,float l,vec3 p,vec3 dx,vec3 dy,vec3 w){vec3 c=vec3(0.);if(w.x>.08)c+=textureGrad(s,vec3(p.zy,l),dx.zy,dy.zy).rgb*w.x;if(w.y>.08)c+=textureGrad(s,vec3(p.xz,l),dx.xz,dy.xz).rgb*w.y;if(w.z>.08)c+=textureGrad(s,vec3(p.xy,l),dx.xy,dy.xy).rgb*w.z;return c;}
vec3 ril(float l,vec3 p,vec3 dx,vec3 dy,vec3 w){vec3 o=vec3(0.);vec2 a;if(w.x>.08){a=textureGrad(strati_n,vec3(p.zy,l),dx.zy,dy.zy).xy*2.-1.;o+=vec3(0.,-a.y,a.x)*w.x;}if(w.y>.08){a=textureGrad(strati_n,vec3(p.xz,l),dx.xz,dy.xz).xy*2.-1.;o+=vec3(a.x,0.,-a.y)*w.y;}if(w.z>.08){a=textureGrad(strati_n,vec3(p.xy,l),dx.xy,dy.xy).xy*2.-1.;o+=vec3(a.x,-a.y,0.)*w.z;}return o;}
void fragment(){
	vec3 n0=normalize(ln),w=pow(abs(n0),vec3(5.));w/=w.x+w.y+w.z;w=max(w-.08,0.);w/=w.x+w.y+w.z;w=w*.76+vec3(.0801)*step(vec3(.0001),w);w/=w.x+w.y+w.z;vec3 px=dFdx(lp),py=dFdy(lp);float vic=1.-smoothstep(18.,70.,length(VERTEX));
	float g=texture(rumore,lp.xz*.021+lp.y*.013).r,g2=texture(rumore,lp.zy*.09+lp.x*.05).r;
	float l1=dot(col(strati_d,26.,lp*.17,px*.17,py*.17,w),vec3(7.88)),l2=dot(col(strati_d,26.,lp.yzx*.62+.3,px.yzx*.62,py.yzx*.62,w.yzx),vec3(7.88));
	vec3 pelle=mix(vec3(.088,.090,.058),vec3(.190,.165,.102),COLOR.b*.75+g*.35)*(.35+.65*min(l1,2.2))*(.50+.50*min(l2,2.2));
	vec3 corno=mix(vec3(.150,.115,.060),vec3(.060,.046,.030),smoothstep(.3,.8,texture(rumore,vec2(lp.x*.25,lp.z*.03+lp.y*.02)).r))*(.7+.3*l2);
	vec3 c=mix(corno,pelle,COLOR.a)*mix(.26,1.08,COLOR.r);
	vec3 mu=col(terra_d,4.,lp*.42,px*.42,py*.42,w);float ml=dot(mu,vec3(4.37));float m=smoothstep(.52,.90,COLOR.g*(.50+.95*g2)+(ml-1.)*.12);c=mix(c,mix(vec3(.036,.052,.014),vec3(.082,.096,.028),g2)*(.4+.6*ml),m);
	// dove arriva il mare: bagnata, e scura di alghe
	float ac=1.-smoothstep(.2,2.6,wy+(g2-.5)*1.6);c=mix(c,c*vec3(.42,.52,.36),ac);float u=max(ac,bagnato*.8);
	vec3 no=normalize(n0+ril(26.,lp*.17,px*.17,py*.17,w)*.75*(1.-m*.7)*COLOR.a+ril(26.,lp*.62,px*.62,py*.62,w)*.75*vic);
	ALBEDO=c;ROUGHNESS=mix(mix(.62,.80,m),.24,u);SPECULAR=.4;AO=mix(.35,1.,COLOR.r);AO_LIGHT_AFFECT=.4;NORMAL=normalize((VIEW_MATRIX*vec4(mat3(MODEL_MATRIX)*no,0.)).xyz);
}
