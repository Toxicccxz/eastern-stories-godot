shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_never;
#include "res://presentation/voxel/shaders/water.gdshaderinc"

void fragment() {
	vec3 albedo;
	vec3 through;
	see_through(water_color(COLOR.rgb, COLOR.a), COLOR.a, SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, albedo, through);
	ALBEDO = albedo;
	EMISSION = through + albedo * sky;
	ALPHA = 1.0;
	ROUGHNESS = water_shine < 1.0 ? 0.57 : 0.12;
	SPECULAR = water_shine < 1.0 ? 0.17 * glint_light : 0.6;
}
