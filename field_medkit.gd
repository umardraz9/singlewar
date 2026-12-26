extends RefCounted
# Optional, finite low-health pickup. Unlike earlier left recruitment,
# a medkit requires choosing a different highlighted lane in this run.
const PATHS=[-2.28,0.,2.28]
const COLLECT_Z=2.20
const START_Z=-4.53
const REACH=.83
const LIMIT=2
const MINT=Color("95ffb8")
var g
var node: Node3D
var lane=0.
var chosen=false
var previous_target=0.
var cooldown=0.
var offers=0
var got=0
var missed=0
var restores=0.
var offered_at=0.

func reset(game):
	if is_instance_valid(node): node.queue_free()
	node=null
	g=game
	lane=0.
	chosen=false
	previous_target=0.
	cooldown=12.0
	offers=0
	got=0
	missed=0
	restores=0.
	offered_at=0.

func active()->bool:
	return is_instance_valid(node)

func paint_material(color: Color,emission: bool)->StandardMaterial3D:
	var material=StandardMaterial3D.new()
	material.albedo_color=color
	material.roughness=.61
	material.emission_enabled=emission
	if emission:
		material.emission=color
		material.emission_energy_multiplier=.73
	return material

func box(size: Vector3,p:Vector3,material:StandardMaterial3D):
	var item=MeshInstance3D.new()
	var m=BoxMesh.new()
	m.size=size
	item.mesh=m
	item.position=p
	item.material_override=material
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(item)

func possible(x: float)->bool:
	if absf(x-g.x)<1.18 or absf(x-g.target)<.85: return false
	for e in g.mobs:
		if e==g.boss or e.has("escort_role") or e.get("retreat",false): continue
		if e.n.position.z>= -5.90 and absf(e.n.position.x/g.breadth-x)<.92: return false
	return true

func offer(x: float):
	node=Node3D.new()
	node.name="FieldMedkit"
	g.add_child(node)
	lane=x
	chosen=false
	previous_target=g.target
	offered_at=g.clock
	offers+=1
	var dark=paint_material(Color("143c36"),false)
	var case_tint=paint_material(Color("2f8766"),false)
	var green=paint_material(Color("84fdad"),true)
	var bright=paint_material(Color("d9ffed"),true)
	box(Vector3(.87,.31,.69),Vector3(0,.23,0),dark)
	box(Vector3(.77,.235,.61),Vector3(0,.45,0),case_tint)
	box(Vector3(.56,.045,.40),Vector3(0,.582,0),green)
	box(Vector3(.367,.025,.084),Vector3(0,.611,0),bright)
	box(Vector3(.085,.025,.32),Vector3(0,.613,0),bright)
	# The face toward the camera carries a second high-contrast medical cross.
	box(Vector3(.31,.063,.035),Vector3(0,.429,.312),bright)
	box(Vector3(.07,.245,.035),Vector3(0,.425,.313),bright)
	if OS.has_feature("web"): g.Battle.merge_rigid(node)
	node.position=Vector3(lane*g.breadth,0.,START_Z)
	g.cue("join")

func end(collect: bool):
	if not active(): return
	var p=node.position
	node.queue_free()
	node=null
	cooldown=13.8
	if not collect:
		missed+=1
		return
	var commander=g.survival.find_role(0)
	if commander==null: return
	var before: float=commander.battle_hp
	var room: float=maxf(0.,commander.battle_max*.63-before)
	var amount: float=minf(238.,room)
	g.survival.restore_health(commander,amount,0.)
	got+=1
	restores+=commander.battle_hp-before
	g.cue("join")
	g.convoy.message("MEDKIT  /  +%d HP"%roundi(commander.battle_hp-before))
	if not g.testing: g.burst(p+Vector3.UP*.83,MINT)

func tick(dt: float):
	cooldown=maxf(0.,cooldown-dt)
	if not g.survival.live: return
	if active():
		# Commit a new steering destination, do not reward existing drift
		# or someone sitting in one lane when the offer is presented.
		if absf(g.target-lane)<=.63 and absf(g.target-previous_target)>.88:
			chosen=true
		node.position.x=lane*g.breadth
		node.position.y=.025+.023*sin(g.clock*5.4)
		node.rotation.y=.085*sin(g.clock*2.8)
		node.position.z+=dt*4.1
		if node.position.z>=COLLECT_Z:
			end(chosen and absf(g.x-lane)<=REACH)
		return
	if offers>=LIMIT or cooldown>0. or g.clock<12. or g.survival.leader_fraction()>.47: return
	if g.survival.approaching() or not g.convoy.alerts.is_empty() or g.tactics.mission.diving(): return
	if g.boss==null and g.wave>=g.cfg.waves and g.opening.wave_time>=g.opening.next_wave-.9: return
	if g.clock-g.survival.last_damage<.31: return
	var best=0.
	var score=-INF
	for candidate in PATHS:
		if not possible(candidate): continue
		var rating=1.4-absf(candidate-g.x)*.125+(.14 if candidate!=0. else 0.)
		if rating>score:
			score=rating
			best=candidate
	if score> -INF: offer(best)

func paint():
	if not active() or g.mode!="run": return
	var p=g.cam.unproject_position(node.position+Vector3.UP*.99)
	var hud=g.hud
	var lo=g.cam.unproject_position(node.position+Vector3(-.51,0,.55))
	var hi=g.cam.unproject_position(node.position+Vector3(.51,0,.55))
	var w=maxf(21.,absf(hi.x-lo.x))
	var pulse=(.57+.30*absf(sin(g.clock*6.)))
	hud.draw_line(lo,hi,Color(MINT,pulse),3.0,true)
	var bx=clampf(p.x,42.,g.hud.size.x-42.)
	var y=clampf(p.y,193.,g.hud.size.y-121.)
	g.box(bx,y,83,21,Color("123934"),6)
	g.label_at(bx,y,"+  MEDKIT",13,MINT)
