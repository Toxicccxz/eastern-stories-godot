shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled;
#include "res://presentation/title/breeze/panorama.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform float horizon;
varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// The distant palace, lanterns and paving meet in the same light.
	// Fetch eye distance so even the tops of tall poles keep their scale.
	float z = textureLod(depth_texture, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2.0 - 1.0;
#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float depth = -view.z / view.w;
	vec2 uv = panorama_uv(pos);
	// Align the painted gate's foot (y = 0.61) with the end of the
	// physical street, without lifting the moon out of the frame.
	float sill = 0.5 + eye.y * focal_length / horizon;
	uv.y += (0.61 - sill) * smoothstep(0.24, sill, uv.y);
	ALBEDO = texture(painting, uv).rgb;
	// The painted shop fronts stand nearer than the gate. Bring their
	// thresholds down to the street on the far sides, outside the stalls.
	float flanks = smoothstep(0.12, 0.5, abs(uv.x - 0.5));
	ALPHA = smoothstep(28.0, horizon, depth * (1.0 + 1.55 * flanks));
}
