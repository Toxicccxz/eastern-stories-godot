shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 tint : source_color;
uniform vec2 walker = vec2(9999.0);
varying float pressure;
varying float top;
varying vec2 corner;

void vertex() {
	// UV is the centre of the whole block, shared by all five faces.
	vec2 place = (MODEL_MATRIX * vec4(UV.x,0.0,UV.y,1.0)).xz;
	pressure = 1.0-smoothstep(0.09,0.39,distance(place,walker));
	VERTEX.y *= 1.0-0.63*pressure;
	top = NORMAL.y;
	corner = VERTEX.xz-UV;
}

void fragment() {
	// The residue darkens toward the stone. Only a few facets catch light.
	float glint = step(0.84,UV2.y)*top;
	float highlight = glint*step(0.02,corner.x)*step(abs(corner.y),0.043);
	float grain = floor(UV2.y*4.0)*0.055;
	vec3 stain = mix(vec3(0.036,0.032,0.039),tint,0.42+0.48*UV2.x);
	ALBEDO = stain*(0.39+grain+0.25*top+0.12*UV2.x-0.18*pressure)
		+ vec3(0.017,0.016,0.014)*glint + vec3(0.13,0.12,0.09)*highlight;
	ROUGHNESS = 0.63-0.20*UV2.x-0.11*glint;
	SPECULAR = 0.18;
}
