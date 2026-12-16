shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform vec2 walker = vec2(-1000.0);
uniform vec3 petal : source_color;

void vertex() {
	// Resting petals drift a little along the mat. A footfall flicks only
	// the nearby ones sideways, with a different spin for each.
	float seed = COLOR.r;
	vec3 at = VERTEX;
	float t = TIME*(0.7+0.45*seed)+seed*51.9;
	float gust = pow(max(0.0, sin(t)),8.0);
	at.x -= 0.23*sin(t-0.6);
	at.z += sin(1.37*t)*0.085;
	vec2 diff = (MODEL_MATRIX*vec4(at,1.0)).xz-walker;
	float step_up = 1.0-smoothstep(0.09,1.36-0.33*seed,length(diff));
	vec2 slide = diff*step_up*0.78;
	float lift = 0.064*gust+step_up*(0.23+0.29*seed);
	float a = seed*35.0+lift*6.0;
	vec2 v = UV*mix(0.056,0.099,seed);
	vec2 turn = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*v;
	at.xz += (vec3(slide.x,0.0,slide.y)*mat3(MODEL_MATRIX)).xz+turn;
	at.y += lift+v.y*(lift*1.4+0.075);
	VERTEX = at;
}

void fragment() {
	ALBEDO = mix(petal,vec3(1.0,0.8,0.68),COLOR.r*0.64);
	EMISSION = ALBEDO*0.16;
}
