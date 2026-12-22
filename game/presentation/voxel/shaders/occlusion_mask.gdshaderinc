uniform vec3 eye_right = vec3(1.0, 0.0, 0.0);
uniform vec3 eye_up = vec3(0.0, 1.0, 0.0);
uniform vec3 toward_eye = vec3(0.0, 0.0, 1.0);
uniform vec4 subjects[16];
uniform vec4 spines[16];
uniform float feather = 0.56;
uniform int subject_count = 0;
// The share of an occluder's pixels left out at the heart of an opening (VoxelOcclusion.HOLES).
uniform float holes = 0.97;
// The stage keeps its coarser dither; use single-pixel dots on people up to 1440p.
uniform float dot_lines = 360.0;
varying vec3 world_vertex;
#include "show_space.gdshaderinc"

// 4×4 ordered dither: any share of it is an even screen-door pattern, and a larger share keeps
// every dot of a smaller one, so the opening's edge thins out evenly into the whole surface.
const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

// `normal` is the drawn face's world normal. A face whose front side the subject stands on
// cannot come between the subject and the camera (both are on that side of its plane), so it
// never opens: the wall behind a person stays solid when they walk up to it, and only roofs,
// walls and boughs that really stand between them and the eye open up.
float local_reveal(vec3 point, vec3 normal) {
	float reveal = 0.0;
	for (int i = 0; i < subject_count; i++) {
		vec3 d = point - subjects[i].xyz;
		vec3 axis = spines[i].xyz;
		float depth = dot(d, toward_eye);
		float t = clamp(dot(d - toward_eye * depth, axis) * spines[i].w, -1.0, 1.0);
		// Distance from the closest point on the projected body. Chamfer the
		// corners like a voxel, with a little more room at the shoulders.
		d -= t * axis;
		vec2 offset = abs(vec2(dot(d, eye_right), dot(d, eye_up)));
		float dist = max(max(offset.x, offset.y), (offset.x + offset.y) * 0.72);
		float outer = subjects[i].w * feather;
		if (dist >= outer) {
			continue;
		}
		float inner = min(outer * 0.72, 0.53 - 0.13 * abs(t - 0.12));
		float in_front = smoothstep(0.12, 0.38, dot(d, toward_eye));
		float behind_face = 1.0 - smoothstep(0.05, 0.3, dot(-d, normal));
		reveal = max(reveal, (1.0 - smoothstep(inner, outer, dist)) * in_front * behind_face);
	}
	return reveal;
}

vec3 world_normal(mat4 inv_view, vec3 view_normal) {
	return normalize((inv_view * vec4(view_normal, 0.0)).xyz);
}

// True where this screen pixel is one of the dots left out. Every layer of an occluder (the
// near and far sides of a crown, overlapping roof tiles) leaves out the same screen dots, so
// the subject shows through all of them at once.
bool dithered_out(float person, float show, vec2 frag, vec2 viewport) {
	float reveal = max(person * holes, show * 0.9);
	if (reveal <= 0.001) {
		return false;
	}
	float cell = max(1.0, floor(viewport.y / (show > 0.0 ? dot_lines : 900.0)));
	vec2 pixel = floor(frag / cell);
	ivec2 p = ivec2(mod(pixel, 4.0));
	// Interleave adjacent tiles to halve the dots across a face.
	float rank = BAYER[p.y * 4 + p.x] + 0.5;
	if (show <= 0.0) {
		rank += mod(floor(pixel.x / 4.0) + floor(pixel.y / 4.0), 2.0) * 0.5 - 0.25;
	}
	return rank / 16.0 < reveal;
}
