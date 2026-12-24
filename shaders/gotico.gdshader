shader_type spatial;
render_mode cull_disabled;
global uniform float notte;
uniform int rosa=0;
varying vec3 wp;
float h(vec2 p){return fract(sin(dot(p,vec2(12.98,78.23)))*43758.5);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 u=UV;vec3 c;float pb;
	if(rosa==1){vec2 p=(u-vec2(.5,.42))*vec2(2.,3.);float r=length(p),a=atan(p.y,p.x);float k=floor(a/6.2832*12.+12.);float an=floor(r*4.);float v=h(vec2(k,an));c=v<.3?vec3(.10,.25,.95):(v<.55?vec3(.9,.10,.15):(v<.78?vec3(.98,.68,.12):vec3(.12,.7,.4)));pb=min(abs(fract(a/6.2832*12.)-.5)*r*2.+.0,1.);pb=smoothstep(.02,.07,min(.5-abs(fract(a/6.2832*12.)-.5),.5)*r)*smoothstep(.04,.12,abs(fract(r*4.)-.0))*smoothstep(.04,.12,1.-fract(r*4.));}
	else{vec2 p=u*vec2(4.,14.);vec2 q=vec2(p.x+p.y,p.x-p.y);vec2 f=abs(fract(q)-.5);pb=smoothstep(.03,.09,.5-max(f.x,f.y));float v=h(floor(q)+floor(wp.xz*.2));c=mix(vec3(1.,.70,.32),v<.12?vec3(.25,.45,1.):(v<.22?vec3(1.,.3,.2):vec3(1.,.82,.5)),.5);}
	float n=smoothstep(.1,.7,notte);ALBEDO=c*pb*.22;ROUGHNESS=.15;SPECULAR=.6;EMISSION=c*pb*(FRONT_FACING?1.:1.)*mix(.42,2.1,n);
}
