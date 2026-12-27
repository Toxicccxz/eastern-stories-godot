shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// A faint wash around the jambs. Leave the door and the path readable.
uniform bool aged = false;

void fragment() {
	vec2 p = abs(UV - vec2(0.5))*2.0;
	vec2 q = p - vec2(0.625,0.727);
	float d = length(max(q,vec2(0.0)))+min(max(q.x,q.y),0.0);
	float breath = 0.86+0.14*sin(TIME*1.3);
	float rim = exp(-14.0*abs(d)) + (aged ? 0.32*exp(-6.5*abs(d))+0.105*exp(-3.9*abs(d)) : 0.27*exp(-7.0*abs(d)));
	ALBEDO = aged ? vec3(0.56,0.946,1.0) : vec3(0.69,0.96,1.0);
	ALPHA = rim*breath*0.66*(1.0-smoothstep(0.91,1.0,max(p.x,p.y)));
}
