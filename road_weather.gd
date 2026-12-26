extends Node3D
## Optional presentation only. The encounter director owns all opponents, damage and timings.
## Harbor rain uses one instanced mesh; reflections are a single translucent film.
var g
var stage_id := 0
var stage_clock := 0.0
var docks: Node3D
var harbor: Node3D
var practicals=preload("res://harbor_practicals.gd").new()
var original_sun_energy:=.94
var original_fill_energy:=.68
var original_fog_density:=.00125
var watch: Node3D
var rival: Node3D
var rival_intact: Node3D
var rival_wreck: Node3D
var lamps := []
var security_bar: MeshInstance3D
var ramp_light: MeshInstance3D
var plume: MeshInstance3D
var side_panel: MeshInstance3D
var service_door: Node3D
var reverse_tail: Node3D
var reverse_lamps: Array[MeshInstance3D]=[]
var door_lamp: MeshInstance3D
var van_shadow: MeshInstance3D
var rolling_wheels: Array[Node3D]=[]
var release_until := 0.
var infantry=preload("res://van_infantry_25d.gd").new()
var landed_infantry: Array=[]
var wheel_angle := 0.
var previous_z := 0.
var rain_mat: ShaderMaterial
var wet_mat: ShaderMaterial
var cloud_mat: ShaderMaterial
var stage_clock_mat := []
var vehicle_state := "arrive"
var state_time := 0.0
var arrival_serial := 0
var damage_marks := 0
var hits_seen := 0
var hits_total := 0
var replacement_count := 0
var wreck_count := 0
var backdrop_tint := Color.WHITE
var wet_deck: MeshInstance3D
var pulse := 0.0
var impact_cooldown := 0.0
var batch: SurfaceTool
var van_mat := StandardMaterial3D.new()
var harbor_van_mat:StandardMaterial3D
var web_van:StandardMaterial3D
var harbor_van_trim:Array[Node3D]=[]
var harbor_brake:StandardMaterial3D
var opaque_cache := {}
var shader_cache := {}
var width := 1.0
var original_haze := Color.WHITE
var original_fill := Color.WHITE
var original_sun := Color.WHITE

const DECK_Y := -.0055
const TIRE_LOW := .045
const PARK_Z := -10.65
const ROAD_LANE_X := -2.75
const SUNBREAK_VAN_X := 2.94
const TRANSPORT_BACK_IN_Z := -25.5
const TRANSPORT_FAR_EXIT_Z := -59.0
const DRIVE_IN := 1.72
const DRIVE_OUT := 3.25
const STOP_AT_LEAST := 2.60
const LEFT_BAY := -5.15
const RIGHT_BAY := 2.79
const COLLATERAL_HITS := [2,3] # Sunbreak has fewer qualifying volleys per stop.
const SHADOW_OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func install(game):
	g=game
	g.add_child(self)
	name="RoadsideAtmosphere"
	van_mat.vertex_color_use_as_albedo=true
	van_mat.vertex_color_is_srgb=true
	van_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	van_mat.roughness=.57
	van_mat.metallic=.12
	harbor_van_mat=van_mat.duplicate() as StandardMaterial3D
	harbor_van_mat.albedo_color=Color("d8dfe0")
	harbor_van_mat.roughness=.76
	harbor_van_mat.metallic=.16
	if OS.has_feature("web"): web_van=harbor_van_mat.duplicate()
	harbor_brake=solid("a63229",true).duplicate() as StandardMaterial3D
	docks=Node3D.new()
	docks.name="ServiceBays"
	add_child(docks)
	harbor=Node3D.new()
	harbor.name="HarborRain"
	add_child(harbor)
	build_docks()
	build_weather()
	practicals.install(harbor,g.sunscar.shadow_material)
	add_child(infantry)
	infantry.install(g)
	process_priority=220
	hide()

func select(level):
	if not g: return
	var old=stage_id
	var was_rain=harbor.visible and old==4
	# landscape.choose() already restores these colors when the region changes;
	# explicitly restore on same-region 4->9, 4->14, etc.
	if old==4 and level!=4 and (int(level)-1)%5==3:
		g.cam.environment.fog_light_color=original_haze
		g.cam.environment.ambient_light_color=original_fill
		g.landscape.light.light_color=original_sun
	if old==4 and level!=4:
		g.sunscar.horizon.albedo_color=backdrop_tint
		g.cam.environment.ambient_light_energy=original_fill_energy
		g.cam.environment.fog_density=original_fog_density
		g.landscape.light.light_energy=original_sun_energy
	stage_id=level
	if OS.has_feature("web") and stage_id in [3,4] and not g.testing:
		# Decode the van poses before combat instead of during each dismount.
		for role in infantry.PATHS: infantry.load_role(role)
	for trim in harbor_van_trim: trim.visible=true
	for body in [watch.get_node("RoverBody"),rival_intact.get_node("RoverBody")]:
		body.material_override=harbor_van_mat
	if web_van and stage_id==4 and g.landscape.active!=7:
		rival_intact.get_node("RoverBody").material_override=web_van
	visible=stage_id in [3,4]
	harbor.visible=stage_id==4 and g.landscape.active!=7
	if stage_id==4 or old==4:
		practicals.set_polish(g.terrain==4)
		practicals.use_receivers(harbor.visible,g.road,g.landscape.deck)
	docks.visible=visible
	if stage_id==4 and not harbor.visible and old==4:
		g.sunscar.horizon.albedo_color=backdrop_tint
		g.cam.environment.ambient_light_energy=original_fill_energy
		g.cam.environment.fog_density=original_fog_density
		g.landscape.light.light_energy=original_sun_energy
	if harbor.visible:
		if old!=4 or not was_rain:
			original_haze=g.cam.environment.fog_light_color
			original_fill=g.cam.environment.ambient_light_color
			original_sun=g.landscape.light.light_color
			backdrop_tint=g.sunscar.horizon.albedo_color
			original_sun_energy=g.landscape.light.light_energy
			original_fill_energy=g.cam.environment.ambient_light_energy
			original_fog_density=g.cam.environment.fog_density
		g.sunscar.horizon.albedo_color=Color("8da0b3")
		g.cam.environment.fog_light_color=Color("8b9dac")
		g.cam.environment.ambient_light_color=Color("bed2e2")
		g.landscape.light.light_color=Color("cbd5de")
		g.landscape.light.light_energy=.67
		g.cam.environment.ambient_light_energy=.53
		g.cam.environment.fog_density=.00195
	stage_clock=0.
	state_time=0.
	vehicle_state="arrive"
	arrival_serial=0
	damage_marks=0
	hits_seen=0
	hits_total=0
	replacement_count=0
	release_until=0.
	landed_infantry.clear()
	infantry.clear()
	wheel_angle=0.
	previous_z=arrival_z()
	wreck_count=0
	pulse=0.
	impact_cooldown=0.
	rival_intact.show()
	rival_wreck.hide()
	plume.hide()
	if visible:
		# Sunbreak's red transport stays away from the left recruit stream.
		# Harbor keeps its existing placement and rainy-road composition.
		rival.scale.x=1.06 if stage_id==3 else 1.21
		# Both vans reverse into their existing shoulders with noses uphill.
		# Mirror only the cargo door so unloading remains center-facing.
		service_door.basis=Basis.from_scale(Vector3(transport_side(),1.,1.))
		reverse_tail.show()
		watch.position=Vector3(5.04,.08-TIRE_LOW*watch.scale.y,-13.45) if stage_id==3 else Vector3(RIGHT_BAY,DECK_Y-TIRE_LOW*watch.scale.y,-20.2)
		update(0.)

func formation(index):
	if not visible or index<0: return
	pulse=maxf(pulse,1.4)

func transport_side()->float: return 1. if stage_id==3 else -1.

func road_lane_x()->float: return SUNBREAK_VAN_X if stage_id==3 else ROAD_LANE_X

func service_column(index:int,j:int)->int:
	# Convert the existing formation's right three columns into the equivalent
	# door slots without changing any unit's roster, due time or health.
	return (3 if index%4==1 else 5)-j if stage_id==3 else j

func deploy_x(index,row,j,start_depth,base_lane:=0.)->float:
	j=service_column(index,j)
	if stage_id not in [3,4] or vehicle_state=="wreck" or vehicle_state=="leave" or row<1 or j>2: return 0.
	if index%3==2 and j==2: return 0.
	if absf(float(start_depth)-PARK_Z)>9.5: return 0.
	return transport_side()*(3.43-.12*float(j)-.09*float(row%2))-float(base_lane)

# Existing reserve units get a short display-only step from the sliding door.
# Their root transforms, HP, due time, aim and promotion rules stay untouched.
func release_pose(row:int,column:int,kind:String,due:float)->Dictionary:
	column=service_column(g.wave,column)
	if not visible or row<1 or row>2 or column not in [1,2] or kind not in ["rifleman","guard","hound","runner","crawler"]: return {}
	if vehicle_state not in ["arrive","park"]: return {}
	var delay=0.10+maxf(0.,DRIVE_IN-state_time if vehicle_state=="arrive" else 0.)
	delay+=.18*float(row-1)+.12*float(column-1)
	var start=stage_clock+delay
	var done=start+.52
	if done>due-.22: return {}
	var stop_duration=STOP_AT_LEAST if vehicle_state=="arrive" else maxf(0.,STOP_AT_LEAST-state_time)
	if delay>stop_duration+.15: return {}
	release_until=maxf(release_until,done+.16)
	return {"start":start,"done":done,"serial":arrival_serial,"z":park_z(), "step":column}

func apply_release_pose(e,pose:Dictionary):
	if pose.is_empty() or g.testing: return
	if pose.serial!=arrival_serial or vehicle_state not in ["arrive","park"]:
		e.shade.position.x=0.
		e.shade.position.z=0.
		return
	var t=clampf((stage_clock-pose.start)/maxf(.01,pose.done-pose.start),0.,1.)
	var origin=Vector3((road_lane_x()-transport_side()*(.85+.07*float(pose.step)))*width,DECK_Y,pose.z+.12)
	var step_onto_deck=origin+Vector3(-transport_side()*.24*width,0.,.32)*smoothstep(0.,.54,t)
	var delta=(step_onto_deck-e.n.position)*(1.-smoothstep(.30,1.,t))/e.n.scale
	e.actor.position+=delta
	e.actor.modulate.a*=smoothstep(pose.start-.035,pose.start+.09,stage_clock)
	e.shade.position.x=delta.x
	e.shade.position.z=delta.z
	e.shade.visible=stage_clock>=pose.start-.035

func mark_infantry(e):
	landed_infantry.append(e)
	infantry.add_actor(e)

func van_fire_origin(e)->Vector3:
	return infantry.origin(e)

func van_down(e):
	infantry.down(e)

func _process(dt):
	if not visible or g.testing: return
	infantry.tick(dt)
	for idx in range(landed_infantry.size()-1,-1,-1):
		if not is_instance_valid(landed_infantry[idx].n): landed_infantry.remove_at(idx)

func park_z()->float: return PARK_Z-.55*float(arrival_serial%2)
func arrival_z()->float: return TRANSPORT_BACK_IN_Z
func departure_z()->float: return TRANSPORT_FAR_EXIT_Z

func hit(p:Vector3):
	# A real player volley near the rear bay may wreck the opposing transport.
	# This is scenic collateral: it cannot absorb damage intended for real actors.
	if stage_id not in [3,4] or vehicle_state!="park" or impact_cooldown>0. or state_time<.48 or stage_clock<release_until: return
	var near_ramp=g.x*transport_side()>1.27 and p.x*transport_side()>.62*width and absf(p.z-rival.position.z)<5.0
	if not near_ramp: return
	impact_cooldown=.40
	hits_seen+=1
	hits_total+=1
	damage_marks+=1
	pulse=1.3
	if damage_marks>=COLLATERAL_HITS[stage_id-3]:
		wreck_count+=1
		vehicle_state="wreck"
		state_time=0.
		rival_intact.hide()
		rival_wreck.show()
		plume.show()

func update(dt):
	if not visible: return
	width=maxf(.3,g.breadth)
	stage_clock+=dt
	state_time+=dt
	pulse=maxf(0.,pulse-dt)
	impact_cooldown=maxf(0.,impact_cooldown-dt)
	docks.scale.x=width
	if vehicle_state=="arrive" and state_time>=DRIVE_IN:
		vehicle_state="park"
		state_time=0.
	elif vehicle_state=="park" and state_time>=STOP_AT_LEAST and stage_clock>release_until:
		vehicle_state="leave"
		state_time=0.
	elif vehicle_state=="wreck" and state_time>=2.5:
		vehicle_state="waiting"
		state_time=0.
		rival_wreck.hide()
		plume.hide()
	elif vehicle_state=="leave" and state_time>=DRIVE_OUT:
		vehicle_state="waiting"
		state_time=0.
	elif vehicle_state=="waiting" and state_time>=.85:
		_begin_route()
	var inward=-transport_side()
	var steer=0.
	rival.visible=vehicle_state!="waiting"
	rival.position.z=departure_z() if vehicle_state=="waiting" else park_z()
	# Reverse in with the nose uphill. Ease to a complete stop at the
	# existing bay, then pull out on a shallow, tangent-aligned arc.
	var p=0.
	var slope=0.
	match vehicle_state:
		"arrive":
			var t=clampf(state_time/DRIVE_IN,0.,1.)
			p=t*t*(3.-2.*t)
			var arc=p*p*(3.-2.*p)
			var travel=park_z()-arrival_z()
			rival.position.z=lerpf(arrival_z(),park_z(),p)
			rival.position.x=road_lane_x()+inward*.68*(1.-arc)
			slope=-inward*.68*6.*p*(1.-p)/travel
			steer=-inward*.18*sin(2.*PI*p)*sin(PI*p)
		"leave":
			var t=clampf(state_time/DRIVE_OUT,0.,1.)
			p=t*t*(2.-t)
			var q=clampf(p/.27,0.,1.)
			var travel=departure_z()-park_z()
			rival.position.z=lerpf(park_z(),departure_z(),p)
			rival.position.x=road_lane_x()+inward*.53*q*q*(3.-2.*q)
			slope=inward*.53*6.*q*(1.-q)/(.27*travel)
			steer=-inward*.17*sin(2.*PI*q)*sin(PI*q)
		"park","wreck": rival.position.x=road_lane_x()
		"waiting": rival.position.x=road_lane_x()+inward*.53
	rival.rotation.y=atan(slope)
	# Ease into view at the gate and recede beyond the far span.
	var distant=1.
	if vehicle_state=="arrive": distant=smoothstep(0.,.26,state_time)
	elif vehicle_state=="leave": distant=1.-smoothstep(DRIVE_OUT-.63,DRIVE_OUT,state_time)
	rival.scale=Vector3(1.06 if stage_id==3 else 1.21,1.23,1.31)*maxf(.001,distant)
	rival.position.y=DECK_Y-TIRE_LOW*rival.scale.y
	if web_van and harbor.visible:
		# Sample the same four lamp positions once per vehicle on the web.
		var paint=harbor_van_mat.albedo_color
		for site in practicals.ARM_SITES:
			var offset=Vector2(rival.position.x-signf(site.x)*2.29*g.breadth,rival.position.z-site.y-.83)
			var warmth=1.-smoothstep(.65,4.1,offset.length())
			paint+=(practicals.AMBER if site.x<0. else practicals.COLD)*(.32*warmth)
		paint.a=1.
		web_van.albedo_color=paint
	if absf(rival.position.z-previous_z)<2.1:
		wheel_angle+=(rival.position.z-previous_z)/(.275*1.23)
	previous_z=rival.position.z
	for tire in rolling_wheels:
		tire.rotation.x=wheel_angle
		tire.rotation.y=steer if tire.position.z<0. else 0.
	for bulb in reverse_lamps: bulb.visible=vehicle_state=="arrive"
	var braking=smoothstep(.57,DRIVE_IN,state_time) if vehicle_state=="arrive" else (.80 if vehicle_state=="park" else .0)
	harbor_brake.emission_energy_multiplier=.45+1.15*braking
	rival_wreck.scale=Vector3.ONE
	if plume.visible:
		plume.material_override.set_shader_parameter("time",state_time)
		plume.scale=Vector3.ONE*(.70+.28*minf(2.0,state_time))
	var gap=minf(smoothstep(.03,.21,state_time),1.-smoothstep(STOP_AT_LEAST-.2,STOP_AT_LEAST,state_time)) if vehicle_state=="park" else 0.
	if vehicle_state=="park" and stage_clock<release_until: gap=smoothstep(.03,.21,state_time)
	side_panel.position.z=-.07+.76*gap
	door_lamp.visible=gap>.15
	ramp_light.visible=gap>.15
	ramp_light.scale=Vector3(1.,1.,1.)*(1.+.24*minf(1.,pulse))
	van_shadow.visible=rival.visible
	security_bar.visible=fmod(stage_clock,1.36)<.19 or (fmod(stage_clock,1.36)>.26 and fmod(stage_clock,1.36)<.43)
	for i in lamps.size():
		lamps[i].visible=stage_id!=4 and i%2==0
	if stage_id==4:
		practicals.follow_width(width,stage_clock)
		rain_mat.set_shader_parameter("time",stage_clock)
		wet_deck.hide()
		cloud_mat.set_shader_parameter("time",stage_clock)

func _begin_route():
	arrival_serial+=1
	release_until=0.
	previous_z=arrival_z()
	replacement_count+=1
	state_time=0.
	vehicle_state="arrive"
	rival_intact.show()
	rival_wreck.hide()
	plume.hide()
	damage_marks=0
	hits_seen=0

func solid(color:String,emission:=false)->StandardMaterial3D:
	var k=color+str(emission)
	if opaque_cache.has(k): return opaque_cache[k]
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.roughness=.64
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if emission:
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled=true
		m.emission=Color(color)
		m.emission_energy_multiplier=1.35
	opaque_cache[k]=m
	return m

func box(parent,pos:Vector3,size:Vector3,color:String,glow:=false)->MeshInstance3D:
	var node=MeshInstance3D.new()
	var m=BoxMesh.new()
	m.size=size
	node.mesh=m
	node.position=pos
	node.material_override=solid(color,glow)
	node.cast_shadow=SHADOW_OFF
	parent.add_child(node)
	return node

func start_batch():
	batch=SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)

func tri(a,b,c,ink:Color):
	var n=(c-a).cross(b-a).normalized()
	if n.length_squared()<.5:return
	for p in [a,b,c]:
		batch.set_color(ink)
		batch.set_normal(n)
		batch.add_vertex(p)

func quad(a,b,c,d,ink):
	tri(a,b,c,Color(ink))
	tri(a,c,d,Color(ink))

func cub(p:Vector3,extent:Vector3,ink:String):
	var h=extent*.5
	var a=p+Vector3(-h.x,-h.y,-h.z)
	var b=p+Vector3(h.x,-h.y,-h.z)
	var c=p+Vector3(h.x,h.y,-h.z)
	var d=p+Vector3(-h.x,h.y,-h.z)
	var e=p+Vector3(-h.x,-h.y,h.z)
	var f=p+Vector3(h.x,-h.y,h.z)
	var u=p+Vector3(h.x,h.y,h.z)
	var v=p+Vector3(-h.x,h.y,h.z)
	quad(e,v,u,f,ink);quad(a,b,c,d,ink);quad(e,f,b,a,ink)
	quad(v,d,c,u,ink);quad(e,a,d,v,ink);quad(f,u,c,b,ink)

func shell(x:float, outline:Array, ink:String):
	# Clipped nose and rounded wheel shoulders rather than a featureless box.
	var sides=[]
	for pt in outline: sides.append(Vector3(x,pt.y,pt.x))
	for i in range(1,sides.size()-1):
		tri(sides[0],sides[i+1],sides[i],Color(ink))
		tri(sides[0]*Vector3(-1,1,1),sides[i]*Vector3(-1,1,1),sides[i+1]*Vector3(-1,1,1),Color(ink))
	for i in sides.size():
		var a=sides[i]
		var b=sides[(i+1)%sides.size()]
		quad(a,b,b*Vector3(-1,1,1),a*Vector3(-1,1,1),ink)

func wheel(x:float,z:float,r:float,center:=.32,orient:=0.):
	for i in 12:
		var a=float(i)*TAU/12.
		var b=float(i+1)*TAU/12.
		var p=Vector3(x,center+cos(a)*r,z+sin(a)*r)
		var q=Vector3(x,center+cos(b)*r,z+sin(b)*r)
		var v=Vector3((signf(x) if orient==0. else orient)*.105,0.,0.)
		quad(p,q,q+v,p+v,"29323c")
		tri(Vector3(x+v.x,center,z),p+v,q+v,Color("202932"))
		var h=Vector3(x+v.x*1.04,center,z)
		tri(h,h+(p-Vector3(x,center,z))*.55,h+(q-Vector3(x,center,z))*.55,Color("87939b"))

func end_batch(parent,name_):
	batch.index()
	var n=MeshInstance3D.new()
	n.name=name_
	n.mesh=batch.commit()
	n.material_override=van_mat
	parent.add_child(n)
	batch=null
	return n

func truck(parent,security:bool,broken:=false):
	start_batch()
	var hull="344655" if broken else ("ded6b7" if security else "9a5148")
	var armor="546371" if broken else ("2a7580" if security else "3d485a")
	var mark="546370" if broken else ("efb95e" if security else "e38d51")
	var trim="283743"
	cub(Vector3(0,.32,0),Vector3(1.20,.27,2.59),trim)
	var pts=[Vector2(-1.39,.44),Vector2(-1.42,.74),Vector2(-1.20,.85),Vector2(-.84,1.33),Vector2(-.66,1.42),Vector2(1.24,1.42),Vector2(1.38,1.28),Vector2(1.38,.49)]
	shell(.605,pts,hull)
	cub(Vector3(0,1.435,.25),Vector3(1.08,.06,1.95),armor)
	cub(Vector3(0,.545,.03),Vector3(1.24,.24,2.51),armor)
	for side in [-1.,1.]:
		var x:float=side*.613
		quad(Vector3(x,1.29,-.84),Vector3(x,1.29,-.36),Vector3(x,.91,-.36),Vector3(x,.91,-1.12),"23434e")
		quad(Vector3(x,1.28,-.27),Vector3(x,1.28,.96),Vector3(x,.91,.96),Vector3(x,.91,-.27),("314b56" if security else "35404b"))
		for zi in [-.19,.26,.71]:
			cub(Vector3(x,1.07,zi),Vector3(.027,.37,.033),trim)
		cub(Vector3(x,.81,.11),Vector3(.03,.10,1.9),armor)
		cub(Vector3(x,.85,.64),Vector3(.036,.045,.94),mark)
		if not broken:
			for stripe in 2:
				var zmark=.41+stripe*.22
				quad(Vector3(x*1.035,.66,zmark),Vector3(x*1.035,.66,zmark+.10),Vector3(x*1.035,.83,zmark+.18),Vector3(x*1.035,.83,zmark+.08),mark)
		cub(Vector3(x,1.41,.35),Vector3(.045,.08,1.38),"6f7779")
		if security or broken:
			for z in [-.88,.88]:wheel(side*.563,z,.275)
		cub(Vector3(side*.55,.68,1.39),Vector3(.095,.21,.04),("a96150" if broken else "ee5145"))
	quad(Vector3(-.54,.91,-1.22),Vector3(-.54,1.31,-.86),Vector3(.54,1.31,-.86),Vector3(.54,.91,-1.22),"25414e")
	cub(Vector3(0,.47,1.42),Vector3(1.30,.12,.14),trim)
	# Small grille and clusters break up the front silhouette in portrait.
	cub(Vector3(0,.474,-1.40),Vector3(1.29,.19,.16),trim)
	cub(Vector3(0,.65,-1.433),Vector3(.51,.172,.031),"233440")
	for bar in 3:
		cub(Vector3(0,.607+.043*bar,-1.453),Vector3(.43,.018,.018),"626e75")
	for side in [-1.,1.]:
		cub(Vector3(.447*side,.685,-1.424),Vector3(.24,.116,.043),"606e74")
		cub(Vector3(.445*side,.693,-1.453),Vector3(.169,.072,.019),"e8cd9b" if not broken else "725756")
		cub(Vector3(.549*side,.615,-1.444),Vector3(.066,.047,.019),"b87c43")
		cub(Vector3(.65*side,.978,-.7),Vector3(.144,.09,.155),trim)
	cub(Vector3(0,.43,-1.497),Vector3(.245,.06,.031),armor)
	if security:
		for x in [-.28,.28]:
			cub(Vector3(x,.97,1.392),Vector3(.49,.67,.027),armor)
			cub(Vector3(x,1.16,1.41),Vector3(.42,.21,.023),"274652")
		cub(Vector3(0,1.51,-.31),Vector3(.74,.09,.16),"4c6e78")
	elif not broken:
		cub(Vector3(0,.96,1.392),Vector3(.97,.79,.035),"17232b")
		for x in [-.54,.54]:cub(Vector3(x,.98,1.47),Vector3(.08,.84,.26),armor)
		cub(Vector3(0,.53,1.55),Vector3(1.01,.08,.32),"9b885f")
	else:
		cub(Vector3(0,.96,1.40),Vector3(.94,.61,.062),"28323b")
		cub(Vector3(0,1.43,.68),Vector3(.60,.075,.57),"332f36")
	end_batch(parent,"RoverBody")
	if not security and not broken:
		for side in [-1.,1.]:
			for z in [-.88,.88]:
				start_batch()
				wheel(0.,0.,.275,0.,side)
				var tire=end_batch(parent,"RollingWheel")
				tire.position=Vector3(side*.563,.32,z)
				rolling_wheels.append(tire)

func build_docks():
	# Steel loading bays bracket, rather than intrude into, the three lanes.
	start_batch()
	for side in [-1.,1.]:
		var x:float=side*5.15
		var z:float=PARK_Z if side<0. else -12.05
		cub(Vector3(x,-.14,z),Vector3(2.74,.30,13.6),"56636c")
		cub(Vector3(x,.035,z),Vector3(2.60,.09,13.5),"69757a")
		for j in 6:
			var zi=z-5.8+j*2.32
			cub(Vector3(x,.11,zi),Vector3(2.55,.035,.046),"404f5a")
			cub(Vector3(side*6.37,.32,zi),Vector3(.12,.51,.13),"48545d")
			cub(Vector3(side*6.37,.62,zi),Vector3(.18,.10,.23),"d9a959")
		cub(Vector3(side*6.37,.48,z),Vector3(.095,.075,12.84),"84919a")
		for j in 3:
			var zz=z-3.91+j*.58
			cub(Vector3(side*4.19,.115,zz),Vector3(.34,.023,.21),"cbae64")
		for zi in [z-5.3,z+4.7]:
			cub(Vector3(side*5.75,-1.17,zi),Vector3(.41,2.5,.65),"3f5260")
			cub(Vector3(side*6.2,1.22,zi),Vector3(.13,2.54,.14),"495a6b")
			cub(Vector3(side*6.04,2.48,zi),Vector3(.61,.13,.17),"5e6b77")
			cub(Vector3(side*5.87,2.42,zi),Vector3(.36,.11,.245),"273741")
			var lamp=box(docks,Vector3(side*5.87,2.35,zi),Vector3(.31,.07,.20),"ffcc7c",true)
			lamps.append(lamp)
	end_batch(docks,"DockPiers")
	watch=Node3D.new()
	watch.name="CivilHarborPatrol"
	docks.add_child(watch)
	watch.position=Vector3(RIGHT_BAY,DECK_Y-TIRE_LOW*1.15,-20.2)
	watch.rotation_degrees.y=180.
	watch.scale=Vector3.ONE*1.15
	truck(watch,true)
	add_harbor_van_detail(watch,true)
	security_bar=box(watch,Vector3(0,1.59,-.32),Vector3(.63,.099,.17),"53e9f0",true)
	rival=Node3D.new()
	rival.name="SupplyTransport"
	docks.add_child(rival)
	rival.position=Vector3(ROAD_LANE_X,DECK_Y-TIRE_LOW*1.23,TRANSPORT_BACK_IN_Z)
	rival.scale=Vector3(1.21,1.23,1.31)
	rival_intact=Node3D.new()
	rival_intact.name="ServiceBody"
	rival.add_child(rival_intact)
	truck(rival_intact,false)
	add_harbor_van_detail(rival_intact,false)
	build_reverse_tail()
	service_door=Node3D.new()
	rival_intact.add_child(service_door)
	var doorway=box(service_door,Vector3(-.638,.91,-.07),Vector3(.046,.89,.83),"222c35")
	doorway.name="RoadFacingDoor"
	for rim in [-.48,.31]:
		box(service_door,Vector3(-.666,.91,rim),Vector3(.05,.87,.047),"a77756")
	box(service_door,Vector3(-.686,.47,-.08),Vector3(.149,.07,.83),"b48563")
	var slider=Node3D.new()
	service_door.add_child(slider)
	side_panel=box(slider,Vector3(-.674,.91,-.07),Vector3(.040,.88,.82),"844941")
	box(side_panel,Vector3(-.025,.25,0),Vector3(.014,.29,.68),"36434d")
	box(side_panel,Vector3(-.025,-.17,0),Vector3(.014,.065,.68),"e19866")
	door_lamp=box(service_door,Vector3(-.661,.50,-.09),Vector3(.075,.05,.73),"ffbe75",true)
	van_shadow=preload("res://battle_art.gd").shadow(rival,g.sunscar.shadow_material,1.93,3.32)
	van_shadow.position.y=(.009-rival.position.y)/rival.scale.y
	ramp_light=box(rival_intact,Vector3(0,.65,1.46),Vector3(.68,.067,.05),"ffb050",true)
	rival_wreck=Node3D.new()
	rival_wreck.name="DisabledBody"
	rival.add_child(rival_wreck)
	truck(rival_wreck,false,true)
	rival_wreck.rotation_degrees=Vector3(5.,0.,-9.)
	rival_wreck.position=Vector3(.03,-.04,.035)
	rival_wreck.hide()
	plume=MeshInstance3D.new()
	var smoke_quad=QuadMesh.new()
	smoke_quad.size=Vector2(2.45,2.8)
	plume.mesh=smoke_quad
	plume.cast_shadow=SHADOW_OFF
	plume.position=Vector3(.04,1.92,.10)
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""shader_type spatial;
	render_mode unshaded,cull_disabled,depth_draw_never;
	uniform float time=0.;
	float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
	float noise2(vec2 p){vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);return mix(mix(h(i),h(i+vec2(1,0)),u.x),mix(h(i+vec2(0,1)),h(i+1.),u.x),u.y);}
	void fragment(){
		vec2 p=UV; float rise=1.-p.y; float curl=noise2(vec2(rise*3.,time*.8))*.15;
		float sw=noise2(vec2(p.x*5.,p.y*5.+time*1.7));
		float m=1.-smoothstep(.18,.49,length(vec2((p.x-.47-curl*rise)*1.6,p.y-.52))+.13*(.55-sw));
		float ember=exp(-time*2.0)*smoothstep(.48,.9,p.y);
		ALBEDO=mix(vec3(.18,.20,.24),vec3(1.,.36,.075),ember);
		ALPHA=.62*m*smoothstep(0.,.14,time)*(1.-smoothstep(2.15,2.8,time));
	}"""
	plume.material_override=m
	rival.add_child(plume)
	plume.hide()

func add_harbor_van_detail(parent:Node3D,security:bool):
	var root=Node3D.new()
	root.name="HarborVanDetail"
	parent.add_child(root)
	harbor_van_trim.append(root)
	root.hide()
	start_batch()
	var frame="2b363b"
	var edge="6c7778"
	var dirty="4e5150"
	cub(Vector3(0,.443,1.50),Vector3(1.16,.115,.115),frame)
	cub(Vector3(0,.454,-1.50),Vector3(1.16,.116,.107),frame)
	for s in [-1.,1.]:
		cub(Vector3(s*.623,.596,.0),Vector3(.040,.059,2.22),dirty)
		cub(Vector3(s*.629,1.393,.29),Vector3(.035,.045,1.98),edge)
		cub(Vector3(s*.623,.985,-.275),Vector3(.031,.37,.017),frame)
		cub(Vector3(s*.644,.907,-.337),Vector3(.050,.046,.140),edge)
		cub(Vector3(s*.654,.996,-.75),Vector3(.122,.099,.151),frame)
		cub(Vector3(s*.656,.538,.10),Vector3(.108,.025,.78),edge)
		for z in [-.89,.88]:
			cub(Vector3(s*.621,.55,z),Vector3(.041,.045,.58),frame)
	cub(Vector3(0,.462,1.565),Vector3(.305,.103,.020),"b3b0a3")
	for x in [-.08,-.035,.030,.076]:
		cub(Vector3(x,.463,1.579),Vector3(.022,.048,.014),frame)
	end_batch(root,"SeamsAndBumpers")
	if not security:
		for s in [-1.,1.]:
			var lamp=box(root,Vector3(s*.542,.700,1.515),Vector3(.064,.103,.025),"aa352b",true)
			lamp.material_override=harbor_brake

func build_reverse_tail():
	reverse_tail=Node3D.new()
	reverse_tail.name="TransportReverseDeliveryTail"
	rival_intact.add_child(reverse_tail)
	reverse_tail.hide()
	# Closed rear cargo doors: soldiers use the recessed side door toward
	# the center. Pale lenses show reverse; the diesel red pair reads rear.
	for s in [-1.,1.]:
		box(reverse_tail,Vector3(s*.245,.967,1.436),Vector3(.463,.70,.055),"80534c")
		box(reverse_tail,Vector3(s*.243,1.137,1.47),Vector3(.356,.211,.027),"304550")
		box(reverse_tail,Vector3(s*.122,.901,1.475),Vector3(.061,.043,.023),"26313a")
		box(reverse_tail,Vector3(s*.542,.698,1.437),Vector3(.072,.117,.038),"b84732",true)
		reverse_lamps.append(box(reverse_tail,Vector3(s*.427,.596,1.48),Vector3(.114,.063,.036),"fff0d0",true))
	box(reverse_tail,Vector3(0.,.483,1.61),Vector3(1.19,.11,.10),"303b43")
	box(reverse_tail,Vector3(0.,.543,1.667),Vector3(.225,.058,.016),"987a52")

func build_weather():
	var drops=MultiMesh.new()
	drops.transform_format=MultiMesh.TRANSFORM_3D
	drops.use_custom_data=true
	var drop=QuadMesh.new()
	drop.size=Vector2(.028,.36)
	drops.mesh=drop
	drops.instance_count=112
	var generator=RandomNumberGenerator.new()
	generator.seed=421
	for i in drops.instance_count:
		var location=Vector3(generator.randf_range(-9.,9.),generator.randf_range(0.,7.),generator.randf_range(-30.,7.))
		var sz=generator.randf_range(.64,1.39)
		drops.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3(sz,sz,sz)),location))
		drops.set_instance_custom_data(i,Color(generator.randf(),generator.randf(),0.,1.))
	drops.custom_aabb=AABB(Vector3(-12,-1,-32),Vector3(24,11,42))
	var rainfall=MultiMeshInstance3D.new()
	rainfall.name="RainStreaks"
	rainfall.multimesh=drops
	rainfall.cast_shadow=SHADOW_OFF
	rain_mat=ShaderMaterial.new()
	rain_mat.shader=Shader.new()
	rain_mat.shader.code="""shader_type spatial;
	render_mode unshaded,cull_disabled,depth_draw_never;
	uniform float time=0.;
	varying float opacity;
	void vertex(){
		float wind=.112+.027*sin(time*.53); float drift=mod(MODEL_MATRIX[3].y-time*(5.1+INSTANCE_CUSTOM.r*2.5),7.);
		VERTEX.y+=drift-MODEL_MATRIX[3].y; VERTEX.x+=(7.-drift)*wind-UV.y*.065;
		opacity=.27+.20*INSTANCE_CUSTOM.g;
	}
	void fragment(){
		float ends=smoothstep(0.,.21,UV.y)*(1.-smoothstep(.69,1.,UV.y));
		ALBEDO=vec3(.66,.77,.84);ALPHA=ends*opacity;
	}"""
	rainfall.material_override=rain_mat
	harbor.add_child(rainfall)
	var wet=MeshInstance3D.new()
	wet.name="DocksideRainReflections"
	wet_deck=wet
	var film=PlaneMesh.new()
	film.size=Vector2(7.23,50.)
	wet.mesh=film
	wet.position=Vector3(0,.018,-15.)
	wet.cast_shadow=SHADOW_OFF
	wet_mat=ShaderMaterial.new()
	wet_mat.shader=Shader.new()
	wet_mat.shader.code="""shader_type spatial;
	render_mode unshaded,cull_disabled,depth_draw_never;
	uniform float time=0.;
	float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
	float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),mix(hash2(i+vec2(0.,1.)),hash2(i+1.),f.x),f.y);}
	void fragment(){
		vec2 p=vec2((UV.x-.5)*7.23,UV.y*50.);
		float uneven=n(vec2(p.x*2.0,p.y*.73))*.60+n(p*vec2(4.,1.3))*.40;
		float edge=smoothstep(.67,3.4,abs(p.x));float pools=smoothstep(.35,.66,uneven+.15*edge);
		float shear=.10*sin(p.y*3.8+time*.49)+.048*sin(p.y*8.1-time*.67);
		float glint=pow(max(0.,1.-abs(abs(p.x+shear)-2.57)/.52),2.)*edge*(.43+.57*n(vec2(p.x*5.,p.y*6.-time*.38)));
		float flick=.45+.55*n(vec2(p.x*2.,p.y*5.80-time*.20));
		vec3 a=vec3(.12,.21,.30)+vec3(.11,.14,.16)*flick;
		vec3 b=p.x<0.?vec3(.98,.60,.23):vec3(.24,.67,.78);
		ALBEDO=mix(a,b,glint*.87);ALPHA=pools*(.06+.24*edge)+glint*.34;
	}"""
	wet.material_override=wet_mat
	harbor.add_child(wet)
	var clouds=MeshInstance3D.new()
	clouds.name="HarborCloudBank"
	var qm=QuadMesh.new()
	qm.size=Vector2(111.,15.)
	clouds.mesh=qm
	clouds.position=Vector3(0,7.5,-63.)
	clouds.cast_shadow=SHADOW_OFF
	cloud_mat=ShaderMaterial.new()
	cloud_mat.shader=Shader.new()
	cloud_mat.shader.code="""shader_type spatial;
	render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
	uniform float time=0.;
	float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
	float n(vec2 p){vec2 i=floor(p),u=fract(p); u=u*u*(3.-2.*u);return mix(mix(h(i),h(i+vec2(1,0)),u.x),mix(h(i+vec2(0,1)),h(i+1.),u.x),u.y);}
	void fragment(){
		vec2 p=UV*vec2(6.0,2.4)+vec2(time*.012,0.);
		float field=n(p)*.57+n(p*2.1)*.29+n(p*4.25)*.14;
		float shape=smoothstep(.31,.62,field+.15*(.6-UV.y));
		float band=smoothstep(.0,.24,UV.y)*(1.-smoothstep(.56,1.,UV.y));
		ALBEDO=mix(vec3(.16,.21,.28),vec3(.48,.54,.58),field);
		ALPHA=band*shape*.57;
	}"""
	clouds.material_override=cloud_mat
	harbor.add_child(clouds)
