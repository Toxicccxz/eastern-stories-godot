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

void fragment() {
	vec3 base = COLOR.rgb;
	float dry_roughness = 0.93;
#ifdef WORN_STONE
	{
		vec3 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec2 edge = stone_rect.zw - abs(at.xz - stone_rect.xy);
		float open = smoothstep(0.0, 4.0, min(edge.x, edge.y));
		// Outside the sunlit stretch only a floor that asks for it (`grain`) is dressed.
		float room = grain_at(at.xz) * (1.0 - open);
		float amount = stone_wear * open + room;
		if (amount > 0.0 && flag_size.y > 0.07 && flag_size.y < 0.11 && (mat3(INV_VIEW_MATRIX) * NORMAL).y > 0.8 && (room > 0.0 || paved_at(at.xz) > 0.7)) {
			dress_flag(base, NORMAL, dry_roughness, at, VIEW_MATRIX, amount, room / amount);
		}
	}
#endif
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
		SPECULAR = mix(0.5, 0.65, soaked * top);
		// The sky in the wet: a faint sheen on every wet stone, the pools holding more of it;
		// the rain on a pool makes its blocks of sky waver, each in its own time.
		vec3 above = sky * mix(sheen * (0.6 + 0.4 * grain), pool_sky, pool);
		above *= mix(1.0, 0.8 + 0.35 * sin(TIME * (3.0 + grain * 5.0) + grain * 50.0), pool);
		above *= min(1.0, mix(sheen_cap, sky_cap, pool) / max(max(above.r, above.g), max(above.b, 0.001)));
		EMISSION = above * soaked * top;
	}
}
