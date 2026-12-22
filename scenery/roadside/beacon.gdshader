shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D housing : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 cell;
uniform vec3 light_color : source_color;
uniform vec2 lens;
uniform float seconds;
uniform float strength;
uniform float side;
uniform int style;

void fragment(){
	// The generous transparent margin holds a lens halo. Clamp atlas
	// coordinates before sampling so adjacent fixtures cannot show through.
	vec2 p=(UV-.5)*1.78+.5;
	if(side<0.) p.x=1.-p.x;
	vec2 edge=abs(p-.5);
	float mask=1.-step(.5,max(edge.x,edge.y));
	vec4 fixture=texture(housing,cell.xy+clamp(p,vec2(.0),vec2(1.))*cell.zw);
	float body=fixture.a*mask;
	vec2 d=(p-lens)*vec2(.79,1.);
	float t=seconds+side*.42+NODE_POSITION_WORLD.z*.013;
	float shine=.5+.5*sin(2.55*t);
	if(style==1) shine=pow(max(0.,cos(t*2.45+d.x*5.)),4.);
	if(style==2) shine=.50+.22*sin(t*6.3)+.15*sin(t*9.7)+.10*sin(t*11.7);
	if(style==3) shine=.26+.73*exp(-abs(d.y-.22*sin(t*2.3))*12.);
	float radius=dot(d,d);
	float halo=exp(-radius*10.0)*strength*(.22+.14*shine);
	float core=exp(-radius*68.)*strength*(.13+.48*shine);
	float hot=exp(-radius*195.)*shine*strength;
	vec3 lit=fixture.rgb+light_color*core+.28*hot;
	ALBEDO=mix(light_color,lit,body);
	ALPHA=body+(1.-body)*halo;
}
