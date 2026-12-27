shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

#include "contact.gdshaderinc"

uniform float interior_wear = -1.0;
uniform bool interior_clear = false;
uniform vec3 wool : source_color;
uniform vec3 silk : source_color;
uniform vec3 sprig : source_color;
uniform vec2 span;
uniform int design;

// The dye follows the nap. The weft and the finer inlay fade at a distance.
float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.0973, 0.1099));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float fleck(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0 - 2.0*f);
	return mix(mix(hash(i), hash(i+vec2(1,0)), f.x),
		mix(hash(i+vec2(0,1)), hash(i+vec2(1)), f.x), f.y);
}

float band(float d, float half_width, float blur) {
	return 1.0 - smoothstep(half_width-blur, half_width+blur, abs(d));
}

void fragment() {
	vec2 p = (UV-0.5)*span;
	vec2 edge = span*0.5 - abs(p);
	float inset = min(edge.x, edge.y);
	float foot = max(fwidth(p.x), fwidth(p.y));
	float blur = max(0.009, foot*0.52);
	float k = min(span.x, span.y);
	float pitch = min(k*0.145,0.58);
	float along = edge.x > edge.y ? p.x : p.y;
	float cut = inset / pitch;
	float width = blur/pitch;
	float stripe = band(cut-0.11,0.042,width)+band(cut-0.96,0.036,width);
	float step_in = abs(fract(along/pitch+0.5)-0.5) + abs(cut-0.53);
	float knot = band(step_in-0.29,0.076,width);
	vec3 tone = mix(wool*0.64,wool,smoothstep(0.91,1.04,cut));
	tone = mix(tone,silk,clamp(stripe*0.72+knot*0.58+band(step_in,0.083,width)*0.55,0.0,1.0));

	// Opposing scallops, sprigs or eight folded petals, in broken rows.
	float repeat_size = min(1.31,k*0.35);
	vec2 tile = p/repeat_size;
	tile.x += 0.5*mod(floor(tile.y+0.5),2.0);
	vec2 uv = fract(tile+0.5)-0.5;
	float print_mask;
	if (design == 2) {
		float fan = length(vec2(uv.x, max(0.0,uv.y+0.19)));
		print_mask = band(abs(fan-0.32)-0.096,0.028,blur/repeat_size)*smoothstep(-0.24,-0.12,uv.y);
	} else if (design == 1) {
		print_mask = band(length(vec2(uv.x+uv.y,(uv.x-uv.y)*0.4))-0.18,0.035,blur/repeat_size);
	} else {
		float petal = cos(atan(uv.y,uv.x+0.0001)*8.0);
		print_mask = band(length(uv)-0.23-0.042*petal,0.033,blur/repeat_size);
	}
	tone = mix(tone,sprig,print_mask*0.44*smoothstep(1.12,1.33,cut));
	if (k>2.5) {
		vec2 rose = abs(p)/k;
		float r = length(rose);
		float a = atan(rose.y,rose.x+0.0001);
		float bloom = r-0.044*cos(8.0*a);
		float crest = band(bloom-0.244,0.007,blur/k)+band(bloom-0.205,0.006,blur/k);
		crest += band(r-0.107-0.044*cos(8.0*a),0.01,blur/k)+band(r-0.035,0.012,blur/k);
		tone = mix(tone,silk,clamp(crest*0.55,0.0,0.9));
	}
	float chafe = fleck(p*1.84)*0.24 + fleck(p*7.0)*0.12;
	float thread = (hash(floor(p*vec2(23,46)))-0.5)*(1.0-smoothstep(0.025,0.07,foot));
	ALBEDO = tone*(0.87+chafe+thread*0.24) + vec3(0.031,0.019,0.012)*smoothstep(0.16,0.36,chafe);
	ROUGHNESS = 0.94;
	if (interior_wear >= 0.0) {
		vec2 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
		float shelter = finish_contact(at);
		ALBEDO *= 1.0 - shelter * (0.22 + 0.23 * interior_wear);
		if (!interior_clear && interior_wear > 0.0) {
			float dust = fleck(floor(at * 33.0) / 11.0) * 0.36 + fleck(at * 0.89) * 0.64;
			float abrasion = smoothstep(0.49, 0.80, dust + 0.11 * thread + 0.07 * shelter);
			vec3 faded = ALBEDO * vec3(0.71, 0.73, 0.77) + vec3(0.025, 0.019, 0.013);
			ALBEDO = mix(ALBEDO, faded, abrasion * interior_wear);
		}
		ROUGHNESS = 0.96;
		SPECULAR = 0.06;
	}
}
