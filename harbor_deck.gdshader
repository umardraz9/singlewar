shader_type spatial;
#include "res://scenery/road_surface.gdshaderinc"
varying vec3 wet_world;
uniform vec3 fixture_positions[4];
uniform vec3 fixture_axes[4];
uniform bool polished_practicals=false;
uniform float wet_time=0.;
void vertex(){p=VERTEX;wet_world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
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
	float led=float(region==4)*line(x-3.46,.023);
	bool deck=x<3.8 && p.y<.001 && p.y>-.03;
	vec3 reflection=vec3(0.);
	const vec3 glow_cols[4]=vec3[4](vec3(1.,.65,.35),vec3(.43,.68,1.),vec3(1.,.65,.35),vec3(.43,.68,1.));
	float rough=.64;
	if (deck) {
		vec2 xy=wet_world.xz;
		float rivulet=grain(xy*vec2(2.31,.71))*.76+grain(xy*vec2(4.3,2.0))*.24;
		float pooled=smoothstep(.59,.76,rivulet+.17*edge);
		float patch=smoothstep(.31,.58,rivulet);
		float film=patch*.44+pooled*.48;
		rough=mix(.89,.22,film);
		// Longer smooth pools mingle with the broken aggregate texture.
		stone*=mix(.94,.71,film);
		vec3 eye=normalize(CAMERA_POSITION_WORLD-wet_world);
		vec3 sheen=vec3(0.);
		vec3 pool_light=vec3(0.);
		float low=pow(max(0.,1.-eye.y),3.);
		float aggregate=grain(xy*vec2(5.,3.8));
		vec3 ripple_n=normalize(vec3((grit-.5)*.075,1.,sin(xy.y*7.7+wet_time*2.+rivulet*8.)*.038));
		for (int i=0;i<4;i++){
			vec3 beam=fixture_positions[i]-wet_world;
			float dst=length(beam);
			vec3 half_v=normalize(beam/max(.01,dst)+eye);
			vec3 stretch=normalize(mix(half_v,vec3(0.,1.,half_v.z*.40),.42));
			float facet=pow(max(0.,dot(stretch,ripple_n)),mix(77.,27.,rough));
			float glint=facet*pow(clamp(1.-dst*.095,0.,1.),1.55);
			vec3 lamp=fixture_positions[i];
			vec2 mirror=mix(lamp.xz,CAMERA_POSITION_WORLD.xz,lamp.y/max(1.,lamp.y+CAMERA_POSITION_WORLD.y));
			vec2 reflected=xy-mirror+vec2((aggregate-.5)*.14,0.);
			float stretched=exp(-dot(reflected*vec2(2.6,.81),reflected*vec2(2.6,.81)));
			if (polished_practicals) {
				float cone=smoothstep(.625,.90,dot(-beam/max(dst,.01),fixture_axes[i]));
				float falloff=cone/(1.+dst*dst*.105);
				pool_light+=glow_cols[i]*falloff*.31;
				sheen+=glow_cols[i]*(glint*.37+stretched*.29)*cone*(.16+.84*pooled)*(.68+low)*(.36+.64*aggregate);
			} else {
				sheen+=glow_cols[i]*(glint*.41+stretched*.22)*(.22+.78*pooled)*(.62+low)*(.44+.56*aggregate);
			}
		}
		vec2 drop=xy*vec2(7.5,5.6);
		float id=hash(floor(drop));
		float rr=length((fract(drop)-vec2(.5))*vec2(1.3,1.));
		float ring=line(rr-fract(wet_time*.68+id)*.45,.022)*.013*pooled;
		reflection=sheen+pool_light+vec3(ring);
	}
	ALBEDO=deck?stone*.87:railing(COLOR.rgb)*.81;
	EMISSION=deck?trim+reflection+bank*led+ink*.30*marking+vec3(.38,.18,.006)*divider:COLOR.rgb*UV.x*.22;
	ROUGHNESS=deck?rough:.41;
	SPECULAR=deck?.6:.36;
}