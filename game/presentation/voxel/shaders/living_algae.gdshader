shader_type spatial;
render_mode cull_disabled, unshaded;

uniform vec4 root_hue : source_color;
uniform vec4 blade_hue : source_color;
uniform vec4 tip_hue : source_color;
uniform vec2 walker = vec2(9999.0);
varying float pulse;

void vertex() {
	vec2 place = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
	float proximity = 1.0 - smoothstep(1.1,4.1,distance(place,walker));
	float phase = dot(place,vec2(1.4,-0.75)) + UV.x * 0.28;
	float curl = sin(phase+TIME*1.58) + 0.25*cos(TIME*2.6-phase*2.1);
	VERTEX.xz += UV.y*UV.y * vec2(curl*0.053,0.04*cos(phase+TIME));
	pulse = 0.46 + 0.14*sin(phase*1.5 - TIME*1.37) + proximity * (0.8 + 0.19*curl);
}
void fragment() {
	vec3 dye = mix(root_hue.rgb,blade_hue.rgb,smoothstep(0.0,0.76,UV.y));
	float tip = smoothstep(0.64,0.95,UV.y);
	ALBEDO = mix(dye,tip_hue.rgb,tip) * (0.29 + pulse*(0.41+1.13*tip));
}
