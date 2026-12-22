shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
	vec2 p=UV*2.0-1.0;
	float r=length(p);
	float angle=atan(p.y,p.x);
	float blade=pow(max(0.0,cos(angle*4.0)),6.0);
	float fade=smoothstep(0.05,0.32,r)*(1.0-smoothstep(.97,1.0,r));
	float tip=smoothstep(.937,.97,r);
	ALBEDO=mix(vec3(.105,.14,.15),vec3(.74,.62,.36),tip);
	ALPHA=(.08+.26*blade+.085*tip)*fade;
}
