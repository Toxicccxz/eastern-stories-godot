uniform vec4 room_bounds;
uniform float room_wear : hint_range(0.0, 1.0) = 1.0;
varying vec3 place;
varying vec3 normal_room;
void vertex(){
	place=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
#ifdef ROOM_REVEAL
	world_vertex = place;
#endif
	normal_room = normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz);
}
float tooth(vec2 p){
	vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float stain(vec2 p){
	vec2 i=floor(p);
	vec2 u=fract(p);
	u=u*u*(3.0-2.0*u);
	return mix(mix(tooth(i),tooth(i+vec2(1.,0.)),u.x),mix(tooth(i+vec2(0.,1.)),tooth(i+1.),u.x),u.y);
}
void fragment(){
#ifdef ROOM_REVEAL
	float show = show_reveal(place, toward_eye);
	if (show >= 1.0 || dithered_out(local_reveal(place, normal_room), show, FRAGCOORD.xy, VIEWPORT_SIZE)) {
		discard;
	}
#endif
	vec2 wall_extent = room_bounds.zw;
	vec2 p=abs(normal_room.x)>.6?place.zy:place.xy;
	if(abs(normal_room.y)>.6){p=place.xz;}
	float bed=stain(p*1.35)*.53+stain(p*4.7)*.24+stain(p*12.4)*.17+stain(p*37.1)*.06;
	float flow=stain(p*vec2(8.7,.79))*0.6+stain(p*vec2(28.4,2.3))*.4;
	float grit=tooth(floor(p*48.0));
	float old=smoothstep(.43,.69,bed+.13*(flow-.5)+grit*.049);
	float streaks=smoothstep(.53,.75,flow+bed*.17);
	float upper=smoothstep(2.46,3.95,place.y+flow*.61);
	float lower=1.0-smoothstep(.20,1.86,place.y+(bed-.52)*1.56-flow*.26);
	float corner=(1.-smoothstep(0.,1.9,length(wall_extent-abs(place.xz-room_bounds.xy))));
	float wash=clamp(.14*old+.09*streaks*(upper+lower)+.31*lower+.23*upper+.22*corner,0.,1.);
	vec3 clay=COLOR.rgb;
	float lime=smoothstep(.16,.29,clay.g);
	vec3 brown=vec3(.51,.40,.31);
	clay*=mix(vec3(1.02,1.0,.989),brown,wash*lime);
	clay*=1.+(bed-.5)*.32+(grit-.5)*.10;
	float patch=bed+flow*.105+grit*.065+lower*.14+upper*.12;
	float salt=smoothstep(.76,.775,patch)*(1.-smoothstep(.787,.812,patch));
	clay=mix(clay,vec3(.115,.088,.057),smoothstep(.811,.854,patch)*lime*.34);
	clay+=vec3(.048,.043,.027)*salt*lime;
	float flake=stain(p*5.7+vec2(8.2,3.1))*.7+flow*.14+grit*.16;
	float loss=smoothstep(.73,.80,flake);
	vec3 timber=COLOR.rgb*(.85+.21*bed+.14*flow-.14*old);
	timber=mix(timber,vec3(.265,.18,.103),loss*.46);
	if (abs(normal_room.y)>.6) {
		float run=abs(place.z-room_bounds.y)>wall_extent.y-0.05?place.x:place.z;
		float s=stain(p*vec2(2.0,17.0))*.45+stain(p*vec2(8.0,38.0))*.55;
		timber*=.74+.46*s;
		timber*=1.-.43*(1.-smoothstep(.005,.019,abs(fract(run*.27+bed*.006)-.5)));
	}
	vec3 clean=COLOR.rgb*(1.+.12*(bed-.5)-.07*lower-.06*upper);
	ALBEDO=mix(clean,mix(timber,clay,lime),room_wear);
	ROUGHNESS=.98;
}
