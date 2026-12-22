shader_type spatial;
render_mode diffuse_lambert_wrap,specular_schlick_ggx;
varying vec3 local;
void vertex(){ local=VERTEX; }
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 v=normalize(VIEW);
	float edge=pow(1.0-clamp(dot(n,v),0.,1.),3.);
	float key=smoothstep(-.45,.92,dot(n,vec3(.75,.58,-.18)));
	float gloss=UV.y;
	// Broad sky reflection, a narrow softbox highlight and warm edge bounce.
	vec3 r=reflect(-v,n);
	float sky=smoothstep(.08,.36,r.y);
	float strip=pow(max(0.,dot(r,normalize(vec3(-.72,.63,.23)))),18.);
	float wear=.5+.5*sin(local.z*44.+sin(local.y*28.)+local.x*32.);
	vec3 pigment=COLOR.rgb;
	ALBEDO=pigment*(.96+.04*wear);
	ROUGHNESS=.66-.38*gloss;
	METALLIC=.16*gloss;
	EMISSION=pigment*(UV.x+.072)+gloss*(sky*vec3(.025,.061,.084)+strip*vec3(.24,.32,.35))
		+edge*mix(vec3(.035,.14,.19),vec3(.96,.63,.25),key)*(.32+.68*gloss);
}
