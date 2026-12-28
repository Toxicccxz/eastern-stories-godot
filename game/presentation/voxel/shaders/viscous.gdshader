shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, depth_draw_always;

uniform sampler2D under_colour : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D under_depth : hint_depth_texture, filter_nearest, repeat_disable;
#include "planar_reflection.gdshaderinc"
#include "cloud_noise.gdshaderinc"

uniform bool mirror = false;
uniform float bank_shine = 1.0;
uniform vec3 lamp = vec3(0.0);
uniform vec3 tint : source_color;
uniform vec2 walker = vec2(9999.0);
varying float pressure;
varying float top;
varying vec2 local;

void vertex() {
	// A foot depresses each block as a whole, including the upright sides.
	vec2 place = (MODEL_MATRIX * vec4(UV.x,0.0,UV.y,1.0)).xz;
	pressure = 1.0-smoothstep(0.09,0.39,distance(place,walker));
	VERTEX.y *= 1.0-0.63*pressure;
	top = NORMAL.y;
	local = VERTEX.xz;
}

void fragment() {
	float depth = UV2.x;
	float grain = floor(UV2.y*4.0)*0.027;
	vec3 body = mix(vec3(0.043,0.033,0.024),tint,0.42+0.54*depth);
	ALBEDO = body*(0.48+grain+0.35*top+0.05*depth-0.18*pressure);
	ROUGHNESS = 0.64;
	SPECULAR = 0.18;
	if (top > 0.5) {
		// The surface spans adjoining voxels. Resolve the reflected scene in
		// short runs across the view, on either side of the fixed camera.
		vec2 p = floor(local*32.0+0.5)/32.0;
		vec2 world = (MODEL_MATRIX*vec4(p.x,0.0,p.y,1.0)).xz;
		vec2 q = (mat3(VIEW_MATRIX)*vec3(world.x,0.0,world.y)).xy;
		vec2 towards = (mat3(VIEW_MATRIX)*vec3(world.x-walker.x,0.0,world.y-walker.y)).xy;
		float d = distance(world,walker);
		float push = 1.0-smoothstep(0.0,0.21,abs(d-0.35));
		float slow = TIME*0.27;
		float width = fold(q*vec2(2.3,4.5)+slow*0.32);
		float ridge = fold(q*vec2(4.8,14.0)+vec2(slow,1.4*width+push*0.48));
		float light = 1.0-smoothstep(0.0,3.4,d);
		float streak = smoothstep(0.63,0.86,ridge+0.13*(width-0.5));
		vec2 tilt = vec2(width-0.5,ridge-0.5);
		float drift = 1.0-smoothstep(0.0,0.86,abs(towards.x+0.28*(width-0.5)));
		vec2 uv = SCREEN_UV + tilt*vec2(6.0,11.0)/VIEWPORT_SIZE;
		vec4 scene = vec4(0.0);
		if (mirror) {
			scene = planar_reflection(uv,VERTEX.z,VIEW_MATRIX,INV_VIEW_MATRIX,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,14,1.0);
		}
		// One narrow catch of light along broken portions of the meniscus.
		vec2 side = (local-UV)*16.0;
		vec4 edges = smoothstep(vec4(0.48),vec4(0.90),vec4(-side.x,side.x,-side.y,side.y))*COLOR;
		float lip = max(max(edges.x,edges.y),max(edges.z,edges.w));
		float rim = lip*smoothstep(0.41,0.80,width+0.22*ridge);
		float film = scene.a*(0.21+0.14*width)*bank_shine;
		ALBEDO *= 1.0-film*0.7;
		vec3 glint = vec3(0.057,0.085,0.11) + lamp*light*(0.12+0.12*drift);
		EMISSION = scene.rgb*film + vec3(0.05,0.10,0.13)*width*width*0.28;
		EMISSION += glint*(0.84*streak*bank_shine+0.69*rim+0.09*drift*light)*(1.0-0.64*pressure);
		ALBEDO *= 1.0-0.33*lip;
		NORMAL = normalize(NORMAL + vec3(tilt*0.38,0.0));
		ROUGHNESS = mix(0.64,0.26,bank_shine)+0.10*(1.0-width);
		SPECULAR = 0.40*bank_shine;
	}
}
