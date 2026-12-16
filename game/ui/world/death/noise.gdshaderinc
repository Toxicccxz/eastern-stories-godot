// Shared value noise for the first ripple and the banks of fog.
float grain(vec2 p) {
	vec3 t = fract(p.xyx * .1031);
	t += dot(t, t.yzx + 33.33);
	return fract((t.x + t.y) * t.z);
}

float noise_at(vec2 p) {
	vec2 q = floor(p);
	vec2 t = fract(p);
	t = t*t*(3.0-2.0*t);
	return mix(mix(grain(q), grain(q + vec2(1,0)), t.x),
		mix(grain(q + vec2(0,1)), grain(q + 1.0), t.x), t.y);
}
