shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "cloud_noise.gdshaderinc"
uniform float wet = 0.0;
uniform float earth_darken = 0.8;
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
	vec2 p = vec2(dot(rock,vec2(0.8,-0.6)),dot(rock,vec2(0.6,0.8)));
	float cloud = fold(p*1.3);
	float crumbs = fold(p*6.9);
	vec2 bed = p*vec2(1.08,1.8)+0.35*cloud+0.095*crumbs;
	vec2 slab = joint(bed);
	float crack = 1.0-smoothstep(0.009,0.066,slab.x);
	float rim = 1.0-smoothstep(0.018,0.074,abs(slab.x-0.083));
	float grit = speck(floor(p*31.0)).x;
	float layer = fold(p*vec2(2.7,11.2)+cloud*3.2);
	float calcite = 1.0-smoothstep(0.018,0.048,abs(layer*0.46+cloud+crumbs*0.08-0.85));
	float band = 0.55+0.48*slab.y+0.31*layer+0.23*crumbs+0.11*grit;
	vec3 color = COLOR.rgb * band;
	color *= 1.0 + (0.21*rim - 0.49*crack)*(0.27+crumbs);
	color += vec3(0.088,0.093,0.106)*calcite*pow(crumbs,2.0);
	// Water lodged in fissures and worn hollows catches the moving lamp.
	float gloss = smoothstep(0.54,0.79,cloud*0.74+crumbs*0.29+crack*0.27+UV.x*0.15);
	ALBEDO = color * mix(1.0,earth_darken,wet) * (1.0-gloss*0.23);
	ROUGHNESS = mix(0.84,0.29,gloss);
	SPECULAR = 0.24;
}
