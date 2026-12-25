shader_type canvas_item;
// chi confonde rosso e verde (o blu e giallo) rivede la differenza spostata sui colori che distingue
uniform sampler2D schermo:hint_screen_texture,repeat_disable,filter_nearest;
uniform int tipo=1;
void fragment(){
	vec3 c=texture(schermo,SCREEN_UV).rgb;vec3 l=pow(max(c,vec3(0.)),vec3(2.2));vec3 s;
	if(tipo==1)s=vec3(dot(l,vec3(.152286,1.052583,-.204868)),dot(l,vec3(.114503,.786281,.099216)),dot(l,vec3(-.003882,-.048116,1.051998)));
	else if(tipo==2)s=vec3(dot(l,vec3(.367322,.860646,-.227968)),dot(l,vec3(.280085,.672501,.047413)),dot(l,vec3(-.011820,.042940,.968881)));
	else s=vec3(dot(l,vec3(1.255528,-.076749,-.178779)),dot(l,vec3(-.078411,.930809,.147602)),dot(l,vec3(.004733,.691367,.303900)));
	vec3 e=l-s;vec3 a=tipo==3?vec3(e.r+e.b*.7,e.g+e.b*.7,0.):vec3(0.,e.r*.7+e.g,e.r*.7+e.b);
	COLOR=vec4(pow(clamp(l+a,vec3(0.),vec3(1.)),vec3(1./2.2)),1.);
}
