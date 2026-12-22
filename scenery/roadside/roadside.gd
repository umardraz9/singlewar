extends RefCounted
# Route IDs follow landscape.IDS. Pixel bounds exclude the adjacent cells.
const FLAGS=preload("res://scenery/roadside/flags.png")
const LIGHTS=preload("res://scenery/roadside/lights.png")
const FABRIC=preload("res://scenery/roadside/standard.gdshader")
const OPTICS=preload("res://scenery/roadside/beacon.gdshader")
const SPILL=preload("res://scenery/roadside/spill.gdshader")
const CLOTH_RECTS=[
	Rect2(35,61,471,249),Rect2(537,61,474,251),Rect2(1040,61,474,251),
	Rect2(34,383,472,258),Rect2(535,383,474,258),Rect2(1040,383,475,258),
	Rect2(35,712,471,260),Rect2(536,712,475,260),Rect2(1041,712,474,260)]
const FIXTURE_RECTS=[
	Rect2(104,1,242,395),Rect2(506,1,245,395),Rect2(895,1,272,395),
	Rect2(97,401,258,403),Rect2(498,405,261,400),Rect2(895,405,271,400),
	Rect2(80,812,290,421),Rect2(493,812,270,421),Rect2(871,808,319,425)]
const LENS_Y=[.446,.438,.44,.427,.43,.45,.464,.41,.495]
const BEAM=["ffbd54","98e9ff","ffd56b","ffb656","ff6b1a","52e6ff","ffbd4b","ffad34","ffcd71"]
const BRIGHTNESS=[.65,.87,.72,1.20,1.07,1.27,.64,.70,.83]
const STYLE=[0,0,2,1,2,3,0,1,2]
const WIND=[.91,1.22,.80,1.34,1.06,1.10,.99,1.19,.73]
const HIGH=[1.03,1.08,1.04,1.12,1.05,1.16,1.06,1.05,1.12]
var standards=[]
var beacons=[]
var profiles=[]
var cloth_mesh=QuadMesh.new()
var lamp_mesh=QuadMesh.new()
var pool_mesh=PlaneMesh.new()
var support_mesh:ArrayMesh
var route=-1

static func uv(rect:Rect2,texture:Texture2D)->Vector4:
	var size=texture.get_size()
	var at=rect.position/size
	var span=rect.size/size
	return Vector4(at.x,at.y,span.x,span.y)

static func surface(shader:Shader,side:float)->ShaderMaterial:
	var mat=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("side",side)
	return mat

static func paint_flag(mat:ShaderMaterial,id:int,phase:float):
	mat.set_shader_parameter("cloth",FLAGS)
	mat.set_shader_parameter("cell",uv(CLOTH_RECTS[id],FLAGS))
	mat.set_shader_parameter("breeze",WIND[id])
	mat.set_shader_parameter("phase",phase)

static func paint_lamp(mat:ShaderMaterial,id:int):
	mat.set_shader_parameter("style",STYLE[id])
	mat.set_shader_parameter("strength",BRIGHTNESS[id])
	mat.set_shader_parameter("light_color",Color(BEAM[id]))
	if mat.shader==OPTICS:
		mat.set_shader_parameter("housing",LIGHTS)
		mat.set_shader_parameter("cell",uv(FIXTURE_RECTS[id],LIGHTS))
		mat.set_shader_parameter("lens",Vector2(.5,LENS_Y[id]))

static func mesh_node(parent:Node3D,geometry:Mesh,mat:Material,label:String)->MeshInstance3D:
	var n=MeshInstance3D.new()
	n.name=label
	n.mesh=geometry
	n.material_override=mat
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

# Turned steel socket, collars and spear tip share one mesh on all four masts.
static func mast()->ArrayMesh:
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile=[
		[.42,.17],[.68,.17],[.72,.14],[.81,.14],[.87,.087],[1.10,.073],
		[1.13,.087],[1.20,.087],[1.23,.048],[1.94,.043],[1.95,.071],
		[2.03,.071],[2.04,.043],[2.89,.042],[2.90,.068],[2.98,.068],
		[2.99,.042],[3.08,.042],[3.11,.089],[3.28,.004]]
	for j in range(1,profile.size()):
		var metal=Color("253444")
		if j in [2,3,6,7,10,11,14,15,18,19]: metal=Color("e9af53")
		elif j in [4,5,8,12,16]: metal=Color("738d95")
		for i in 10:
			for corner in [0,1,2,0,2,3]:
				var r=profile[j if corner in [1,2] else j-1]
				var a=TAU*(i+int(corner in [2,3]))/10.
				st.set_color(metal)
				st.set_normal(Vector3(cos(a),.12,sin(a)).normalized())
				st.add_vertex(Vector3(cos(a)*r[1],r[0],sin(a)*r[1]))
	var geo=st.commit()
	var finish=StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo=true
	finish.vertex_color_is_srgb=true
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	finish.roughness=.47
	finish.metallic=.28
	geo.surface_set_material(0,finish)
	return geo

func install(owner:Node3D,tiles:Array):
	cloth_mesh.subdivide_width=31
	cloth_mesh.subdivide_depth=7
	pool_mesh.size=Vector2(1.94,3.02)
	support_mesh=mast()
	for side in [-1.,1.]:
		for slot in 2:
			var base=Node3D.new()
			base.name="BridgeStandard"
			owner.add_child(base)
			# Land the foot on the bridge pier or on the gatehouse apron.
			base.position.z=-12.8 if slot==0 else -20.45
			mesh_node(base,support_mesh,null,"Mast")
			var material=surface(FABRIC,side)
			var flag=mesh_node(base,cloth_mesh,material,"Pennant")
			flag.extra_cull_margin=2.6
			flag.position=Vector3(.014*side,2.46,.015)
			flag.scale=Vector3(2.02,1.05,1.)
			standards.append({"root":base,"near":slot==0,"side":side,"cloth":material,"phase":slot*2.12+side*.74})
			profiles.append(material)
		# Two shared material pairs keep the glass and reflection synchronized.
		var lamp=surface(OPTICS,side)
		var pool=surface(SPILL,side)
		profiles.append_array([lamp,pool])
		for j in range(2,tiles.size(),2):
			var base=Node3D.new()
			base.name="RailLight"
			tiles[j].add_child(base)
			base.position=Vector3(side*3.927,.677,0.)
			var optic=mesh_node(base,lamp_mesh,lamp,"Housing")
			var splash=mesh_node(base,pool_mesh,pool,"RoadLight")
			beacons.append({"root":base,"optic":optic,"pool":splash,"side":side})
	resize(1.)

func resize(width:float):
	for mast_site in standards:
		mast_site.root.position.x=mast_site.side*4.23*width
	for site in beacons:
		# The bridge tiles scale horizontally in landscape. Keep the artwork square.
		site.root.scale.x=1./width
		site.pool.position=Vector3(-site.side*.47*width,-.659,0.)

func select(id:int):
	if id==route: return
	route=id
	for site in standards:
		# Clearance over the existing harbor floodlight arms.
		site.root.scale.y=1.23 if id==3 and site.near else 1.
		paint_flag(site.cloth,id,site.phase)
	for mat in profiles:
		if mat.shader!=FABRIC: paint_lamp(mat,id)
	for site in beacons:
		var height=HIGH[id]
		var ratio=FIXTURE_RECTS[id].size.aspect()
		site.optic.scale=Vector3(ratio*height*1.78,height*1.78,1.)
		site.optic.position.y=height*.49

func advance(time:float,gust:=0.):
	for site in standards: site.cloth.set_shader_parameter("squall",gust)
	for mat in profiles: mat.set_shader_parameter("seconds",time)
