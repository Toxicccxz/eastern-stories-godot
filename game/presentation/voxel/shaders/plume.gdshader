shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

#include "cloud_noise.gdshaderinc"

uniform float clock;
uniform vec2 wind;
uniform float draught;
uniform vec3 tint : source_color;
uniform vec4 tip : source_color;
varying float phase;

void vertex() {
	phase = UV2.x;
	float t = clock * (1.0 + 0.14*sin(phase)) + phase;
	float y = UV.y;
	float width;
	if (tip.a > 0.0) {
		float flicker = t*5.7 - 4.0*y;
		VERTEX.y = y*(0.53 + 0.14*sin(phase) + 0.087*sin(flicker) + 0.044*sin(2.21*t));
		VERTEX.xz += vec2(0.065*sin(flicker),0.052*cos(flicker*1.3))*y;
		width = (1.0-y*y)*(0.12 + 0.032*cos(flicker*1.4));
	} else {
		float turn = 8.4*y - t*2.0;
		float ripple = 0.39*sin(turn) + 0.066*cos(2.07*turn + phase);
		float h = 1.7 + draught*2.6 + 0.49*cos(phase);
		VERTEX.y = h*y;
		vec2 drift = y*vec2(ripple,0.36*cos(turn*0.91));
		drift += y*y*draught*wind*(6.2 + 1.8*sin(3.5*y-clock));
		// Foreshortened curls must still rise in the overhead view. Suppress
		// sharp, folded edges when the ribbon turns towards the camera.
		vec2 depth_axis = (transpose(mat3(MODEL_MATRIX))*INV_VIEW_MATRIX[2].xyz).xz;
		VERTEX.xz += drift - depth_axis * dot(depth_axis,drift) * 0.84/max(dot(depth_axis,depth_axis),0.001);
		width = (0.061 + y*(0.53+0.24*sin(phase)))*(0.98+ripple*0.46);
	}
	vec3 right = transpose(mat3(MODEL_MATRIX))*INV_VIEW_MATRIX[0].xyz;
	VERTEX += right*width*(2.0*UV.x-1.0);
}

void fragment() {
	float y = UV.y;
	float edge = abs(2.0*UV.x-1.0);
	float body = 1.0-smoothstep(0.04,1.0,edge);
	if (tip.a > 0.0) {
		float core = smoothstep(0.24,0.91,body*(1.18-y));
		ALBEDO = mix(tint,tip.rgb,core)*1.82;
		ALPHA = body*(1.0-y*y);
	} else {
		vec2 p = vec2(UV.x*2.2+phase,9.0*y-clock*2.0);
		float curl = fold(p+0.82*fold(1.53*p+clock*0.26));
		float haze = body * (0.08+0.9*curl) * (1.0-smoothstep(0.37,0.95,y));
		ALBEDO = tint * (0.5+0.56*curl);
		ALPHA = haze*(0.12+0.26*draught)*smoothstep(0.0,0.07,y);
	}
}
