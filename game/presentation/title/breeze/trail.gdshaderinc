// Same cross sections as Trail.section and Trail.offset in the scene.
// course = (traveler z, circuit length, start of samples, samples per metre).
uniform vec4 course;
uniform float progress;
uniform vec2 route[65];

vec2 section_at(float ahead) {
	float t = clamp((ahead - course.z) * course.w, 0.0, float(route.length() - 1));
	int i = min(int(t), route.length() - 2);
	return mix(route[i], route[i + 1], t - float(i));
}
