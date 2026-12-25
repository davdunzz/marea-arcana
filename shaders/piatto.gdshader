// oggetti a tinta unita: aggiunge grana e rilievo di legno, pietra o stoffa
shader_type spatial;
render_mode diffuse_burley;
uniform vec4 colore : source_color=vec4(1.);
uniform sampler2D grana : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D rilievo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float scala=1.;
uniform float forza=.8;
uniform float ruvido=.8;
uniform float metallo=0.;
uniform float luminoso=0.;
varying vec3 op;varying vec3 on;varying vec3 wn;varying float y0;
void vertex(){vec3 s=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));op=VERTEX*s*scala;on=NORMAL;wn=(MODEL_MATRIX*vec4(NORMAL,0.)).xyz;TANGENT=normalize(cross(vec3(0.,1.,.01),NORMAL)+vec3(1e-4));BINORMAL=cross(NORMAL,TANGENT);y0=VERTEX.y*s.y;}
void fragment(){vec3 b=pow(abs(normalize(on)),vec3(4.));b/=b.x+b.y+b.z;
	vec3 g=texture(grana,op.zy).rgb*b.x+texture(grana,op.xz).rgb*b.y+texture(grana,op.xy).rgb*b.z;float l=dot(g,vec3(.33));vec3 gm=textureLod(grana,vec2(.5),8.).rgb;float m=dot(gm,vec3(.33));
	vec3 r=texture(rilievo,op.zy).xyz*b.x+texture(rilievo,op.xz).xyz*b.y+texture(rilievo,op.xy).xyz*b.z;
	vec3 c=colore.rgb*mix(1.,l/max(m,.02),forza);c*=.82+.18*smoothstep(-.6,.6,wn.y);
	ALBEDO=c;ROUGHNESS=clamp(ruvido+(.5-l)*.15,.13,1.);METALLIC=metallo;SPECULAR=.4;NORMAL_MAP=r;NORMAL_MAP_DEPTH=forza*.8;EMISSION=colore.rgb*luminoso;}
