shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "cloud_noise.gdshaderinc"

uniform vec3 water : source_color;
uniform vec3 lip : source_color;
uniform vec2 walker = vec2(9999.0);
// Seconds since the same drop seen falling overhead hit this pool.
uniform float impact = 5.0;
varying vec2 place;
varying vec2 local;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
	local = VERTEX.xz;
}

void fragment() {
	vec2 p = (UV-0.5)*2.0;
	float grit = fold(place*16.5);
	float rock = fold(place*4.5);
	float r = length(p) + 0.28*(rock-0.5) + 0.09*(grit-0.5);
	if (r > 0.85) {
		discard;
	}
	// Arcs of reflected light. The front advances at the same speed in
	// every direction, regardless of the outline and width of the pool.
	float radius = length(local);
	float arrival = 0.89*impact-radius;
	float train = smoothstep(-0.05,0.01,arrival)*(1.0-smoothstep(0.0,0.53,arrival));
	float wave = train*sin(arrival*34.0)*(1.0-smoothstep(0.22,1.42,impact));
	float splash = (1.0-smoothstep(0.0,0.13,impact))*(1.0-smoothstep(0.01,0.15,radius));
	float step_dist = distance(walker,place);
	float displacement = (1.0-smoothstep(0.16,0.57,step_dist))*sin(32.0*step_dist-TIME*7.5);
	float current = fold(place*vec2(5.0,15.0) + 0.16*TIME + rock + 0.3*wave);
	float reflected = smoothstep(0.72,0.98,current);
	float crescent = max(0.0,wave) * (0.3+0.7*grit) + 0.25*max(0.0,displacement);
	float shelf = smoothstep(0.67,0.82,r);
	vec3 pool = water * (0.36 + rock*0.39 + 0.33*grit + 0.26*wave);
	vec3 sky = vec3(0.22,0.7,0.78);
	ALBEDO = mix(pool + sky*reflected*0.26,lip*(0.5+0.8*grit),shelf);
	EMISSION = sky*(0.025+0.53*crescent+splash+0.12*reflected)*(1.0-shelf);
	ROUGHNESS = mix(0.22,0.83,shelf);
	SPECULAR = 0.39;
}
