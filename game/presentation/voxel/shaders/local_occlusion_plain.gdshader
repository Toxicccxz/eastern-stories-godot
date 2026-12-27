shader_type spatial;
render_mode depth_draw_opaque, cull_back;

// local_occlusion's colour for an occluder no subject can be behind (VoxelOcclusion.plain_when_clear):
// the same surface without the see-through, so no search over the subjects per pixel and no
// discard, which costs a phone's GPU its early depth test.
uniform float surface_roughness = 0.93;
uniform float surface_metallic = 0.0;
uniform bool multiply_emission = false;
uniform vec4 tint : source_color = vec4(1.0);
uniform bool vertex_tint = false;
uniform vec4 emission_tint : source_color = vec4(0.0);
uniform bool night_only = false;
uniform float night_amount = 0.0;
#include "crown_sway.gdshaderinc"

void vertex() {
	VERTEX = crown_sway(MODEL_MATRIX, VERTEX);
}

#include "leaf_colour.gdshaderinc"

void fragment() {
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
