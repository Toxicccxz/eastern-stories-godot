shader_type canvas_item;

// 战斗观感 B (DECISIONS「战斗观感 B」): the scene under the fight's panel turned for an instant into a
// painting as a 重 lands — its colours in a few flat bands, a pale brush line along every edge
// (`paint`, 0 .. 1) — and, for a felling blow, into black and white that leaves only what is red
// (`mourn`, 0 .. 1).
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float paint : hint_range(0.0, 1.0) = 0.0;
uniform float mourn : hint_range(0.0, 1.0) = 0.0;
uniform float bands = 4.0;
uniform vec4 line : source_color = vec4(0.965, 0.925, 0.84, 1.0);
uniform float line_width = 1.5;
uniform vec2 contact = vec2(0.5, 0.5);

float light_of(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * line_width;
	vec3 here = texture(screen, SCREEN_UV).rgb;
	vec3 shown = here;
	if (paint > 0.001) {
		float tl = light_of(texture(screen, SCREEN_UV + px * vec2(-1.0, -1.0)).rgb);
		float tc = light_of(texture(screen, SCREEN_UV + px * vec2(0.0, -1.0)).rgb);
		float tr = light_of(texture(screen, SCREEN_UV + px * vec2(1.0, -1.0)).rgb);
		float ml = light_of(texture(screen, SCREEN_UV + px * vec2(-1.0, 0.0)).rgb);
		float mr = light_of(texture(screen, SCREEN_UV + px * vec2(1.0, 0.0)).rgb);
		float bl = light_of(texture(screen, SCREEN_UV + px * vec2(-1.0, 1.0)).rgb);
		float bc = light_of(texture(screen, SCREEN_UV + px * vec2(0.0, 1.0)).rgb);
		float br = light_of(texture(screen, SCREEN_UV + px * vec2(1.0, 1.0)).rgb);
		float gx = (tr + 2.0 * mr + br) - (tl + 2.0 * ml + bl);
		float gy = (bl + 2.0 * bc + br) - (tl + 2.0 * tc + tr);
		float edge = smoothstep(0.3, 0.62, length(vec2(gx, gy)));
		// Flat bands of its own colour: the light in steps (what is dark stays dark), the colour
		// kept and a little richer.
		float light = light_of(here);
		float stepped = floor(light * bands + 0.5) / bands;
		vec3 flat_colour = here * (stepped / max(light, 0.001));
		float grey = light_of(flat_colour);
		flat_colour = clamp(mix(vec3(grey), flat_colour, 1.25), 0.0, 1.0);
		// Reserve the bright brush lines for the impact. A dense forest of bright
		// edges behind the fighters can otherwise swallow the blade and its trail.
		vec2 offset = (SCREEN_UV - contact) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
		float away = smoothstep(0.10, 0.42, length(offset));
		vec3 washed = mix(flat_colour, line.rgb, edge * line.a * (1.0 - 0.87 * away));
		shown = mix(here, washed * (1.0 - 0.27 * away), paint);
	}
	if (mourn > 0.001) {
		float grey = light_of(shown);
		// What is red stays (blood, a seal, a red coat): how far red stands over green and blue.
		float red = smoothstep(0.1, 0.3, shown.r - max(shown.g, shown.b));
		shown = mix(shown, mix(vec3(grey), shown, red), mourn);
	}
	COLOR = vec4(shown, 1.0);
}
