extends Node3D
## Portable Compatibility-safe night-weather assets. No references to combat.
## A receiver gets normalized bridge coordinates; tile mesh and HUD stay intact.
const DECK_SHADER=preload("res://harbor_deck.gdshader")
const DECK_ART=preload("res://battle/deck.png")
const ARM_SITES=[Vector2(-4.35,-10.65),Vector2(4.39,-6.85),Vector2(-4.35,-15.78),Vector2(4.39,-16.45)]
const AMBER=Color("ffd09a")
const COLD=Color("b1daf4")
var posts: Array[Node3D]=[]
var lights: Array[SpotLight3D]=[]
var material:=ShaderMaterial.new()
var unified_steel: StandardMaterial3D
var original_material: Material
var receivers: Array=[]
var surface_positions:=PackedVector3Array()
var fixture_axes:=PackedVector3Array()
var polished:=false
var current_width:=0.
var inks: Dictionary={}
var fog_mat: ShaderMaterial
var active:=false
var contact_mat: Material

func install(parent:Node3D,shared_contact:Material):
	contact_mat=shared_contact
	name="HarborPracticalKit"
	parent.add_child(self)
	material.shader=DECK_SHADER
	unified_steel=steel(Color.WHITE,.57)
	unified_steel.vertex_color_use_as_albedo=true
	unified_steel.vertex_color_is_srgb=true
	material.set_shader_parameter("road_art",DECK_ART)
	material.set_shader_parameter("base",Color("687e8b"))
	material.set_shader_parameter("bank",Color("708792"))
	material.set_shader_parameter("region",3)
	surface_positions.resize(4)
	fixture_axes.resize(4)
	for site in ARM_SITES: build_practical(site)
	build_dock_mist()
	hide()

func set_polish(enabled:bool):
	if enabled!=polished: current_width=0.
	polished=enabled
	material.set_shader_parameter("polished_practicals",polished)

func use_receivers(enabled:bool,tiles:Array,previous:Material):
	active=enabled
	visible=enabled
	receivers=tiles
	original_material=previous
	for light in lights:
		light.light_energy=float(light.get_meta("glow")) if enabled else 0.
	for tile in receivers: tile.material_override=material if enabled else original_material

func follow_width(width:float,t:float):
	if not active: return
	if not is_equal_approx(width,current_width):
		current_width=width
		for i in posts.size():
			var site:Vector2=ARM_SITES[i]
			posts[i].position.x=site.x*width
			var lamp=lights[i]
			var s=signf(site.x)
			lamp.position.x=-s*.92*(1. if polished else width)
			lamp.look_at(Vector3(s*2.29*width,0.,site.y+.83),Vector3.UP)
			surface_positions[i]=lamp.global_position
			fixture_axes[i]=-lamp.global_basis.z.normalized()
		material.set_shader_parameter("fixture_positions",surface_positions)
		material.set_shader_parameter("fixture_axes",fixture_axes)
	material.set_shader_parameter("wet_time",t)
	fog_mat.set_shader_parameter("elapsed",t)

func steel(color:Color,roughness:float=.53,luminous:bool=false)->StandardMaterial3D:
	var key=str(Vector3(color.r,color.g,color.b))+str(roughness)+str(luminous)
	if inks.has(key): return inks[key]
	var res=StandardMaterial3D.new()
	res.albedo_color=color
	res.roughness=roughness
	res.metallic=.22 if not luminous else 0.
	if luminous:
		res.emission_enabled=true
		res.emission=color
		res.emission_energy_multiplier=1.16
	inks[key]=res
	return res

func block(parent:Node3D,p:Vector3,size:Vector3,ink:Material)->MeshInstance3D:
	var mesh=BoxMesh.new()
	mesh.size=size
	var part=MeshInstance3D.new()
	part.mesh=mesh
	part.material_override=ink
	part.position=p
	parent.add_child(part)
	return part

func gusset(parent:Node3D,a:Vector3,b:Vector3,thick:float,ink:Material):
	var piece=block(parent,a.lerp(b,.5),Vector3(thick,thick,a.distance_to(b)),ink)
	piece.look_at(parent.to_global(b),Vector3.UP)

# Each practical uses one baked steel mesh and one lens mesh plus its soft
# contact decal. The built scene has four live lights and no extra shadow pass.
func merge_hardware(parent:Node3D):
	var steel_mesh=SurfaceTool.new()
	steel_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass_mesh=SurfaceTool.new()
	glass_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass_look:Material
	for part in parent.get_children():
		if not part is MeshInstance3D: continue
		var mat:StandardMaterial3D=part.material_override
		var batch=glass_mesh if mat.emission_enabled else steel_mesh
		if mat.emission_enabled: glass_look=mat
		var base=part.mesh.surface_get_arrays(0)
		var ids:PackedInt32Array=base[Mesh.ARRAY_INDEX]
		var vertices:PackedVector3Array=base[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=base[Mesh.ARRAY_NORMAL]
		for idx in ids:
			batch.set_normal(part.basis*normals[idx])
			batch.set_color(mat.albedo_color)
			batch.add_vertex(part.transform*vertices[idx])
		parent.remove_child(part)
		part.queue_free()
	for source in [steel_mesh,glass_mesh]:
		var target=MeshInstance3D.new()
		target.mesh=source.commit()
		target.material_override=unified_steel if source==steel_mesh else glass_look
		parent.add_child(target)

func build_practical(site:Vector2):
	var root=Node3D.new()
	root.name="DockPractical"
	add_child(root)
	root.position=Vector3(site.x,0.,site.y)
	posts.append(root)
	var s=signf(site.x)
	var iron=steel(Color("263c47"))
	var steel_edge=steel(Color("4a616d"),.39)
	var bracket=steel(Color("344750"))
	var rust=steel(Color("554438"),.85)
	var housing=steel(Color("374650"))
	var gasket=steel(Color("19262e"))
	var lens_color=AMBER if s<0. else COLD
	var lens=steel(lens_color,.26,true)
	block(root,Vector3(0,.122,0),Vector3(.47,.084,.49),rust)
	block(root,Vector3(0,.19,0),Vector3(.32,.15,.33),bracket)
	block(root,Vector3(0.,1.39,0.),Vector3(.16,2.41,.20),iron)
	block(root,Vector3(-s*.071,1.41,.083),Vector3(.045,2.39,.056),steel_edge)
	for x in [-.169,.169]:
		for z in [-.172,.172]:
			block(root,Vector3(x,.184,z),Vector3(.063,.035,.064),steel_edge)
	for y in [.46,2.21]:
		block(root,Vector3(0.,y,.051),Vector3(.205,.08,.203),bracket)
	block(root,Vector3(-s*.48,2.58,0),Vector3(1.12,.13,.19),iron)
	gusset(root,Vector3(0.,1.99,0),Vector3(-s*.62,2.56,0),.089,steel_edge)
	block(root,Vector3(-s*.92,2.57,0),Vector3(.61,.17,.32),housing)
	block(root,Vector3(-s*.93,2.462,0),Vector3(.55,.06,.284),gasket)
	for k in 3:
		block(root,Vector3(-s*.92+float(k-1)*.127,2.426,0),Vector3(.11,.023,.197),lens)
	block(root,Vector3(-s*.92,2.433,.134),Vector3(.37,.053,.041),lens)
	merge_hardware(root)
	var contact=preload("res://battle_art.gd").shadow(root,contact_mat,.83,.91)
	contact.position.y=.084
	var light=SpotLight3D.new()
	light.name="WorkingLamp"
	root.add_child(light)
	light.position=Vector3(-s*.92,2.394,0)
	light.light_color=lens_color
	light.light_energy=4.0 if s<0. else 3.65
	light.set_meta("glow",light.light_energy)
	light.light_specular=.54
	light.spot_range=7.6
	light.spot_angle=46.
	light.spot_attenuation=1.13
	light.spot_angle_attenuation=.73
	# The existing sun supplies shadow silhouettes; no additional shadow atlas
	# passes. Footings use the shared cheap contact material.
	light.shadow_enabled=false
	# The wet deck already computes the cones and reflections. Avoid
	# relinking a separate spotlight shader when each moving mesh enters.
	light.visible=not OS.has_feature("web")
	lights.append(light)

func build_dock_mist():
	fog_mat=ShaderMaterial.new()
	fog_mat.shader=Shader.new()
	fog_mat.shader.code="""shader_type spatial;
	render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
	uniform float elapsed;
	float hash(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
	float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);}
	void fragment(){
		float hull=smoothstep(.0,.26,UV.x)*(1.-smoothstep(.68,1.,UV.x))*smoothstep(.0,.31,UV.y)*(1.-smoothstep(.52,1.,UV.y));
		vec2 p=UV*vec2(7.0,2.1)+vec2(elapsed*.04,-elapsed*.009);
		float folds=n(p)*.65+n(p*2.9)*.35;
		ALBEDO=mix(vec3(.32,.44,.52),vec3(.61,.72,.78),folds);
		ALPHA=hull*smoothstep(.29,.82,folds)*.23;
	}"""
	for pair in [Vector2(-15.,-28.),Vector2(15.,-31.),Vector2(-26.,-56.),Vector2(26.,-58.)]:
		var plume=MeshInstance3D.new()
		var qm=QuadMesh.new()
		qm.size=Vector2(19.,5.4)
		plume.mesh=qm
		plume.position=Vector3(pair.x,1.9,pair.y)
		plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plume.material_override=fog_mat
		add_child(plume)