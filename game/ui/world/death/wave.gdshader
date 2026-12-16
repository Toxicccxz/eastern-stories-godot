shader_type canvas_item;

#include "res://ui/world/death/noise.gdshaderinc"

uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float sec = 0.0;

void fragment() {
	vec2 p = (UV - .5) * vec2(1.78, 1.);
	float r = length(p);
	float n = noise_at(p*5.)*.5 + noise_at(p*15.)*.27 + noise_at(p*32.)*.13
		+ noise_at(p*90.)*.07 + noise_at(p*320.)*.05;
	float wave = r - sec*.84;
	vec2 offset = normalize(p + .0001)*sin(wave*54.)*.023*exp(-abs(wave)*7.)*smoothstep(0.,.3,sec);
	vec3 live = texture(scene, SCREEN_UV + offset).rgb;
	float light = dot(live, vec3(.23,.67,.1));
	float edge = sec*1.1 - r + (n-.5)*.15;
	vec3 colour = mix(live, vec3(.31,.58,.78)*light, smoothstep(0.,.32,sec));
	colour += vec3(.2,.45,.55)*pow(max(0.,1.-abs(edge)*24.),3.);
	COLOR = vec4(mix(colour,vec3(.009,.022,.052),smoothstep(0.,.085,edge)),1.);
}
