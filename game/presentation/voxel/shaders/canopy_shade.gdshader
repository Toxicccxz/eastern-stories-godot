shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "canopy.gdshaderinc"

uniform vec3 shade : source_color;
uniform float cover;

void fragment() {
	// The distant mountains write no depth and receive no local shade.
	if (wash && textureLod(depth_texture, SCREEN_UV, 0.0).r < 0.001) {
		discard;
	}
	vec3 hit = hit_point(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec2 p = hit.xz - hit.y * slope;
	float gap = 0.0;
	for (int i = 0; i < count; i++) {
		vec4 o = openings[i];
		gap = max(gap, o.w * (1.0 - smoothstep(0.12, 1.3, length(p - o.xy) / o.z)));
	}
	float leaf = spray(p);
	float open = smoothstep(0.38, 0.92, gap * 0.55 + leaf * 0.85);
	float edge = smoothstep(0.30, 0.68, length(SCREEN_UV - 0.5));
	float sun = (1.0 - 0.78 * night) * (1.0 - 0.83 * cloud);
	vec3 tint = mix(shade, vec3(1.48, 1.38, 1.07), open * sun);
	tint = mix(tint, vec3(0.79, 0.98, 1.15), night * 0.9);
	// Short-range contact shadows where two surfaces meet.
	float shade_near = 0.0;
	float z = eye_depth(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec2 scale = vec2(PROJECTION_MATRIX[0].x, PROJECTION_MATRIX[1].y) * 0.5;
	for (int i = 0; i < 5; i++) {
		float angle = float(i) * 2.40;
		vec2 d = vec2(cos(angle), sin(angle)) * scale * (0.13 + 0.096 * float(i));
		vec2 step_z = vec2(eye_depth(SCREEN_UV + d, INV_PROJECTION_MATRIX), eye_depth(SCREEN_UV - d, INV_PROJECTION_MATRIX)) - z;
		shade_near += smoothstep(0.06, 0.43, step_z.x + step_z.y) * (1.0 - smoothstep(0.6, 1.6, max(step_z.x, step_z.y)));
	}
	ALBEDO = mix(vec3(1.0), tint, cover) * (1.0 - edge * 0.23) * (1.0 - shade_near * 0.084);
	ALPHA = 1.0;
}
