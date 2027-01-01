shader_type spatial;
render_mode unshaded, cull_disabled, world_vertex_coords;

#include "res://presentation/title/breeze/cloud_shadow.gdshaderinc"
#include "res://presentation/title/breeze/trail.gdshaderinc"
uniform float gust;

void vertex() {
	vec3 address = MODEL_MATRIX[3].xyz;
	float ahead = mod(address.z - progress - course.z, course.y) + course.z;
	if (ahead < -5.0 || ahead > 24.0) {
		VERTEX = vec3(0.0, 0.0, 5.0);
	} else {
		vec2 path = section_at(ahead);
		vec3 root = vec3(path.x + sign(address.x) * (path.y + abs(address.x) - 1.0), 0.0, course.x - ahead);
		root.y = hill_height(root.xz) - 0.009;
		vec3 local = VERTEX - address;
		// Follow the tangent below each tuft, including blades on its downhill edge.
		local.y *= mix(0.78, 1.0, smoothstep(1.0, 1.96, abs(address.x)));
		float tilt = -dot((root - cap.xyz).xz, local.xz) / (root.y - cap.y);
		VERTEX = root + local;
		float scale = length(MODEL_MATRIX[1].xyz);
		float phase = INSTANCE_CUSTOM.y * TAU;
		float wave = sin(2.3 * seconds - 2.05 * root.x + 0.82 * root.z
			+ 0.65 * sin(2.15 * root.z + seconds));
		float crest = smoothstep(-0.35, 0.96, wave);
		float flutter = sin(4.5 * seconds + phase - 3.7 * root.x);
		float lean = 0.31 + 0.17 * gust + 0.31 * crest + 0.08 * flutter;
		float height = VERTEX.y - root.y;
		// Above the stem, move each flower head as a single piece.
		if (INSTANCE_CUSTOM.z > 0.5) {
			height = min(height, 0.46 * scale);
			lean *= 0.62;
		}
		float bend = lean * (0.32 + 0.68 * smoothstep(0.0, 0.54 * scale, height));
		VERTEX.x += height * bend;
		VERTEX.y += tilt - height * (1.0 - sqrt(1.0 - bend * bend));
		VERTEX.z += height * 0.08 * sin(1.7 * seconds + phase);
		// The clump retains its colour while the wind sweeps over it.
		vec3 light = mix(vec3(0.08, 0.17, 0.32), vec3(1.23, 1.21, 1.12),
			smoothstep(0.22, 0.88, INSTANCE_CUSTOM.x));
		light *= 0.77 + 0.39 * crest + 0.08 * flutter + 0.15 * sin(phase);
		// The white petals rise above the low shadows among the leaves.
		COLOR.rgb *= mix(light, vec3(1.06), 0.91 * INSTANCE_CUSTOM.z) * sunlight(projection(root));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
}
