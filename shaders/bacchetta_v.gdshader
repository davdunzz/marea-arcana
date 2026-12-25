shader_type spatial;
render_mode blend_mix,depth_draw_always,cull_back,specular_schlick_ggx;
#define VISTA
#include "res://shaders/vista.gdshaderinc"
#include "res://shaders/bacchetta.gdshaderinc"
void vertex(){lungo=VERTEX.y;POSITION=vista((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz,PROJECTION_MATRIX);}
