extends Node3D
const Art=preload("res://battle_art.gd")
const LEADER=preload("res://battle/captain.png")
const GUNS=["rifle","rotary","arc","nova"]
# Six individually painted poses, with the helmet and boots registered to the
# same track so the asymmetric scarf doesn't pull the runner sideways.
const FRAMES=[Rect2(23,0,425,494),Rect2(548,0,410,499),Rect2(1062,0,409,504),
	Rect2(21,513,421,497),Rect2(545,512,410,485),Rect2(1060,515,411,501)]
const CENTER=[281,794,1307,282,794,1307]
# Back-facing specialists keep their own torso, backpack and weapon.
# The six registered leg frames follow the squad's footfall clock.
const WAIST=[268,279,281,270,282,265,305,255,276]
const HIP_X=[253,249,247,259,266,245,251,255,251]
const PORT=[Vector2(445,64),Vector2(466,39),Vector2(342,55),Vector2(419,111),Vector2(181,95),Vector2(322,123),Vector2(468,258),Vector2(397,281),Vector2(248,110)]
var legs:Sprite3D
var body:Sprite3D
var gun:MeshInstance3D
var tier=-1
var specialty=-1
var last=-1

static var MEDIC:Texture2D:
	get:
		if MEDIC==null: MEDIC=load("res://battle/medic.png")
		return MEDIC
static var SCOUT:Texture2D:
	get:
		if SCOUT==null: SCOUT=load("res://battle/scout.png")
		return SCOUT
var role=0
var captain=false
var library
var lean=0.
var stride_clock=0.
var last_stride=0.
var firing_at=-1.
var battle_role=4
var battle_hp=0.
var battle_max=1.
var battle_armor=0.
var battle_flash=0.
var battle_hit_dir=1.
var experience=0
var veterancy=0
var promoted_at=-10.
var shot_time=-1.
var aim=Vector3(0,1,-13)
var round_target=Vector3.ZERO
var charged=false
var barrels:MeshInstance3D

func setup(rank,index,art):
	role=index
	captain=index==0
	library=art
	var sheet=hero_sheet(role) if role<3 else Art.HERO
	body=Art.card(self,sheet,FRAMES[0],1.18)
	body.pixel_size=.00355 if role<3 else .00296
	equip(rank)

func fit_specialist(id:int):
	var upper=body.region_rect
	upper.size.y=WAIST[id]
	body.region_rect=upper
	body.offset=Vector2(256-HIP_X[id],493.-upper.size.y*.5)
	legs=Art.card(body,Art.HERO,FRAMES[0],1.)
	legs.name="Stride"
	legs.position.z=-.018
	set_step(0,id)

func set_step(step:int,id:int):
	var frame:Rect2=FRAMES[step]
	var foot=frame.end.y
	frame.position.y=512.*int(step>=3)+249.
	frame.size.y=foot-frame.position.y
	legs.region_rect=frame
	legs.offset=Vector2(frame.get_center().x-CENTER[step]+14.,frame.size.y*.5)
	legs.pixel_size=body.pixel_size*(513.-WAIST[id])/frame.size.y

func muzzle_point(g):
	var p=PORT[specialty-4]
	var dx=(p.x-HIP_X[specialty-4])*body.pixel_size
	var dy=(493.-p.y)*body.pixel_size
	return body.global_position+(g.cam.global_basis.x*dx+g.cam.global_basis.y*dy)*scale.y

func equip(rank):
	if rank==tier: return
	tier=rank
	if gun: gun.queue_free()
	gun=library.make(GUNS[rank])
	gun.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gun)
	gun.visible=tier!=0
	if tier==1:
		barrels=library.make("barrels")
		barrels.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gun.add_child(barrels)

func schedule(time,point,power):
	firing_at=time
	round_target=point
	charged=power

func pose(g,index,dt,stride):
	# Each runner carries momentum through a turn. Never feed visual lag back
	# into hit tests. Slight cadence variation breaks lockstep in large ranks.
	var gait=.83 if g.survival.live and battle_hp<battle_max*.36 else 1.
	# Ease wounded runners into a shorter stride without skipping a step.
	if dt==0.: stride_clock=stride
	else: stride_clock+=(stride-last_stride)*gait
	last_stride=stride
	var phase=stride_clock*(1.+.016*sin(index*3.83))+index*2.42
	lean=lerpf(lean,g.bank,1.-exp(-dt*13.))
	var fire=firing_at>=0. and g.clock>=firing_at
	if fire:
		shot_time=g.clock
		firing_at=-1.
	var elapsed=g.clock-shot_time
	var recoil=(exp(-elapsed*20.)-.19*exp(-elapsed*8.5)*sin(elapsed*31.))*(1.45 if charged else 1.)
	var contact=cos(phase*2.)
	var sway=sin(phase)*.027
	var step=floori(fposmod(phase,TAU)*6./TAU)
	var previous=last
	last=step
	if step!=previous and specialty<0:
		var frame=Rect2((step%3)*512,floori(step/3.)*512,512,512) if role<3 else FRAMES[step]
		body.region_rect=frame
		body.offset=Vector2(frame.get_center().x-(CENTER[step] if role!=1 else 256+512*(step%3)),frame.size.y*.5)
	# Brief compression on foot plant, lift between contacts and a small
	# backwards impulse on firing. The boot contact drives the dust pulse.
	body.position=Vector3(sway+.105*lean,.032*(1.-contact)*gait-.028*recoil,.058*recoil)
	body.rotation.z=-.066*lean-.014*sin(phase)+.025*recoil
	if g.survival.live:
		var hit=smoothstep(.14,.40,battle_flash)
		body.rotation.z-=battle_hit_dir*hit*.24
		body.position+=Vector3(.17*battle_hit_dir,-.10,.19)*hit
	if index<7 and step in [0,3] and previous!=step and dt>0.:
		if index==0: g.cue("step0" if step==0 else "step1")
		g.sunscar.footfall(position+Vector3(.116 if step==0 else -.116,.04,.036))
	if specialty>=0:
		body.rotation.z+=sin(phase)*.036+recoil*.045
		if legs:
			if step!=previous: set_step(step,specialty-4)
			legs.modulate=body.modulate*Color(.79,1.04,.94)
			body.position.x+=sin(phase)*.016
			body.position.z+=recoil*.036
		else:
			body.position.y+=absf(sin(phase))*.092
		gun.visible=false
	var shoulder=Vector3(.369 if role<3 else .309,1.204 if role<3 else 1.03,.038)
	if veterancy>0:
		body.modulate*=Color(1.08,1.06,.90) if veterancy==1 else Color(1.28,1.13,.76)
	gun.position=body.position+shoulder+Vector3(.05*lean,.022*sin(phase*2.)+.042*recoil,.103*recoil)
	var wanted=round_target if firing_at>=0. or elapsed<.103 else g.aim_point
	aim=aim.lerp(wanted,1.-exp(-dt*24.))
	var axis=aim-gun.global_position
	axis.z=minf(-1.25,axis.z)
	axis.x=clampf(axis.x/(-axis.z),-.31,.48)+.09
	axis.y=clampf(axis.y/(-axis.z),-.115,.16)+.043+.117*recoil
	axis.z=-1.
	gun.basis=Basis.looking_at(axis,Vector3.UP).scaled(Vector3.ONE*.68)
	if tier==1:
		barrels.rotate_z(dt*26.*maxf(0.,1.-elapsed*3.))
	if fire:
		var muzzle=muzzle_point(g) if legs else gun.to_global(Vector3(0,0,-.79 if tier==0 else -.83))
		g.round_fx(muzzle,round_target,index,charged,tier)



static func hero_sheet(role:int)->Texture2D:
	if role==0: return LEADER
	return MEDIC if role==1 else SCOUT
