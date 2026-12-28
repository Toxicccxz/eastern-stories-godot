shader_type spatial;
render_mode depth_draw_opaque, cull_back;
uniform vec4 tint : source_color = vec4(1.0);
uniform bool vertex_tint = false;
uniform vec4 emission_tint : source_color = vec4(0.0);
uniform bool night_only = false;
uniform float night_amount = 0.0;
#include "occlusion_mask.gdshaderinc"
#include "crown_sway.gdshaderinc"
uniform float surface_roughness = 0.93;
uniform float surface_metallic = 0.0;
uniform bool multiply_emission = false;
void vertex() {
	VERTEX = crown_sway(MODEL_MATRIX, VERTEX);
	world_vertex = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

#include "leaf_colour.gdshaderinc"

void fragment() {
	// One opaque pass: around a subject an occluder leaves out a screen-door pattern of dots
	// and keeps the rest fully lit, so overlapping tiles keep correct depth and normal shading.
	// A show's space (a fight's stage) is cleared outright; its rim and the people thin out.
	float show = show_reveal(world_vertex, toward_eye);
	if (show >= 1.0 || dithered_out(local_reveal(world_vertex, world_normal(INV_VIEW_MATRIX, NORMAL)), show, FRAGCOORD.xy, VIEWPORT_SIZE)) {
		discard;
	}
	ALBEDO = tint.rgb * (vertex_tint ? COLOR.rgb : vec3(1.0));
	EMISSION = emission_tint.rgb * (night_only ? night_amount : 1.0);
	if (multiply_emission) EMISSION *= ALBEDO;
	ROUGHNESS = surface_roughness;
	METALLIC = surface_metallic;
	SPECULAR = 0.25;
	if (map_style != 0) {
		ALBEDO = leaf_colour(ALBEDO, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz);
		SPECULAR = mix(0.102, 0.223, surface_metallic);
		ROUGHNESS = max(ROUGHNESS, 0.84 - 0.37 * surface_metallic);
		if (abs(surface_roughness - 0.32) < 0.01) {
			ROUGHNESS = 0.445;
			SPECULAR = 0.226;
		}
	}
}
