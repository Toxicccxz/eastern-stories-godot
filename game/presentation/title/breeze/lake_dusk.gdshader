shader_type spatial;
render_mode world_vertex_coords;

varying float mist;

void vertex() {
	// The final span and the stone landing enter the same belt of
	// peach-coloured haze as the manor on the painted shore.
	mist = 0.31 * smoothstep(17.0, 71.0, -VERTEX.z);
	// Light on the crowns, cool shadows between moss and water.
	float crest = smoothstep(1.1, 5.75, VERTEX.y);
	float foot = 1.0 - smoothstep(-0.5, 1.15, VERTEX.y);
	COLOR.rgb *= 1.0 + mist * (1.27 * crest - 1.27 * foot);
}

void fragment() {
	ALBEDO = COLOR.rgb * (1.0 - mist);
	EMISSION = (vec3(0.45, 0.38, 0.42) + COLOR.rgb * 0.65) * mist;
	ROUGHNESS = 0.93;
}
