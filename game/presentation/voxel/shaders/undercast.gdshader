shader_type spatial;
render_mode shadows_disabled, specular_disabled, fog_disabled;

// An opaque deck of clouds below the land. Long swells move the surface itself.
// The smaller lobes have their own relief, so moving through the sunlight gives
// them an ivory edge and a cool lee without a second shadow pass.
uniform vec3 hollow : source_color;
uniform vec3 flank : source_color;
uniform vec3 crown : source_color;
uniform vec3 rim : source_color;
uniform vec2 travel;
uniform float clock;
uniform vec4 air;
varying vec2 place;
varying float swell;

#include "cloud_noise.gdshaderinc"

// Overlapping round crowns of unequal size, softly joined at their bases.
float lobes(vec2 p) {
	vec2 cell = floor(p);
	vec2 within = fract(p) - 0.5;
	float top = -1.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 step_to = vec2(float(i), float(j));
			vec2 variation = speck(cell + step_to) - 0.5;
			vec2 d = within - step_to - 0.69 * variation;
			float h = 0.79 + 0.43 * variation.y - dot(d,d) * 1.44;
			float join = max(0.20 - abs(top - h), 0.0);
			top = max(top,h) + join*join*1.25;
		}
	}
	return top;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz - travel * 0.47;
	swell = fold(place * vec2(0.083,0.12) + vec2(2.7,clock * 0.012));
	VERTEX.y += (swell - 0.5) * 0.84;
}

void fragment() {
	// Rotate each successive octave so neither camera angle lines up with it.
	mat2 turn = mat2(vec2(0.8,0.6),vec2(-0.6,0.8));
	float t = clock*0.037;
	vec2 p = (turn * place) * vec2(0.205,0.26);
	vec2 shear = vec2(fold(p * 0.87 - t), fold(turn*p + t + 7.1));
	p += (shear - 0.5) * 0.77;
	vec2 eddies = vec2(fold(turn*p * 3.51 + t), fold(p * 6.37 - t));
	p += (eddies - 0.5) * 0.12;
	float billow = lobes(p);
	float spray = lobes(turn * p * 2.75 - vec2(t,0.5*t));
	float curl = fold(p * 6.2 + 0.4*spray + t);
	float velvet = fold(turn*p * 12.7 - t + curl * 0.68);
	float fibre = fold(p * vec2(8.2,29.0) + 1.33*curl + velvet*0.46 - t);
	float body = 0.53*swell + 0.26*billow + 0.10*spray + 0.07*curl + 0.04*velvet;
	float cloud = smoothstep(0.27,0.77,body);
	float crest = smoothstep(0.38,0.74,body) * (0.55 + 0.45*billow);
	// Directional relief from the slope of the low frequencies. Keep the fine
	// fibres in the tint alone so they never glitter as the camera follows.
	float height = 0.64*billow + 0.24*spray + 0.12*shear.x;
	vec2 gradient = vec2(dFdx(height) / length(dFdx(place)), dFdy(height) / length(dFdy(place)));
	float sun = smoothstep(-0.28,0.51,dot(gradient, vec2(0.54,0.84)));
	float edge = sun * smoothstep(0.31,0.54,body) * (1.0 - smoothstep(0.54,0.73,body));
	// Broken filaments of sunlight on the rim of the upper bank.
	float lip = 0.64*billow + 0.22*spray + 0.09*curl + 0.05*fibre;
	float gold = edge * (1.0 - smoothstep(0.004,0.045,abs(lip-0.57)));
	float shine = 0.90 * crest + 0.42 * cloud * sun + 0.09*(velvet-0.5);
	vec3 tint = mix(hollow,flank,cloud);
	tint = mix(tint,crown,clamp(shine,0.0,1.0));
	tint = mix(tint,rim,(edge*0.35 + gold*0.51)*(1.0-air.z));
	ALBEDO = tint * (0.78 + velvet*0.18 + fibre*0.15);
	EMISSION = tint * (0.10 + 0.15 * edge + 0.27 * gold) * (1.0 - 0.93 * air.x);
}
