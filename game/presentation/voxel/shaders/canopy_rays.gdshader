shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled, fog_disabled;
#include "canopy.gdshaderinc"

uniform vec3 mist : source_color;
uniform vec3 gold : source_color;
uniform float haze;

void fragment() {
	// The distant mountains write no depth and receive no local shade.
	if (wash && textureLod(depth_texture, SCREEN_UV, 0.0).r < 0.001) {
		discard;
	}
	vec3 hit = hit_point(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec3 view = INV_VIEW_MATRIX[2].xyz;
	// Project the visible part of the sight line along the sunlight onto
	// the ground. The closest point to each gap gives its brightest haze.
	vec2 direction = view.xz / max(0.1, view.y) - slope;
	vec2 p = hit.xz - hit.y * slope;
	float span = max(0.0, height - hit.y);
	// End a shaft at the forest floor, even when the ray goes down
	// the ravine or misses the land entirely.
	float start = min(span, max(0.0, -hit.y));
	float beam = 0.0;
	vec2 bright = p;
	for (int i = 0; i < count; i++) {
		vec4 o = openings[i];
		float t = clamp(dot(o.xy - p, direction) / max(dot(direction, direction), 0.01), start, span);
		vec2 point = p + direction * t;
		float radius = length(point - o.xy) / o.z;
		float feather = smoothstep(-0.5, 2.5, span - t) * smoothstep(-0.45, 1.6, t - start);
		float light = o.w * (1.0 - smoothstep(0.02, 1.0, radius)) * feather * smoothstep(0.0, 2.8, span);
		if (light > beam) {
			beam = light;
			bright = point;
		}
	}
	float shafts = smoothstep(0.36, 0.8, spray(bright));
	float low = (1.0 - smoothstep(-3.0, height, hit.y)) * (0.22 + 0.78 * wet_noise(hit.xz * 0.19 + vec2(-0.04, 0.02) * clock));
	float strength = (1.0 - cloud * 0.89) * (1.0 - night * 0.76);
	float air = 0.62 + 0.38 * wet_noise(hit.xz * 0.49 + vec2(0.035, 0.014) * clock);
	float veil = 1.0 - smoothstep(-12.0, -2.0, hit.y);
	vec3 light = gold * (0.1 + 0.9 * shafts) * air * beam * strength;
	ALBEDO = haze * (light + mist * low * (0.34 + 0.15 * cloud + 0.68 * veil) * (1.0 - night * 0.79));
	ALPHA = 1.0;
}
