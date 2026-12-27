// Red holds furniture contact, green fades out over 4.25 units from real walls.
uniform sampler2D finish_contact_map : filter_linear, repeat_disable, hint_default_black;
uniform vec4 finish_contact_rect = vec4(0.0);

vec2 finish_layers(vec2 world_xz) {
	vec2 uv = (world_xz - finish_contact_rect.xy) * finish_contact_rect.zw;
	if (finish_contact_rect.z <= 0.0 || min(uv.x, uv.y) < 0.0 || max(uv.x, uv.y) > 1.0) {
		return vec2(0.0);
	}
	return texture(finish_contact_map, uv).rg;
}

float finish_contact(vec2 world_xz) {
	return finish_layers(world_xz).r;
}

float finish_wall_distance(vec2 world_xz) {
	return 4.25 * (1.0 - finish_layers(world_xz).g);
}
