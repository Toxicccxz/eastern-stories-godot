shader_type canvas_item;
uniform float sec = 0.0;

#include "res://ui/world/death/noise.gdshaderinc"

float haze(vec2 p) {
	float q=noise_at(p)*.49;
	p=mat2(vec2(1.62,1.28),vec2(-1.28,1.62))*p;
	q+=noise_at(p)*.26;
	q+=noise_at(p*2.03)*.14;
	q+=noise_at(p*4.08)*.073;
	q+=noise_at(p*8.10)*.037;
	return q;
}
void fragment(){
	vec2 p=floor(UV*vec2(960.,540.)*.67)/.67;
	vec2 q=p-vec2(480.,103.);
	float along=abs(q.x)/480.;
	float s=sec*.18;
	float n=haze(vec2(p.x/154.+.43*s,p.y/41.+.05*s)+4.87);
	float u=haze(vec2(p.x/91.-s,p.y/17.+n*3.4));
	float shroud=mix(u,n,.53);
	float disk=1.-smoothstep(67.,73.,length(q));
	float cloud=smoothstep(.33,.69,shroud+.058)*(.21+.79*smoothstep(23.,68.,abs(q.y+q.x*.14)))*(1.-smoothstep(117.,172.,p.y));
	float bleed=smoothstep(.55,.97,along);
	float ash=1.-smoothstep(.0,75.,abs(p.y-211.+35.*(n-.5)));
	float vapor=ash*smoothstep(.2,.7,shroud)*.57;
	float edges=smoothstep(.72,1.28,length(vec2(q.x/480.,(p.y-228.)/280.)));
	float shadows=(.23+.7*cloud)+.16*bleed;
	shadows*=1.-smoothstep(176.,282.,p.y);
	shadows+=.52*edges;
	float tint=clamp(shadows,0.,.92);
	tint*=1.-.3*disk;
	float a=tint+vapor*(1.-tint);
	vec3 ink=mix(vec3(.003,.013,.022),vec3(.45,.56,.56),vapor/max(.001,a));
	COLOR=vec4(ink,a);
}
