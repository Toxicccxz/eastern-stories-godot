shader_type spatial;
render_mode cull_disabled;

uniform vec4 contacts[32];
uniform int contact_count = 0;
uniform float wind_clock = 0.0;
uniform float bend_radius = 1.05;
// Gusts rolling across long grass (layout flora `wind`): 0 keeps the town's light sway.
uniform float gust = 0.0;
uniform bool seed_heads = false;
uniform bool wash = false;
uniform vec2 gust_dir = vec2(0.8, 0.6);
#include "occlusion_mask.gdshaderinc"

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float height = max(world.y - root.y, 0.0);
	vec2 push = vec2(0.0);
	float strongest = 0.0;
	for (int i = 0; i < contact_count; i++) {
		vec2 away = root.xz - contacts[i].xz;
		float dist = length(away);
		float influence = (1.0 - smoothstep(0.08, bend_radius, dist)) * contacts[i].w;
		if (influence > strongest) {
			strongest = influence;
			push = (dist > 0.025 ? away / dist : vec2(0.6, 0.8)) * influence;
		}
	}
	float sway = sin(wind_clock * 1.5 + root.x * 0.8 + root.z * 0.47) * 0.07;
	sway += sin(wind_clock * 2.4 + root.z) * 0.025;
	float wave = sin(wind_clock * 1.25 - dot(root.xz, gust_dir) * 0.6);
	if (seed_heads && INSTANCE_CUSTOM.y > 0.5) {
		// Broad ripples follow the same wind that moves branches, smoke and fabric.
		float along = dot(root.xz, vec2(-gust_dir.y, gust_dir.x));
		float crest = smoothstep(-0.3, 1.0, wave + 0.34*sin(along*0.87 + wind_clock*0.52));
		wave = mix(wave, crest*2.0-1.0, 0.62);
		float gold = INSTANCE_CUSTOM.x;
		vec3 rye = vec3(1.55,0.94,0.46)*COLOR.ggg;
		COLOR.rgb = mix(COLOR.rgb,rye,gold);
		COLOR.rgb *= 0.92 + crest*(0.32+height*0.39);
		sway += 0.04*sin(4.2*wind_clock - along*4.0);
	}
	vec2 blow = gust_dir * gust * (0.25 + 0.75 * smoothstep(-0.3, 1.0, wave));
	vec3 offset = vec3(push.x * 0.76 + sway + blow.x, -strongest * 0.36 - gust * 0.12 * max(wave, 0.0), push.y * 0.76 + sway * 0.45 + blow.y);
	// Roots stay planted. The stem, leaves and flower head bend together.
	vec3 displacement = offset * height * min(height * 1.8, 1.0);
	// Instances have rotation and uniform scale; avoid a matrix inverse per leaf vertex.
	VERTEX += transpose(mat3(MODEL_MATRIX)) * displacement / dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz);
	world_vertex = world + displacement;
}

void fragment() {
	// A tuft in front of a fight's stage gives way with the ground it grows on.
	if (show_reveal(world_vertex, INV_VIEW_MATRIX[2].xyz) >= 0.75) {
		discard;
	}
	// Keep the short grass brushing the ankles. Tall, double-sided blades have
	// no front plane to protect: only their depth along the view ray matters.
	if (world_vertex.y > 0.65 && dithered_out(local_reveal(world_vertex, vec3(0.0)), 0.0, FRAGCOORD.xy, VIEWPORT_SIZE)) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	if (wash) {
		float green = smoothstep(0.005, 0.23, COLOR.g - COLOR.r);
		ALBEDO = mix(COLOR.rgb, COLOR.rgb * vec3(0.75, 0.79, 0.98) + vec3(0.013, 0.017, 0.024), green * 0.86);
	}
	ROUGHNESS = 0.95;
	SPECULAR = wash ? 0.055 : 0.12;
}
