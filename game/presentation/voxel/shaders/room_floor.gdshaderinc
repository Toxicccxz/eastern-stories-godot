// Centre and half extents in world units. Zero on maps using the original finish.
uniform vec4 room_bounds = vec4(0.0);
uniform float room_wear : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D floor_contact : hint_default_black, filter_linear, repeat_disable;
#ifndef GROUND_SURFACE
varying vec2 ft;

#ifndef ROOM_SLAB
void vertex() {
	ft = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
#endif
#endif

float floor_shade(vec2 point) {
	vec2 uv = (point - room_bounds.xy) / (room_bounds.zw * 2.0) + 0.5;
	return texture(floor_contact, uv).r;
}

vec3 contact_tint(float shade) {
	return mix(vec3(1.0), vec3(0.49, 0.49, 0.47), shade);
}

vec3 contact_shade(vec2 point) {
	return contact_tint(floor_shade(point));
}
