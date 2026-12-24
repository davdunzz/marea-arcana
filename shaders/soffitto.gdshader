// soffitto incantato della Sala Grande: mostra un cielo stellato
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
float h3(vec3 p){p=fract(p*vec3(443.897,441.423,437.195));p+=dot(p,p.yzx+19.19);return fract((p.x+p.y)*p.z);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){vec3 d=normalize(wp-(INV_VIEW_MATRIX*vec4(0.,0.,0.,1.)).xyz);vec3 q=d*120.;vec3 i=floor(q);float r=h3(i);vec3 c=mix(vec3(.02,.035,.10),vec3(.05,.03,.12),d.x*.5+.5);
	float n=texture(rumore,d.xz*.35+TIME*.002).r,n2=texture(rumore,d.xz*.9-TIME*.003).r;c+=vec3(.10,.16,.38)*smoothstep(.45,.95,n*.7+n2*.35)*.9+vec3(.35,.12,.30)*smoothstep(.6,1.,n2*n*1.5)*.6;
	if(r>.985){vec3 f=fract(q)-.5;c+=vec3(1.,.95,.85)*smoothstep(.45,0.,length(f))*(.5+.5*sin(TIME*3.+r*900.))*2.6;}
	ALBEDO=c;}
