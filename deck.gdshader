shader_type spatial;
#include "res://scenery/road_surface.gdshaderinc"
void vertex(){p=VERTEX;}
void fragment(){
	float x=abs(p.x);
	vec2 q=p.xz+vec2(1.,3.);
	float coarse=grain(q*1.84)*.65+grain(q*5.)*.35;
	float grit=grain(q*46.);
	float grime=coarse*.76+grit*.24;
	float edge=smoothstep(2.7,3.98,x);
	float paint=mix(.58,1.,smoothstep(.16,.56,grime));
	vec3 trim;
	float surface_rough;
	vec3 stone=bed(p.xz,grit,grime,edge,trim,surface_rough);
	vec3 ink;
	float marking,divider;
	stone=paint_lanes(stone,x,edge,paint,ink,marking,divider);
	float led=float(region==4)*line(x-3.46,.023)+float(region==5)*line(x-3.67,.024);
	bool deck=x<3.8 && p.y<.001 && p.y>-.03;
	ALBEDO=deck?stone*.87:railing(COLOR.rgb)*.81;
	EMISSION=deck?trim+bank*led+ink*.43*marking+vec3(.48,.25,.004)*divider:COLOR.rgb*UV.x;
	ROUGHNESS=deck?surface_rough:.45;
}
