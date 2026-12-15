// The including shader supplies under_depth and under_colour from the
// opaque pass. One ray per wet fragment. No second camera or actor copies.
// At the fixed orthographic angle the reflected ray runs straight up the
// picture. Its depth varies linearly, even when looking from the other side.
float view_z(vec2 uv, mat4 inverse_projection) {
	float raw = textureLod(under_depth, uv, 0.0).x;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	raw = raw * 2.0 - 1.0;
#endif
	return inverse_projection[2].z * raw + inverse_projection[3].z;
}

vec4 planar_reflection(vec2 uv, float surface_z, mat4 view, mat4 inverse_view,
		mat4 projection, mat4 inverse_projection, int samples, float pace) {
	vec3 ray = mat3(view) * reflect(-inverse_view[2].xyz, vec3(0.0, 1.0, 0.0));
	float stride = ray.y * projection[1].y * 0.5;
	float previous = 0.0;
	float shine = 0.0;
	vec3 reflected = vec3(0.0);
	for (int i = 0; i < samples; i++) {
		float along = 0.15 + float(i) * (0.104 + 0.006 * float(i)) * pace;
		vec2 next = uv + vec2(0.0, along * stride);
		if (next.y < 0.0 || next.y > 1.0) {
			break;
		}
		float gap = view_z(next, inverse_projection) - surface_z - ray.z * along;
		if (gap > 0.0) {
			// Refine the crossing. Reject any closer foreground silhouette
			// where there is no corresponding surface along this ray.
			float low = previous;
			for (int j = 0; j < 4; j++) {
				float mid = (low + along) * 0.5;
				vec2 probe = uv + vec2(0.0, mid * stride);
				float z = view_z(probe, inverse_projection) - surface_z - ray.z * mid;
				if (z > 0.0) {
					along = mid;
					next = probe;
					gap = z;
				} else {
					low = mid;
				}
			}
			shine = (1.0 - smoothstep(0.42, 1.15, gap)) * (1.0 - smoothstep(6.0, 9.0, along));
			reflected = textureLod(under_colour, next, 0.0).rgb;
			break;
		}
		previous = along;
	}
	return vec4(min(reflected, vec3(1.45)), shine);
}
