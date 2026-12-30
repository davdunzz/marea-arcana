shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,shadows_disabled;
// Il fumo dei comignoli: una striscia che guarda chi passa, si allarga salendo e si piega col vento
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform float forza=1.;
global uniform vec4 vento;
global uniform float orologio;
global uniform float notte;
global uniform vec4 colore_sole : source_color;
varying vec2 q;varying flat vec3 r;varying float lon;
void vertex(){
	vec3 b=MODEL_MATRIX[3].xyz;r=INSTANCE_CUSTOM.xyz;float v=1.-UV.y,u=UV.x-.5;
	float alto=mix(5.5,10.5,r.y),largo=mix(.30,mix(1.7,3.1,r.z),pow(v,.8));
	vec3 g=CAMERA_POSITION_WORLD-b;vec2 l=normalize(vec2(-g.z,g.x)+vec2(1e-4));float p=v*sqrt(v);
	vec3 w=b+vec3(l.x*u*largo,v*alto/(1.+vento.z*.35),l.y*u*largo);w.xz+=vento.xy*vento.z*p*mix(2.6,4.6,r.y)+l*sin(orologio*.55+r.x*40.+v*4.)*v*.35;
	q=vec2(u+.5,v);lon=distance(b,CAMERA_POSITION_WORLD);if(lon>262.)w=b;VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.)).xyz;
}
void fragment(){
	float t=orologio*.085+r.x*9.;vec2 a=vec2(q.x*.42+r.x*3.,q.y*.75-t);
	float n=texture(rumore,a).r*.6+texture(rumore,a*2.3+vec2(.3,-t*.5)).r*.4;
	float bordo=1.-abs(q.x*2.-1.);float d=smoothstep(.0,.75,bordo+(n-.5)*.9)*smoothstep(.30,.62,n+bordo*.22);
	d*=smoothstep(0.,.05,q.y)*pow(1.-q.y,1.25);
	vec3 giorno=mix(vec3(.62,.63,.65),vec3(.80,.78,.75)*colore_sole.rgb,.55);
	ALBEDO=mix(giorno,vec3(.030,.036,.055),notte)*mix(.82,1.12,n);ALPHA=clamp(d*.62*forza,0.,1.)*(1.-smoothstep(190.,260.,lon));
}
