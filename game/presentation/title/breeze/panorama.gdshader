shader_type spatial;
render_mode unshaded;
#include "res://presentation/title/breeze/panorama.gdshaderinc"

varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = texture(painting, panorama_uv(pos)).rgb;
}
