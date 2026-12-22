shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform vec3 light_color : source_color;
uniform float strength;
uniform float seconds;
uniform float side;
uniform int style;
void fragment(){
	vec2 v=(UV-.5)*2.;
	float t=seconds+side*.42+NODE_POSITION_WORLD.z*.013;
	float beat=.5+.5*sin(t*2.55);
	if(style==1) beat=pow(max(0.,cos(t*2.45)),4.);
	if(style==2) beat=.5+.22*sin(t*6.3)+.15*sin(t*9.7)+.10*sin(t*11.7);
	if(style==3) beat=.26+.73*exp(-abs(.22*sin(t*2.3))*12.);
	float pool=max(0.,1.-dot(v,v));
	ALBEDO=light_color;
	ALPHA=pool*pool*strength*(.15+.09*beat);
}
