extends Node3D
# A painted vista beyond a fully three-dimensional bridge, moving cast and gatehouse.
var game
var skyline=MeshInstance3D.new()
var horizon=StandardMaterial3D.new()
var region=-1
var air=preload("res://scenery/air/atmosphere.gd").new()
var roadside=preload("res://scenery/roadside/roadside.gd").new()
var framing=0.
var camera_clock=0.
var architecture:ShaderMaterial
var haze=ShaderMaterial.new()
var shadows: Array[MeshInstance3D]=[]
var unit_shadows:MultiMesh
var shadow_material: ShaderMaterial
var hull_shadow: MeshInstance3D
var track_dust: Array[MeshInstance3D]=[]
var step_index=8
var particles=MultiMeshInstance3D.new()

func install(owner_game):
	game=owner_game
	game.add_child(self)
	name="Crossing"
	skyline.mesh=QuadMesh.new()
	horizon.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	horizon.disable_fog=true
	skyline.material_override=horizon
	skyline.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(skyline)
	build_gatehouse()
	add_drift()
	build_shadows()
	if OS.has_feature("web"):
		var batch=MultiMeshInstance3D.new()
		unit_shadows=MultiMesh.new()
		unit_shadows.transform_format=MultiMesh.TRANSFORM_3D
		var plane=PlaneMesh.new()
		plane.size=Vector2.ONE
		unit_shadows.mesh=plane
		unit_shadows.instance_count=128
		unit_shadows.visible_instance_count=0
		batch.multimesh=unit_shadows
		batch.material_override=shadow_material
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)
		# Sample after the infantry and vehicle animations have set their poses.
		process_priority=300
	else:
		set_process(false)
		for i in 32: shadows.append(contact(Vector2(.93,.74)))
	build_wake()
	add_child(particles)
	air.install(skyline,particles)
	roadside.install(self,game.road)

func select(level):
	var index=game.landscape.route(level)
	if index==region:
		air.reset(index,horizon.albedo_texture,particles)
		return
	region=index
	roadside.select(index)
	var id=game.landscape.IDS[index]
	horizon.albedo_texture=load("res://sunscar_backdrop.png" if index==0 else "res://scenery/"+id+".png")
	var tint=Color(game.landscape.HAZE[index])
	haze.set_shader_parameter("tint",tint)
	architecture.set_shader_parameter("masonry",Color(["d6b387","afcbe1","927f58","768399","49394c","31486a","c09061","596d7e","803830"][index]))
	for dust in track_dust: dust.material_override.set_shader_parameter("tint",tint)
	air.reset(index,horizon.albedo_texture,particles)

func compose(aspect):
	var camera=game.cam
	var goal=clampf((game.team.size()-10.)/22.,0.,1.)
	if game.clock<=0:
		framing=goal
		for i in range(8,track_dust.size()): track_dust[i].hide()
	framing=move_toward(framing,goal,maxf(0.,game.clock-camera_clock)*1.35)
	camera_clock=game.clock
	var depth=framing
	var wide=clampf((aspect-.56)/1.17,0.,1.)
	camera.position=Vector3(game.x*(.68-.52*wide),6.36+depth*.44,11.32+depth*.83)
	camera.fov=lerpf(62.,46.,smoothstep(.54,1.52,aspect))
	camera.rotation_degrees.x=-21.45-depth*.76
	var bump=maxf(game.convoy.impact,game.opening.shake)
	camera.rotation_degrees.x+=bump*sin(83.*bump)*1.53
	camera.rotation.y=atan(camera.position.x/67.)
	if game.testing: return
	var c=game.convoy
	hull_shadow.visible=true
	hull_shadow.position=Vector3(c.hull.position.x,.016,c.hull.position.z-.59)
	for i in shadows.size():
		shadows[i].visible=i<game.team.size()
		if shadows[i].visible: shadows[i].position=game.team[i].position+Vector3(-.082,.019,-.045)
		shadows[i].scale=game.team[i].scale if shadows[i].visible else Vector3.ONE
	animate_wake(c.hull.position+Vector3.BACK*.03)
	haze.set_shader_parameter("seconds",game.clock)
	var rect=camera.get_viewport().get_visible_rect().size
	if rect.x<10 or rect.y<10: return
	var d=117.
	var mid=camera.project_position(rect*.5,d)
	var height=mid.distance_to(camera.project_position(Vector2(rect.x*.5,0),d))*2.
	var cover=maxf(1.13,aspect*1.037/1.7778)
	var sz=Vector2(1.7778,1)*height*cover
	if not skyline.mesh.size.is_equal_approx(sz): skyline.mesh.size=sz
	skyline.global_basis=camera.global_basis
	var shift=clampf(.285-.19*cover,-(cover-1.)*.49,(cover-1.)*.49)
	skyline.global_position=mid+camera.global_basis.y*(height*shift)+Vector3(-camera.position.x*.51,0,0)
	air.advance(game.clock,sz,Vector2(height*aspect,height),shift,horizon,game.sound)
	roadside.advance(game.clock,air.gust)

func add_drift():
	var shader=Shader.new()
	shader.code="""shader_type spatial;
	render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
	uniform vec3 tint: source_color;
	uniform float seconds;
	void fragment(){
		vec2 q=UV-vec2(.52,.50);
		vec2 shift=vec2(seconds*.12, seconds*.04);
		float ripple=sin((UV.x+shift.x)*24.0+sin(UV.y*17.0-seconds*.62))*.5+.5;
		float wisps=smoothstep(.12,.63,ripple)*.6+.4;
		float edge=1.0-smoothstep(.09,.48,length(q*vec2(1.0,.93)));
		ALBEDO=tint;
		ALPHA=edge*wisps*(.13+.06*sin(seconds*.61+NODE_POSITION_WORLD.z));
	}"""
	var mat=haze
	mat.shader=shader
	for side in [-1,1]:
		for i in (2 if OS.has_feature("web") else 4):
			var wisp=MeshInstance3D.new()
			var quad=QuadMesh.new()
			quad.size=Vector2(7.3+i*.82,2.11)
			wisp.mesh=quad
			wisp.material_override=mat
			wisp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wisp.position=Vector3(side*(8.0+i*.4),-.25+i*.2,-9.0-i*12.52)
			wisp.rotation.y=side*.25
			add_child(wisp)

func build_shadows():
	var shader=Shader.new()
	shader.code="""shader_type spatial;
	render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled;
	void fragment(){
		vec2 q=UV*2.0-1.0;
		q.x+=q.y*.21;
		float smear=(1.0-smoothstep(.18,1.0,length(q)));
		ALBEDO=vec3(.025,.025,.061);
		ALPHA=.55*smear;
	}"""
	shadow_material=ShaderMaterial.new()
	shadow_material.shader=shader
	hull_shadow=contact(Vector2(3.12,3.15))

func contact(dimensions: Vector2)->MeshInstance3D:
	var shadow=MeshInstance3D.new()
	var mesh=PlaneMesh.new()
	mesh.size=dimensions
	shadow.mesh=mesh
	shadow.material_override=shadow_material
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.visible=false
	add_child(shadow)
	return shadow

# Sunscar's sparse architectural layer sits in front of the distant matte.
# One merged mesh + one material, independent of every physics/gameplay node.
func build_gatehouse():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.,1.]:
		var x=side*5.78
		var z=-24.
		var sand=Color("d8b690")
		var cream=Color("e2c7a3")
		var dark=Color("39413d")
		var teal=Color("527773")
		var mark=Color("b89d75")
		# Piers and lateral aprons carry the deck beyond the canyon rim.
		arch_prism(st,Vector3(x,-14.,z),Vector3(3.22,14.,3.98),Vector2(2.34,2.55),.19,Color("a78065"))
		arch_prism(st,Vector3(side*4.90,-.67,z+.24),Vector3(3.11,.68,3.48),Vector2(3.13,3.48),.12,cream)
		for zi in [-11.3,-37.0,-55.0]:
			arch_prism(st,Vector3(side*3.71,-15.,zi),Vector3(.99,14.35,1.76),Vector2(.83,2.02),.10,Color("a48265"))
			arch_prism(st,Vector3(side*3.46,-1.18,zi),Vector3(1.39,.56,2.08),Vector2(1.57,2.26),.085,sand)
		arch_prism(st,Vector3(x,0.,z),Vector3(2.04,5.0,2.06),Vector2(1.17,1.39),.18,sand)
		arch_prism(st,Vector3(x,0.,z+1.10),Vector3(1.03,4.05,.16),Vector2(.78,.13),.035,teal)
		for i in 2:
			arch_prism(st,Vector3(x-.09*side,2.42+i*.20,z+1.20),Vector3(.61,.085,.06),Vector2(.60,.05),.01,cream)
		arch_prism(st,Vector3(x,4.74,z),Vector3(1.59,.25,1.71),Vector2(1.52,1.64),.12,dark)
		arch_prism(st,Vector3(x,4.99,z),Vector3(1.42,.40,1.52),Vector2(1.19,1.30),.10,cream)
		arch_prism(st,Vector3(x,5.39,z),Vector3(.09,1.0,.09),Vector2(.05,.05),.012,dark)
		arch_prism(st,Vector3(side*4.25,.0,z+2.16),Vector3(.81,1.18,4.03),Vector2(.67,3.71),.12,sand)
		arch_prism(st,Vector3(side*4.27,1.18,z+2.15),Vector3(.73,.105,3.77),Vector2(.71,3.75),.08,cream)
		for k in 4:
			var za=-6.7-k*6.10
			arch_prism(st,Vector3(side*4.28,-.13,za),Vector3(.48,.84,1.32),Vector2(.42,1.02),.09,sand)
			arch_prism(st,Vector3(side*4.28,.65,za),Vector3(.43,.12,1.06),Vector2(.40,1.01),.05,teal)
			arch_prism(st,Vector3(side*4.28,.76,za+.32),Vector3(.26,.055,.23),Vector2(.23,.20),.028,mark)
	for x in [-3.95,0.,3.95]:
		arch_prism(st,Vector3(x,3.79,-25.),Vector3(3.98,.34,.70),Vector2(3.87,.71),.065,Color("547672"))
		arch_prism(st,Vector3(x,4.10,-25.),Vector3(3.98,.14,.82),Vector2(3.91,.80),.05,Color("e0ba91"))
	st.generate_normals()
	var geo=MeshInstance3D.new()
	geo.mesh=st.commit()
	geo.set_meta("gatehouse",true)
	var surf=Shader.new()
	surf.code="""shader_type spatial;
	varying vec3 P;
	uniform vec3 masonry: source_color;
	float H(vec2 p){return fract(sin(dot(p,vec2(71.41,93.69)))*42345.31);}
	void vertex(){P=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
	void fragment(){
		float joints=smoothstep(.014,.041,min(fract(P.y/1.13),1.-fract(P.y/1.13)));
		float speck=H(floor(P.xy*69.)+floor(P.zy*71.));
		float dust=clamp(.24-P.y*.033+.10*sin(P.x*1.17)+sin(P.z*1.9)*.07,0.,.4);
		ALBEDO=mix(COLOR.rgb,masonry,.77)*(.74+COLOR.r*.22-dust*.25)*mix(.73,1.,joints)*(.93+.12*speck);
		ROUGHNESS=.88;
	}"""
	var sm=ShaderMaterial.new()
	sm.shader=surf
	architecture=sm
	geo.material_override=sm
	add_child(geo)

func arch_prism(st: SurfaceTool,base: Vector3,dim: Vector3,top: Vector2,bevel: float,tint: Color):
	var rings=[]
	for i in 2:
		var u=(dim.x if i==0 else top.x)*.5
		var v=(dim.z if i==0 else top.y)*.5
		var b=minf(bevel,minf(u,v)*.45)
		var yy=base.y+dim.y*i
		var rr=[]
		for p in [Vector2(-u+b,-v),Vector2(u-b,-v),Vector2(u,-v+b),Vector2(u,v-b),Vector2(u-b,v),Vector2(-u+b,v),Vector2(-u,v-b),Vector2(-u,-v+b)]:
			rr.append(Vector3(base.x+p.x,yy,base.z+p.y))
		rings.append(rr)
	var color=tint.srgb_to_linear()
	for j in 8:
		var k=(j+1)%8
		for p in [rings[0][j],rings[0][k],rings[1][k],rings[0][j],rings[1][k],rings[1][j]]:
			st.set_color(color)
			st.add_vertex(p)
		for p in [Vector3(base.x,base.y+dim.y,base.z),rings[1][j],rings[1][k]]:
			st.set_color(color)
			st.add_vertex(p)

func build_wake():
	var shader=Shader.new()
	shader.code="""shader_type spatial;
	render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
	uniform vec3 tint: source_color;
	uniform float age=0.;
	uniform float seed=0.;
	void fragment(){
		vec2 q=UV-.5;
		float w=sin(UV.x*9.+seed+age*2.)*sin(UV.y*14.-age+seed*.36);
		float edge=1.-smoothstep(.09,.5,length(q*vec2(1.,1.18))+.047*w);
		ALBEDO=tint;
		ALPHA=edge*sin(age*3.14159)*.145;
	}"""
	for i in 20:
		var p=MeshInstance3D.new()
		var m=QuadMesh.new()
		m.size=Vector2(.84,.55)
		p.mesh=m
		p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sm=ShaderMaterial.new()
		sm.shader=shader
		sm.set_shader_parameter("seed",float(i)*3.75)
		p.material_override=sm
		add_child(p)
		if i>=8: p.hide()
		track_dust.append(p)

func footfall(pos):
	var puff=track_dust[step_index]
	step_index=8+(step_index-7)%12
	puff.set_meta("born",game.clock)
	puff.set_meta("base",pos)
	puff.show()

func animate_wake(base: Vector3):
	for i in range(8,track_dust.size()):
		var puff=track_dust[i]
		if not puff.visible: continue
		var age=clampf((game.clock-puff.get_meta("born"))/.235,0.,1.)
		if age>=1.:
			puff.hide()
			continue
		puff.global_basis=game.cam.global_basis
		puff.scale=Vector3.ONE*(.31+age*.62)
		puff.position=puff.get_meta("base")+Vector3(0,.151*age,.91*age)
		puff.material_override.set_shader_parameter("age",age)
	for i in 8:
		var age=fmod(game.clock*.74+i*.247,1.)
		var side=-1. if i%2 else 1.
		var p=track_dust[i]
		p.global_basis=game.cam.global_basis
		p.scale=Vector3.ONE*(.55+age*1.83)
		p.position=Vector3(base.x+side*(.74+age*.21),.11+.23*age,base.z+age*1.01-.09)
		p.material_override.set_shader_parameter("age",age)

# Contact shadows share a single quad and shader. Keep each enemy's local
# transform and visibility for scripted jumps, retreats and truck arrivals.
func _process(_dt):
	if not unit_shadows or not is_visible_in_tree(): return
	var count=game.team.size()+game.mobs.size()
	if count>unit_shadows.instance_count:
		unit_shadows.instance_count=maxi(count,unit_shadows.instance_count*2)
	var i=0
	for ally in game.team:
		var at=ally.position+Vector3(-.082,.019,-.045)
		var dims=ally.scale*Vector3(.93,1.,.74)
		unit_shadows.set_instance_transform(i,Transform3D(Basis.from_scale(dims),at))
		i+=1
	for enemy in game.mobs:
		var node:Node3D=enemy.shade
		if not node.is_visible_in_tree(): continue
		var width:float=game.Battle.WIDTHS[enemy.k]
		var pos=node.global_transform.scaled_local(Vector3(width*1.23,1.,width*.81))
		unit_shadows.set_instance_transform(i,pos)
		i+=1
	unit_shadows.visible_instance_count=i
