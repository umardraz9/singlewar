extends Node3D
# Distant convoy only. No pathfinding, collision, damage or shared weather state.
var game
var trucks: Array[Node3D]=[]
var trips=[]
var harbor_models:Array[Node3D]=[]
var harbor_bodies:Array[Node3D]=[]
var harbor_axles:Array=[]

func pigment(c: Color,glow: float=0.)->StandardMaterial3D:
	var m=StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=.88
	if glow>0.:
		m.emission_enabled=true
		m.emission=c
		m.emission_energy_multiplier=glow
	return m

func block(parent: Node3D,dim: Vector3,pos: Vector3,mat: StandardMaterial3D):
	var n=MeshInstance3D.new()
	var mesh=BoxMesh.new()
	mesh.size=dim
	n.mesh=mesh
	n.position=pos
	n.material_override=mat
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func install(g):
	game=g
	game.add_child(self)
	visible=false
	if game.testing: return
	for i in 2: add_vehicle(i)

func add_vehicle(index:int):
	var truck=Node3D.new()
	add_child(truck)
	trucks.append(truck)
	truck.hide()
	build_harbor_runabout(truck,index)
	trips.append(null)

func rounded_wheel(parent:Node3D,radius:float,width:float,x:float,ink:StandardMaterial3D):
	var mesh=CylinderMesh.new()
	mesh.top_radius=radius
	mesh.bottom_radius=radius
	mesh.height=width
	mesh.radial_segments=14
	mesh.rings=0
	var model=MeshInstance3D.new()
	model.mesh=mesh
	model.material_override=ink
	model.rotation.z=PI*.5
	model.position.x=x
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(model)

func build_harbor_runabout(truck:Node3D,index:int):
	var frame=Node3D.new()
	frame.name="HarborRunabout"
	truck.add_child(frame)
	harbor_models.append(frame)
	frame.show()
	var body=Node3D.new()
	frame.add_child(body)
	harbor_bodies.append(body)
	var paint=pigment(Color("626c69") if index==0 else Color("695550"))
	paint.roughness=.72
	paint.metallic=.18
	var edge=pigment(Color("485252"))
	var rubber=pigment(Color("202629"))
	var hub=pigment(Color("808586"))
	var glass=pigment(Color("30444c"))
	glass.roughness=.39
	var lamps=pigment(Color("e5d6b3"),.60)
	var tails=pigment(Color("a43e32"),.46)
	var shade=preload("res://battle_art.gd").shadow(frame,game.sunscar.shadow_material,1.88,2.52)
	shade.position.y=.018
	block(body,Vector3(1.38,.29,2.02),Vector3(0,.39,0),edge)
	block(body,Vector3(1.35,.35,1.96),Vector3(0,.62,.01),paint)
	block(body,Vector3(1.28,.13,.69),Vector3(0,.79,.60),paint).rotation.x=.075
	block(body,Vector3(1.21,.38,1.14),Vector3(0,.97,-.31),paint)
	block(body,Vector3(1.15,.095,.99),Vector3(0,1.20,-.35),edge)
	block(body,Vector3(1.06,.30,.055),Vector3(0,.97,.276),glass).rotation.x=-.48
	block(body,Vector3(.99,.23,.05),Vector3(0,.98,-.884),glass).rotation.x=.14
	block(body,Vector3(1.41,.10,.11),Vector3(0,.42,1.028),rubber)
	block(body,Vector3(1.35,.095,.11),Vector3(0,.42,-1.03),rubber)
	block(body,Vector3(.56,.115,.045),Vector3(0,.606,1.013),rubber)
	block(body,Vector3(.41,.028,.031),Vector3(0,.626,1.04),hub)
	var axles:Array[Node3D]=[]
	for s in [-1.,1.]:
		block(body,Vector3(.029,.233,.83),Vector3(s*.611,.988,-.32),glass)
		block(body,Vector3(.041,.255,.045),Vector3(s*.628,.983,-.25),edge)
		block(body,Vector3(.06,.046,.16),Vector3(s*.641,.823,-.26),hub)
		block(body,Vector3(.08,.069,1.48),Vector3(s*.663,.466,-.08),rubber)
		block(body,Vector3(.19,.084,.040),Vector3(s*.468,.668,1.014),lamps)
		block(body,Vector3(.17,.089,.037),Vector3(s*.50,.662,-1.002),tails)
		block(body,Vector3(.12,.078,.13),Vector3(s*.663,.88,.25),edge)
		for z in [-.73,.69]:
			var wheel=Node3D.new()
			frame.add_child(wheel)
			wheel.position=Vector3(s*.657,.242,z)
			wheel.set_meta("front_axle",z>0.)
			rounded_wheel(wheel,.242,.20,0.,rubber)
			rounded_wheel(wheel,.145,.024,s*.106,hub)
			rounded_wheel(wheel,.058,.027,s*.122,edge)
			block(wheel,Vector3(.024,.043,.15),Vector3(s*.122,0.,0.),edge)
			axles.append(wheel)
	harbor_axles.append(axles)
	if OS.has_feature("web"):
		# Keep suspension and steering independent. Reuse the roadside mast shader.
		var art=preload("res://battle_art.gd")
		art.merge_rigid(body)
		for wheel in axles: art.merge_rigid(wheel)

func reset():
	visible=false
	for i in trucks.size():
		trucks[i].hide()
		trips[i]=null

func signal_incoming(packets:int,lane_side:float):
	if trucks.is_empty(): return
	# A new wave can arrive before the previous cars reach the gate.
	for slot in mini(2,packets):
		var i=trips.find(null)
		if i<0:
			i=trucks.size()
			add_vehicle(slot)
		trips[i]={"time":-.37*slot,"side":lane_side,"slot":slot}
	visible=true
	advance(0.)

const HARBOR_APPROACH=1.95
const HARBOR_TURN=3.35
const HARBOR_EXIT=6.35

func harbor_route(n:Node3D,i:int,t:float,slot:int,side:float):
	var width=maxf(.88,game.breadth)
	# Leave the outer bay to the reversing transport.
	var bay=game.terrain in [3,4]
	var lane=side*((1.24 if bay else 1.81) if slot==0 else (.18 if bay else .46))*width
	var radius=(.73 if slot==0 else .89)*width
	var apex=-14.7-4.4*slot
	var x=lane
	var z=apex
	var yaw=0.
	var distance=0.
	var steer=0.
	var pitch=0.
	if t<HARBOR_APPROACH:
		var progress=smoothstep(0.,HARBOR_APPROACH,t)
		distance=15.9*progress
		z=apex-15.9+distance
		pitch=.024*sin(TAU*t/HARBOR_APPROACH)
	elif t<HARBOR_TURN:
		var theta=PI*smoothstep(HARBOR_APPROACH,HARBOR_TURN,t)
		# The cab faces +Z. Turn through the center of the bridge; this
		# yaw is the tangent of the ground-plane semicircle, not a spin.
		x=lane-side*radius*(1.-cos(theta))
		z=apex+radius*sin(theta)
		yaw=-side*theta
		distance=15.9+radius*theta
		steer=-side*.33*sin(theta)
	else:
		var q=clampf((t-HARBOR_TURN)/(HARBOR_EXIT-HARBOR_TURN),0.,1.)
		x=lane-side*radius*2.
		var rollout=40.*q*q*(2.-q)
		z=apex-rollout
		distance=15.9+PI*radius+rollout
		pitch=-.022*sin(PI*q)
		yaw=-side*PI
	n.position=Vector3(x,0.,z)
	n.rotation.y=yaw
	var entry=smoothstep(0.,.34,t)
	var exit=1.-smoothstep(HARBOR_EXIT-.72,HARBOR_EXIT,t)
	n.scale=Vector3.ONE*maxf(.001,.98*entry*exit)
	harbor_bodies[i].rotation.x=pitch
	harbor_bodies[i].rotation.z=steer*.10
	for axle in harbor_axles[i]:
		axle.rotation.x=distance/(.242*.98)
		axle.rotation.y=steer if axle.get_meta("front_axle") else 0.

func advance(dt: float):
	if not visible: return
	var active=false
	for i in trucks.size():
		var trip=trips[i]
		if trip==null: continue
		trip.time+=dt
		var n=trucks[i]
		if trip.time>=HARBOR_EXIT:
			n.hide()
			trips[i]=null
			continue
		active=true
		n.visible=trip.time>=0.
		if n.visible: harbor_route(n,i,trip.time,trip.slot,trip.side)
	visible=active
