// corpo dei Silenti: stoffa nera che si sfilaccia
shader_type spatial;
render_mode cull_disabled,depth_draw_opaque;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform float dissolvi=0.;
uniform float colpo=0.;
uniform vec4 bordo : source_color=vec4(.45,.2,1.,1.);
varying vec3 op;
void vertex(){op=VERTEX;float n=textureLod(rumore,vec2(VERTEX.x+VERTEX.z,VERTEX.y*.6-TIME*.25),0.).r;float b=smoothstep(1.1,0.,VERTEX.y);VERTEX+=NORMAL*(n-.5)*.10*(1.+b*2.);VERTEX.xz+=vec2(sin(TIME*2.+VERTEX.y*4.),cos(TIME*1.7+VERTEX.y*4.))*.05*b;}
void fragment(){float n=texture(rumore,op.xy*.55+vec2(op.z*.4,-TIME*.12)).r;float orlo=smoothstep(.75,0.,op.y)*.75;float k=n-max(dissolvi*1.25,orlo-.12);if(k<.0)discard;float fr=pow(max(1.-abs(dot(normalize(NORMAL),VIEW)),0.),2.6);float e=smoothstep(.09,0.,k);
	ALBEDO=vec3(.012,.011,.018);ROUGHNESS=.95;SPECULAR=.1;EMISSION=bordo.rgb*(e*2.2+fr*.35)+vec3(1.)*colpo;}
