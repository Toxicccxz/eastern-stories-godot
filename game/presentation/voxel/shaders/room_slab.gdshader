shader_type spatial;
render_mode diffuse_lambert,specular_disabled,cull_back;
varying vec3 face;
varying vec3 size3;
varying vec3 local;
#define ROOM_SLAB
#include "room_floor.gdshaderinc"
uniform vec3 forge;
void vertex(){
	ft = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	face=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
	size3=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local=VERTEX*size3;
}
float speck(vec2 p){
	vec3 h=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float chalk(vec2 p){
	vec2 i=floor(p);
	vec2 u=fract(p);
	u=u*u*(3.0-2.0*u);
	return mix(mix(speck(i),speck(i+vec2(1.,0.)),u.x),mix(speck(i+vec2(0.,1.)),speck(i+vec2(1.)),u.x),u.y);
}
void fragment(){
	vec3 col=COLOR.rgb;
	vec2 cell=floor(ft*60.)/60.;
	float soot=chalk(cell*.6)*.43+chalk(cell*1.9)*.3+chalk(cell*5.8)*.17+chalk(cell*16.9)*.1;
	float grain=chalk(cell*11.)*.63+chalk(cell*25.)*.37;
	float powder=speck(floor(ft*62.0));
	vec2 r=size3.xz*.5-abs(local.xz);
	float bead=1.-smoothstep(.007,.080,min(r.x,r.y)+.046*(grain-.5));
	vec2 margin=room_bounds.zw-abs(ft-room_bounds.xy);
	float edge=1.-smoothstep(.65,3.7,min(margin.x,margin.y)+2.*(soot-.5));
	float workshop=(1.-smoothstep(1.15,5.3,length(ft-forge.xy)+2.7*(soot-.5)))*forge.z;
	float smoke=smoothstep(.58,.72,soot+.17*edge+.17*workshop+.056*(powder-.5));
	float seam=1.-smoothstep(.003,.038,abs(chalk(cell*vec2(2.9,5.6)+soot*1.2)+grain*.23-.62));
	col*=.69+.35*soot+.24*grain+.17*(powder-.5);
	col*=1.-.35*smoke-.24*edge-.24*workshop-.12*bead;
	col+=vec3(.058,.051,.038)*seam*smoothstep(.36,.8,grain);
	col+=vec3(.049,.040,.031)*smoothstep(.72,.93,grain+powder*.13);
	col=mix(col,vec3(.047,.043,.039),.51*smoothstep(.70,.78,soot+.12*edge+.09*workshop));
	// A cared-for slab keeps fine grain, dressed edges and relief at the wall.
	vec3 stone=COLOR.rgb*(1.0+.11*(grain-.5)-.085*bead-.095*edge);
	ALBEDO=mix(COLOR.rgb*.85,mix(stone,col,room_wear),smoothstep(.0,.9,face.y));
	ROUGHNESS=.99;
	ALBEDO *= contact_shade(ft);
}
