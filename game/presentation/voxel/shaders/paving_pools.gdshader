shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled;
#include "wet_ground.gdshaderinc"

uniform sampler2D street : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float falling = 0.0;

// Individual impacts disturb the reflected scene only while drops fall.
vec2 ripple(vec2 p) {
	vec2 cell = floor(p);
	float seed = wet_hash(cell);
	vec2 off = fract(p) - 0.3 - 0.4 * vec2(seed, wet_hash(cell + 19.0));
	float age = fract(TIME * (0.65 + seed * 0.4) + seed * 13.0);
	float ring = length(off) - age * 0.30;
	float wave = (1.0 - smoothstep(0.0, 0.063, abs(ring))) * (1.0 - age);
	return off * wave * 58.0;
}

// At the fixed orthographic angle the reflected ray runs straight up the
// picture. Its depth varies linearly, even when looking from the other side.
float view_z(vec2 uv, mat4 inverse_projection) {
	float raw = textureLod(depth, uv, 0.0).x;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	raw = raw * 2.0 - 1.0;
#endif
	return inverse_projection[2].z * raw + inverse_projection[3].z;
}

void fragment() {
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float edge = max(abs(UV.x - 0.5), abs(UV.y - 0.5));
	float stone = smoothstep(0.55, 0.95, paved_at(p.xz));
	float grain = wet_noise(p.xz * 21.0);
	// A shallow film around the deepest pools can still mirror a passerby
	// after the warm streaks have started to dry away.
	float hollow = wet_noise(p.xz * vec2(0.38, 0.54)) * 0.64 +
		wet_noise(p.xz * 0.88) * 0.22 + wet_noise(p.xz * 3.3) * 0.09 + grain * 0.05;
	float pool = smoothstep(0.50, 0.61, hollow - 0.20 * (1.0 - wet));
	float amount = stone * pool * wet * (1.0 - smoothstep(0.31, 0.50, edge));
	if (amount < 0.01) {
		discard;
	}
	vec3 ray = mat3(VIEW_MATRIX) * reflect(-INV_VIEW_MATRIX[2].xyz, vec3(0.0, 1.0, 0.0));
	vec2 noise = vec2(wet_noise(p.xz * 12.0), grain) - 0.5;
	vec2 disturbance = noise * vec2(1.8, 2.7);
	if (falling > 0.001) {
		vec2 wave = ripple(p.xz * 1.16);
		disturbance += falling * (mat3(VIEW_MATRIX) * vec3(wave.x, 0.0, wave.y)).xy;
	}
	vec2 uv = SCREEN_UV + disturbance / VIEWPORT_SIZE;
	float stride = ray.y * PROJECTION_MATRIX[1].y * 0.5;
	float previous = 0.0;
	float shine = 0.0;
	vec3 reflected = vec3(0.0);
	for (int i = 0; i < 32; i++) {
		float along = 0.15 + float(i) * (0.104 + 0.006 * float(i));
		vec2 next = uv + vec2(0.0, along * stride);
		if (next.y < 0.0 || next.y > 1.0) {
			break;
		}
		float gap = view_z(next, INV_PROJECTION_MATRIX) - VERTEX.z - ray.z * along;
		if (gap > 0.0) {
			// Refine the crossing. Reject any closer foreground silhouette
			// where there is no corresponding surface along this ray.
			float low = previous;
			for (int j = 0; j < 4; j++) {
				float mid = (low + along) * 0.5;
				vec2 probe = uv + vec2(0.0, mid * stride);
				float z = view_z(probe, INV_PROJECTION_MATRIX) - VERTEX.z - ray.z * mid;
				if (z > 0.0) {
					along = mid;
					next = probe;
					gap = z;
				} else {
					low = mid;
				}
			}
			shine = (1.0 - smoothstep(0.42, 1.15, gap)) * (1.0 - smoothstep(6.0, 9.0, along));
			reflected = textureLod(street, next, 0.0).rgb;
			break;
		}
		previous = along;
	}
	ALBEDO = min(reflected, vec3(1.45));
	ALPHA = 0.74 * amount * shine;
}
