shader_type canvas_item;
#include "res://presentation/title/shaders/title_noise.gdshaderinc"

// A thin bank of mist between the hillside and the atlas. Fade reversibly
// through it on focus changes, never over the menu or lettering.
uniform vec2 crop = vec2(1.0);

void fragment() {
	vec2 uv = (UV - vec2(0.54, 0.76)) * crop + vec2(0.54, 0.76);
	vec3 rgb = texture(TEXTURE, uv).rgb;
	float amount = COLOR.a;
	if (amount < 1.0) {
		float n = fbm(uv * vec2(3.8, 5.2) + vec2(0.0, amount * 0.72), 3);
		float reach = amount * 2.0 - uv.y * 0.56 - n * 0.44;
		float pearl = 1.0 - smoothstep(0.0, 0.50, abs(reach - 0.5));
		rgb = mix(rgb, vec3(0.95, 0.91, 0.81), 0.90 * pearl);
		amount = smoothstep(0.06, 0.94, reach);
	}
	COLOR = vec4(rgb, amount);
}
