shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;

// Shallow wind-blown mist rising along the flanks of a hanging island.
// The plane is just below its lip. Read the view-space distance down to
// the first rock or cloud, leaving the people and path untouched.
#include "cloud_noise.gdshaderinc"
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 sunlit : source_color;
uniform vec3 moonlit : source_color;
uniform vec2 travel;
uniform vec4 air;
uniform float clock;
uniform float speed;

void fragment() {
	vec2 edge = abs(UV - 0.5);
	float fade = 1.0 - smoothstep(0.28,0.50,max(edge.x,edge.y));
	float z = textureLod(depth_texture,SCREEN_UV,0.0).x;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z = z * 2.0 - 1.0;
#endif
	// Orthographic projection. The mist grows thicker down the cliff.
	float depth = VERTEX.z - (INV_PROJECTION_MATRIX[2].z*z + INV_PROJECTION_MATRIX[3].z);
	vec2 place = (INV_VIEW_MATRIX * vec4(VERTEX,1.0)).xz - travel*speed;
	float turn = clock*0.095;
	vec2 p = vec2(dot(place,vec2(-0.22,0.085)),dot(place,vec2(0.16,0.40)));
	float rolling = fold(p*0.74 + turn);
	p.y += 1.64*(rolling-0.5);
	float twist = fold(1.86*p - turn);
	float spindrift = fold(4.30*p + twist);
	float puff = 0.41*rolling + 0.32*fold(p) + 0.17*twist + 0.10*spindrift;
	float bank = smoothstep(0.18,3.0,depth + 1.26*(puff-0.5));
	float thread = smoothstep(0.40,0.77,puff);
	vec3 warm = mix(sunlit,sunlit * vec3(1.21,0.84,0.70),air.y);
	ALBEDO = mix(warm,moonlit,air.x) * (0.76 + 0.29*thread) * (1.0 - 0.35*air.z);
	ALPHA = fade * smoothstep(0.0,0.92,depth) * (0.44*bank + 0.29*thread);
}
