shader_type spatial;
render_mode unshaded,cull_back,shadows_disabled,depth_draw_never;
// La fiamma di una candela: azzurra e trasparente alla base, quasi bianca nel cuore, trema in punta. UV.y e' il cammino dal basso (metri, negativo)
uniform float forza=1.;
varying float h;
void vertex(){h=clamp(-UV.y/.14,0.,1.);float f=dot(VERTEX.xz,vec2(13.7,7.9)),t=TIME;VERTEX.xz+=vec2(sin(t*7.3+f*5.),cos(t*6.1+f*3.))*.0045*h*h+vec2(sin(t*17.+f),sin(t*19.+f*2.))*.0018*h*h;VERTEX.y+=h*h*(.010*sin(t*9.1+f*4.)+.006*sin(t*23.+f));}
void fragment(){float k=clamp(dot(NORMAL,VIEW),0.,1.);float c=pow(k,1.4)*smoothstep(1.05,.55,h);vec3 a=mix(vec3(1.,.36,.06),vec3(1.,.83,.50),c);a=mix(vec3(.10,.22,.95)*.35,a,smoothstep(.05,.30,h));ALBEDO=a*(2.2+4.2*c)*forza;ALPHA=smoothstep(.0,.22,h)*mix(.25,1.,smoothstep(.05,.55,k))*.96;}
