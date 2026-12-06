// 地图外面 (DECISIONS「地图外面」): what both layers of VoxelOutside share — the noise, the map's
// footprint as a distance field (one texel a patch of the landmass: 0 on it, 1 at `reach`
// patches away), and how much daylight the sky's own colour says there is.
uniform vec3 sky : source_color = vec3(0.61, 0.71, 0.67);
// How far the wind has carried the mist since the map was entered (units).
uniform vec2 drift = vec2(0.0);
uniform sampler2D footprint : filter_linear, repeat_disable;
uniform vec2 footprint_origin = vec2(0.0);
uniform vec2 footprint_size = vec2(1.0);
uniform float reach = 16.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float sum = 0.0;
	float gain = 0.5;
	for (int i = 0; i < 4; i++) {
		sum += value_noise(p) * gain;
		p = p * 2.03 + vec2(17.1, 9.7);
		gain *= 0.5;
	}
	return sum / 0.9375;
}

// How far `place` (world x, z) lies from the map's ground, in units (0 on it, `reach` far off).
float off_map(vec2 place) {
	vec2 uv = (place - footprint_origin) / footprint_size;
	return texture(footprint, clamp(uv, vec2(0.002), vec2(0.998))).r * reach;
}

// The game's blocks, not a gradient: a place snapped to cells of `cell` units.
vec2 blocks(vec2 place, float cell) {
	return (floor(place / cell) + 0.5) * cell;
}

// 1 under a clear day's sky, falling toward 0 as the sky darkens (night, a cave's black).
float daylight() {
	return sqrt(clamp(dot(sky, vec3(0.299, 0.587, 0.114)) / 0.40, 0.0, 1.0));
}

// Mist and cloud: the sky's own colour a little lifted. (The picture is tone-mapped after this:
// a little over the sky already reads as white, so nothing here is mixed with white.)
vec3 mist_colour(float light) {
	return mix(sky * 1.6 + vec3(0.008, 0.010, 0.016), sky * 1.20 + vec3(0.02), light);
}
