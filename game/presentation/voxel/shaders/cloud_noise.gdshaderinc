// Both layers use the same continuous noise, even at large world coordinates.
vec2 speck(vec2 p) {
	vec3 n = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	n += dot(n, n.yzx + 33.33);
	return fract((n.xx + n.yz) * n.zy);
}

float fold(vec2 p) {
	vec2 f = fract(p);
	p = floor(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(speck(p).x, speck(p+vec2(1.0,0.0)).x, f.x),
		mix(speck(p+vec2(0.0,1.0)).x, speck(p+1.0).x, f.x), f.y);
}
