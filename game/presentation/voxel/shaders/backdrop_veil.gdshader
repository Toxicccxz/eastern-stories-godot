shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// 战斗观感 A (DECISIONS「战斗观感 A」): a show fought where it stands. One pass over the screen,
// after the map's see-through things, that reads each pixel's place in the world from the depth:
//  - the veil: the map dims away from the show's middle (nothing round the fighters, more the
//    further out on the ground, a share more in the screen's corners). It lays a dark colour over
//    the picture and copies nothing, so rain, water and smoke show through it as they are.
//  - the ring: one brush stroke on the ground round the fighters — it lands thick, runs thinner
//    and drier, and stops short of where it began; drawn along its length by `ring_drawn`. Flung
//    drops at its start, a ripple going out (`ring_wave`), a flare (`ring_glow`), and what the
//    stroke blew outward (`specks`: leaves, dust, chips). It lies on whatever is near the ground
//    there (uneven slabs, ruts), not on what stands taller.
//  - the rim: a thin light edge round what stands within `rim_half` of the middle in the show's
//    own frame (the fighters), where its outline meets the map or one of them stands before
//    another, so they read clear of the dimmed map.
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
// The show's middle on the ground (world), and its turn (the stroke starts on the show's left).
uniform vec3 centre = vec3(0.0);
uniform float turn = 0.0;
// The veil: none within `inner` of the middle, full beyond `outer` (units on the ground).
uniform float inner = 3.0;
uniform float outer = 10.0;
// 战斗观感 B: a blow's moment — the veil drawn in to the ring's own edge (0: where it stands; 1: all
// but the ground the fighters stand on goes dark).
uniform float draw_in : hint_range(0.0, 1.0) = 0.0;
uniform vec3 veil_colour : source_color = vec3(0.05, 0.05, 0.06);
uniform float veil_strength : hint_range(0.0, 1.0) = 0.35;
uniform float corners : hint_range(0.0, 1.0) = 0.3;
// The ring (0 radius: none).
uniform float ring_radius = 0.0;
uniform float ring_width = 0.2;
uniform float ring_gap = 0.5;
uniform float ring_drawn : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ring_colour : source_color = vec4(0.04, 0.04, 0.05, 0.86);
uniform vec3 ring_glow_colour : source_color = vec3(1.0, 0.8, 0.5);
uniform float ring_glow : hint_range(0.0, 1.0) = 0.0;
uniform float ring_wave : hint_range(0.0, 1.0) = 0.0;
uniform float ring_seed = 0.0;
// The ink cut into squares this wide on the ground (0: a smooth stroke).
uniform float grain = 0.0;
// How much of the stroke is ink (1) and how much only what it blew away (0).
uniform float ink : hint_range(0.0, 1.0) = 1.0;
uniform vec4 speck_colour : source_color = vec4(0.5, 0.4, 0.2, 0.9);
uniform float specks : hint_range(0.0, 1.0) = 0.0;
// The rim: its colour (alpha 0: none), its width in pixels of a 1080-line picture, and how far
// from the middle, across and deep in the show's frame, what stands takes it (0: none).
uniform vec4 rim_colour : source_color = vec4(1.0, 0.94, 0.8, 0.0);
uniform float rim_px = 2.0;
uniform vec2 rim_half = vec2(0.0);
// How much nearer the eye what stands beside has to be (units): above 0, no edge is drawn across
// one and the same thing where it leaves the space the rim is for (0: it is).
uniform float rim_apart = 0.0;
// What stands: between these heights over the middle's (the grass and a low stone do not).
const float RIM_FROM = 0.45;
const float RIM_TO = 2.7;
// One before another takes the rim when this much nearer the eye.
const float RIM_STEP = 0.35;
// How far over and under the middle's height the ring still lies on things.
const float REACH_UP = 0.24;
const float REACH_DOWN = 0.4;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float standing(vec3 world) {
	float rise = world.y - centre.y;
	vec2 p = world.xz - centre.xz;
	p = abs(vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn)));
	return (p.x < rim_half.x && p.y < rim_half.y && rise > RIM_FROM && rise < RIM_TO) ? 1.0 : 0.0;
}

void vertex() {
	// A quad over the whole screen, whatever the camera.
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).x;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	view.xyz /= view.w;
	vec3 world = (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).xyz;
	vec2 ground = world.xz - centre.xz;
	float away = length(ground);

	// The veil.
	float far = smoothstep(mix(inner, inner * 0.8, draw_in), mix(outer, inner + 0.5, draw_in), away);
	float corner = corners * smoothstep(0.42, 0.9, length(SCREEN_UV - vec2(0.5)) * 1.25);
	float veil = (1.0 - (1.0 - far) * (1.0 - corner)) * veil_strength * amount;

	// The ring.
	float mark = 0.0;
	float dust = 0.0;
	float lit = 0.0;
	float rise = world.y - centre.y;
	if (ring_radius > 0.0 && rise < REACH_UP && rise > -REACH_DOWN && away < ring_radius * 2.4) {
		vec2 p = ground;
		if (grain > 0.0) {
			p = (floor(p / grain) + 0.5) * grain;
		}
		// The show's own frame: its left at angle 0, the stroke running round by the far side.
		float c = cos(turn);
		float s = sin(turn);
		p = vec2(p.x * c - p.y * s, p.x * s + p.y * c);
		float r = length(p);
		float along = fract(atan(-p.y, -p.x) / TAU + 1.0);
		float reach = 1.0 - ring_gap / TAU;
		float t = along / reach;
		// The stroke's track: a little uneven, and closing in so its end lies inside its start.
		float track = ring_radius * (1.0 + 0.035 * (noise(vec2(along * 5.0, ring_seed)) - 0.5) - 0.05 * t);
		// Its width: the brush lands heavy, lifts, presses again, and runs out.
		float press = 0.62 + 0.5 * exp(-t * 9.0) + 0.3 * noise(vec2(along * 9.0, ring_seed + 3.7)) - 0.35 * smoothstep(0.55, 1.0, t);
		float half_width = ring_width * 0.5 * max(press, 0.12);
		float edge = max(grain * 0.5, 0.02);
		float body = 1.0 - smoothstep(half_width - edge, half_width, abs(r - track));
		// Drawn so far (the brush's tip a taper), and never past the stroke's end.
		float tip = ring_drawn * 1.04;
		body *= (1.0 - smoothstep(tip - 0.04, tip, t)) * step(t, 1.0) * (1.0 - smoothstep(0.93, 1.0, t) * 0.8);
		// The dry brush: toward the end the hairs part and the ground shows between them.
		float dry = smoothstep(0.4, 1.0, t);
		float hair = noise(vec2((r - track) / ring_width * 9.0 + ring_seed, along * 34.0));
		body *= mix(1.0, smoothstep(0.25, 0.6, hair + 0.35 * (1.0 - dry)), dry);
		mark = body * ink;
		// The dab where the brush landed, and the drops it flung.
		if (ring_drawn > 0.0) {
			vec2 start = vec2(-ring_radius, 0.0);
			float dab = 1.0 - smoothstep(ring_width * 0.62, ring_width * 0.8, length(p - start));
			mark = max(mark, dab * ink);
			for (int drop = 0; drop < 7; drop++) {
				float k = float(drop);
				vec2 at = start + vec2(-0.15 - 0.55 * hash(vec2(k, ring_seed)), 0.3 - 1.5 * hash(vec2(ring_seed, k + 9.0)));
				float size = ring_width * (0.1 + 0.32 * hash(vec2(k + 4.0, ring_seed)));
				mark = max(mark, (1.0 - smoothstep(size * 0.7, size, length(p - at))) * ink * step(0.12 + 0.05 * k, ring_drawn));
			}
		}
		// What the stroke blew outward: scattered bits in a band outside it, denser near it.
		if (specks > 0.0) {
			float cell_size = max(grain, 0.11);
			vec2 cell = floor(ground / cell_size);
			float band = smoothstep(track - ring_width, track + ring_width * 0.6, r) * (1.0 - smoothstep(track + 0.3, track + 2.1, r));
			float there = step(1.0 - specks * 0.42 * band, hash(cell + ring_seed));
			vec2 within = fract(ground / cell_size) - 0.5;
			float bit = grain > 0.0 ? 1.0 : 1.0 - smoothstep(0.25, 0.42, length(within));
			dust = there * bit * (1.0 - smoothstep(tip - 0.02, tip + 0.06, t * 0.96)) * speck_colour.a * (0.55 + 0.45 * hash(cell * 1.7));
		}
		// A ripple going out from the stroke, thinner as it goes.
		if (ring_wave > 0.0) {
			float front = ring_radius * (1.0 + 0.55 * ring_wave);
			float ripple = 1.0 - smoothstep(0.0, ring_width * (0.5 + ring_wave), abs(r - front));
			mark = max(mark, ripple * (1.0 - ring_wave) * 0.55 * step(0.001, ring_drawn));
		}
		lit = ring_glow * body;
	}

	// The rim: this pixel lies beside something standing that it is not part of (or is behind).
	float rim = 0.0;
	if (rim_half.x > 0.0 && rim_colour.a > 0.0) {
		float here = standing(world);
		vec2 px = vec2(rim_px * VIEWPORT_SIZE.y / 1080.0) / VIEWPORT_SIZE;
		vec2 around[4] = vec2[4](vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0));
		for (int side = 0; side < 4; side++) {
			vec2 uv = SCREEN_UV + around[side] * px;
			vec4 beside = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, texture(depth_texture, uv).x, 1.0);
			beside.xyz /= beside.w;
			vec3 there = (INV_VIEW_MATRIX * vec4(beside.xyz, 1.0)).xyz;
			if (standing(there) > 0.5 && ((here < 0.5 && (rim_apart <= 0.0 || beside.z > view.z + rim_apart)) || beside.z > view.z + RIM_STEP)) {
				rim = 1.0;
			}
		}
	}

	vec3 stroke = mix(ring_colour.rgb, ring_glow_colour, clamp(lit, 0.0, 1.0));
	float stroke_alpha = mark * ring_colour.a * amount;
	float dust_alpha = dust * (1.0 - mark) * amount;
	// The veil under the specks under the stroke.
	vec3 colour = veil_colour;
	float alpha = veil;
	float over = dust_alpha;
	colour = (speck_colour.rgb * over + colour * alpha * (1.0 - over)) / max(over + alpha * (1.0 - over), 0.0001);
	alpha = over + alpha * (1.0 - over);
	over = stroke_alpha;
	colour = (stroke * over + colour * alpha * (1.0 - over)) / max(over + alpha * (1.0 - over), 0.0001);
	alpha = over + alpha * (1.0 - over);
	over = rim * rim_colour.a * amount;
	colour = (rim_colour.rgb * over + colour * alpha * (1.0 - over)) / max(over + alpha * (1.0 - over), 0.0001);
	alpha = over + alpha * (1.0 - over);
	ALBEDO = colour;
	ALPHA = alpha;
}
