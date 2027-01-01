// Same cross sections as Trail.section and Trail.offset in the scene.
// course = (traveler z, circuit length, start of samples, samples per metre).
uniform vec4 course;
uniform float progress;
uniform vec2 route[89];
uniform vec4 cap;

float hill_height(vec2 xz) {
	vec2 radial = xz - cap.xz;
	return cap.y + sqrt(cap.w * cap.w - dot(radial, radial));
}

vec2 section_at(float ahead) {
	float t = clamp((ahead - course.z) * course.w, 0.0, float(route.length() - 1));
	int i = min(int(t), route.length() - 2);
	return mix(route[i], route[i + 1], t - float(i));
}
