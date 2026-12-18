shader_type spatial;
render_mode shadows_disabled, specular_disabled;

// A continuous cloud floor, below both the edge of the land and the mist
// within each gorge. Wind carries the banks past the fixed stone spires.
uniform vec3 hollow : source_color;
uniform vec3 flank : source_color;
uniform vec3 crest : source_color;
uniform vec3 glint : source_color;
uniform vec2 travel;
uniform float clock;
uniform vec4 air;
varying vec2 place;

#include "cloud_noise.gdshaderinc"

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

void fragment() {
	// Broad ledges and little rags peeling off the leading edge. Keep the
	// sampling grid in world space so it never swims with the camera.
	vec2 step_size = vec2(0.30,0.17);
	vec2 p = (floor(place/step_size)+0.5)*step_size;
	vec2 tide = (p-travel*0.38)*vec2(0.103,0.157);
	float shelf = fold(tide);
	float wisp = fold((p-travel*0.66)*vec2(0.26,0.68));
	float eddies = fold(tide*8.5+clock*0.024);
	float height = 0.58*shelf+0.27*wisp+0.15*eddies;
	float body = smoothstep(0.27,0.72,height+air.y*0.09);
	float tiers = mix(body,floor(body*7.0)/7.0,0.52);
	vec3 bank = mix(hollow,flank,smoothstep(0.0,0.55,tiers));
	bank = mix(bank,crest,smoothstep(0.42,1.0,tiers));
	// Only glimpses of reflected sun in the low gaps, broken into short,
	// offset facets. Most of the water stays lost below the cloud.
	vec2 ripple = floor(place*vec2(2.6,11.0));
	float wave = sin(ripple.x*0.57+ripple.y*1.15+clock*1.7+travel.x*0.6);
	float opening = 1.0-smoothstep(0.15,0.38,body);
	float glimmer = opening*smoothstep(0.82,1.0,wave)*step(0.88,speck(ripple).y);
	vec3 light = mix(glint,vec3(0.35,0.70,0.97),air.x);
	ALBEDO = bank*(0.91+0.18*wisp);
	EMISSION = bank*0.10*(1.0-0.91*air.x)+light*glimmer*(0.49-air.x*0.38)*(1.0-0.78*air.z);
}
