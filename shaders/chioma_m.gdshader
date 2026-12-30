shader_type spatial;
render_mode cull_disabled,specular_schlick_ggx,blend_mix,depth_draw_never;
// Secondo passaggio dei capelli, solo da vicino: le punte sottili e le attaccature sfumate sopra il nocciolo pieno, cosi' non si vede la grana.
#define PUNTE
#include "res://shaders/chioma.gdshaderinc"
