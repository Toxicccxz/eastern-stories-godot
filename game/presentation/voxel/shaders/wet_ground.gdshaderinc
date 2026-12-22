// DECISIONS「夜色与雨后」 (VoxelWetGround): what the wet ground and the streaks lights leave on it share —
// how wet the ground is, which of it is paved, and where the pools lie.
uniform float wet = 0.0;
// 1: pools gather on the paving (the trial's third look).
uniform float mirror = 0.0;
// The paved map, a texel a cell (red: 1 paving .. 0 earth and grass; green: the grain of a
// sheltered stone floor, `grain_at`), and the map's place: its north-west corner (x, z) and one
// over its size.
uniform sampler2D paved : filter_linear, repeat_disable, hint_default_black;
uniform vec4 paved_rect = vec4(0.0, 0.0, 1.0, 1.0);
// Where pools begin on their noise once soaked (lower: more of them) and how broad they lie.
uniform float pool_level = 0.6;
uniform float pool_scale = 0.42;

float wet_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float wet_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(wet_hash(i), wet_hash(i + vec2(1.0, 0.0)), f.x), mix(wet_hash(i + vec2(0.0, 1.0)), wet_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// The picture's own grain: blocks an eighth of a unit across, not a smooth film.
vec2 wet_block(vec2 at) {
	return floor(at * 8.0) / 8.0;
}

// How much of the ground at `at` (world x, z) is paving.
float paved_at(vec2 at) {
	return texture(paved, (at - paved_rect.xy) * paved_rect.zw).r;
}

// How strongly the stone laid at `at` shows its grain under a roof (a ground style's `grain`).
// Read cell by cell: blended, the stones along a wall would lose theirs.
float grain_at(vec2 at) {
	ivec2 cells = textureSize(paved, 0);
	ivec2 cell = ivec2(floor((at - paved_rect.xy) * paved_rect.zw * vec2(cells)));
	return texelFetch(paved, clamp(cell, ivec2(0), cells - 1), 0).g;
}

// How much of a pool lies on the paving at `block` (wet_block()): where the low noise says the
// ground dips, spreading as it gets wetter and shrinking as it dries.
float pool_at(vec2 block, float stone) {
	float low = wet_noise(block * pool_scale) * 0.65 + wet_noise(block * pool_scale * 2.7 + 11.0) * 0.35;
	return mirror * stone * smoothstep(0.0, 0.07, low - mix(1.0, pool_level, wet));
}
