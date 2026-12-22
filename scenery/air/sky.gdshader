shader_type spatial;
render_mode unshaded, fog_disabled;

// This material lives on the distant matte, behind every unit and the bridge.
uniform sampler2D vista : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D mist : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.);
uniform int region;
uniform float seconds;
uniform vec2 start;
uniform float gust;
uniform float origin;
uniform float sweep;

float shaft(float x, float y, float base, float angle) {
	float height = .37-y;
	float width = .0025+.096*max(height,0.);
	float d = abs(x-base-height*angle)/width;
	return (1.-smoothstep(.15,1.,d))*smoothstep(.0,.045,height)*(1.-smoothstep(.09,.35,height));
}

void fragment(){
	vec2 p=UV;
	float t=seconds;
	vec2 wind=start+vec2(-.009*t,.0007*t);
	float veil=texture(mist,p*vec2(1.81,4.4)+wind).r;
	float tuft=texture(mist,p*vec2(4.,9.)+wind*1.8).r;
	float shape=veil*.72+tuft*.28;
	float plume=smoothstep(.31,.70,shape);
	float locality=1.-smoothstep(.01,.29,abs(p.x-origin));
	float surge=locality*gust;
	float upper=1.-smoothstep(.10,.31,p.y);
	float haze=1.-smoothstep(.03,.28,abs(p.y-.355));
	float side=smoothstep(.02,.27,abs(p.x-.5));
	bool hot=region==0 || region==4 || region==6;
	if(hot){
		// Refraction is restricted to the distant slopes and horizon.
		float wave=texture(mist,vec2(p.x*6.,p.y*25.+t*.29)).r-.5;
		p.x+=wave*(region==4?.00185:.0012)*haze;
	}
	vec3 base=texture(vista,p).rgb*tint;
	vec3 light=vec3(1.,.95,.84);
	vec3 color=base;
	if(region==3 || region==5){
		// Passing light from harbor cranes or the city's moving searchlights.
		vec3 beam=region==3?vec3(1.,.80,.54):vec3(.44,.89,1.);
		float fan=shaft(p.x,p.y,origin,sweep*.79);
		float lamp=1.-smoothstep(.0,.036,length((p-vec2(origin,.36))*vec2(1.78,1.)));
		color+=beam*gust*(.28*fan*(.52+plume)+lamp*.49);
		float lit=smoothstep(.58,.93,max(base.r,base.b))*smoothstep(.20,.54,p.y);
		color+=beam*lit*side*smoothstep(.50,.71,tuft)*.15;
		color+=vec3(.50,.68,.91)*surge*upper*plume*.15;
	}else if(region==4){
		// Hot seams glow under wind-driven ash and intermittent eruptions.
		float seam=smoothstep(.21,.71,base.r-base.b);
		float lift=texture(mist,p*vec2(4.,1.7)+vec2(start.x,t*.051)).r;
		color+=vec3(.42,.17,.038)*seam*(.16+.42*lift+surge);
		color+=vec3(1.,.28,.036)*surge*lift*haze*.50;
		color=mix(color,vec3(.16,.10,.17),upper*plume*.28);
	}else{
		bool ice=region==1;
		if(ice || region==7) light=vec3(.80,.94,1.);
		if(hot) light=vec3(1.,.79,.49);
		float cloud=smoothstep(.40,.69,shape)*upper;
		color=mix(color,light,cloud*(hot?.18:.32));
		float bank=haze*plume*(.06+side*.095+surge*(hot?.38:.25));
		if(region==2 || region==8){
			// Break shafts into fine streaks like light through trees.
			float ray=texture(mist,vec2((p.x+p.y*.26)*6.+wind.x,.31+t*.003)).r;
			color+=light*(.025+surge*.21)*smoothstep(.4,.69,ray)*haze;
			bank*=.76;
		}
		if(region==7 || region==2 || region==8){
			float water=smoothstep(.04,.26,base.b-base.r)*smoothstep(.35,.75,p.y);
			float foam=texture(mist,p*vec2(12.,110.)+vec2(t*.04,t*.25)).r;
			color+=light*water*smoothstep(.61,.79,foam)*.43;
		}
		color=mix(color,light,bank);
	}
	ALBEDO=color;
}
