shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "wet_ground.gdshaderinc"
uniform bool wash = false;
#include "ground_surface.gdshaderinc"
