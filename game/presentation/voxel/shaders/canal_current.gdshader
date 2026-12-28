shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// A small reach in open air between two bridges. Long ripples travel
// along the channel. Short facets reflect the high banks and sky.
uniform vec3 jade : source_color = vec3(0.02,0.18,0.15);
uniform vec2 extent;
uniform float rate;
uniform float water_shine = 1.0;
uniform float glint_light = 1.0;
uniform float offset;
uniform float clock;
uniform float touch = -20.0;
uniform vec4 air;
uniform vec2 travel;

void fragment() {
	vec2 here = (UV-0.5)*extent;
	vec2 p = floor(here*16.0)/16.0;
	float t = clock*rate;
	float stream = (p.x+offset)-t;
	float wave = sin(4.6*stream+6.0*p.y+sin(3.2*p.y+0.7*t))
		+ 0.54*sin(7.1*stream+18.0*p.y-1.37*t)
		+ 0.48*sin(p.x*1.97-13.5*p.y+1.17*t+travel.x*0.32);
	float chop = floor(wave*3.5)/3.5;
	vec2 edge = extent*0.5 - abs(here);
	float open = smoothstep(0.0,0.68,min(edge.x,edge.y));
	float light = clamp(0.45+0.23*chop,0.0,1.0);
	vec3 deep = jade*vec3(0.39,0.48,0.69);
	vec3 water = mix(deep,jade*vec3(1.8,1.45,1.26),light);
	float bank = step(edge.y,0.28+0.145*chop);
	float pier = step(edge.x,0.29+0.12*chop);
	water = mix(water,vec3(0.24,0.26,0.17),0.47*bank);
	water = mix(water,vec3(0.37,0.48,0.40),0.31*pier);
	float reflection = p.x + offset + chop*0.20;
	float window = 1.0-smoothstep(0.0,0.55,abs(mod(reflection+1.7,4.4)-2.2));
	float gold = window*step(0.48, wave)*smoothstep(0.08,0.5,edge.y);
	float sparkle = smoothstep(1.48,1.85,wave);
	float age = max(clock-touch,0.0);
	float ring = length(p-vec2(0.19*age,0.0))-age*0.92;
	float ripple = (1.0-smoothstep(0.02,0.059,min(abs(ring),abs(ring+0.16))))
		*(1.0-smoothstep(0.42,1.36,age));
	vec3 sky = mix(vec3(0.48,0.75,0.93),vec3(0.09,0.22,0.38),air.x);
	ALBEDO = water*(0.40+0.6*open);
	ROUGHNESS = mix(0.69, 0.23, water_shine);
	SPECULAR = 0.48 * water_shine * glint_light;
	NORMAL = normalize(NORMAL + VIEW*0.046*chop);
	// Dim sharp reflections without losing the ring where a wing touched down.
	EMISSION = (sky*(0.036+0.10*light+sparkle*0.68*water_shine*glint_light+ripple*0.81)
		+ vec3(1.0,0.52,0.14)*gold*(0.13+0.26*air.x)*water_shine*glint_light)*(0.38+open*0.62);
}
