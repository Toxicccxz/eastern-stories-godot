shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "wet_ground.gdshaderinc"
#define WORN_STONE
// For MultiMesh the individual slab's transform is available in vertex only.
// Keep local metres on each tilted or chipped stone when changing viewpoints.
varying vec2 flag_uv;
varying flat vec3 flag_size;
varying flat vec3 flag_axis_seed;

void vertex() {
	flag_size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	flag_uv = VERTEX.xz * flag_size.xz;
	flag_axis_seed = vec3(normalize(MODEL_MATRIX[0].xz), wet_hash(floor(MODEL_MATRIX[3].xz * 10.0)));
}

// local xz in metres from the centre of the market and its half extents
uniform vec4 stone_rect = vec4(0.0);
uniform float stone_wear = 0.0;

// A slab keeps its sediment layers and chipped rim when the camera turns.
// Only the paving takes the polish of passing feet. The sheltered joints
// off the two main paths gather darker earth and little islands of moss.
// `shelter`: 1 under a roof. No moss grows there, the stone keeps its own warm colour, and
// feet polish it in patches instead of along the street.
void dress_flag(inout vec3 stone, inout vec3 normal, inout float roughness,
		vec3 world, mat4 view, float amount, float shelter) {
	vec2 size = flag_size.xz;
	vec2 x_axis = flag_axis_seed.xy;
	vec2 z_axis = vec2(-x_axis.y, x_axis.x);
	vec2 uv = flag_uv;
	vec2 p = world.xz - stone_rect.xy;
	float seed = flag_axis_seed.z;
	vec2 cut = uv + vec2(seed * 41.0, seed * 13.0);
	float grit = wet_noise(cut * 18.0);
	float patina = wet_noise(p * 1.3) * 0.57 + wet_noise(p * 0.39) * 0.43;
	float path = min(abs(p.x), abs(p.y));
	float swept = mix(1.0 - smoothstep(1.3, 5.4, path + (patina - 0.5) * 3.0), patina, shelter);
	vec2 dist = size * 0.5 - abs(uv) + (grit - 0.63) * 0.038;
	float rim = 1.0 - smoothstep(0.0, 0.065, min(dist.x, dist.y));
	vec2 layer = vec2(cut.x, cut.y + cut.x * (seed - 0.45) * 1.4);
	float grain = wet_noise(layer * vec2(3.5, 9.0) + patina * 4.0);
	float vein = 1.0 - smoothstep(0.016, 0.078, abs(grain + grit * 0.14 - 0.72));
	float film = smoothstep(0.47, 0.84, patina + 0.12 * rim + 0.24 * (grit - 0.5));
	vec3 surface = stone * (0.56 + 0.42 * grit + 0.21 * grain + 0.20 * patina + 0.16 * swept);
	surface *= mix(vec3(0.90, 0.99, 1.08), vec3(1.06, 1.02, 0.98), shelter) * (1.0 - 0.22 * rim);
	surface += vec3(0.056, 0.053, 0.045) * vein * smoothstep(0.35, 0.85, seed);
	surface = mix(surface, vec3(0.059, 0.092, 0.036), film * (1.0 - swept) * (0.55 + 0.35 * rim) * (1.0 - shelter));
	vec2 side = dist.x < dist.y ? x_axis * sign(uv.x) : z_axis * sign(uv.y);
	vec2 bevel = side * rim * 0.38 + vec2(grain - 0.5, grit - 0.5) * 0.115;
	normal = normalize(normal + mat3(view) * vec3(bevel.x, 0.0, bevel.y) * amount);
	stone = mix(stone, surface, amount);
	roughness = mix(roughness, 0.85 - 0.24 * swept + 0.13 * rim, amount);
}

#include "ground_surface.gdshaderinc"
