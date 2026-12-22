// Tile-local road coordinates always run from -3 to +3 m. Every structural
// repeat divides six metres so recycling a bridge tile never shifts its seams.
uniform sampler2D road_art: source_color,filter_linear_mipmap,repeat_enable;
uniform vec3 base : source_color;
uniform vec3 bank : source_color;
uniform int region;
varying vec3 p;

float hash(vec2 a){
	vec3 q=fract(a.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float grain(vec2 a){
	vec2 g=floor(a), t=fract(a); t=t*t*(3.-2.*t);
	return mix(mix(hash(g),hash(g+vec2(1,0)),t.x),mix(hash(g+vec2(0,1)),hash(g+1.),t.x),t.y);
}
float line(float d,float w){
	float aa=clamp(fwidth(d)*.62,.002,.055);
	return 1.-smoothstep(w-aa,w+aa,abs(d));
}
float cycle(float d,float period){return mod(d+period*.5,period)-period*.5;}

// Tiny seams and fast-moving detail resolve into the base material in the distance.
vec3 bed(vec2 uv, float grit, float grime, float edge, out vec3 trim, out float rough){
	float x=abs(uv.x);
	float z=uv.y+3.;
	float near_detail=1.-smoothstep(.038,.16,fwidth(z));
	float fine=1.-smoothstep(.009,.064,fwidth(z));
	float grain_light=grime-.5;
	vec3 photo=texture(road_art,vec2(.5+uv.x/7.66,z/6.)).rgb;
	float value=dot(photo,vec3(.30,.52,.18));
	float tracks=1.-smoothstep(.065,.245,abs(x-.69));
	float shoulder=1.-smoothstep(.13,.15,abs(x-3.28));
	vec3 road=vec3(0.);
	trim=vec3(0.);
	rough=.85;
	if(region==0 || region==6){
		// Sun-baked limestone with staggered blocks and a brass border inlaid in dark stone.
		float h=region==0?2.:1.5;
		float row=floor(z/h);
		vec2 grid=vec2(uv.x/1.84+.5+.5*mod(row,2.),z/h);
		vec2 gap=(.5-abs(fract(grid)-.5))*vec2(1.84,h);
		float d=min(gap.x,gap.y)+grain_light*.027;
		float tile=hash(floor(grid))-.5;
		float sand=smoothstep(.42,.93,grime+edge*.32);
		vec3 rock=region==6?vec3(.636,.451,.294):vec3(.655,.435,.319);
		road=rock*(.685+.50*value+.19*grain_light+.142*tile);
		road*=1.-near_detail*(.38*line(d,.017)-.16*line(d-.04,.018));
		road=mix(road,vec3(.821,.603,.362),sand*.24);
		road*=1.-tracks*(.048+.055*grime);
		float inlay=line(x-3.24,.127);
		float lozenge=abs(cycle(z,.5))*.56+abs(x-3.24);
		float filigree=max(line(lozenge-.094,.014),line(abs(x-3.24)-.129,.016));
		road=mix(road,region==6?vec3(.153,.297,.273):vec3(.414,.207,.129),inlay*.78);
		road=mix(road,vec3(.98,.724,.316),filigree*near_detail*.89);
	}else if(region==1){
		// Arctic runway. Grip strips, transverse expansion joints and wind-blown snow.
		float frost=smoothstep(.395,.86,grime+.34*edge-.195*tracks);
		float groove=abs(cycle(z,2.));
		float plate=abs(cycle(x+.51,1.02));
		float joint=max(line(groove,.042),line(plate,.013)) * near_detail;
		float tread=line(cycle(z+abs(x-.69)*.78,.25),.032)*tracks*fine;
		road=vec3(.384,.52,.622)*(.71+.55*value+.17*grain_light);
		road*=1.-joint*.42-tread*.29+.18*line(groove-.075,.024)*near_detail;
		road=mix(road,vec3(.785,.869,.912),.06+.68*frost);
		road=mix(road,vec3(.125,.252,.35),shoulder*.84);
		road+=vec3(.326,.50,.60)*shoulder*line(cycle(z+.87*x,.50),.102)*near_detail;
		rough=mix(.52,.94,frost);
	}else if(region==2 || region==8){
		// Laid stone. Chipped joints collect moss in the valley and clay at the keep.
		float row=floor(z/.75);
		vec2 grid=vec2(uv.x/1.19+.5+.5*mod(row,2.),z/.75);
		vec2 border=(.5-abs(fract(grid)-.5))*vec2(1.19,.75);
		float d=min(min(border.x,border.y),.72*(border.x+border.y)-.037)+.041*grain_light;
		float slab=(hash(floor(grid))-.5)*near_detail;
		road=(region==2?vec3(.444,.516,.428):vec3(.614,.406,.343))*(.72+value*.53+.18*slab+.155*grain_light);
		road*=1.-(.44*line(d,.018)-.164*line(d-.044,.017))*near_detail;
		float moss=smoothstep(.55,.92,grime+.24*edge+.19*line(d,.066)*near_detail);
		road=mix(road,region==2?vec3(.313,.438,.126):vec3(.693,.299,.143),.64*moss);
		float rim=line(x-3.24,.124);
		road=mix(road,vec3(.176,.225,.207),rim*.69);
		road+=vec3(.57,.464,.253)*line(abs(x-3.24)-.083,.016);
		road*=1.-.055*tracks;
	}else if(region==3 || region==7 || region==4){
		// Shipyard steel, bolted rails, drainage slats and angled safety paint.
		float joint=abs(cycle(z,1.5));
		float panel=abs(cycle(x+.62,1.24));
		float seam=max(line(joint,.023),line(panel,.019))*near_detail;
		float bolt=length(vec2(panel-.095,joint-.104));
		float band=line(joint,.12)*near_detail;
		float metal=.68+value*.56+.15*grain_light+.09*(grit-.5);
		road=(region==4?vec3(.397,.293,.341):vec3(.365,.455,.519))*metal;
		road*=1.-.26*band-.47*seam-.12*tracks;
		road+=vec3(.105)*line(joint-.105,.016)*near_detail;
		road+=vec3(.145)*(line(bolt,.029)-1.8*line(bolt-.043,.013))*fine;
		float grate=line(x-1.49,.095);
		road*=1.-grate*(.32+.38*line(cycle(z,.15),.036)*fine);
		float hazard=smoothstep(-.02,.02,cycle(z+.79*x,.5));
		road=mix(road,mix(vec3(.116,.133,.153),vec3(.99,.603,.087),mix(.44,hazard,near_detail)),shoulder*.91);
		if(region==4) trim=vec3(1.,.16,.009)*grate*(.22+.67*line(cycle(z,.15),.026)*fine);
		rough=.58;
	}else{
		// A continuous asphalt expressway with tire wear, inset studs and a neon curb.
		road=vec3(.191,.244,.334)*(.85+value*.32+.28*grain_light+.32*(grit-.5));
		road*=1.-.25*tracks-.088*edge;
		road+=vec3(.11,.136,.15)*line(x-3.23,.16);
		road*=1.-.56*line(x-3.23,.10);
		float stud=line(cycle(z,1.),.089)*line(x-3.23,.054)*near_detail;
		trim=vec3(.12,.79,1.)*(.49*line(x-3.62,.028)+stud);
		rough=.37;
	}
	return road*(1.-.13*edge)+base*.039;
}

vec3 railing(vec3 paint){
	if(region==6) return mix(paint,vec3(.41,.28,.105),.32);
	if(region==1) return mix(paint,vec3(.36,.47,.57),.36);
	if(region==8) return mix(paint,vec3(.42,.114,.063),.4);
	if(region==5) return mix(paint,vec3(.047,.125,.226),.45);
	return paint;
}

vec3 paint_lanes(vec3 stone,float x,float edge,float paint,out vec3 ink,out float marking,out float divider){
	// Painted lane markings follow the continuous six metre deck sections.
	float lane=smoothstep(1.88,1.94,x);
	ink=p.x<0.?vec3(.015,.39,1.):vec3(1.,.55,.014);
	float cadence=mod(p.z+3.,1.);
	divider=line(x-1.9,.029)*smoothstep(.24,.32,cadence);
	float chevron=mod(p.z+3.,3.)-.86-abs(x-2.78)*1.14;
	float arrow=line(chevron,.136)*step(abs(x-2.78),.408);
	// Recess the markings so yellow paint remains legible in snow and direct sun.
	float keyline=line(x-1.9,.048)*smoothstep(.21,.29,cadence);
	float backing=line(chevron,.193)*step(abs(x-2.78),.426);
	stone*=1.-max(keyline,backing)*.50;
	float margin=line(x-3.49,.042);
	marking=max(arrow,margin);
	stone=mix(stone,ink,lane*(.083+.06*edge));
	stone=mix(stone,ink,marking*paint);
	stone=mix(stone,vec3(1.,.66,.021),divider*paint);
	return stone;
}
