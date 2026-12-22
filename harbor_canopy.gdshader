shader_type spatial;
render_mode cull_disabled;
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 ray=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,n),0.0)).xyz;
	float edge=pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.);
	float horizon=smoothstep(-.14,.24,ray.y);
	vec3 reflected=mix(vec3(.045,.085,.11),vec3(.31,.51,.6),horizon);
	float strip=1.0-smoothstep(.01,.075,abs(ray.y-.21+.11*ray.x));
	ALBEDO=vec3(.065,.13,.16);
	EMISSION=reflected*(.34+.52*edge)+vec3(.25,.36,.38)*strip;
	ROUGHNESS=.19;
	METALLIC=.35;
}
