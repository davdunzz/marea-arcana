shader_type spatial;
render_mode cull_back,specular_schlick_ggx;
#include "res://shaders/bacchetta.gdshaderinc"
void vertex(){lungo=VERTEX.y;}
