shader_type spatial;
render_mode depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "cloud_noise.gdshaderinc"
#include "contact.gdshaderinc"

uniform vec3 dark_wood : source_color;
uniform vec3 timber : source_color;
uniform vec3 worn_wood : source_color;
uniform vec4 settled_dust : source_color = vec4(0.0);

// Dust collects across boards but is rubbed off on the paths already worn
// smooth. Scratches and dirt in the joints follow the original board grain.
vec3 weathered_wood(vec3 wood, vec2 at, float wall, vec2 p, float polish, float fibre, float joint, float detail) {
	bool interior_ash = map_style == ASH;
	vec2 surface = floor(at * 44.0) / 44.0;
	float basin = fold(surface * vec2(0.47, 0.63) + 3.1) * 0.46 + fold(surface * 1.83) * 0.275
		+ fold(surface * 4.6) * 0.16 + fold(surface * 10.15) * 0.105;
	float dirt = fold(surface * vec2(2.9, 7.3) + 1.7) * 0.40 + fold(surface * vec2(7.2, 13.7)) * 0.26
		+ fold(surface * vec2(0.5, 1.8) + 6.2) * 0.34;
	float tooth = speck(floor(at * 55.0)).r;
	float soil = 1.0 - smoothstep(0.1, 3.6, wall - 1.15 * (basin - 0.5));
	float blot = basin * 0.82 + dirt * 0.18 + 0.16 * soil + 0.044 * (tooth - 0.5) - polish * 0.08;
	float spill = smoothstep(0.568, 0.602, blot);
	float bleed = smoothstep(0.548, 0.581, blot) * (1.0 - smoothstep(0.581, 0.599, blot));
	float pit = smoothstep(0.60, 0.75, dirt + 0.10 * basin + 0.094 * joint - 0.09 * polish);
	float grit = smoothstep(0.66, 0.88, dirt * 0.6 + basin * 0.38 + tooth * 0.18);
	float scratch = smoothstep(0.78, 0.89, fold(p * vec2(1.9, 75.0)) * 0.63 + fibre * 0.37) * detail;
	vec3 dry = wood * (interior_ash ? 0.85 + 0.25 * dirt + 0.22 * (fibre - 0.5) : 0.91 + 0.20 * dirt + 0.21 * (fibre - 0.5));
	dry *= 1.0 - (interior_ash ? 0.22 : 0.16) * joint;
	vec3 marks = interior_ash ? vec3(0.32, 0.17, 0.22) : vec3(0.13, 0.075, 0.105);
	dry *= 1.0 - dot(marks, vec3(spill, bleed, pit));
	dry = mix(dry, vec3(0.067, 0.047, 0.032), grit * (interior_ash ? 0.61 : 0.28));
	dry += vec3(0.127, 0.109, 0.082) * scratch;
	dry *= interior_ash ? mix(vec3(1.0), vec3(0.59, 0.65, 0.68), soil * 0.76)
		: mix(vec3(1.0), vec3(0.70, 0.79, 0.81), soil * 0.63);
	dry += (interior_ash ? vec3(0.038, 0.032, 0.025) : vec3(0.036, 0.028, 0.021)) * polish;
	return dry * (interior_ash ? 0.74 + 0.58 * basin : 0.856 + 0.315 * basin);
}

void fragment() {
	// UV in metres on this board, UV2 holds its length and a stable seed.
	vec2 batch = speck(vec2(floor(UV2.y + 0.5), 19.1));
	vec2 cut = speck(batch * 57.0);
	float pixel = max(fwidth(UV.x), fwidth(UV.y));
	float detail = 1.0 - smoothstep(0.028, 0.074, pixel);
	vec2 p = UV + batch * 37.0;

	// The grain parts around a knot, curling back together past it.
	vec2 eye = UV - vec2(UV2.x * (0.25 + cut.x * 0.5), 0.13 + cut.y * 0.24);
	float radius = length(eye * vec2(0.46, 1.0));
	float knot = smoothstep(0.65, 0.9, batch.y);
	float bow = fold(p * vec2(0.53, 2.0));
	p.y += 0.11 * bow - eye.y * knot * (1.0 - smoothstep(0.035, 0.25, radius));
	float ribbon = fold(p * vec2(0.92, 8.0));
	float fibre = fold(p * vec2(2.2, 27.0));
	float ring = 1.0 - smoothstep(0.0, 0.09, abs(ribbon + fibre * 0.16 - 0.75));
	float polish = smoothstep(0.0, 0.88, COLOR.r) * (0.68 + 0.32 * bow);
	float stain = 0.12 + 0.36 * batch.x + 0.32 * ribbon + 0.20 * bow;
	vec3 wood = mix(dark_wood, timber, stain);
	wood = mix(wood, worn_wood, 0.44 * stain * stain + 0.49 * polish);
	wood *= 1.0 + detail * (0.23 * (fibre - 0.5) - 0.15 * ring);
	wood *= 1.0 - 0.45 * knot * (1.0 - smoothstep(0.018, 0.065, radius));

	// Bruised edges and the small bevel still catching the window light.
	vec2 edge = min(UV, vec2(UV2.x, 0.5) - UV);
	float lip = min(edge.x, edge.y) - (fibre - 0.5) * 0.009;
	float joint = 1.0 - smoothstep(0.001, 0.019 + 0.4 * min(0.04, pixel), lip);
	float bevel = 1.0 - smoothstep(0.003, 0.048, lip);
	wood *= 1.0 - (0.18 + 0.46 * detail) * joint;
	wood *= 1.0 + 0.17 * (bevel - joint) * detail;

	// Old iron nail heads, with a narrow dark ring where they have sunk in.
	vec2 offset = edge - vec2(0.09 + cut.x * 0.04, 0.1 + batch.y * 0.04);
	float hole = length(offset);
	float nail = (1.0 - smoothstep(0.012, 0.034, hole)) * detail;
	wood *= 1.0 - 0.56 * detail * (1.0 - smoothstep(0.021, 0.048, hole));
	wood = mix(wood, dark_wood * (0.65 + 0.7 * cut.y - offset.y * 18.0), nail);

	vec2 tilt = sign(UV - vec2(UV2.x, 0.5) * 0.5) * (1.0 - smoothstep(vec2(0.0), vec2(0.044), edge));
	tilt.y += (ribbon - 0.5) * 0.37;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(tilt.x, 0.0, tilt.y) * 0.16 * detail);
	ALBEDO = wood;
	ROUGHNESS = 0.74 - polish * 0.26 - 0.13 * batch.y + 0.068 * ribbon + 0.10 * joint;
	SPECULAR = 0.27 + 0.12 * polish + 0.36 * nail;
	if (map_style != 0) {
		vec2 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
		float local = district_at(at, 1.6);
		float scuffs = finish_scuffs(local);
		vec3 layers = finish_layers(at);
		float wall = finish_wall_distance(layers);
		wood *= mix(vec3(0.61, 0.65, 0.71), vec3(1.0), smoothstep(-0.2, 1.8, wall));
		if (scuffs > 0.0) {
			wood = mix(wood, weathered_wood(wood, at, wall, p, polish, fibre, joint, detail), scuffs);
		}
		// Residue follows the existing grain and joints, thinning on polished paths.
		if (settled_dust.a > 0.0 && layers.b > 0.0) {
			float residue = smoothstep(0.35, 0.78, fibre + 0.18 * joint - 0.21 * polish);
			wood = mix(wood, settled_dust.rgb, layers.b * settled_dust.a * residue);
		}
		ALBEDO = wood * (1.0 - layers.r * (0.22 + 0.23 * finish_wear(local)));
		ROUGHNESS = 0.96 - polish * 0.06 - 0.04 * batch.y + 0.068 * ribbon + 0.10 * joint;
		SPECULAR = 0.085 + 0.04 * polish + 0.36 * nail;
	}
}
