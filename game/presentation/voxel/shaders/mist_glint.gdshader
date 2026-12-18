shader_type spatial;
render_mode shadows_disabled, unshaded, depth_draw_never;

uniform float clock;
uniform vec2 travel;
uniform vec4 air;
uniform vec3 reflection : source_color;
varying float gleam;

void vertex() {
	float phase = INSTANCE_CUSTOM.x;
	float wave = sin(clock*1.7+phase+travel.x*0.45);
	float gap = smoothstep(-0.45,0.88,sin(clock*0.56+INSTANCE_CUSTOM.y));
	gleam = gap*smoothstep(-0.66,0.95,wave);
	VERTEX.x *= 0.44+0.56*gleam;
	VERTEX.z += 0.024*wave;
}
void fragment() {
	ALBEDO = mix(reflection,vec3(0.29,0.53,0.78),air.x);
	ALPHA = gleam*(0.84-0.52*air.x)*(1.0-air.z*0.90);
}
