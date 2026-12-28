shader_type spatial;
render_mode depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "cloud_noise.gdshaderinc"

uniform vec3 deep_ice : source_color;
uniform vec3 clear_ice : source_color;
uniform vec3 frost : source_color;
uniform float bank_shine = 1.0;

// The gap between the two nearest inclusions narrows to zero along
// a fracture. Bend the fault lines through uneven layers of clear ice.
float fault(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float first = 8.0;
	float second = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 block = vec2(float(x), float(y));
			vec2 d = block + 0.1 + 0.8 * speck(cell + block) - f;
			float r = dot(d, d);
			second = min(second, max(first, r));
			first = min(first, r);
		}
	}
	return second - first;
}

void fragment() {
	// The strata stay put as the light moves. A few long milk-white
	// streaks cross the blue and green depths at a shallower angle.
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	vec2 p = turn * UV;
	float depth = fold(p * vec2(0.18, 0.29));
	float mist = fold(UV * vec2(0.41, 0.84) + depth * 1.8);
	float silk = fold(p * vec2(0.66, 3.1) + mist * 2.2);
	float clear = smoothstep(0.17, 0.74, depth * 0.55 + mist * 0.33 + silk * 0.12);
	vec3 ice = mix(deep_ice, clear_ice, clear);
	vec2 grain = speck(floor((turn * p) * 23.0));
	float detail = 1.0 - smoothstep(0.035, 0.11, fwidth(p.x) + fwidth(p.y));
	float vein = fault(p * vec2(0.22, 0.31) + vec2(mist, silk) * vec2(0.16, 0.034));
	float fissure = 1.0 - smoothstep(0.0, 0.016 + min(fwidth(vein), 0.024), vein);
	float lip = 1.0 - smoothstep(0.0, 0.085, vein);
	float split = smoothstep(0.28, 0.70, mist + 0.17 * (silk - 0.5));
	ice *= 1.0 - 0.31 * lip * split;

	// Fine rime grows most thickly along banks. Taper the small
	// splinters and pinpricks away in the distant atlas view.
	float rim = COLOR.r * (0.36 + 0.64 * mist);
	float comb = fold((turn * p) * vec2(2.7, 12.0) + silk * 1.5);
	float hairs = 1.0 - smoothstep(0.01, 0.084, abs(silk + comb * 0.14 - 0.68));
	float rime = smoothstep(0.53, 0.92, mist * 0.48 + silk * 0.28 + rim * 0.63 +
			0.24 * mix(0.5, comb, detail));
	float white = 0.52 * rime + 0.15 * rim + 0.42 * split * fissure;
	white += detail * (0.09 * hairs * (0.5 + lip) + 0.075 * grain.x * (lip + rime));
	ice = mix(ice, frost, min(white, 0.81));

	// The vault transmits the lake's slowly wavering light. Only these
	// ripples move, the hairlines and the facets catching them are fixed.
	vec2 wave = sin(p * vec2(2.3, 3.4) + vec2(0.41, -0.28) * TIME + mist * 3.0);
	float crest = abs(wave.x + wave.y + 0.41 * sin(p.y + 1.9 * p.x - TIME * 0.35));
	float light_band = 1.0 - smoothstep(0.0, 0.38, crest);
	float spark = smoothstep(0.986, 1.0, grain.y) * detail * (0.2 + light_band) * (rime + silk);
	vec2 tilt = vec2(silk, mist) - 0.5 + (grain - 0.5) * detail * 0.32;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(tilt.x, 0.0, tilt.y) * 0.13);
	ALBEDO = ice;
	// Mute the broad reflection. Light passing through the lake and the
	// fine, white fractures still read through the ice.
	ROUGHNESS = mix(0.53, 0.29, bank_shine) + rime * 0.35 + 0.12 * silk;
	SPECULAR = 0.38 * bank_shine;
	EMISSION = clear_ice * (0.075 + light_band * (0.025 + 0.09 * depth)) +
			frost * (0.34 * spark * bank_shine + 0.07 * split * fissure);
}
