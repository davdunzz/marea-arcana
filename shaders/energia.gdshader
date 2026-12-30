// colonne di luce, scudi, portali, varchi: rumore che scorre
shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform vec4 colore : source_color=vec4(.4,.8,1.,1.);
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform sampler2D profondita : hint_depth_texture, repeat_disable, filter_nearest;
uniform int tipo=0; // 0 colonna, 1 scudo, 2 cerchio runico a terra, 3 vortice
uniform sampler2D runa : hint_default_black, filter_linear_mipmap;
global uniform vec4 vento;          // w: quanto l'occhio e' piu' aperto di giorno (la notte): il fuoco e gli incantesimi tengono il loro colore
uniform float forza=1.;
uniform float vita=1.;
uniform float liscio=0.; // 1: senza le strisce del rumore, come un fascio di luce vero
uniform float sfuma=1.; // 1: si dirada quando passa addosso alla camera
varying vec3 vp;varying vec3 wn;
void vertex(){vp=VERTEX;wn=NORMAL;}
void fragment(){float a=0.;float n=texture(rumore,vec2(UV.x*2.,UV.y*.8+TIME*.18)).r,n2=texture(rumore,vec2(UV.x*3.+TIME*.05,UV.y*1.7+TIME*.33)).r;
	float fr=pow(max(1.-abs(dot(normalize(NORMAL),VIEW)),0.),2.2);
	if(tipo==0){a=(1.-UV.y<0.?0.:pow(UV.y,1.6))*mix(.25+n*n2*2.2,.62,liscio)*pow(abs(dot(normalize(NORMAL),VIEW)),1.6);}
	else if(tipo==1){vec3 q=normalize(vp);float r1=textureLod(rumore,q.xy*.30+vec2(TIME*.010,TIME*.017),4.).r,r2=textureLod(rumore,q.zy*.38-vec2(TIME*.013,TIME*.006),4.).r,k=1.-abs(r1+r2-1.); // vene lisce che scorrono; per chi ci sta dentro, libere al centro dello sguardo
		float largo=mix(1.,.22+.78*smoothstep(.14,.62,length((SCREEN_UV-.5)*vec2(1.5,1.))),sfuma);
		a=fr*1.4+(pow(k,46.)*.55+pow(k,12.)*.10)*largo+smoothstep(.05,0.,abs(fract(vp.y*.55-TIME*.30)-.5))*.08*largo;}
	else if(tipo==2){vec2 p=UV*2.-1.;float an=TIME*.35;p=mat2(vec2(cos(an),sin(an)),vec2(-sin(an),cos(an)))*p;a=texture(runa,p*.5+.5).a*(.7+.3*n)*step(length(p),1.)+pow(max(1.-length(p),0.),2.)*.22;}
	else{vec2 p=UV*2.-1.;float r=length(p),an=atan(p.y,p.x);float s=texture(rumore,vec2(an/6.283*2.+r*1.4-TIME*.12,r*.7-TIME*.25)).r;a=smoothstep(1.,.55,r)*(s*s*2.6+smoothstep(.22,0.,abs(r-.82))*.9)+pow(max(1.-r,0.),3.);}
	float z=textureLod(profondita,SCREEN_UV,0.).r;vec4 u=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);if(tipo==1)a*=mix(1.,smoothstep(.6,5.,-VERTEX.z)*.7+.3*smoothstep(.3,1.,-VERTEX.z),sfuma);float so=clamp((-u.z/u.w+VERTEX.z)/.35,0.,1.);if(tipo==1)a+=(1.-so)*.9*mix(1.,smoothstep(1.,6.,-VERTEX.z),sfuma);else if(tipo!=2)a*=so;
	ALBEDO=colore.rgb*(1.+a*.9)*forza*(1.-vento.w);ALPHA=clamp(a*colore.a*vita,0.,1.);}
