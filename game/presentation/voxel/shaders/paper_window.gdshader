shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// From the same air as the wind outside the building.
uniform bool aged = false;
uniform vec4 air;
uniform vec2 travel;
uniform float clock;
uniform float phase;
varying float gleam;

void vertex() {
	float id = UV2.x;
	gleam = 0.0;
	if (id > 2.5) {
		float t = phase + id*4.14 + clock*(0.39+fract(id*0.373)*0.48);
		VERTEX += vec3(sin(t)*0.21, cos(t*0.83)*0.19, sin(t*0.7)*0.28);
		gleam = smoothstep(-0.66,0.81,sin(t*1.73));
	}
}

float grain(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031,0.1030,0.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

// A tapering twig and the softer shadow of a cluster of petals at its tip.
vec2 twig(vec2 p, vec2 a, vec2 b, float width) {
	vec2 d = b-a;
	float along = clamp(dot(p-a,d)/dot(d,d),0.0,1.0);
	float ink = length(p-a-along*d)-width*(1.3-along*0.94);
	float bloom = length((p-b)*vec2(1.4,1.0));
	return vec2(1.0-smoothstep(-0.002,0.019,ink),1.0-smoothstep(0.07,0.16,bloom));
}

void fragment() {
	float light = (1.0-air.x)*(1.0-0.58*air.z);
	vec3 tint = aged ? mix(vec3(0.36,0.59,0.74),vec3(1.0,0.854,0.567),light) : mix(vec3(0.27,0.44,0.91),vec3(1.0,0.77,0.4),light);
	float t = clock*0.9+phase+0.13*travel.x;
	vec2 p = UV;
	float border = max(abs(p.x-0.5),abs(p.y-0.5));
	if (UV2.x < 0.5) {
		if (phase > 3.14) { p.x = 1.0-p.x; }
		p.x += (0.009+0.01*air.w)*sin(t+p.y*2.4);
		p.y += 0.17*cos(phase*2.0) + p.x*0.02*sin(1.4*t);
		vec2 mark = twig(p, vec2(-0.02,0.18),vec2(0.35,0.47),0.037);
		mark = max(mark,twig(p,vec2(0.33,0.46),vec2(0.72,0.56),0.017));
		mark = max(mark,twig(p,vec2(0.29,0.42),vec2(0.44,0.84),0.016));
		mark = max(mark,twig(p,vec2(0.38,0.68),vec2(0.26,0.77),0.012));
		mark = max(mark,twig(p,vec2(0.6,0.53),vec2(0.69,0.71),0.011));
		mark = max(mark,twig(p,vec2(0.18,0.35),vec2(0.09,0.61),0.019));
		vec3 paper = aged ? mix(vec3(0.096,0.177,0.236),vec3(0.95,0.835,0.588),light) : mix(vec3(0.077,0.15,0.32),vec3(0.76,0.605,0.4),light);
		paper *= 0.69+0.12*grain(floor(UV*vec2(128.0,80.0)))+0.26*UV.y;
		// Blossoms on the outer side of the paper, breaking up at the edges.
		float petals = mark.y*(0.58+0.42*grain(floor(p*vec2(25.0,17.0))));
		paper *= mix(vec3(1.0),vec3(0.72,0.12,0.18),petals);
		ALBEDO = paper*(1.0-0.89*mark.x)*(1.0-0.44*smoothstep(0.39,0.51,border));
		ALPHA = 1.0;
	} else if (UV2.x < 1.5) {
		// Soft shadows of the two leaves and their diamond centres on the planks.
		float bars = abs(fract(p.x*6.0)-0.5);
		float cross = abs(abs(p.y-0.5)-0.306);
		float fret = abs(abs(fract(p.x*2.0)-0.5)+1.4*abs(p.y-0.5)-0.23);
		float gap = smoothstep(0.0,0.066,min(min(cross,fret),0.17*(0.5-bars)));
		float shade = 0.77+0.23*sin(p.x*13.4+p.y*7.0+0.45*sin(t));
		ALBEDO = tint;
		ALPHA = (aged ? 0.034+light*0.088 : 0.058+light*0.184)*shade*(0.18+gap*0.82)*(1.0-smoothstep(0.39,0.5,border));
	} else if (UV2.x < 2.5) {
		ALBEDO = tint;
		float shaft = aged ? (0.010+0.065*light)*(0.48+0.52*smoothstep(0.015,0.17,abs(fract(p.x*6.0)-0.5))) : 0.048*light;
		ALPHA = shaft*(1.0-p.y)*(1.0-smoothstep(0.24,0.5,abs(p.x-0.5)));
	} else {
		ALBEDO = tint*1.23;
		ALPHA = gleam*(aged ? 0.74 : 1.0)*light*(1.0-smoothstep(0.17,0.48,length(p-0.5)));
	}
}
