shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform bool wash = false;
uniform vec2 centre;
uniform float night;
uniform float amount;
uniform float wind_clock;
uniform vec2 axis = vec2(0.0);
uniform vec3 shadow_tint : source_color;
uniform float flecks;
uniform float focus_radius = 0.0;
uniform float grit;
uniform int clearing_count = 0;
uniform vec4 clearings[4];
#include "wet_ground.gdshaderinc"

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float depth_at(vec2 uv, mat4 inv) {
	float z = textureLod(depth_texture, uv, 0.0).x;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2.0 - 1.0;
#endif
	return inv[2].z * z + inv[3].z;
}

// Opposite samples cancel on a sloping surface. Only nearby concavities
// pick up contact shade, not the flat road behind a distant rooftop.
float shade(vec2 uv, float z, vec2 step_uv, mat4 inv) {
	vec2 d = vec2(depth_at(uv + step_uv, inv), depth_at(uv - step_uv, inv)) - z;
	return smoothstep(0.04, 0.42, d.x + d.y) * (1.0 - smoothstep(0.60, 1.8, max(abs(d.x), abs(d.y))));
}

void fragment() {
	// The distant mountains write no depth and receive no local shade.
	if (wash && textureLod(depth_texture, SCREEN_UV, 0.0).r < 0.001) {
		discard;
	}
	float z = depth_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec2 xy = (SCREEN_UV * 2.0 - 1.0) * vec2(INV_PROJECTION_MATRIX[0].x, INV_PROJECTION_MATRIX[1].y);
	vec3 world = (INV_VIEW_MATRIX * vec4(xy, z, 1.0)).xyz;
	vec2 p = world.xz - centre;
	vec2 step_uv = vec2(PROJECTION_MATRIX[0].x, PROJECTION_MATRIX[1].y) * 0.5;
	float contact = 0.0;
	for (int i = 0; i < 6; i++) {
		float a = float(i) * 2.4;
		vec2 offset = vec2(cos(a), sin(a)) * (0.10 + 0.064 * float(i));
		contact += shade(SCREEN_UV, z, step_uv * offset, INV_PROJECTION_MATRIX);
	}
	// Moving shade passes over the roofs and the street at the same rate.
	vec2 q = p + vec2(0.27, -0.23) * world.y + vec2(-0.065, 0.08) * wind_clock;
	float wisps = 1.24 * wet_noise(q * 0.172) + 0.54 * wet_noise(q * 0.41) + 0.22 * wet_noise(q);
	float opening = abs(dot(p, vec2(0.28, 0.97)) + (wisps - 1.0) * 5.0);
	float cloud = smoothstep(1.7, 9.0, opening);
	float distance_fade = smoothstep(6.5, 16.8, length(p));
	float edges = smoothstep(0.27, 0.71, length(SCREEN_UV - 0.5));
	float shade_share = 1.0 - (1.0 - cloud * 0.88) * (1.0 - distance_fade * 0.87);
	float mist = 0.73 * shade_share + 0.27 * edges;
	vec3 light = mix(vec3(1.27, 1.22, 1.16), vec3(0.30, 0.55, 0.84), mist * (1.0 - 0.62 * night));
	// Sun flecks turn into blue skylight as the leaves pass above a surface.
	float lace = wet_noise(q * 1.75 + 0.16 * wisps) * 0.62 + wet_noise(q * 4.25) * 0.38;
	float leaves = smoothstep(0.35, 0.94, wisps - 0.2) * (1.0 - night);
	light *= 1.0 + (smoothstep(0.32, 0.68, lace) - 0.5) * leaves * 0.49;
	if (dot(axis, axis) > 0.1) {
		vec3 local = light;
		// Oblique shafts sweep long exposed paths. World-space detail stays put
		// as the view turns, even while the clouds drift over the grit.
		float beam = dot(p, axis) * 0.39 + wisps * 3.4;
		float exposure = smoothstep(-0.6, 0.94, sin(beam) + (lace - 0.5) * flecks * 2.8);
		float cloud_cover = clamp((1.0 - exposure) * 0.68 + 0.29 * edges, 0.0, 1.0);
		light = mix(vec3(1.24, 1.20, 1.12), shadow_tint, cloud_cover * (0.69 - night * 0.48));
		if (clearing_count > 0) {
			// Keep a warmer centre where the lanes open up. Leaves, moving
			// across the same world-space patch, break up its edge.
			float radius = 128.0;
			for (int i = 0; i < clearing_count; i++) {
				vec4 yard = clearings[i];
				vec2 d = world.xz - yard.xy + vec2(-0.25, 0.13) * world.y;
				radius = min(radius, length(d / (yard.zw + vec2(1.1))));
			}
			float sky = 1.0 - smoothstep(0.45, 1.70, radius + 0.45 * (wisps - 1.0));
			float shaft = mix(0.6 * exposure, mix(exposure, 1.0, 0.75), sky);
			float cover = smoothstep(2.6, 6.0, world.y);
			float shade = clamp(1.05 - shaft + 0.55 * cover + 0.31 * edges, 0.0, 1.0);
			vec3 day = mix(vec3(1.49, 1.33, 1.12), shadow_tint, shade);
			day *= 1.0 + (smoothstep(0.28, 0.73, lace) - 0.5) * 0.54 * leaves;
			light = mix(day, mix(vec3(1.14, 1.08, 1.02), vec3(0.66, 0.78, 0.99), shade), night);
		}
		if (grit > 0.0 && abs(world.y) < 0.10) {
			float sand = wet_noise(p * vec2(6.0, 13.0)) + wet_noise(p * 22.0);
			float groove = sin(p.x * 7.0 - p.y * 13.0 + 4.5 * wet_noise(p * 1.3));
			light *= 1.0 + grit * ((sand - 1.0) * 0.39 + groove * 0.08);
		}
		// Keep the street act's moving pool of sunlight. Only the roads
		// beyond it take their light from the gaps between the shop roofs.
		if (focus_radius > 0.0) {
			light = mix(local, light, smoothstep(focus_radius, focus_radius * 1.7, length(p)));
		}
	}
	ALBEDO = mix(vec3(1.0), light * (1.0 - 0.15 * edges) * (1.0 - 0.086 * contact), amount);
	ALPHA = 1.0;
}
