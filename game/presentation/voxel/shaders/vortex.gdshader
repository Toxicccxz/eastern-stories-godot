shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// x selects stone, vapour or a fleck. y offsets each arc in the same wind.
uniform float clock;
uniform vec4 air;
uniform float speed = 1.4;
varying vec2 kind;
varying float strength;

void vertex() {
	kind = UV2;
	strength = 1.0;
	float phase = kind.y;
	if (kind.x > 1.5) {
		float life = fract(clock*(0.23+0.052*sin(phase)) + phase);
		float theta = -life*speed*4.7;
		VERTEX.xz = mat2(vec2(cos(theta),sin(theta)),vec2(-sin(theta),cos(theta)))*VERTEX.xz;
		VERTEX.xz *= 0.85 + 0.84*life*life;
		VERTEX.y += 0.13 + 4.3*life;
		strength = sin(3.14159*life);
	} else if (kind.x > 0.5) {
		float t = clock*1.6 + phase;
		VERTEX.y += 0.09*sin(t + UV.x*4.0);
		VERTEX.xz *= 0.98+0.066*cos(t);
		strength = 0.75+0.25*sin(t);
	}
}

void fragment() {
	float cross_section = 1.0-abs(UV.y*2.0-1.0);
	vec3 tint = COLOR.rgb;
	if (kind.x < 0.5) {
		ALBEDO = tint * (0.82-0.51*air.x);
		ALPHA = (0.62+0.25*cross_section)*(1.0-0.095*kind.y);
	} else if (kind.x < 1.5) {
		float edge = sin(UV.x*3.14159);
		float accent = smoothstep(0.53,0.97,cross_section);
		ALBEDO = mix(tint,vec3(1.36,1.45,1.48),accent*0.89)*(1.0-0.25*air.x);
		ALPHA = (0.26+0.55*accent)*strength*edge;
	} else {
		ALBEDO = tint*1.55;
		ALPHA = strength;
	}
}
