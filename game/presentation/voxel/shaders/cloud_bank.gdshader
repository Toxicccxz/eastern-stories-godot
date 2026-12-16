shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

// An undercast seen from above. World-space ridges roll under the silhouettes
// without sliding when the camera follows the player. This layer is opaque:
// no void floor, land rim or distant horizon should show through a cloud bank.
uniform vec3 shade : source_color;
uniform vec3 light : source_color;
uniform vec2 travel;
uniform float speed;
uniform float clock;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash(vec2 cell) {
	vec3 q = fract(cell.xyx * vec3(0.1031,0.1030,0.0973));
	q += dot(q, q.zxy + 33.33);
	return fract((q.x + q.y) * q.z);
}

float vapour(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(hash(cell), hash(cell + vec2(1.,0.)), f.x),
		mix(hash(cell + vec2(0.,1.)), hash(cell + 1.), f.x), f.y);
}

void fragment() {
	vec2 p = floor(world * 14.) / 14.;
	vec2 flow = p - travel * speed;
	// Turn the octaves in different directions. A single axis lines up
	// with the tiles at one of the two isometric angles.
	mat2 spin = mat2(vec2(0.8,0.6),vec2(-0.6,0.8));
	float t = clock * 0.047;
	vec2 q = flow * vec2(0.21,0.24);
	vec2 bend = vec2(vapour(q * 0.64 + t), vapour(q * 0.87 - t + 12.)) - 0.5;
	q += 1.23 * bend;
	float deep = vapour(spin*q * 0.42 + 17.);
	float b = vapour(q + vec2(t, 3.));
	float c = vapour(spin*q * 2.03 - vec2(t, b));
	float d = vapour(q * 4.77 + 1.4 * c);
	float e = vapour(spin*q * 10.18 - 1.2 * d);
	float n = 0.28 * b + 0.23 * c + 0.15 * d + 0.09 * e + 0.25 * deep;
	float haze = smoothstep(0.21, 0.84, n);
	float rim = smoothstep(0.65,0.95,c) * (0.2 + 0.75*d);
	float lightness = 0.6 * haze * haze + 0.23 * rim;
	lightness = mix(lightness, floor(lightness * 28.) / 28., 0.43);
	ALBEDO = mix(shade, light, lightness);
}
