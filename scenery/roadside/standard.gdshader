shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

uniform sampler2D cloth : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 cell;
uniform float side = 1.0;
uniform float breeze = 1.0;
uniform float seconds = 0.0;
uniform float phase = 0.0;
uniform float squall = 0.0;
varying float illumination;

void vertex(){
	// The local origin is the hoist. Displacement and its slope fade
	// there, so neither edge can pull away from the mast in a gust.
	float u=UV.x;
	float v=UV.y;
	float t=seconds*breeze;
	float gust=.76+.18*sin(t*1.34+phase)+.06*sin(t*3.37+phase*1.6);
	float curl=u*7.34-t*4.65+phase+.55*v+.27*sin(2.3*t+u*3.1);
	float ripple=u*14.2-t*7.6-v*.97+phase;
	float pin=u*(1.55-.55*u);
	float wave=sin(curl)+.29*sin(ripple);
	float crest=cos(curl)+.46*cos(ripple);
	float roll=pin*gust*(1.0+.28*squall);
	VERTEX.x=side*(u*.995-roll*(.024+.012*crest));
	VERTEX.y=(.5-v)-.10*u*u+.085*roll*wave+.035*u*u*sin(13.0*u+v-t*8.);
	VERTEX.z=roll*(.235*wave+.085*sin(t*2.15+phase));
	illumination=1.0+roll*(.18*crest+.09*wave)-.10*(1.0-smoothstep(.0,.12,u));
}
void fragment(){
	vec4 ink=texture(cloth,cell.xy+UV*cell.zw);
	ALBEDO=ink.rgb*illumination;
	ALPHA=ink.a;
	ALPHA_SCISSOR_THRESHOLD=.39;
}
