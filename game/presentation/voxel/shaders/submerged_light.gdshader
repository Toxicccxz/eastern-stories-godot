shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Light refracted down through the moving lake. UV follows the shell's curve.
uniform vec4 lake : source_color = vec4(0.025,0.135,0.24,1.0);
uniform vec4 light : source_color = vec4(0.2,0.87,1.0,1.0);

void fragment() {
	vec2 p = floor(UV * vec2(530.,236.)) / vec2(530.,236.);
	float t = TIME * 0.32;
	float x = 20.0 * p.x + 1.2 * p.y;
	float caustic = sin(x * 4.7 + 0.63 * sin(x + t)) + sin(3.12 * x - t);
	float shafts = (0.45 + 0.31 * sin(x * 1.4 - t * 0.46)) * (0.5 + caustic * 0.21);
	float wash = smoothstep(0.18,1.,p.y) * (1.0 - abs(p.x - 0.5) * 1.28);
	float wave = sin(x*2.7 + t) + 0.48 * sin(x*2.0 - 2.0*t - p.y*32.0);
	float ripple = max(0.0,cos(91.0 * p.y + wave*2.5));
	float spark = pow(ripple, 7.0) * smoothstep(0.68,1.0,p.y);
	ALBEDO = lake.rgb + light.rgb * (0.038 + wash * (0.25 + shafts*0.94) + spark*0.24);
}
