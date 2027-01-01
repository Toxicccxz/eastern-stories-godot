shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://presentation/title/breeze/cloud_shadow.gdshaderinc"
#include "res://presentation/title/breeze/trail.gdshaderinc"

uniform sampler2D hills : source_color, filter_linear, repeat_disable;
varying vec3 location;

// Tile the noise across the circuit, including the last row of gravel.
float soil(vec2 p, float scale) {
	vec2 cell = floor(p * scale);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(p * scale));
	float rows = course.y * scale;
	cell.y = mod(cell.y, rows);
	vec2 next = vec2(cell.x, mod(cell.y + 1.0, rows));
	return mix(mix(hash(cell), hash(cell + vec2(1, 0)), t.x),
			mix(hash(next), hash(next + vec2(1, 0)), t.x), t.y);
}

vec3 underfoot(vec3 pos) {
	float ahead = course.x - pos.z;
	vec2 section = section_at(ahead);
	vec2 p = vec2(pos.x - section.x, ahead + progress);
	float patchwork = soil(p, 0.75);
	float rough = soil(p, 4.0);
	float flecks = soil(p, 21.0);
	float border = abs(p.x) - section.y + (rough - 0.5) * 0.18 + (flecks - 0.5) * 0.09;
	vec3 field = mix(vec3(0.073, 0.145, 0.023), vec3(0.52, 0.63, 0.07),
			0.54 * patchwork + 0.31 * rough + 0.15 * flecks);
	vec3 dust = mix(vec3(0.53, 0.275, 0.112), vec3(1.0, 0.78, 0.48),
			0.37 * patchwork + 0.42 * rough + 0.21 * flecks);
	// Flattish broken stones, light along their sunward edges.
	vec2 g = p * vec2(3.75, 5.0);
	g.x += floor(g.y) * 0.475;
	vec2 cell = floor(g);
	cell.x -= floor(g.y / (5.0 * course.y)) * round(0.475 * 5.0 * course.y);
	cell.y = mod(cell.y, 5.0 * course.y);
	float seed = hash(cell);
	vec2 point = fract(g) - 0.5;
	vec2 edge = abs(point) + 0.22 * abs(point.yx);
	float d = max(edge.x, edge.y) + 0.09 * (flecks - 0.5);
	float size = 0.08 + 0.36 * seed;
	float grit = (1.0 - smoothstep(size - 0.05, size, d)) * smoothstep(0.18, 0.65, rough);
	vec3 stone = mix(vec3(0.25, 0.17, 0.115), vec3(0.99, 0.85, 0.66), hash(cell + 24.0));
	stone *= 1.0 + 0.42 * smoothstep(size - 0.13, size, d) * sign(point.y - point.x);
	dust = mix(dust, stone, grit);
	dust *= 0.70 + 0.34 * smoothstep(0.0, 0.33, -border) + 0.16 * (flecks - 0.5);
	dust *= 1.0 - 0.15 * (1.0 - smoothstep(0.06, 0.28, abs(abs(p.x) - 0.56))) * (1.0 - rough);
	return mix(dust, field, smoothstep(-0.14, 0.08, border));
}

void vertex() {
	location = VERTEX;
}

void fragment() {
	// Reproject at each fragment rather than interpolating UV across a slope.
	vec2 uv = projection(location);
	vec3 paint = texture(hills, uv).rgb;
	if (uv.y > 0.636) {
		paint = mix(paint, underfoot(location), smoothstep(0.636, 0.673, uv.y));
	}
	if (uv.y < 0.32) {
		// High, fast streaks of vapour in front of the tall cumulus.
		float sky = smoothstep(0.32, 0.79, paint.b) * (1.0 - smoothstep(0.13, 0.32, uv.y));
		vec2 breeze = vec2(uv.x - seconds * 0.011, uv.y + uv.x * 0.08);
		float vapour = fbm(breeze * vec2(7.0, 18.0), 5);
		paint = mix(paint, vec3(0.94, 0.97, 1.0), sky * 0.24 * smoothstep(0.52, 0.83, vapour));
	}
	ALBEDO = paint * sunlight(uv);
}

// Preserve the painted light except where the figure blocks the sun.
void light() {
	DIFFUSE_LIGHT += mix(vec3(0.15, 0.18, 0.30), vec3(1.0), ATTENUATION);
}
