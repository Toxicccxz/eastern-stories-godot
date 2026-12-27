shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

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

#include "room_floor.gdshaderinc"

void fragment() {
	bool aged = room_bounds.z > 0.0;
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
	ALBEDO = tone*(0.87+chafe+thread*0.24) + (aged ? vec3(0.013,0.0095,0.0075) : vec3(0.031,0.019,0.012))*smoothstep(0.16,0.36,chafe);
	if (aged) {
		// The wool is sun-bleached, the warp broken where people cross the runner.
		vec2 texel=floor(ft*42.)/42.;
		float old=fleck(texel*.82)*.45+fleck(texel*2.57)*.25+fleck(texel*6.8)*.19+fleck(texel*16.4)*.11;
		float hair=hash(floor(p*vec2(27.,49.)));
		float seam=1.-smoothstep(.03,.26,inset);
		float road= k<2.5?1.-smoothstep(.09,.69,abs(p.y)+.42*(old-.5)):1.-smoothstep(.1,1.9,abs(p.x)+.9*(old-.5));
		float worn=smoothstep(.61,.81,old+road*.175+seam*.085+.16*(hair-.5));
		float tea=1.-smoothstep(.254,.396,old+.048*(hair-.5));
		worn*=room_wear;
		vec3 nap=mix(ALBEDO,vec3(.238,.160,.096)*(0.74+thread*.33),worn*.46);
		nap*=1.0-.155*tea*room_wear-.19*seam;
		nap*=.90+.22*hair+.175*(old-.5)*room_wear;
		// Keep the eight petals on the central carpet. Thread each medallion with a fine faded gold stitch.
		if (k>2.5){
			vec2 z=p/k;
			float rr=length(z);
			float aa=atan(z.y,z.x+0.0001);
			float corolla=rr-.021*cos(aa*8.+3.14159);
			float tiny = band(corolla-.147,.0022,blur/k);
			float turns = band(rr-.077-.006*cos(aa*16.),.0022,blur/k);
			float dot_ring = band(rr-.253-.044*cos(aa*8.),.0029,blur/k)*smoothstep(.04,.85,cos(aa*96.));
			float stitch = (tiny+turns+dot_ring)*.35;
			nap=mix(nap,silk,stitch*(.72+.26*hair)*(1.-worn));
		}
		if(k<2.5){
			// Worn warp at the centre. Preserve the original waves beside the gold selvedge.
			float dust=smoothstep(.21,.93,road*(.68+old*.53+hair*.12));
			nap=mix(nap,vec3(.205,.19,.128)*(.9+.25*(old-.5)),dust*.36*room_wear);
		}
		ALBEDO=nap;
		ALBEDO *= contact_shade(ft);
	}
	ROUGHNESS = 0.94;
}
