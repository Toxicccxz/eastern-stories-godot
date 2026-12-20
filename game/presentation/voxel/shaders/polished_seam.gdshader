shader_type spatial;

// The apparitions are warped shadows in the stone, not extra actors.
// Snap to the grain of each facet. Use world coordinates so bordering
// fragments share one silhouette even when their faces are offset.
uniform vec2 walker = vec2(-8192.0);
varying vec3 where;
varying vec2 across;

void vertex() {
	where = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	across = MODEL_MATRIX[0].xz;
}

void fragment() {
	vec2 offset = where.xz - walker;
	float grain = floor(where.y*13.0);
	vec2 p = floor(vec2(dot(offset, across), where.y-0.25)*16.0)/16.0;
	float body = 0.0;
	if (p.y >= 0.0 && p.y <= 1.84) {
		float width = p.y>1.67 ? 0.12 : (p.y>1.1 ? 0.26 : (p.y>0.32 ? 0.40 : 0.22));
		body = (1.0-step(width,abs(p.x+0.035*sin(grain))))*(1.0-smoothstep(2.8,6.0,length(offset)));
	}
	float grain_x = dot(where.xz,across);
	float band = fract(grain_x*0.42-grain*0.069);
	vec3 gold = mix(vec3(0.23,0.065,0.045),vec3(0.97,0.56,0.14),0.22+0.54*band+0.24*step(0.86,band));
	ALBEDO = mix(gold,vec3(0.035,0.014,0.043),0.97*body);
	ROUGHNESS=0.19;
	METALLIC=0.36;
	EMISSION = ALBEDO*(0.24+0.10*step(0.88,band));
}
