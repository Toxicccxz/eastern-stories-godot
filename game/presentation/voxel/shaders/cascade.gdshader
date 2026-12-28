shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;

// A tier of the falls. Dimensions are local to the lip so the same current
// reads in reverse when looking out of a cave, or across a very long drop.
uniform vec4 water : source_color;
uniform vec4 shade : source_color;
uniform vec4 backlight : source_color = vec4(0.0);
uniform float water_shine = 1.0;
uniform float glint_light = 1.0;
uniform float opacity = 0.92;
uniform float speed = 3.0;
uniform float drop;
uniform float reach;
uniform float above_pool;
varying vec2 sheet;

void vertex() {
	sheet = vec2(VERTEX.x, 0.5 * drop - VERTEX.y);
	float t = clamp(sheet.y / drop, 0.0, 1.0);
	float arc = 4.0 * t * (1.0 - t);
	float fold = sin(sheet.x * 14.0 + above_pool + t * 1.7);
	VERTEX.z += reach * sqrt(t) + arc * (0.09 * fold + 0.04 * sin(TIME * 2.0 - t * 6.0));
	if (above_pool == 0.0) {
		float curl = 1.0 - smoothstep(0.0, 0.42, drop - sheet.y);
		VERTEX.z += curl * (0.16 + 0.09 * sin(12.0 * sheet.x + TIME * 4.0));
	}
	VERTEX.x += arc * (0.07 * sin(t * 4.0 + above_pool + TIME) - 0.12 * sheet.x);
}

float hash(vec2 p) {
	vec3 k = fract(p.xyx * vec3(0.1031, 0.1137, 0.0973));
	k += dot(k, k.yzx + 19.19);
	return fract((k.x + k.y) * k.z);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

// Neighbouring strands run at different rates. Interpolate across them
// after advection, so a moving fold doesn't abruptly switch clocks.
float strand(float column, float flight) {
	float rate = 0.74 + 0.33 * hash(vec2(column, 1.0));
	float at = (flight - TIME * speed * rate) * 1.8;
	vec2 p = vec2(column, floor(at));
	return mix(hash(p), hash(p + vec2(0.0, 1.0)), smoothstep(0.0, 1.0, fract(at)));
}

void fragment() {
	float y = max(sheet.y, 0.0);
	float remaining = max(drop - y, 0.0);
	// Use flight time for the texture coordinate: the threads stretch and
	// pick up speed as they fall. Each rock starts a new set of currents.
	float flight = sqrt(1.0 + 2.0 * y) - 1.0;
	float x = sheet.x + 1.73 * above_pool;
	float wave = noise2d(vec2(x * 3.2, flight * 0.65 - TIME * 0.7));
	float stream = x + 0.12 * wave + 0.05 * sin(1.9 * flight + TIME * 0.85 + x * 5.0);
	float body = noise2d(vec2(stream * 5.0, (flight - TIME * speed * 0.64) * 1.1));
	float column = floor(stream * 18.0);
	float streak = mix(strand(column, flight), strand(column + 1.0, flight),
			smoothstep(0.24, 0.76, fract(stream * 18.0)));
	float white = smoothstep(0.24, 0.80, body * 0.56 + streak * 0.44);
	float impact = 1.0 - smoothstep(0.0, 0.12 + wave * 0.65, min(remaining, y));
	float froth = mix(white, 1.0, impact * smoothstep(0.03, 0.32, abs(UV.x - 0.5) + 0.12 * wave));
	float edge = min(UV.x, 1.0 - UV.x) * 2.0;
	float cover = smoothstep(0.0, 0.24, edge + 0.25 * (streak - 0.55));
	// Narrow slivers of warm light show through the thinner strands at the foot.
	vec2 gap = vec2((sheet.x + 0.10 - 0.15 * wave) * 2.5, (remaining + above_pool - 1.45) * 0.83);
	float lamp = max(0.0, 1.0 - dot(gap, gap)) * (1.0 - froth);
	ALBEDO = mix(shade.rgb * vec3(0.46, 0.69, 0.73), water.rgb, 0.15 + 0.85 * froth);
	EMISSION = water.rgb * (0.04 + froth * 0.16) + backlight.rgb * (2.4 * lamp * water_shine);
	ROUGHNESS = mix(0.71, 0.34, water_shine);
	SPECULAR = 0.5 * water_shine * glint_light;
	ALPHA = opacity * cover * (0.42 + 0.58 * froth);
}
