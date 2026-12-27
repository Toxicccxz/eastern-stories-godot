shader_type spatial;
render_mode depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "cloud_noise.gdshaderinc"
#include "room_floor.gdshaderinc"

uniform vec3 dark_wood : source_color;
uniform vec3 timber : source_color;
uniform vec3 worn_wood : source_color;

void fragment() {
	bool aged = room_bounds.z > 0.0;
	// UV in metres on this board, UV2 holds its length and a stable seed.
	vec2 batch = speck(vec2(floor(UV2.y + 0.5), 19.1));
	vec2 cut = speck(batch * 57.0);
	float pixel = max(fwidth(UV.x), fwidth(UV.y));
	float detail = 1.0 - smoothstep(0.028, 0.074, pixel);
	vec2 p = UV + batch * 37.0;

	// The grain parts around a knot, curling back together past it.
	vec2 eye = UV - vec2(UV2.x * (0.25 + cut.x * 0.5), 0.13 + cut.y * 0.24);
	float radius = length(eye * vec2(0.46, 1.0));
	float knot = smoothstep(0.65, 0.9, batch.y);
	float bow = fold(p * vec2(0.53, 2.0));
	p.y += 0.11 * bow - eye.y * knot * (1.0 - smoothstep(0.035, 0.25, radius));
	float ribbon = fold(p * vec2(0.92, 8.0));
	float fibre = fold(p * vec2(2.2, 27.0));
	float ring = 1.0 - smoothstep(0.0, 0.09, abs(ribbon + fibre * 0.16 - 0.75));
	float polish = smoothstep(0.0, 0.88, COLOR.r) * (0.68 + 0.32 * bow);
	float stain = 0.12 + 0.36 * batch.x + 0.32 * ribbon + 0.20 * bow;
	vec3 wood = mix(dark_wood, timber, stain);
	wood = mix(wood, worn_wood, 0.44 * stain * stain + (aged ? 0.32 : 0.49) * polish);
	wood *= 1.0 + detail * (0.23 * (fibre - 0.5) - 0.15 * ring);
	wood *= 1.0 - 0.45 * knot * (1.0 - smoothstep(0.018, 0.065, radius));

	// Bruised edges and the small bevel still catching the window light.
	vec2 edge = min(UV, vec2(UV2.x, 0.5) - UV);
	float lip = min(edge.x, edge.y) - (fibre - 0.5) * 0.009;
	float joint = 1.0 - smoothstep(0.001, 0.019 + 0.4 * min(0.04, pixel), lip);
	float bevel = 1.0 - smoothstep(0.003, 0.048, lip);
	wood *= 1.0 - (aged ? 0.10 + 0.25 * detail : 0.18 + 0.46 * detail) * joint;
	wood *= 1.0 + (aged ? 0.055 : 0.17) * (bevel - joint) * detail;

	// Old iron nail heads, with a narrow dark ring where they have sunk in.
	vec2 offset = edge - vec2(0.09 + cut.x * 0.04, 0.1 + batch.y * 0.04);
	float hole = length(offset);
	float nail = (1.0 - smoothstep(0.012, 0.034, hole)) * detail;
	wood *= 1.0 - (aged ? 0.35 : 0.56) * detail * (1.0 - smoothstep(0.021, 0.048, hole));
	wood = mix(wood, dark_wood * (0.65 + 0.7 * cut.y - offset.y * 18.0), nail);

	vec2 tilt = sign(UV - vec2(UV2.x, 0.5) * 0.5) * (1.0 - smoothstep(vec2(0.0), vec2(0.044), edge));
	tilt.y += (ribbon - 0.5) * 0.37;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(tilt.x, 0.0, tilt.y) * 0.16 * detail);
	ALBEDO = wood;
	if (aged) {
		vec2 margin = room_bounds.zw - abs(ft - room_bounds.xy);
		vec2 fade = smoothstep(vec2(-0.2), vec2(2.6), margin);
		ALBEDO *= mix(vec3(0.55, 0.61, 0.69), vec3(1.0), fade.x * fade.y);
		// A worn, honey-coloured walk and a few drier scuffs in the sheltered corners.
		vec2 surface=floor(ft*44.)/44.;
		float basin=fold(surface*vec2(.47,.63)+3.1)*.46+fold(surface*1.83)*.275+fold(surface*4.6)*.16+fold(surface*10.15)*.105;
		float dirt=fold(surface*vec2(2.9,7.3)+1.7)*.40+fold(surface*vec2(7.2,13.7))*.26+fold(surface*vec2(.5,1.8)+6.2)*.34;
		float tooth=speck(floor(ft*55.0)).r;
		float edge_soil=1.0-smoothstep(0.1,3.6,min(margin.x,margin.y)-1.15*(basin-.5));
		float blot=basin*.82+dirt*.18+.16*edge_soil+.044*(tooth-.5)-polish*.08;
		float spill=smoothstep(.568,.602,blot);
		float bleed=smoothstep(.548,.581,blot)*(1.-smoothstep(.581,.599,blot));
		float pit=smoothstep(.60,.75,dirt+.10*basin+.094*joint-.09*polish);
		float grit=smoothstep(.66,.88,dirt*.6+basin*.38+tooth*.18);
		vec3 dry=ALBEDO*(.91+.20*dirt+.21*(fibre-.5));
		dry*=1.0-.16*joint;
		dry*=1.-.13*spill*room_wear-.075*bleed*room_wear-.105*pit*room_wear;
		dry=mix(dry,vec3(.067,.047,.032),grit*.28*room_wear);
		float scratch=smoothstep(.78,.89,fold(p*vec2(1.9,75.))*.63+fibre*.37)*detail;
		dry+=vec3(.127,.109,.082)*scratch;
		dry*=mix(vec3(1.),vec3(.70,.79,.81),edge_soil*.63*room_wear);
		dry+=vec3(.036,.028,.021)*polish;
		ALBEDO=dry*(.856+.315*basin);
		ALBEDO *= contact_shade(ft);
	}
	ROUGHNESS = (aged ? 0.96 - polish * 0.06 - 0.04 * batch.y : 0.74 - polish * 0.26 - 0.13 * batch.y) + 0.068 * ribbon + 0.10 * joint;
	SPECULAR = (aged ? 0.085 + 0.04 * polish : 0.27 + 0.12 * polish) + 0.36 * nail;
}
