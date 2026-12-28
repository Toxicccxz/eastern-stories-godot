shader_type spatial;
#include "contact.gdshaderinc"

uniform float wet = 0.0;
uniform float earth_darken = 0.8;

// All patches share map coordinates, including those split at a light boundary.
varying vec2 soil;
void vertex() {
	soil = VERTEX.xz;
}

vec2 grain(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031,0.1030,0.0973));
	q += dot(q,q.yzx + 33.33);
	return fract((q.xx + q.yz)*q.zy);
}

float stain(vec2 p) {
	vec2 f = fract(p);
	vec2 a = floor(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(grain(a).x,grain(a+vec2(1,0)).x,f.x),
		mix(grain(a+vec2(0,1)).x,grain(a+vec2(1)).x,f.x),f.y);
}

// The nearest pair of clay plates. Only the old channel exposes this layer.
vec2 plates(vec2 p) {
	vec2 nearest = vec2(9.0);
	float hue = 0.0;
	for (int y=-1; y<=1; y++) {
		for (int x=-1; x<=1; x++) {
			vec2 offset = vec2(float(x),float(y));
			vec2 seed = grain(floor(p)+offset);
			vec2 d = offset + 0.1 + seed*0.8 - fract(p);
			float r = dot(d,d);
			if (r < nearest.x) {
				hue = seed.x;
				nearest = vec2(r,nearest.x);
			} else {
				nearest.y = min(nearest.y,r);
			}
		}
	}
	return vec2(nearest.y-nearest.x,hue);
}

void fragment() {
	// A bank of windblown silt lies in short shelves. Sample the cuts at
	// the grain of the loose chips, but keep the broad tint of each bank.
	vec2 p = (floor(soil * 8.0) + 0.5) / 8.0;
	float bank = stain(p * 1.12);
	float dust = stain(p * 3.2);
	float drift = stain(p * vec2(1.3,5.0) + bank * 1.7);
	float wear = smoothstep(0.01,1.0,UV.x + (dust-0.5)*0.33);
	float sand = smoothstep(0.07,0.55,UV.y + (bank-0.5)*0.25 + (dust-0.5)*0.15);
	float relief = floor((0.64 + 0.44*bank + 0.14*dust + 0.15*drift)*12.0 + 0.5)/12.0;
	vec3 ground = COLOR.rgb * mix(relief,1.27,wear*0.76);
	if (UV.y > 0.0) {
		// Dried plates break in smaller steps across the stream bed.
		vec2 fine = (floor(soil * 16.0) + 0.5) / 16.0;
		vec2 cell = plates(fine*vec2(2.0,1.45)+0.13*dust);
		float gap = 1.0-smoothstep(0.008,0.10,cell.x);
		vec3 clay = mix(vec3(0.52,0.34,0.19),vec3(0.72,0.54,0.33),cell.y);
		clay *= (0.87+0.26*dust)*(1.0-gap*(0.18+0.33*bank));
		ground = mix(ground,clay,sand*0.91);
	}
	ALBEDO = ground * mix(1.0, earth_darken, wet);
	ROUGHNESS = 0.98 - wear*0.28;
	SPECULAR = 0.16;
	// Follow the existing silt shelves, worn tracks and dry stream bed.
	// Hold dust near the furniture and let the rain wash the open path.
	if (map_style != 0) {
		float use = finish_wear(district_at(soil, 1.6));
		float shade = finish_contact(soil);
		float earth = (1.0 - wet) * (1.0 - sand) * use;
		ALBEDO *= 1.0 - shade * 0.18 - earth * (0.11 * dust + 0.08 * drift) * (1.0 - wear);
		ROUGHNESS = max(ROUGHNESS, 0.91);
		SPECULAR = 0.08;
	}
}
