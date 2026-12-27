// DECISIONS「夜色与雨后」 (VoxelWetGround): the map's ground, the same boxes and colours as the plain
// pooled material while dry (`wet` 0), and wet while it rains — paved ground darker, glossy
// under the lamps and giving back a little of the sky; earth and grass only darker. With
// `mirror`, pools gather where the ground lies low and hold more of the sky. The warm streaks
// of the lamps and windows are laid over it (wet_streak).
// Soaked paving: the share of its colour left (earth: its own), its roughness; a pool's.
uniform float darken = 0.72;
uniform float earth_darken = 0.8;
uniform float gloss = 0.32;
uniform float pool_gloss = 0.07;
// The sky, and how much of it wet paving gives back everywhere (a faint sheen) and a pool
// does; the most each may give: by night the sky is dark and neither is reached, by day they
// keep the wet ground from going pale (a pale patch on the ground reads as snow).
uniform vec3 sky : source_color = vec3(0.0);
uniform float sheen = 0.9;
uniform float pool_sky = 2.0;
uniform float sheen_cap = 0.05;
uniform float sky_cap = 0.13;

#define GROUND_SURFACE
#include "room_floor.gdshaderinc"

// A swept stone road can cross dusty ground. Reuse the rain mask so the
// transition follows the laid stones, including the frayed edges of paths.
uniform float paving_wear = -1.0;

// Fix dust and worn paths to the very same stones as the rain, even when the camera turns.
vec3 aged_ground(vec3 base, vec2 place, float shelter) {
	float deposits = room_wear;
	if (paving_wear >= 0.0) {
		deposits = mix(room_wear, paving_wear, paved_at(place));
	}
	vec2 p = floor(place * 51.0) / 51.0;
	float dust = wet_noise(p * 0.54) * 0.37 + wet_noise(p * 2.46) * 0.27
			+ wet_noise(p * 6.4) * 0.23 + wet_noise(p * 19.0) * 0.13;
	float fleck = wet_noise(p * 16.0) * 0.42 + wet_noise(p * 4.3) * 0.36 + wet_noise(p * 32.0) * 0.22;
	float grit = wet_hash(floor(p * 68.0));
	// Dust gathers where sweeping misses the foot of a wall or a bench.
	float tea = smoothstep(0.535, 0.76, dust + 0.043 * (grit - 0.5) + 0.18 * shelter);
	float track = (1.0 - shelter) * (1.0 - smoothstep(0.335, 0.447, dust + fleck * 0.06));
	float patina = smoothstep(0.592, 0.62, dust * 0.74 + fleck * 0.26);
	float glint = smoothstep(0.814, 0.887, fleck + 0.075 * (grit - 0.5));
	float luminance = dot(base, vec3(0.31, 0.6, 0.09));
	vec3 clay = mix(base, luminance * vec3(1.05, 0.95, 0.85), 0.22);
	clay *= 1.028 - deposits * (0.24 * tea + 0.09 * patina) + 0.3 * (fleck - 0.5) + 0.112 * (grit - 0.5);
	return clay + deposits * (vec3(0.044, 0.032, 0.022) * track + vec3(0.068, 0.06, 0.039) * glint);
}

void fragment() {
	vec3 base = COLOR.rgb;
	float dry_roughness = 0.93;
#ifdef WORN_STONE
	{
		vec3 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec2 edge = stone_rect.zw - abs(at.xz - stone_rect.xy);
		float amount = stone_wear * smoothstep(0.0, 4.0, min(edge.x, edge.y));
		if (amount > 0.0 && flag_size.y > 0.07 && flag_size.y < 0.11 && (mat3(INV_VIEW_MATRIX) * NORMAL).y > 0.8 && paved_at(at.xz) > 0.7) {
			dress_flag(base, NORMAL, dry_roughness, at, VIEW_MATRIX, amount);
		}
	}
#endif
	if (wash) {
		vec2 place = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
		float shelter = 0.0;
		if (room_bounds.z > 0.0 && all(lessThanEqual(abs(place - room_bounds.xy), room_bounds.zw))) {
			shelter = floor_shade(place);
		}
		base = aged_ground(base, place, shelter) * contact_tint(shelter);
		dry_roughness = max(0.93, dry_roughness);
		SPECULAR = 0.08;
	}
	ALBEDO = base;
	ROUGHNESS = dry_roughness;
	if (wet > 0.001) {
		// The place in the world from the fragment: a vertex function of its own would take the
		// ground off the renderer's shared shadow pass, and its shadows would no longer be the
		// plain material's to the pixel.
		vec3 world_vertex = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float top = smoothstep(0.6, 0.9, normal.y);
		float stone = paved_at(world_vertex.xz);
		vec2 block = wet_block(world_vertex.xz);
		float grain = wet_hash(block);
		float soaked = wet * stone;
		float pool = top * pool_at(block, stone);
		vec3 damp = base * mix(1.0, darken, soaked) * mix(1.0, earth_darken, wet * (1.0 - stone));
		ALBEDO = mix(damp, damp * 0.5, pool);
		ROUGHNESS = mix(dry_roughness, mix(gloss + grain * 0.12, pool_gloss, pool), soaked * top);
		SPECULAR = mix(wash ? 0.08 : 0.5, 0.65, soaked * top);
		// The sky in the wet: a faint sheen on every wet stone, the pools holding more of it;
		// the rain on a pool makes its blocks of sky waver, each in its own time.
		vec3 above = sky * mix(sheen * (0.6 + 0.4 * grain), pool_sky, pool);
		above *= mix(1.0, 0.8 + 0.35 * sin(TIME * (3.0 + grain * 5.0) + grain * 50.0), pool);
		above *= min(1.0, mix(sheen_cap, sky_cap, pool) / max(max(above.r, above.g), max(above.b, 0.001)));
		EMISSION = above * soaked * top;
	}
}
