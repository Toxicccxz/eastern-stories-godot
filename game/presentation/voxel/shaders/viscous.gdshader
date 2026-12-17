shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "cloud_noise.gdshaderinc"

uniform vec3 tint : source_color;
uniform vec2 walker = vec2(9999.0);
varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
	float d = distance(place,walker);
	float press = 1.0-smoothstep(0.08,0.34,d);
	float heave = 1.0-smoothstep(0.0,0.23,abs(d-0.35));
	float give = 1.0-smoothstep(0.86,1.0,UV.x);
	VERTEX.y *= 1.0-0.61*press;
	VERTEX.y += 0.048*give*heave + UV.y*0.075*heave;
}

void fragment() {
	vec2 delta = place-walker;
	float d = length(delta);
	float push = 1.0-smoothstep(0.0,0.2,abs(d-0.34));
	// Swirls of opaque matter underneath a glossy, slowly shifting film.
	float cloud = fold(place*3.2);
	float vein = fold(place*vec2(4.1,9.6) + 1.7*cloud + TIME*0.057);
	float edge = smoothstep(0.88,1.0,UV.x);
	float lip = 1.0-smoothstep(0.0,0.13,abs(UV.x-0.84));
	vec3 body = tint*(0.43+0.67*cloud+0.39*vein+0.24*lip);
	body *= 1.0-0.65*edge;

	// Small pockets of gas swell, split and leave a short-lived rim.
	vec2 grid = mat2(vec2(2.1,1.4),vec2(-1.4,2.1))*place;
	vec2 seed = speck(floor(grid));
	vec2 p = fract(grid)-0.5 + (seed-0.5)*0.43;
	float age = fract(seed.x*12.0 + TIME*(0.13+0.18*seed.y));
	float inflate = smoothstep(0.28,0.82,age);
	float burst = smoothstep(0.82,0.86,age);
	float r = (0.08+0.12*seed.x)*inflate + burst*0.055;
	float aa = clamp(0.5*fwidth(grid.x),0.02,0.085);
	float alive = (1.0-smoothstep(0.86,0.99,age))*inflate;
	alive *= (1.0-smoothstep(0.68,0.92,UV.x))*(1.0-UV.y);
	float cap = alive*(1.0-burst)*(1.0-smoothstep(r-aa,r+aa,length(p)));
	float rim = alive*(1.0-smoothstep(0.0,0.036+aa,abs(length(p)-r)));
	float gleam = cap*(1.0-smoothstep(0.0,0.057+aa,length(p+vec2(0.48,0.28)*r)));
	vec2 tilt = (vec2(vein,cloud)-0.5)*0.27 + p*cap*5.3;
	tilt += delta*push*clamp((d-0.34)*11.0,-1.0,1.0);
	NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(tilt.x,0.0,tilt.y));
	ALBEDO = body*(1.0-0.49*cap+0.29*rim);
	ROUGHNESS = 0.21+vein*0.12+edge*0.23;
	SPECULAR = 0.48;
	float sheen = smoothstep(0.54,0.82,vein)*(lip+push+UV.y);
	EMISSION = body*(0.09+0.13*cloud) + vec3(0.93,0.94,0.78)*(0.12*sheen+0.41*gleam+0.053*rim);
}
