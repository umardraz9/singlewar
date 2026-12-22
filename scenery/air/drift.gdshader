shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform int region;
uniform float seconds;
uniform float gust;
uniform vec3 color : source_color;
varying float opacity;
varying float glow;

void vertex(){
	float seed=INSTANCE_CUSTOM.x*6.283;
	float clock=seconds*(.76+.54*INSTANCE_CUSTOM.y);
	float sway=sin(seed+clock*1.43);
	bool leaf=region==2 || region==8;
	bool rising=region==4 || region==5;
	float speed=region==1?1.35:(leaf?.84:(rising?1.52:.66));
	vec3 center=MODEL_MATRIX[3].xyz;
	float y=mod(center.y+clock*speed*(rising?1.:-1.),10.);
	float width=length(MODEL_MATRIX[0].xyz);
	vec2 local=VERTEX.xy*width;
	if(leaf){
		float a=clock*2.3+seed;
		local*=vec2(.3+.7*abs(cos(a*.67)),1.8);
		local=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*local;
	}else if(rising) local*=vec2(.86,1.75);
	else if(region==6 || region==0) local.x*=1.65;
	center.x+=sway*(leaf?1.2:.55)+.77*sin(seconds*.54+seed)+gust*1.15;
	center.y=y;
	vec3 pos=(VIEW_MATRIX*vec4(center,1.)).xyz;
	VERTEX=vec3(local,0.);
	MODELVIEW_MATRIX=mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),vec4(pos,1.));
	opacity=smoothstep(.0,.95,y)*(1.-smoothstep(8.7,10.,y));
	opacity*=mix(.29,.93,smoothstep(1.7,5.,abs(center.x)));
	glow=.63+.37*sin(clock*3.2+seed);
}
void fragment(){
	vec2 p=UV*2.-1.;
	bool leaf=region==2 || region==8;
	if(leaf) p.x+=.26*p.y*p.y;
	float d=length(p);
	float alpha=1.-smoothstep(leaf?.55:.11,1.,d);
	vec3 ink=color;
	if(region==4 || region==5){
		alpha*=glow;
		ink+=vec3(.56,.43,.27)*(1.-smoothstep(.0,.42,d));
	}else if(leaf){
		ink*=.86+.22*glow-.22*step(0.,p.x);
	}else if(region!=1) alpha*=.66;
	ALBEDO=ink;
	ALPHA=opacity*alpha;
}
