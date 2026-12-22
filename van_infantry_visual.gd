extends Node3D
## Real encounter identities supply the states; this kit only renders them.
## Roles share an articulated rig, palette rules and animation vocabulary.
const ROLES=["rifleman","heavy","scout"]
const DISPLAY_HEIGHT=[1.0,1.08,.96]
const ROLE_WIDTH=[1.0,1.16,.87]
const HEME=Color("aa6550")
const UNDER=Color("454846")
const DARK=Color("26343c")
const EDGE=Color("d6a37a")
const CLOTH=Color("67584d")
const ROCK=Color("383937")
const SOFT=Color("ad8b73")
const FORWARD=Vector3(0,0,1)
var g
var solid:=StandardMaterial3D.new()
var hurt:=StandardMaterial3D.new()
var emitter:=StandardMaterial3D.new()
var flash_mesh:SphereMesh
var library:Dictionary={}
var people:Array=[]
var entries:Dictionary={}
var batch:SurfaceTool
var ready_to_draw:=false

func install(game):
	g=game
	name="VanInfantryKit"
	configure(solid,Color.WHITE)
	configure(hurt,Color(1.32,.77,.62))
	emitter.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	emitter.albedo_color=Color("ffbc59")
	emitter.emission_enabled=true
	emitter.emission=Color("ffab43")
	emitter.emission_energy_multiplier=1.24
	flash_mesh=SphereMesh.new()
	flash_mesh.radius=.070
	flash_mesh.height=.13
	flash_mesh.rings=4
	flash_mesh.radial_segments=7

func configure(mat:StandardMaterial3D,ink:Color):
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=ink
	mat.roughness=.58
	mat.metallic=.12

func initialize_meshes():
	if ready_to_draw: return
	ready_to_draw=true
	for role in ROLES: library[role]=art(role)

func begin():
	batch=SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish()->ArrayMesh:
	batch.index()
	return batch.commit()

func tri(a:Vector3,b:Vector3,c:Vector3,ink:Color):
	var normal=(c-a).cross(b-a).normalized()
	if normal.length_squared()<.4: return
	batch.set_normal(normal)
	batch.set_color(ink)
	batch.add_vertex(a)
	batch.add_vertex(b)
	batch.add_vertex(c)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,ink:Color):
	tri(a,b,c,ink)
	tri(a,c,d,ink)

func ring(center:Vector3,x:float,y:float,z:float,bevel:float)->Array:
	var r=minf(bevel,minf(x,z)*.74)
	return [center+Vector3(-x+r,y,-z),center+Vector3(x-r,y,-z),center+Vector3(x,y,-z+r),center+Vector3(x,y,z-r),center+Vector3(x-r,y,z),center+Vector3(-x+r,y,z),center+Vector3(-x,y,z-r),center+Vector3(-x,y,-z+r)]

func tile(p:Vector3,dim:Vector3,ink:Color,bevel:=.018,roll:=0.,pitch:=0.):
	var d=dim*.5
	var b=minf(bevel,minf(d.x,minf(d.y,d.z))*.67)
	var rows=[
		ring(Vector3.ZERO,d.x-b,-d.y,d.z-b,b),
		ring(Vector3.ZERO,d.x,-d.y+b,d.z,b),
		ring(Vector3.ZERO,d.x,d.y-b,d.z,b),
		ring(Vector3.ZERO,d.x-b,d.y,d.z-b,b)]
	if pitch!=0. or roll!=0. or p!=Vector3.ZERO:
		var turn=Basis.from_euler(Vector3(pitch,0.,roll))
		for r in rows:
			for j in 8: r[j]=p+turn*r[j]
	for layer in 3:
		var low=rows[layer]
		var high=rows[layer+1]
		for j in 8:
			var k=(j+1)%8
			var trimmed=ink.lightened(.068 if layer==2 else 0.) if layer>0 else ink.darkened(.16)
			quad(low[j],low[k],high[k],high[j],trimmed)
	for j in range(1,7):
		tri(rows[3][0],rows[3][j],rows[3][j+1],ink.lightened(.075))
		tri(rows[0][0],rows[0][j+1],rows[0][j],ink.darkened(.17))

func theme(role:String)->Dictionary:
	match role:
		"heavy":
			return {"shell":Color("954d3c"),"rib":Color("d7955e"),"visor":Color("a4b3b5"),"drape":Color("5b4642"),"stripe":Color("f0bf7c")}
		"scout":
			return {"shell":Color("747367"),"rib":Color("c2a784"),"visor":Color("bbd8c4"),"drape":Color("354b47"),"stripe":Color("d9c596")}
		_:
			return {"shell":Color("a26049"),"rib":Color("bd825e"),"visor":Color("9ea6a3"),"drape":Color("5e514b"),"stripe":Color("eac580")}

func art(role:String)->Dictionary:
	var t=theme(role)
	var big=role=="heavy"
	var light=role=="scout"
	var a={}
	begin()
	tile(Vector3(0.,.875,-.012),Vector3(.424,.328,.226),t.drape,.038)
	tile(Vector3(0.,.999,-.004),Vector3(.463,.249,.268),t.shell,.054)
	tile(Vector3(0.,.975,.143),Vector3(.351,.231,.097),t.shell,.033)
	for s in [-1.,1.]:
		tile(Vector3(s*.115,1.025,.185),Vector3(.141,.084,.068),t.rib,.018,s*.097)
		tile(Vector3(s*.118,.923,.190),Vector3(.146,.109,.041),t.shell.darkened(.125),.016,s*.08)
		tile(Vector3(s*.171,.84,.105),Vector3(.103,.091,.104),CLOTH,.019)
		tile(Vector3(s*.148,.801,.15),Vector3(.077,.108,.064),t.rib.darkened(.23),.012)
		var armor=.152 if big else (.112 if light else .132)
		tile(Vector3(s*.231,1.054,.005),Vector3(armor,.151,.236),t.rib,.031,s*-.17)
		tile(Vector3(s*.257,1.059,.010),Vector3(armor*.69,.146,.158),t.shell,.017,s*-.13)
		if big: tile(Vector3(s*.288,1.065,.007),Vector3(.063,.115,.168),t.stripe,.019,s*-.11)
	tile(Vector3(0.,.744,.016),Vector3(.400,.112,.243),DARK,.024)
	tile(Vector3(0.,.763,.133),Vector3(.171,.076,.038),t.rib,.013)
	tile(Vector3(0.,.86,.193),Vector3(.096,.132,.032),ROCK,.009)
	tile(Vector3(0.,1.092,.093),Vector3(.251,.071,.108),t.rib.darkened(.08),.014)
	tile(Vector3(0.,.991,-.154),Vector3(.283 if not big else .36,.333,.155),UNDER,.035)
	tile(Vector3(0.,1.088,-.22),Vector3(.217,.096,.086),t.rib,.014)
	for s in [-1.,1.]:
		tile(Vector3(s*.09,.983,-.23),Vector3(.052,.213,.037),DARK,.012)
	if light: tile(Vector3(.13,1.075,-.194),Vector3(.043,.227,.056),t.rib,.012)
	a.torso=finish()
	begin()
	tile(Vector3(0.,1.139,.009),Vector3(.148,.108,.139),SOFT.darkened(.28),.019)
	var hx=.258 if big else (.203 if light else .226)
	tile(Vector3(0.,1.254,.008),Vector3(hx,.256,.212),t.shell,.045)
	tile(Vector3(0.,1.339,-.009),Vector3(hx*.913,.111,.199),t.rib,.034)
	tile(Vector3(0.,1.223,.084),Vector3(hx*.72,.121,.157),SOFT,.024)
	tile(Vector3(0.,1.272,.113),Vector3(hx*.87,.065,.100),DARK,.014)
	tile(Vector3(0.,1.273,.166),Vector3(hx*.69,.041,.020),t.visor,.010)
	tile(Vector3(0.,1.214,.134),Vector3(hx*.725,.091,.074),t.drape,.020)
	tile(Vector3(0.,1.366,-.028),Vector3(.051,.055,.137),t.stripe,.011)
	for s in [-1.,1.]:
		tile(Vector3(s*hx*.48,1.248,-.008),Vector3(.068,.133,.135),UNDER,.022)
		tile(Vector3(s*hx*.58,1.254,.009),Vector3(.028,.065,.077),t.rib,.009)
	if light:
		tile(Vector3(-.109,1.350,-.039),Vector3(.045,.177,.045),DARK,.010)
		tile(Vector3(.0,1.354,.041),Vector3(hx*.82,.031,.150),t.stripe,.014)
	elif big:
		tile(Vector3(0.,1.192,.138),Vector3(.161,.113,.111),t.rib.darkened(.14),.025)
		tile(Vector3(0.,1.268,.174),Vector3(.168,.033,.021),t.visor,.005)
	a.head=finish()
	begin()
	tile(Vector3(0,.005,.005),Vector3(.146,1.18,.151),t.drape,.031)
	tile(Vector3(0.,-.438,.027),Vector3(.134,.242,.142),DARK,.024)
	tile(Vector3(0,-.125,.073),Vector3(.128,.449,.064),t.shell,.023)
	a.thigh=finish()
	begin()
	tile(Vector3(0.,.01,0.),Vector3(.123,1.16,.139),UNDER,.027)
	tile(Vector3(0.,.455,.049),Vector3(.136,.275,.133),t.shell,.018)
	tile(Vector3(0.,.12,.063),Vector3(.102,.61,.073),t.shell,.019)
	tile(Vector3(0.,.454,.127),Vector3(.089,.119,.028),t.rib,.009)
	a.shin=finish()
	begin()
	tile(Vector3(0.,.063,.036),Vector3(.143,.128,.237),DARK,.026)
	tile(Vector3(0.,.031,.071),Vector3(.156,.046,.241),ROCK,.012)
	tile(Vector3(0.,.083,.118),Vector3(.135,.065,.111),t.shell.darkened(.19),.013)
	a.boot=finish()
	begin()
	tile(Vector3(0.,.022,0.),Vector3(.118,1.105,.135),t.drape,.026)
	tile(Vector3(0.,.132,.052),Vector3(.123,.52,.077),t.shell,.018)
	a.upperarm=finish()
	begin()
	tile(Vector3(0.,.014,0.),Vector3(.105,1.10,.112),CLOTH,.019)
	tile(Vector3(0.,.02,.048),Vector3(.117,.72,.063),t.rib.darkened(.08),.016)
	a.forearm=finish()
	begin()
	tile(Vector3(0.,0.,0.),Vector3(.094,.088,.126),DARK,.019)
	tile(Vector3(0.,.018,.028),Vector3(.071,.052,.073),t.rib.darkened(.16),.014)
	a.glove=finish()
	begin()
	var gear_height=.139 if big else (.090 if light else .106)
	var gear_length=.660 if big else (.472 if light else .553)
	tile(Vector3(0.,0.,.038),Vector3(.137,gear_height,gear_length*.84),DARK,.027)
	tile(Vector3(0.,.003,.18),Vector3(.111,gear_height*.91,gear_length*.47),t.rib.darkened(.06),.018)
	tile(Vector3(0.,.052,-.016),Vector3(.093,.060,gear_length*.41),t.shell,.015)
	tile(Vector3(0.,-.039,-.077),Vector3(.083,.142,.105),ROCK,.018,0.,.24)
	tile(Vector3(0.,-.045,.135),Vector3(.113,.062,.158),UNDER,.014)
	tile(Vector3(0.,.009,gear_length*.52),Vector3(.116,gear_height*.66,.079),UNDER,.018)
	tile(Vector3(0.,.014,gear_length*.59),Vector3(.073,.038,.024),t.visor,.008)
	for s in [-1.,1.]:
		tile(Vector3(s*.057,.013,.097),Vector3(.026,.036,.115),t.stripe,.007)
	if big:
		tile(Vector3(0.,.103,.025),Vector3(.154,.073,.168),t.rib,.018)
		tile(Vector3(0.,.146,.033),Vector3(.119,.031,.083),DARK,.008)
	a.gear=finish()
	a.reach=gear_length*.63
	return a

func part(root:Node3D,mesh:Mesh,label:String)->MeshInstance3D:
	var node=MeshInstance3D.new()
	node.name=label
	node.mesh=mesh
	node.material_override=solid
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return node

# Can be reused by an inspection scene without an encounter or UI.
func build_rig(role:String,parent:Node3D)->Dictionary:
	initialize_meshes()
	if role not in ROLES: role="rifleman"
	var spec:Dictionary=library[role]
	var rig=Node3D.new()
	rig.name="Infantry_"+role
	parent.add_child(rig)
	var r={"root":rig,"role":role,"plates":[],"legs":[],"arms":[],"reach":spec.reach,"yaw":0.,"aim":0.,"last":Vector3.ZERO,"lost":false,"drop_age":0.,"run":1.,"hit":false}
	r.torso=part(rig,spec.torso,"ArmoredUniform")
	r.head=part(rig,spec.head,"Helmet")
	r.gear=part(rig,spec.gear,"HeldKit")
	r.plates.append_array([r.torso,r.head,r.gear])
	for i in 2:
		var upper=part(rig,spec.thigh,"Thigh")
		var lower=part(rig,spec.shin,"Shin")
		var foot=part(rig,spec.boot,"Boot")
		r.legs.append([upper,lower,foot])
		r.plates.append_array([upper,lower,foot])
		upper=part(rig,spec.upperarm,"UpperArm")
		lower=part(rig,spec.forearm,"Bracer")
		var hand=part(rig,spec.glove,"Glove")
		r.arms.append([upper,lower,hand])
		r.plates.append_array([upper,lower,hand])
	r.pulse=MeshInstance3D.new()
	r.pulse.mesh=flash_mesh
	r.pulse.material_override=emitter
	r.pulse.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(r.pulse)
	r.pulse.hide()
	r.point=Marker3D.new()
	r.point.name="HeldGearLightOrigin"
	rig.add_child(r.point)
	var idx=ROLES.find(role)
	rig.scale=Vector3(float(ROLE_WIDTH[idx]),float(DISPLAY_HEIGHT[idx]),1.)
	return r

func add_actor(e):
	if g.testing or entries.has(e.n.get_instance_id()): return
	var r=build_rig(str(e.get("van_role","rifleman")),self)
	var id=e.n.get_instance_id()
	entries[id]=r
	people.append(r)
	r.id=id
	r.e=e
	r.root.global_position=e.actor.global_position
	r.last=r.root.global_position
	r.root.hide()
	e.n.tree_exiting.connect(actor_exit.bind(id),CONNECT_ONE_SHOT)

func actor_exit(id:int):
	if not entries.has(id): return
	var r:Dictionary=entries[id]
	if r.lost: return
	if float(r.e.hp)<=0. and r.root.visible and not r.e.get("retreat",false):
		set_down(r)
	else:
		entries.erase(id)
		people.erase(r)
		r.root.queue_free()

func set_down(r:Dictionary):
	if r.lost: return
	r.lost=true
	r.drop_age=0.
	r.pulse.hide()

func down(e):
	if is_instance_valid(e.n) and entries.has(e.n.get_instance_id()):
		var r:Dictionary=entries[e.n.get_instance_id()]
		if r.root.visible: set_down(r)

func clear():
	for r in people:
		if is_instance_valid(r.root): r.root.queue_free()
	entries.clear()
	people.clear()

func link(node:Node3D,a:Vector3,b:Vector3):
	var along=a-b
	var y=along.normalized()
	var x=y.cross(FORWARD).normalized()
	if x.length_squared()<.5: x=Vector3.RIGHT
	var z=x.cross(y).normalized()
	node.transform=Transform3D(Basis(x,y,z).scaled_local(Vector3(1.,along.length(),1.)),a.lerp(b,.5))

func pose(r:Dictionary,phase:float,run:float,aim:float,shot:float,stun:float):
	var knee_bend=aim*.08
	var hop=absf(sin(phase))*.036*run
	var kick=0. if shot<0. or shot>.3 else exp(-shot*11.)*.103
	var torso_tilt=.06*run-aim*.12+kick*.57-stun*.116
	r.torso.position=Vector3(0.,hop-knee_bend,0.)
	r.torso.rotation.x=torso_tilt
	r.head.position=Vector3(0.,hop-knee_bend,.025*aim-.044*stun)
	r.head.rotation=Vector3(torso_tilt*.49,0.,.054*stun)
	for i in 2:
		var s=-1. if i==0 else 1.
		var stride=sin(phase+PI*float(i))
		var lift=maxf(0.,cos(phase+PI*float(i)))*.132*run
		var ank=Vector3(s*.133,lift+.077,stride*.227*run+s*.067*aim)
		var hip=Vector3(s*.139,.784+hop-knee_bend,0.)
		var knee=hip.lerp(ank,.47)+Vector3(s*.008,0.,.102+.10*run*maxf(0.,stride))
		var legs:Array=r.legs[i]
		link(legs[0],hip,knee)
		link(legs[1],knee,ank)
		legs[2].position=Vector3(ank.x,ank.y-.077,ank.z)
		legs[2].rotation.x=-.22*lift
	var grip=Vector3(.083,.960+hop-knee_bend,.237-kick)
	grip=grip.lerp(Vector3(.13,1.112-knee_bend,.300-kick),aim)
	var carry=Basis.from_euler(Vector3(lerpf(.28,-.042,aim)+kick*1.36,lerpf(-.67,.035,aim),lerpf(-.14,0.,aim)))
	r.gear.transform=Transform3D(carry,grip)
	r.point.position=grip+carry*Vector3(0.,.015,float(r.reach)+.012)
	for i in 2:
		var s=-1. if i==0 else 1.
		var palms=grip+carry*(Vector3(.029,-.051,-.077) if i==1 else Vector3(-.042,-.032,.205))
		var shoulder=Vector3(s*.225,1.054+hop-knee_bend,0.)
		var elbow=shoulder.lerp(palms,.47)+Vector3(s*.095,-.099+.027*aim,.029)
		var arm:Array=r.arms[i]
		link(arm[0],shoulder,elbow)
		link(arm[1],elbow,palms)
		arm[2].transform=Transform3D(carry,palms)
	r.pulse.position=r.point.position
	r.pulse.visible=shot>=-.005 and shot<.094
	r.pulse.scale=Vector3.ONE*(1.0+maxf(0.,1.-shot*12.)*.7)
	var colored=stun>.12
	if colored!=r.hit:
		r.hit=colored
		for piece in r.plates: piece.material_override=hurt if colored else solid

func tick(dt:float):
	for i in range(people.size()-1,-1,-1):
		var r:Dictionary=people[i]
		var root: Node3D=r.root
		if r.lost:
			r.drop_age+=dt
			var t=clampf(r.drop_age/.48,0.,1.)
			root.rotation.x=1.31*smoothstep(0.,1.,t)
			root.rotation.z=-.241*smoothstep(0.,1.,t)
			root.position.y=.024
			pose(r,1.88,1.-t,0.,-1.,maxf(0.,1.-t*4.))
			if r.drop_age>.94:
				entries.erase(r.id)
				people.remove_at(i)
				root.queue_free()
			continue
		var e=r.e
		if not is_instance_valid(e.n): continue
		if e.hp<=0. and root.visible:
			set_down(r)
			continue
		var actor:Sprite3D=e.actor
		var pos=actor.global_position
		pos.y=maxf(.0,e.n.global_position.y)
		var delta=pos-r.last
		var direct=Vector3(delta.x,0.,delta.z)
		var aiming=float(e.get("rifle_aim_until",0.))>g.clock
		var shot=g.clock-float(e.get("rifle_released_at",-33.))
		var blend=1.-exp(-dt*12.)
		var moving=direct.length()>.004
		var yaw:float=r.yaw
		if moving and e.get("van_motion","")!="formation": yaw=atan2(direct.x,direct.z)
		elif e.get("van_motion","")=="formation": yaw=lerpf(yaw,0.,.43)
		if aiming or shot<.26:
			yaw=atan2(g.x*g.breadth-pos.x,maxf(1.5,-pos.z))
		r.yaw=lerp_angle(r.yaw,yaw,blend)
		r.aim=lerpf(r.aim,1. if aiming or shot<.28 else 0.,blend)
		var jog=(.69+minf(.31,direct.length()/(maxf(.004,dt)*3.0))) if moving else .42
		r.run=lerpf(r.run,jog*(1.-.79*float(r.aim)),blend)
		root.global_position=pos
		root.rotation.y=r.yaw
		var role_idx=ROLES.find(r.role)
		root.scale=Vector3(float(ROLE_WIDTH[role_idx]),float(DISPLAY_HEIGHT[role_idx]),1.)*clampf(g.breadth/1.0,.91,1.03)
		root.visible=actor.modulate.a>.22 and e.hp>0. and not e.get("retreat",false)
		actor.hide()
		r.last=pos
		var gait=[11.8,10.3,13.6][role_idx]
		pose(r,e.age*gait+e.lane*1.12,r.run,r.aim,shot,float(e.flash)*12.)

func origin(e)->Vector3:
	if is_instance_valid(e.n):
		var r=entries.get(e.n.get_instance_id())
		if r!=null and r.root.visible and not r.lost:
			var slip=e.actor.global_position-r.root.global_position
			slip.y=0.
			return r.point.global_position+slip
	var actor=e.actor
	var h=actor.pixel_size*actor.region_rect.size.y*e.n.scale.y
	return actor.global_position+g.cam.global_basis.y*h*.57+g.cam.global_basis.x*(.23*(-1. if actor.flip_h else 1.)*h)