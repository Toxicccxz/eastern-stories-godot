shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Draw immediately after the opaque world. The engine's camera blur would blur
// the nameplates too, using the depth of the floor or wall behind their letters.
uniform sampler2D picture : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform float focus_depth;
uniform float amount : hint_range(0.0, 1.0);
// Distances along the camera axis, in world units from the focus plane.
const float SHARP = 1.85;
const float SOFT = 6.35;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float defocus(vec2 uv, mat4 inv) {
	float z = textureLod(depth_texture, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2.0 - 1.0;
#endif
	// Orthographic view depth is linear. Keep the player and nearby objects sharp.
	return focus_depth + inv[2].z * z + inv[3].z;
}

void fragment() {
	float delta = defocus(SCREEN_UV, INV_PROJECTION_MATRIX);
	float far_blur = smoothstep(SHARP, SOFT, -delta);
	float near_blur = smoothstep(SHARP, SOFT, delta);
	// Let a defocused foreground silhouette soften over the surface behind it.
	// Distant objects must never spill onto a sharp figure.
	vec2 d = vec2(0.003 * amount * VIEWPORT_SIZE.y) / VIEWPORT_SIZE;
	float nearby = 0.0;
	for (int i = 0; i < 6; i++) {
		float angle = float(i) * TAU / 6.0;
		vec2 uv = SCREEN_UV + vec2(cos(angle), sin(angle)) * d;
		nearby += smoothstep(SHARP, SOFT, defocus(uv, INV_PROJECTION_MATRIX));
	}
	float blur = max(far_blur, mix(near_blur, nearby / 6.0, 0.65)) * amount;
	if (blur < 0.001) {
		discard;
	}
	float lod = log2(1.0 + blur * 7.0 * VIEWPORT_SIZE.y / 900.0);
	ALBEDO = textureLod(picture, SCREEN_UV, lod).rgb;
	ALPHA = 1.0;
}
