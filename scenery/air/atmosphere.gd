extends RefCounted

# Only the presentation uses this random stream. Restarts vary without drawing
# numbers from the combat generator or changing an incoming attack.
var rng=RandomNumberGenerator.new()
var sky=ShaderMaterial.new()
var flecks=ShaderMaterial.new()
var flock=MeshInstance3D.new()
var wing=ShaderMaterial.new()
var region=-1
var start_at=0.
var duration=0.
var side=1.
var height=0.
var offset=0.
var sent=false
var gust=0.
const COLORS=["ffd791","ffffff","bad94a","adcdea","ff8532","75edff","ffde92","e3fbff","ff6229"]
const COUNTS=[62,178,81,29,148,42,88,35,92]

func install(skyline,particles):
	var field=FastNoiseLite.new()
	field.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	field.frequency=.035
	field.fractal_octaves=4
	var mist=NoiseTexture2D.new()
	mist.width=256
	mist.height=256
	mist.seamless=true
	mist.noise=field
	sky.shader=preload("res://scenery/air/sky.gdshader")
	sky.set_shader_parameter("mist",mist)
	skyline.material_override=sky
	var field_mesh=MultiMesh.new()
	field_mesh.transform_format=MultiMesh.TRANSFORM_3D
	field_mesh.use_custom_data=true
	field_mesh.instance_count=180
	field_mesh.mesh=QuadMesh.new()
	field_mesh.custom_aabb=AABB(Vector3(-17,-1,-30),Vector3(34,13,37))
	for i in field_mesh.instance_count:
		var p=Vector3(rng.randf_range(-13.,13.),rng.randf_range(0.,10.),rng.randf_range(-28.,5.))
		var span=rng.randf_range(.026,.10)
		field_mesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*span),p))
		field_mesh.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),0.,1.))
	particles.multimesh=field_mesh
	particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flecks.shader=preload("res://scenery/air/drift.gdshader")
	particles.material_override=flecks
	build_flock(skyline)

# A small flock is a single mesh. Color carries each wing's bend and phase.
func build_flock(skyline):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bird in 5:
		var row=ceili(bird*.5)
		var pos=Vector3(-row*1.74,(1 if bird%2 else -1)*row*.89+rng.randf_range(-.22,.22),0.)
		var size=rng.randf_range(.64,1.)
		for dir in [-1.,1.]:
			for pt in [Vector2(-.10,0),Vector2(.05,.17),Vector2(.44,.29),Vector2(-.10,0),Vector2(.44,.29),Vector2(.12,.033),Vector2(.12,.033),Vector2(.44,.29),Vector2(.82,.13)]:
				st.set_color(Color(0.,maxf(0.,pt.x),bird/5.,size))
				st.add_vertex(pos+Vector3(dir*pt.x,pt.y,0.)*size)
	flock.mesh=st.commit()
	flock.name="DistantFlock"
	flock.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wing.shader=Shader.new()
	wing.shader.code="""shader_type spatial;
	render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
	uniform float seconds;
	uniform float fade;
	uniform vec3 ink:source_color;
	void vertex(){
		float flap=seconds*(6.2+COLOR.b)+COLOR.b*13.;
		VERTEX.y+=COLOR.a*(.20*sin(flap*.37)+COLOR.g*.49*sin(flap));
	}
	void fragment(){ALBEDO=ink; ALPHA=fade*.83;}"""
	flock.material_override=wing
	flock.hide()
	skyline.add_child(flock)

func reset(id:int,texture,particles):
	region=id
	sky.set_shader_parameter("region",id)
	sky.set_shader_parameter("vista",texture)
	sky.set_shader_parameter("start",Vector2(rng.randf(),rng.randf()))
	flecks.set_shader_parameter("region",id)
	flecks.set_shader_parameter("color",Color(COLORS[id]))
	particles.multimesh.visible_instance_count=COUNTS[id]
	wing.set_shader_parameter("ink",Color("f0f4fc" if id==7 else "353349"))
	flock.hide()
	schedule(rng.randf_range(.45,2.2))

func schedule(at:float):
	start_at=at
	duration=rng.randf_range(5.2,8.2)
	side=1. if rng.randf()<.5 else -1.
	height=rng.randf_range(.072,.162)
	offset=rng.randf_range(.26,.408)
	sent=false

func advance(t:float,sz:Vector2,screen:Vector2,shift:float,horizon,sound):
	if t>start_at+duration: schedule(t+rng.randf_range(3.,8.))
	var u=clampf((t-start_at)/duration,0.,1.)
	gust=smoothstep(0.,.34,u)*(1.-smoothstep(.60,1.,u))
	sky.set_shader_parameter("origin",.5+side*offset*screen.x/sz.x)
	sky.set_shader_parameter("sweep",side*(u*2.-1.))
	sky.set_shader_parameter("tint",horizon.albedo_color)
	for mat in [sky,flecks]:
		mat.set_shader_parameter("seconds",t)
		mat.set_shader_parameter("gust",gust)
	flock.visible=region in [0,1,2,6,7,8] and u>0. and u<1.
	if flock.visible:
		var span=screen.y*.013
		flock.basis=Basis.from_scale(Vector3(side*span,span,span))
		flock.position=Vector3(side*(u-.5)*screen.x,screen.y*(.5-height-shift+.039*sin(u*TAU)),.63)
		wing.set_shader_parameter("fade",smoothstep(.0,.13,u)*(1.-smoothstep(.86,1.,u)))
		wing.set_shader_parameter("seconds",t)
	if u>.25 and not sent:
		sent=true
		if region in [3,4]: sound.play("rumble",-3.)
		elif region in [0,1,6,8]: sound.play("swoop",-3.)
