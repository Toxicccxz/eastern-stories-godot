// Thin washes over the rendered world. Work in the canvas's display colours so the
// material palette and the sky share one ink ramp. The light pass needs one fetch.
uniform float night;
uniform bool outdoor;
uniform float paper_fog = 1.0;
uniform vec3 air;
uniform float veil;
uniform float chroma;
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

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 s = floor(FRAGCOORD.xy);
	vec3 c = texture(page, uv).rgb;
	float v = grey(c);
	float noise = (grain(s) - .5) * grain_weight;
	float fibres = (paper(s * vec2(.24, .82)) - .5) * grain_weight;
	float fleck = (paper(s * vec2(.058, .13)) - .5) * grain_weight;
	float mist = .6 * paper(s * vec2(.003, .009) + 36.5) + .4 * paper(s * vec2(.006, .018) + 2.7);
	float lift = outdoor ? (.016 + .02 * (1. - night)) * smoothstep(.005, .3, v) : 0.;
	float value = clamp(v + lift + .019 * fleck + .011 * fibres + .009 * noise, 0., 1.);
	vec3 black = mix(vec3(.095, .100, .083), vec3(.072, .078, .11), night);
	vec3 smoke = mix(vec3(.343, .329, .286), vec3(.310, .300, .311), night);
	vec3 dust = mix(vec3(.693, .645, .531), vec3(.733, .607, .461), night);
	vec3 white = mix(vec3(.989, .966, .85), vec3(1., .93, .762), night);
	vec3 ramp = mix(black, smoke, smoothstep(.0, .404, value));
	ramp = mix(ramp, dust, smoothstep(.267, .695, value));
	ramp = mix(ramp, white, smoothstep(.574, .98, value));
	vec3 mono = mix(ramp, vec3(value), .48);
	float red = smoothstep(.116, .35, c.r - c.g);
	float rim = smoothstep(.01, .24, c.g - c.r);
	float flame = night * smoothstep(.36, .70, c.r) * smoothstep(.14, .29, c.r - c.b);
	float blue = smoothstep(.025, .162, c.b - c.r);
	float pigment = .625 + red * .175 + rim * .175 + night * .04 + .115 * flame;
	vec3 tint = rim * vec3(-.032, .031, .04) + blue * vec3(-.009, .002, .017);
	if (outdoor) {
		// Preserve blossom pinks and the cooler underside of foliage.
		float green = smoothstep(.035, .23, c.g - c.b) * smoothstep(.018, .148, c.g - c.r);
		float pink = smoothstep(.061, .29, c.r - c.g) * smoothstep(.024, .168, c.b - c.g);
		pigment = (chroma + red * .129 + rim * .065 + night * .042 + .18 * flame + .22 * pink) * (1. - green * .24);
		mono = mix(mono, vec3(value) * vec3(.81, .965, .94), green * .58);
		tint = rim * vec3(-.018, .019, .024) + blue * vec3(-.012, .007, .010) + green * vec3(-.035, .006, .059);
		tint += pink * vec3(.047, .004, .018) + night * (1. - smoothstep(.15, .61, v)) * vec3(-.014, .001, .024);
	}
	vec3 ink = mono + (c - vec3(v)) * pigment + red * vec3(.019, -.007, -.004) + tint;
#ifdef WASH_DETAIL
	vec2 x = vec2(SCREEN_PIXEL_SIZE.x, 0.);
	vec2 y = vec2(0., SCREEN_PIXEL_SIZE.y);
	float high = max(max(grey(texture(page, uv + x).rgb), grey(texture(page, uv - x).rgb)),
		max(grey(texture(page, uv + y).rgb), grey(texture(page, uv - y).rgb)));
	ink = mix(ink, black, smoothstep(.062, .48, high - v) * .185);
#endif
	float haze = outdoor ? paper_fog * (.047 + mist * .091) : .029 + mist * .079;
	haze *= (1. - .31 * night) * (1. - smoothstep(.47, .83, v));
	ink = mix(ink, mix(vec3(.793, .723, .578), vec3(.244, .279, .315), night), haze * (1. - .55 * red));
	if (outdoor) {
		float upper = smoothstep(.34, 1., 1. - uv.y + .16 * (mist - .5));
		float streak = paper(uv * vec2(3., 17.) + 1.7 * mist);
		float small = paper(uv * vec2(18., 61.) + .46 * mist);
		float strength = paper_fog * veil * (.23 + .77 * upper) * (.50 + mist * .68 + streak * .19 + small * .11);
		ink = mix(ink, air, strength * (1. - .4 * flame));
	}
	float edge = smoothstep(.33, .73, length((uv - .5) * vec2(.95, 1.0)));
	ink *= 1. - edge * (outdoor ? .066 : .09);
#ifdef WASH_DETAIL
	vec3 b2 = textureLod(page, uv, 2.9).rgb;
	vec3 b3 = textureLod(page, uv, 4.8).rgb;
	vec3 b4 = textureLod(page, uv, 6.2).rgb;
	vec3 glow = max(b2 - .608, vec3(0.)) * .09 + max(b3 - .461, vec3(0.)) * .16 + max(b4 - .32, vec3(0.)) * .13;
	ink += glow * mix(.32, .91, night) * (1. - smoothstep(.63, .95, v));
#endif
	vec3 stock = outdoor ? vec3(.028, .026, .016) : vec3(.025, .020, .010);
	ink += dot(stock, vec3(noise, fibres, fleck)) * (1. - (outdoor ? .32 : .30) * night);
	COLOR = vec4(ink, 1.);
}
