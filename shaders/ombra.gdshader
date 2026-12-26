// corpo dei Silenti: una veste vuota, nera e lisa, che si sfilaccia in basso e brucia lungo gli strappi. UV in metri; UV2 = distanza dall'orlo e cammino lungo l'orlo; colore: r vento, g ombra nelle pieghe.
shader_type spatial;
render_mode cull_disabled,depth_draw_opaque,diffuse_burley;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray strati_d : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2DArray strati_n : filter_linear_mipmap_anisotropic,repeat_enable;
uniform float dissolvi=0.;
uniform float colpo=0.;
uniform vec4 bordo : source_color=vec4(.45,.2,1.,1.);
varying vec3 op;
void vertex(){
	op=VERTEX;vec3 p=VERTEX;float t=TIME,b=smoothstep(1.35,0.,p.y),l=(.3+.7*COLOR.r)*b;
	float o=sin(p.y*3.4-t*1.7+p.x*2.6+p.z*1.9)*.55+sin(p.y*6.1-t*2.6+p.z*4.3-p.x*3.1)*.28;
	VERTEX.xz+=normalize(p.xz+vec2(.0001,.0002))*o*.055*l+vec2(sin(t*.9+p.y*2.1),cos(t*.75+p.y*1.8))*.05*b*b;
}
void fragment(){
	vec4 d=texture(strati_d,vec3(UV*1.5,25.)),n=texture(strati_n,vec3(UV*1.5,25.));
	float basso=smoothstep(1.15,.10,op.y),db=UV2.x;
	// strappi lunghi dall'orlo in su, fili, buchi consumati
	float n0=texture(rumore,vec2(UV2.y*.9,TIME*.004)).r,n1=texture(rumore,vec2(UV2.y*4.1,db*.5+.3)).r,n2=texture(rumore,UV*1.3+vec2(0.,-TIME*.02)).r,n3=texture(rumore,UV*5.3+.37).r;
	float lungo=(.006+.40*basso*smoothstep(.40,.72,n0))*(.45+1.1*n1);
	float k=min((db-lungo)*1.6,(n2*.80+n3*.20)-(.10+.17*basso));
	k=min(k,(n2*.6+n3*.4)*1.05-dissolvi*1.12+step(dissolvi,.001));
	if(k<0.)discard;
	float e=smoothstep(.022,0.,k)*(.05+basso*.30+dissolvi*2.4)*(.4+.9*n3);
	float fr=pow(max(1.-abs(dot(normalize(NORMAL),VIEW)),0.),3.2),ao=COLOR.g;
	vec3 c=d.rgb*vec3(.046,.046,.064)*mix(.55,1.35,n2)*mix(.30,1.,ao);if(!FRONT_FACING)c*=.35;
	ALBEDO=c;ROUGHNESS=.92;SPECULAR=.22;NORMAL_MAP=vec3(((n.xy*2.-1.)*.9)*.5+.5,1.);NORMAL_MAP_DEPTH=1.;AO=ao;AO_LIGHT_AFFECT=.5;
	EMISSION=bordo.rgb*(e*1.5+fr*.05*(1.+basso))+vec3(1.)*colpo;
}
