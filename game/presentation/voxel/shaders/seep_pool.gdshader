shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "cloud_noise.gdshaderinc"

uniform vec3 water : source_color;
uniform vec3 lip : source_color;
uniform vec2 walker = vec2(9999.0);
// Seconds since the same drop seen falling overhead hit this pool.
uniform float impact = 5.0;
varying vec2 half_size;
varying vec2 local;

void vertex() {
	// Match the grid of the wet stones, including the broken banks.
	half_size = abs(VERTEX.xz);
	local = VERTEX.xz;
}

void fragment() {
	vec2 cell = floor(local*8.0+0.5)*0.125;
	vec2 world = (MODEL_MATRIX * vec4(cell.x,0.0,cell.y,1.0)).xz;
	vec2 bank = cell / max(half_size,vec2(0.001));
	float rock = fold(world*2.1);
	float grit = speck(world*8.0).x;
	float r = length(bank) + 0.51*(rock-0.5) + 0.17*(grit-0.5);
	if (r > 0.84) {
		discard;
	}
	float shelf = smoothstep(0.55,0.81,r);
	float radius = length(cell);
	float arrival = 0.89*impact-radius;
	float wave = (1.0-smoothstep(0.02,0.11,abs(arrival)))*(1.0-smoothstep(0.26,1.4,impact));
	float step_dist = distance(walker,world);
	float stir = (1.0-smoothstep(0.13,0.53,step_dist))*sin(23.0*step_dist-TIME*6.0);
	float streak = step(0.84,grit)*step(0.37,rock);
	vec3 bed = mix(water*(0.44+0.33*rock+0.26*grit),lip*(0.73+0.66*grit),shelf);
	ALBEDO = bed + vec3(0.09,0.15,0.16)*(streak*0.24+wave*(0.29+0.61*grit)+0.25*stir)*(1.0-shelf);
	ROUGHNESS = mix(0.38,0.79,shelf);
	SPECULAR = 0.22;
}
