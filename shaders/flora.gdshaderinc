global uniform vec4 vento; // xy direzione, z forza
global uniform float orologio;
global uniform vec3 occhio;
vec3 ondeggia(vec3 w,vec3 base,float alto,float foglia){
	float f=vento.z;float fase=base.x*.05+base.z*.04;
	float raff=.55+.45*sin(orologio*.7+fase*1.7)+.3*sin(orologio*1.9+fase*3.);
	float k=alto*alto*.00042*f*raff;w.xz+=vento.xy*k*22.;
	w.xz+=vec2(sin(orologio*1.3+fase*9.),cos(orologio*1.1+fase*7.))*alto*.006*f;
	if(foglia>0.){vec3 q=w*1.7;w+=vec3(sin(orologio*3.1+q.x+q.y),sin(orologio*2.7+q.z*1.3)*.6,cos(orologio*3.4+q.z+q.y))*.045*foglia*(.4+f*.6);}
	return w;
}
instance uniform vec2 vista=vec2(0.,99999.);
varying float dcam_;
float retino(vec2 f){return fract(52.9829189*fract(dot(f,vec2(.06711056,.00583715))));}
bool nascosto(float d){return (vista.x>0.&&d<vista.x-6.)||d>vista.y+6.;}
bool scarta(vec2 f){float q=retino(f);if(vista.x>0.&&q>=smoothstep(vista.x-6.,vista.x+6.,dcam_))return true;return q<smoothstep(vista.y-6.,vista.y+6.,dcam_);}
