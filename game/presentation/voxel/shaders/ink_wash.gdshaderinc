// Thin washes over the rendered world. Work in the canvas's display colours so the
// material palette and the sky share one ink ramp. The light pass needs one fetch.
uniform float night;
// A scene already lit by coloured ice, fire or mist carries less ink.
uniform float ink_strength = 1.0;
#include "map_finish.gdshaderinc"
uniform vec2 ground_origin;
uniform vec2 ground_x;
uniform vec2 ground_y;
uniform float air_scale = 1.0;
uniform float haze_scale = 1.0;
uniform float dawn;
uniform float grain_weight = 1.0;

float grain(vec2 p) {
	vec3 s = fract(vec3(p.xyx) * vec3(.1031, .103, .0973));
	s += dot(s, s.yzx + 33.33);
	return fract((s.x + s.y) * s.z);
}

float paper(vec2 p) {
	vec2 f = fract(p);
	vec2 i = floor(p);
	f = f * f * (3. - 2. * f);
	return mix(mix(grain(i), grain(i + vec2(1, 0)), f.x),
		mix(grain(i + vec2(0, 1)), grain(i + 1.), f.x), f.y);
}

float grey(vec3 c) {
	return dot(c, vec3(.26, .63, .11));
}

vec3 wash(vec3 c, vec2 uv, vec2 pixel, vec2 s, int wash_style, float rough) {
	if (wash_style == CLEAR) {
		return c;
	}
	float rural = wash_style == RURAL ? 1. - rough : 0.;
	bool ash = wash_style == ASH;
	float v = grey(c);
	float noise = (grain(s) - .5) * grain_weight;
#ifdef WASH_DETAIL
	float fibres = (paper(s * vec2(.24, .82)) - .5) * grain_weight;
	float fleck = (paper(s * vec2(.058, .13)) - .5) * grain_weight;
	float mist = .6 * paper(s * vec2(.003, .009) + 36.5) + .4 * paper(s * vec2(.006, .018) + 2.7);
#else
	float fibres = 0.;
	float fleck = 0.;
	float mist = paper(s * vec2(.003, .009) + 36.5);
#endif
	vec3 grain_rgb = vec3(noise, fibres, fleck);
	float lift = (rough + rural) * (.016 + .02 * (1. - night)) * smoothstep(.005, .3, v);
	float value = clamp(v + lift + dot(grain_rgb, ash ? vec3(.014, .015, .026) : vec3(.009, .011, .019)), 0., 1.);

	// Let the low values carry the character of the place, keeping flame and
	// paper highlights separate from the ambient colours.
	vec3 black = mix(vec3(.095, .100, .083), vec3(.066, .076, .079), rough);
	vec3 smoke = mix(vec3(.343, .329, .286), vec3(.344, .295, .249), rough);
	vec3 dust = mix(vec3(.693, .645, .531), vec3(.722, .610, .464), rough);
	black = mix(mix(black, vec3(.057, .108, .111), rural), vec3(.072, .078, .11), night);
	smoke = mix(mix(smoke, vec3(.309, .377, .324), rural), vec3(.310, .300, .311), night);
	dust = mix(mix(dust, vec3(.721, .724, .538), rural), vec3(.733, .607, .461), night);
	vec3 white = mix(mix(vec3(.989, .966, .85), vec3(.998, .991, .888), rural), vec3(1., .93, .762), night);
	if (ash) {
		black = mix(vec3(.076,.084,.087), vec3(.057,.075,.092), night);
		smoke = mix(vec3(.283,.314,.310), vec3(.267,.328,.344), night);
		dust = mix(vec3(.646,.638,.582), vec3(.606,.598,.565), night);
		white = mix(vec3(.938,.906,.808), vec3(.975,.891,.734), night);
	}
	vec3 ramp = mix(black, smoke, ash ? smoothstep(.013,.423,value) : smoothstep(0.,.404,value));
	ramp = mix(ramp, dust, smoothstep(ash ? .303 : .267, .695, value));
	ramp = mix(ramp, white, smoothstep(ash ? .61 : .574, .98, value));
	vec3 mono = mix(ramp, vec3(value), ash ? .24 : .48);
	float red = smoothstep(.116, .35, c.r - c.g);
	float rim = smoothstep(.01, .24, c.g - c.r);
	float flame = night * smoothstep(.36, .70, c.r) * smoothstep(.14, .29, c.r - c.b);
	float blue = smoothstep(.025, .162, c.b - c.r);
	float pigment = .625 + red * .175 + rim * .175 + night * .04 + .115 * flame;
	vec3 tint = rim * vec3(-.032, .031, .04) + blue * vec3(-.009, .002, .017) + red * vec3(.019, -.007, -.004);
	float outline = .185;
	float edge = .09;
	float haze = (.029 + mist * .079) * haze_scale;
	vec3 stock = vec3(.025, .020, .010);
	if (ash) {
		red = smoothstep(.106, .29, c.r - c.g);
		rim = smoothstep(.11, .31, c.g - c.r);
		flame = night * smoothstep(.22, .64, c.r) * smoothstep(.085, .23, c.r - c.b);
		pigment = .36 + red * .34 + rim * .50 + night * .035 + .22 * flame;
		tint = red * vec3(.04,-.002,-.003);
		outline = .28;
		edge = .10;
		haze = (.05 + mist * .145) * haze_scale;
		stock = vec3(.037,.028,.014);
	} else if (wash_style != WARM) {
		float green = smoothstep(.035,.23,c.g-c.b) * smoothstep(.018,.148,c.g-c.r);
		float pink = smoothstep(.061,.29,c.r-c.g) * smoothstep(.024,.168,c.b-c.g);
		float chroma = mix(mix(.595, .664, night), mix(.825, .757, night), rural);
		pigment = (chroma + red * mix(.209,.075,rural) + rim * .065 + night * .042 + .18 * flame + .22 * pink)
				* (1. - green * mix(.24,.06,rural));
		mono = mix(mono, vec3(value) * vec3(.81,.965,.94), green * mix(.58,.26,rural));
		tint = rim * mix(vec3(-.018,.019,.024),vec3(-.001,.008,.009),rural) + blue * vec3(-.012,.007,.010);
		tint += green * mix(vec3(-.035,.006,.059),vec3(.026,.014,.018),rural) + red * vec3(.019,-.007,-.004);
		tint += pink * vec3(.047,.004,.018) + night * (1. - smoothstep(.15,.61,v)) * vec3(-.014,.001,.024);
		outline = mix(.22,.102,rural);
		edge = mix(.066,.029,rural);
		haze = mix(.026 + mist * .062, .009 + mist * .047, rural) * haze_scale;
		stock = mix(vec3(.034,.033,.016),vec3(.011,.009,.006),rural);
	}
	vec3 ink = mono + (c - vec3(v)) * pigment + tint;
#ifdef WASH_DETAIL
	vec2 x = vec2(pixel.x, 0.);
	vec2 y = vec2(0., pixel.y);
	float high = max(max(grey(texture(page, uv + x).rgb), grey(texture(page, uv - x).rgb)),
		max(grey(texture(page, uv + y).rgb), grey(texture(page, uv - y).rgb)));
	ink = mix(ink, black, smoothstep(.062, .48, high - v) * outline);
#endif
	if (ash) {
		haze *= (1. - .26 * night) * (1. - smoothstep(.46, .81, v));
		ink = mix(ink, mix(vec3(.626,.63,.587), vec3(.254,.326,.369), night), haze * (1. - .60 * red));
		ink += smoothstep(.2,.78,mist) * .085 * haze_scale * night * vec3(.33,.46,.52) * (1.-smoothstep(.04,.42,v));
	} else {
		haze *= (1. - .31 * night) * (1. - smoothstep(.47, .83, v));
		ink = mix(ink, mix(vec3(.793,.723,.578), vec3(.244,.279,.315), night), haze * (1. - .55 * red));
	}
	if (wash_style == ROUGH || wash_style == RURAL) {
		vec3 air = mix(mix(vec3(.875,.741,.549),vec3(.439,.498,.58),night),
				mix(vec3(.906,.937,.839),vec3(.42,.6,.65),night), rural);
		float veil = mix(mix(.084,.058,night), mix(.069,.045,night) + dawn * .054, rural);
		float upper = smoothstep(.34, 1., 1. - uv.y + .16 * (mist - .5));
#ifdef WASH_DETAIL
		float streak = paper(uv * vec2(3., 17.) + 1.7 * mist);
		float small = paper(uv * vec2(18., 61.) + .46 * mist);
#else
		float streak = .5;
		float small = .5;
#endif
		float strength = haze_scale * air_scale * veil * (.23 + .77 * upper) * (.50 + mist * .68 + streak * .19 + small * .11);
		ink = mix(ink, air, strength * (1. - .4 * flame));
	}
	ink *= 1. - edge * smoothstep(.33,.73,length((uv - .5) * vec2(.95,1.)));
	ink += dot(stock, grain_rgb) * (1. - .32 * night);
	return mix(c, ink, ink_strength);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 at = ground_origin + ground_x * uv.x + ground_y * uv.y;
	vec2 s = floor(FRAGCOORD.xy);
	vec3 c = texture(page, uv).rgb;
	if (district_rect.z > 0.) {
		// A wider transition for the air than for wear on the ground. Only
		// at a boundary does more than one style contribute to the same pixel.
		vec3 w = districts_at(at, 2.6);
		// Keep the centre of a narrow gate or bridge clear of paper even
		// when the coarser air mask spans a few cells of the next street.
		vec4 shares = smoothstep(vec4(0.11), vec4(0.89), vec4(w, district_base(w)));
		shares /= dot(shares, vec4(1.0));
		vec3 result = vec3(0.);
		for (int i = 0; i < 4; i++) {
			float weight = shares[i];
			if (weight > 0.) {
				int style = ivec4(district_styles, map_style)[i];
				result += weight * wash(c, uv, SCREEN_PIXEL_SIZE, s, style, style == ROUGH ? 1. : 0.);
			}
		}
		COLOR = vec4(result, 1.);
	} else {
		float local = district_at(at, 3.2);
		if (map_style == CLEAR && local <= 0.) {
			discard;
		}
		int style = map_style == CLEAR ? district_style : map_style;
		float clear = map_style == CLEAR ? 1. - local : (district_style == CLEAR ? local : 0.);
		float rough = style == ROUGH ? 1. : (district_style == ROUGH ? local : 0.);
		COLOR = vec4(mix(wash(c, uv, SCREEN_PIXEL_SIZE, s, style, rough), c, clear), 1.);
	}
}
