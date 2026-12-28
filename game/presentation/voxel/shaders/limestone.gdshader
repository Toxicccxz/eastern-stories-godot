shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "cloud_noise.gdshaderinc"
uniform float wet = 0.0;
uniform float earth_darken = 0.8;
uniform float bank_shine = 1.0;
varying vec2 rock;

void vertex() {
	rock = VERTEX.xz;
}

// Distance to the nearest joint in a band of fractured rock.
vec2 joint(vec2 p) {
	float first = 9.0;
	float second = 9.0;
	float grain = 0.0;
	for (int x=-1; x<=1; x++) {
		for (int y=-1; y<=1; y++) {
			vec2 offset = vec2(float(x),float(y));
			vec2 seed = speck(floor(p)+offset);
			vec2 d = offset+0.04+0.92*seed-fract(p);
			float r = dot(d,d);
			if (r<first) {
				second = first;
				first = r;
				grain = seed.x;
			} else {
				second = min(second,r);
			}
		}
	}
	return vec2(second-first,grain);
}

void fragment() {
	// The faces step with the loose chips. Keep the hairline joints
	// finer, so they run across a shelf without breaking into dots.
	vec2 block = (floor(rock * 16.0) + 0.5) / 16.0;
	vec2 p = vec2(dot(block,vec2(0.8,-0.6)),dot(block,vec2(0.6,0.8)));
	vec2 cut = vec2(dot(rock,vec2(0.8,-0.6)),dot(rock,vec2(0.6,0.8)));
	float cloud = fold(cut*1.3);
	float crumbs = fold(p*4.3);
	vec2 bed = cut*vec2(0.93,1.6)+0.31*cloud+0.04*crumbs;
	vec2 slab = joint(bed);
	float crack = 1.0-smoothstep(0.009,0.069,slab.x);
	float rim = 1.0-smoothstep(0.018,0.068,abs(slab.x-0.086));
	float layer = fold(p*vec2(1.5,5.1)+cloud*2.5);
	float calcite = 1.0-smoothstep(0.018,0.048,abs(layer*0.46+cloud+crumbs*0.08-0.85));
	float band = 0.6+0.46*slab.y+0.26*layer+0.18*crumbs+0.11*cloud;
	vec3 color = COLOR.rgb * band;
	color *= 1.0 + (0.17*rim - 0.43*crack)*(0.27+crumbs);
	color += vec3(0.055,0.058,0.066)*calcite*pow(crumbs,2.0);
	// Water lodged in fissures and worn hollows catches the moving lamp.
	float gloss = smoothstep(0.54,0.79,cloud*0.74+crumbs*0.29+crack*0.27+UV.x*0.15);
	ALBEDO = color * mix(1.0,earth_darken,wet) * (1.0-gloss*0.23);
	// A trace of moving light stays in damp joints and calcite veins.
	float sheen = mix(bank_shine, 1.0, max(calcite, crack) * 0.42);
	ROUGHNESS = mix(0.84,0.29,gloss*sheen);
	SPECULAR = 0.24 * sheen;
}
