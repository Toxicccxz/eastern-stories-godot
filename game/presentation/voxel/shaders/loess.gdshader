shader_type spatial;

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
	vec2 p = soil;
	float bank = stain(p*1.74);
	float dust = stain(p*6.8);
	float drift = stain(p*vec2(2.2,13.0)+bank*1.7);
	float grit = grain(floor(p*33.0)).x;
	float wear = smoothstep(0.01,1.0,UV.x + (dust-0.5)*0.33);
	float sand = smoothstep(0.07,0.55,UV.y + (bank-0.5)*0.25 + (dust-0.5)*0.15);
	float relief = 0.60+0.38*bank+0.21*dust+0.17*drift;
	vec3 ground = COLOR.rgb * (mix(relief,1.27,wear*0.76) + (grit-0.5)*0.19);
	if (UV.y > 0.0) {
		vec2 cell = plates(p*vec2(2.7,2.1)+0.13*dust);
		float gap = 1.0-smoothstep(0.008,0.072,cell.x);
		vec3 clay = mix(vec3(0.52,0.34,0.19),vec3(0.72,0.54,0.33),cell.y);
		clay *= (0.75+0.36*dust+0.16*grit)*(1.0-gap*(0.26+0.44*bank));
		ground = mix(ground,clay,sand*0.91);
	}
	ALBEDO = ground * mix(1.0, earth_darken, wet);
	ROUGHNESS = 0.98 - wear*0.28;
	SPECULAR = 0.16;
}
