shader_type spatial;
render_mode blend_mix, depth_draw_never;

uniform vec4 foam : source_color;
uniform vec4 mist : source_color;
uniform float opacity = 0.92;
varying vec4 spray;
varying vec3 puff;

// Every chip of foam follows its own short arc. The larger, heavier tufts
// roll out along the surface and the finer droplets leap clear of it.
void vertex() {
	float lift = INSTANCE_CUSTOM.y;
	if (INSTANCE_CUSTOM.w == 0.0) {
		// Wisps drift just above the water and dissolve as they spread.
		float t = fract(TIME * (0.52 + lift * 0.43) + INSTANCE_CUSTOM.x);
		puff = VERTEX;
		VERTEX *= vec3(1.6, 0.86, 1.1) * (0.12 + t * 0.14);
		VERTEX.y += t * (0.54 + 0.58 * lift);
		VERTEX.z += t * (0.2 + INSTANCE_CUSTOM.z * 0.52);
		spray = vec4(mist.rgb, 0.11 * 4.0 * t * (1.0 - t));
	} else {
		float peak = 0.06 + 0.62 * lift * lift;
		float t = fract(TIME / sqrt(0.8 * peak) + INSTANCE_CUSTOM.x);
		float height = 4.0 * t * (1.0 - t);
		float size = (0.078 + 0.06 * INSTANCE_CUSTOM.z) * (1.0 - 0.72 * lift);
		puff = vec3(0.0);
		VERTEX *= vec3(1.25, 0.8 + lift, 1.0) * size * smoothstep(0.0, 0.55, height);
		VERTEX.y += peak * height;
		VERTEX.z += t * INSTANCE_CUSTOM.w;
		spray = vec4(foam.rgb, 0.66 + 0.34 * INSTANCE_CUSTOM.z);
	}
}

void fragment() {
	ALBEDO = spray.rgb;
	EMISSION = spray.rgb * 0.18;
	ALPHA = opacity * spray.a * (1.0 - smoothstep(0.25, 0.55, dot(puff, puff)));
	ROUGHNESS = 0.44;
}
