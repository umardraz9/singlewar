extends Node3D
# Allied vehicles, salvage barricades and hostile attack timelines.
var g
var hull
const Art=preload("res://battle_art.gd")
var chassis:Sprite3D
var copter
var aircraft:Sprite3D
var rotor
var harbor_airframe:Node3D
var harbor_rotor:Node3D
var harbor_tail:Node3D
var harbor_air_skin:StandardMaterial3D
var harbor_ports:Array[Node3D]=[]
var air_age=0.
var air_integrity=1.
var raid
var harbor_rockets=0
var salvo={}
var air_pressure_at=0.
var air_flash=0.
var air_retreat=false
var air_counterhits=0
var air_passes=0
var air_turn_rate=0.
var flight_center=0.
var air_rounds=[]
var air_flash_points=[]
var air_burst=0.
var burst_point=Vector3.ZERO
const AIR_EXIT=1.28
const AIR_TURN_FIRST=.32
var kick=0.
var heading=0.
var blocks=[]
var alerts=[]
const Attacks=preload("res://attacks.gd")
var perfects=0
var counter=false
var combo=0
var best_combo=0
var impact=0.
var reward_time=0.
var rank=1
var armor=0
var rescues=0
var reload_time=0.0
var air_time=0.0
var air_wait=0.0
var air_shot=0.0
var block_time=0.0
var block_no=0
var boss_clock=0.0
var shielded=false
var attack_time=0.0
var announcement=""
var message_time=0.0
var destroyed=0
var dodged=0
var strikes=0
var sorties=0
var specials=0
var cannons=0
var shield_hits=0

func mount(kind,parent):
	var n=g.art.make(kind)
	parent.add_child(n)
	return n

func setup(game):
	g=game
	hull=Node3D.new()
	add_child(hull)
	copter=Node3D.new()
	add_child(copter)
	aircraft=Art.card(copter,Art.ARMOR,Art.HELI,3.19,false)
	rotor=mount("rotor",copter)
	rotor.scale=Vector3.ONE*.84
	rotor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	build_harbor_airframe()

func reset():
	if raid and raid.body:
		raid.body.hide()
		raid.body.queue_free()
	raid=preload("res://harbor_raid.gd").new() if g.gunship else null
	for b in blocks: b.n.queue_free()
	perfects=0
	counter=false
	combo=0
	best_combo=0
	impact=0.
	reward_time=0.
	blocks.clear()
	alerts.clear()
	copter.visible=false
	shielded=false
	hull.position=Vector3(0,0,1.95)
	kick=0.
	heading=0.
	rank=1
	armor=0
	rescues=g.menu.tiers[4]
	reload_time=.28
	air_time=0
	air_wait=0
	air_shot=0
	harbor_rockets=0
	salvo.clear()
	air_rounds.clear()
	air_flash_points.clear()
	reset_harbor_air()
	block_time=5.8
	block_no=0
	boss_clock=0
	attack_time=0
	message_time=0
	destroyed=0
	dodged=0
	strikes=0
	sorties=0
	specials=0
	cannons=0
	shield_hits=0
	equip()

func equip():
	if chassis: chassis.queue_free()
	chassis=Art.card(hull,Art.ARMOR,Art.TANKS[rank-1],[0.,1.76,2.17,2.32][rank])

func message(t):
	announcement=t
	message_time=1.12

func launch(free_drop=false):
	if g.mode!="run" or (air_wait>0 and not free_drop): return
	air_time=9. if g.tactics.has(2) else 6.
	if g.stage>=4: reset_harbor_air()
	if g.survival.live: g.survival.air_lane=g.x
	if not free_drop: air_wait=13-g.menu.tiers[3]-(3 if g.tactics.has(2) else 0)
	air_shot=.42
	sorties+=1
	copter.visible=true
	if g.stage>=4 and not g.testing: g.sound.play("lift",5.)
	else: g.cue("lift")
	message("AIR SUPPORT")

func debris():
	var lane=0.
	var n=Node3D.new()
	add_child(n)
	Art.shadow(n,g.sunscar.shadow_material,2.46,1.67)
	var wall=Art.card(n,Art.KIT,Art.WALL[0],2.21)
	n.position=Vector3(lane,0,-15)
	blocks.append({"n":n,"hp":7,"wall":wall,"flash":0.})
	block_no+=1
	block_time+=9.1 if g.opening.live and g.stage==3 else (14.2 if g.opening.live else 8.6)

func damage_squad(cost,kind="breach",attack_lane=0.,event: Dictionary={}):
	if g.survival.live:
		g.survival.damage(cost,kind,attack_lane,event)
		return
	if cost<=0:return
	if g.defense.guard_left>0.:
		cost=roundi(g.defense.protect(cost))
		g.defense.charge(8.)
	if g.survival.shield>0. and cost>1:cost-=1
	if cost<=0:return
	impact=.23
	var absorbed=mini(cost,armor)
	armor-=absorbed
	cost-=absorbed
	if cost>0 and rescues>0:
		var saved=mini(rescues,cost)
		cost-=saved
		rescues-=saved
		message("MEDIC   /   %d SAVED"%saved)
	if cost>0:
		g.streak=0
		var lost=mini(cost,g.team.size())
		g.wounded+=lost
		g.survival.casualty_count+=lost
		g.survival.loss_badge=lost
		g.survival.loss_badge_left=1.
		g.defense.charge(5.*lost)
	for i in mini(g.team.size(),cost): g.team.pop_back().queue_free()
	g.cue("hit")
	if g.team.is_empty():
		g.mode="lost"
		g.end_delay=.54
		g.cue("defeat")
		g.boss=null

func upgrade():
	destroyed+=1
	if rank<3:
		rank+=1
		equip()
		message("TANK  MK %d"%rank)
	else: message("+2 ARMOR")
	armor=mini(6,armor+2)
	if g.survival.live: g.survival.convoy_upgrade()
	g.cue("upgrade")

func fire(origin,p,color):
	if not g.testing:
		g.effects.append({"a":origin,"b":p,"life":.153,"color":color,"shot":true})

func shoot_block(b):
	var p=b.n.position+Vector3.UP*.67
	var aimed=abs(p.x-g.x)<1.15
	b.hp-=4 if aimed else 1
	fire(muzzle(0.),p,Color("ffb026"))
	b.flash=.145
	if b.hp<=4:
		b.wall.region_rect=Art.WALL[1]
		b.wall.offset.y=Art.WALL[1].size.y*.5
	g.cue("cannon")
	if b.hp<=0:
		g.blast(p,1.36)
		g.cue("boom")
		upgrade()
		if g.opening.live:
			g.opening.shake=.17
			if g.stage==3:
				for e in g.mobs.duplicate():
					if e!=g.boss and absf(e.n.position.z-p.z)<4.5:
						g.hit(e,12.,e.n.position+Vector3.UP*.43)
		b.n.queue_free()
		blocks.erase(b)

func reset_harbor_air():
	air_age=0.
	air_integrity=1.
	air_pressure_at=1.48
	air_flash=0.
	air_retreat=false
	air_counterhits=0
	air_passes=0
	air_turn_rate=0.
	air_burst=0.
	if harbor_airframe: harbor_airframe.hide()
	if harbor_airframe: harbor_airframe.rotation=Vector3.ZERO

func air_material(tone:String,roughness:float=.62,glow:float=0.)->StandardMaterial3D:
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(tone)
	m.roughness=roughness
	if glow>0.:
		m.emission_enabled=true
		m.emission=Color(tone)
		m.emission_energy_multiplier=glow
	return m

func air_mesh(parent:Node3D,mesh:Mesh,at:Vector3,ink:Material)->MeshInstance3D:
	var n=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=ink
	n.position=at
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func air_box(parent:Node3D,at:Vector3,size:Vector3,ink:Material)->MeshInstance3D:
	var mesh=BoxMesh.new()
	mesh.size=size
	return air_mesh(parent,mesh,at,ink)

func air_oval(parent:Node3D,at:Vector3,size:Vector3,ink:Material)->MeshInstance3D:
	var mesh=SphereMesh.new()
	mesh.radial_segments=14
	mesh.rings=7
	var n=air_mesh(parent,mesh,at,ink)
	n.scale=size
	return n

func build_harbor_airframe():
	harbor_airframe=Node3D.new()
	harbor_airframe.name="HarborAirSupport"
	copter.add_child(harbor_airframe)
	harbor_airframe.hide()
	preload("res://harbor_utility.gd").new().build(self)

func air_focus():
	var victim=nearest()
	if g.survival.live: victim=g.survival.air_victim(victim)
	return victim

func air_damage_scale()->float:
	return lerpf(.63,1.,air_integrity) if g.stage>=4 else 1.

func fly_harbor_air(dt:float):
	air_age+=dt
	air_flash=maxf(0.,air_flash-dt*3.)
	var side=1. if sorties%2==1 else -1.
	var wide=clampf((g.hud.size.x/maxf(1.,g.hud.size.y)-.57)/.88,0.,1.)
	# Ingress brakes into a descending curve. The return turn leads
	# the climb so a retreat never teleports the aircraft offscreen.
	var enter=pow(1.-clampf(air_age/1.48,0.,1.),2.6)
	var exit=clampf(1.-air_time/AIR_EXIT,0.,1.)
	var climb=exit*exit
	var orbit=air_age*.88
	var edge=enter+climb
	var drift=sin(orbit-.25)
	if air_age<=dt*1.01: flight_center=g.cam.position.x
	flight_center=lerpf(flight_center,g.cam.position.x,1.-exp(-3.1*dt))
	var x=lerpf(.96,3.03,wide)+drift*lerpf(.12,.36,wide)+edge*(6.+wide*2.2)
	var y=lerpf(4.17,3.72,wide)+.68*enter+1.35*climb+.079*cos(orbit*1.42)
	var z=.14+2.85*enter+.66*cos(orbit)-3.6*climb
	copter.scale=Vector3.ONE*lerpf(.54,.79,wide)
	copter.position=Vector3(flight_center+side*x,y,z)
	var victim=air_focus()
	var aim=Vector3(-side*.65,0.,-1.)
	if victim!=null:
		aim=victim.n.position-copter.position
		aim.z=minf(-1.15,aim.z)
	if air_burst>0.: aim=burst_point-copter.position
	if air_time<=AIR_EXIT:
		aim=Vector3(side*1.4,0.,-.81)
	elif air_age<.72:
		aim=aim.normalized().lerp(Vector3(-side*.9,0.,-.55).normalized(),enter*.68)
	var desired=atan2(-aim.x,-aim.z)
	if air_age<=dt*1.01: harbor_airframe.rotation.y=desired
	var difference=angle_difference(harbor_airframe.rotation.y,desired)
	# Brake before reaching the desired heading, without snapping across +/- PI.
	var leaving=air_time<=AIR_EXIT
	var limit=3.65 if leaving else 1.85
	var acceleration=10.4 if leaving else 6.3
	var desired_rate=clampf(difference*4.2,-limit,limit)
	air_turn_rate=move_toward(air_turn_rate,desired_rate,acceleration*dt)
	var yaw=harbor_airframe.rotation.y+air_turn_rate*dt
	var bank=clampf(-air_turn_rate*.135+side*(.058*drift-.16*enter),-.43,.43)
	var pitch=-.161*enter+.062*sin(PI*exit)-.102*climb-.021*(1.-edge)+.065*sin(PI*minf(air_age/1.4,1.))
	if victim!=null and not leaving:
		pitch-=.14*clampf(-aim.y/maxf(1.,aim.length()),0.,1.)
	pitch+=.014*air_burst/.16
	harbor_airframe.rotation=Vector3(lerpf(harbor_airframe.rotation.x,pitch,1.-exp(-6.*dt)),yaw,lerpf(harbor_airframe.rotation.z,bank,1.-exp(-7.*dt)))
	if victim!=null and not leaving:
		var target=victim.n.position+Vector3.UP*.53+victim.actor.position*victim.n.scale
		if air_burst>0.: target=burst_point
		for tip in harbor_ports:
			var pivot=tip.get_parent()
			var local=harbor_airframe.to_local(target)-pivot.position
			var depression=clampf(atan2(local.y,Vector2(local.x,local.z).length()),-1.28,.18)
			var azimuth=clampf(atan2(-local.x,maxf(.05,-local.z)),-.59,.59)
			pivot.rotation.y=lerpf(pivot.rotation.y,azimuth,1.-exp(-18.*dt))
			pivot.rotation.x=lerpf(pivot.rotation.x,depression,1.-exp(-16.*dt))
	if air_burst>0.:
		var old=air_burst
		air_burst=maxf(0.,air_burst-dt)
		for i in 2:
			var beat=.1-.06*i
			if old>beat and air_burst<=beat:
				air_round(harbor_ports[1-i],burst_point,0.)
	harbor_rotor.rotate_y(31.7*dt)
	harbor_tail.rotate_x(83.*dt)
	harbor_air_skin.albedo_color=Color("515a53").lerp(Color("ac7756"),air_flash*.72)
	if air_age>=air_pressure_at and air_time>AIR_EXIT and g.mode=="run":
		harbor_counterfire()

func harbor_counterfire():
	var shooters=[]
	for e in g.mobs:
		if e==g.boss or not g.targetable(e) or e.k not in ["rifleman","guard"]: continue
		if e.has("van_role") and e.get("van_motion","")!="formation": continue
		if e.n.position.z<-16.8 or e.n.position.z>2.8: continue
		shooters.append(e)
		if shooters.size()==3: break
	air_pressure_at=air_age+(.30 if shooters.is_empty() else .86)
	if shooters.is_empty(): return
	air_counterhits+=shooters.size()
	air_integrity=maxf(0.,air_integrity-.096*shooters.size())
	air_flash=1.
	var target=harbor_airframe.global_position+Vector3.UP*.15
	for e in shooters:
		fire(g.survival.rifle_origin(e),target,Color("ffb25d"))
	if not g.testing:
		g.burst(target,Color("ffbd69"))
		g.cue("hit")
	if air_integrity<=.23 and air_age>=2.55:
		air_retreat=true
		air_time=minf(air_time,AIR_EXIT)
		message("AIR SUPPORT  /  FORCED TO WITHDRAW")
	elif air_counterhits==shooters.size():
		message("AIR SUPPORT  /  TAKING FIRE")

func flash_gun(at:Vector3):
	if not g.testing: air_flash_points.append({"at":at,"life":.067})

func air_round(tip,point:Vector3,damage:float):
	var start:Vector3=tip.global_position
	flash_gun(start)
	air_rounds.append({"start":start,"point":point,"age":0.,"flight":clampf(start.distance_to(point)/82.,.074,.19),"damage":damage})

func tick_rounds(dt:float):
	for f in air_flash_points.duplicate():
		f.life-=dt
		if f.life<=0.: air_flash_points.erase(f)
	for shot in air_rounds.duplicate():
		shot.age+=dt
		if shot.age<shot.flight: continue
		air_rounds.erase(shot)
		if shot.damage<=0.: continue
		var p:Vector3=shot.point
		g.blast(p,.39)
		for e in g.mobs.duplicate():
			if g.targetable(e) and Vector2((e.n.position.x-p.x)/g.breadth,e.n.position.z-p.z).length()<2.28:
				g.hit(e,shot.damage,e.n.position+Vector3.UP*.45)
				if g.mode!="run": return

func draw_air_fire():
	var cam=g.cam
	var hud=g.hud
	for f in air_flash_points:
		if cam.is_position_behind(f.at): continue
		var center=cam.unproject_position(f.at)
		var k=f.life/.067
		hud.draw_circle(center,13.*k,Color(1.,.48,.1,.28*k))
		hud.draw_circle(center,5.*k,Color("ffb53c"))
		hud.draw_circle(center,3.*k,Color("fffde2"))
	for shot in air_rounds:
		var u=shot.age/shot.flight
		var tip=cam.unproject_position(shot.start.lerp(shot.point,u))
		var tail=cam.unproject_position(shot.start.lerp(shot.point,maxf(0.,u-.16)))
		hud.draw_line(tail,tip,Color(1.,.45,.075,.5),3.5,true)
		hud.draw_line(tail,tip,Color("fff2bc"),1.35,true)
	if salvo.is_empty(): return
	for start in salvo.ports:
		var previous=Vector2.ZERO
		for i in 13:
			var u=clampf(salvo.time/.38-i*.031,0.,1.)
			var here=cam.unproject_position(start.lerp(salvo.target,u)+Vector3.UP*sin(PI*u)*.45)
			if i>0:
				var fade=1.-i/13.
				hud.draw_line(previous,here,Color(.79,.78,.73,.36*fade),2.+i*.42,true)
				if i<=2: hud.draw_line(previous,here,Color("ffba54"),3.,true)
			else: hud.draw_circle(here,3.1,Color("fff6ca"))
			previous=here
			if u<=0.: break

func resolve_salvo(dt:float):
	if salvo.is_empty(): return
	salvo.time+=dt
	var u=minf(1.,salvo.time/.38)
	var p:Vector3=salvo.target
	if u<1.: return
	var damage:float=salvo.damage
	salvo.clear()
	g.blast(p,1.05)
	g.cue("boom")
	for e in g.mobs.duplicate():
		if g.targetable(e) and Vector2((e.n.position.x-p.x)/g.breadth,e.n.position.z-p.z).length()<2.85:
			g.hit(e,damage,e.n.position+Vector3.UP*.45)
			if g.mode!="run": return

func update_movement(dt):
	if g.stage>=4 and g.mode=="run":
		tick_rounds(dt)
		if g.mode!="run": return
		resolve_salvo(dt)
	impact=maxf(0.,impact-dt)
	reward_time=maxf(0.,reward_time-dt)
	message_time=maxf(0,message_time-dt)
	hull.position.x=move_toward(hull.position.x,g.x*g.breadth,dt*10*g.breadth)
	kick=move_toward(kick,0.,dt*6.)
	# Suspension and barrel return move the artwork, never the collision body.
	var heave=.014*sin(g.clock*24.)+.009*sin(g.clock*10.8)
	var compression=kick*kick
	chassis.position=Vector3(heading*.095-g.bank*.044,.041+heave-.038*compression,.18*compression)
	chassis.rotation.z=lerpf(chassis.rotation.z,-g.bank*.058-heading*.024,1.-exp(-dt*9.))
	chassis.scale.y=1.-.034*compression+.008*sin(g.clock*11.)
	air_wait=maxf(0,air_wait-dt)
	air_time=maxf(0,air_time-dt)
	copter.visible=air_time>0
	harbor_airframe.visible=copter.visible and g.stage>=4
	aircraft.visible=g.stage<4
	rotor.visible=g.stage<4
	if air_time>0 and g.stage>=4:
		fly_harbor_air(dt)
	elif air_time>0:
		var side=1 if sorties%2==1 else -1
		var fly=minf(1,minf(air_time,(9. if g.tactics.has(2) else 6.)-air_time)*1.78)
		var aspect=g.hud.size.x/g.hud.size.y
		var wide=clampf((aspect-.57)/.88,0.,1.)
		var depth=clampf((g.team.size()-10.)/22.,0.,1.)
		copter.scale=Vector3.ONE*(.615+.52*wide)
		var height=lerpf(4.78+.51*depth,3.75+.63*depth,smoothstep(.45,1.,wide))
		var sweep=1.53+wide*2.83+(1-fly)*6.
		var clearance=(1.-wide)*smoothstep(0.,.4,boss_clock) if g.boss else 0.
		sweep+=.53*clearance
		height+=.27*clearance
		copter.position=Vector3(g.cam.position.x+side*sweep,height+.109*sin(g.clock*4),.05+.63*sin(g.clock*2))
		aircraft.flip_h=side<0
		rotor.position=(g.cam.global_basis.y*.876-g.cam.global_basis.x*.247*side)+Vector3.BACK*.05
		rotor.rotate_y(31*dt)
	block_time-=dt
	if block_time<=0 and g.wave<=g.cfg.waves and (not g.survival.live or not g.survival.approaching()): debris()
	for b in blocks.duplicate():
		b.n.position.z+=4*dt
		b.flash=maxf(0.,b.flash-dt)
		b.wall.position.x=sin(b.flash*87.)*b.flash*.69
		b.wall.modulate=Color.WHITE.lerp(Color(1.6,1.25,.85),b.flash*6.)
		if b.n.position.z>=.62:
			if abs(g.x-b.n.position.x)<1.15:
				g.blast(b.n.position,1.18)
				damage_squad(2)
			b.n.queue_free()
			blocks.erase(b)
	if g.mode!="run": return
	if raid: raid.tick(self,dt)
	update_attacks(dt)

func support(dt):
	reload_time=maxf(0,reload_time-dt)
	air_shot=maxf(0,air_shot-dt)
	var victim=nearest()
	var tank_ready=not g.survival.live or not g.survival.tank_down
	if tank_ready and blocks.size():
		var b=blocks[0]
		aim(b.n.position,dt)
		if reload_time<=0:
			recoil()
			shoot_block(b)
	elif tank_ready and victim!=null:
		var p=victim.n.position+Vector3.UP*.48*victim.n.scale.y
		aim(p,dt)
		if reload_time<=0:
			recoil()
			g.cue("cannon")
			cannons+=1
			for i in rank:
				fire(muzzle(i-(rank-1)*.5),p+victim.actor.position*victim.n.scale,Color("ffb02c"))
			g.hit(victim,(1.55+rank*.95)*g.cfg.health*(1.+.1*g.menu.tiers[7]),p)
	if g.mode!="run" or air_time<=0 or air_shot>0: return
	victim=air_focus()
	if victim==null: return
	if g.stage>=4:
		if air_age<.83 or air_time<=AIR_EXIT or air_retreat: return
		var to:Vector3=victim.n.position-copter.position
		to.y=0.
		var forward:Vector3=-harbor_airframe.global_basis.z
		forward.y=0.
		if to.length_squared()>.01 and forward.normalized().dot(to.normalized())<.96: return
		air_passes+=1
	air_shot=.72
	var p=victim.n.position+Vector3.UP*.53
	if g.stage>=4 and air_passes%3==0:
		harbor_rockets+=1
		for tip in harbor_ports: flash_gun(tip.global_position)
		salvo={"ports":harbor_ports.map(func(port):return port.global_position),
			"time":0.,"target":p,"damage":6.8*g.cfg.health*air_damage_scale()}
		g.cue("missile")
		return
	g.cue("rotary" if g.stage>=4 else "missile")
	if g.stage>=4:
		air_burst=.16
		burst_point=p+victim.actor.position*victim.n.scale
		air_round(harbor_ports[0],burst_point,3.*g.cfg.health*air_damage_scale())
		return
	else:
		for s in [-1,1]:
			fire(copter.global_position+g.cam.global_basis.x*((-.32+.26*s)*(-1. if aircraft.flip_h else 1.))*copter.scale.x-g.cam.global_basis.y*.66*copter.scale.y,p+victim.actor.position*victim.n.scale,Color("4fffff"))
	g.blast(p+victim.actor.position*victim.n.scale,.52)
	for e in g.mobs.duplicate():
		if g.targetable(e) and Vector2((e.n.position.x-p.x)/g.breadth,e.n.position.z-p.z).length()<2.28:
			g.hit(e,(3. if g.stage>=4 else 4.2)*g.cfg.health*air_damage_scale(),e.n.position+Vector3.UP*.45)
			if g.mode!="run": return

func nearest():
	var victim=null
	for e in g.mobs:
		if not g.targetable(e): continue
		if victim==null or e.n.position.z>victim.n.position.z: victim=e
	return victim

func aim(p,dt):
	heading=lerpf(heading,clampf((p.x-hull.position.x)*.47,-1.,1.),minf(1.,dt*10.))

func muzzle(index):
	var h=chassis.region_rect.size.y*chassis.pixel_size*hull.scale.x
	return chassis.global_position+g.cam.global_basis.y*(h-.112)+g.cam.global_basis.x*index*.31

func recoil():
	reload_time=[0,.88,.74,.62][rank]
	kick=1.
	if g.opening.live: g.opening.shake=maxf(g.opening.shake,.05)

func warn(lane,delay,amount,radius,label,source,kind="test",side=0):
	var released=Attacks.RELEASE[kind]==0.
	alerts.append({"x":lane,"breadth":g.breadth,"ttl":delay,"duration":delay,"amount":amount,"radius":radius,
		"name":label,"kind":kind,"source":source,"side":side,"released":released,"risk":false})
	if side<=0: g.cue("alarm")

# Separate silhouettes at range. Blend back to the collision path before contact.
func space_ranks(e):
	e.shade.position=Vector3(0,.023,0)

# Signed ground travel drives the pose independently of attack timers.
func ground_step(e,dt):
	var pos=Vector2(e.n.position.x/g.breadth,e.n.position.z)
	var delta=pos-e.get("last_ground",pos)
	e.last_ground=pos
	var speed=minf(delta.length()/maxf(.0001,dt),3.25)
	var direction=-1. if delta.y<-.0001 else 1.
	e.step_phase=e.get("step_phase",e.lane+e.row*1.74)+direction*speed*dt*4.35
	e.step_weight=lerpf(e.get("step_weight",0.),smoothstep(.04,1.65,speed),1.-exp(-dt*17.))
	return sin(e.step_phase)*e.step_weight

func backstep(e,dt):
	var walk=ground_step(e,dt)
	var actor=e.actor
	var low=.26 if e.k=="weaver" else -.018
	actor.position=actor.position.lerp(Vector3(.042*walk,low+.033*walk*walk,0.),1.-exp(-dt*16.))
	actor.rotation.z=lerpf(actor.rotation.z,.038*walk,1.-exp(-dt*15.))
	if e.k in ["runner","ram","crawler","splitter"]: Attacks.attack_pose(e,walk)

func animate(e,dt):
	e.age+=dt
	var n=e.n
	var floating=e==g.boss or e.k=="weaver"
	var walk=sin(e.age*10.8+e.lane) if floating else ground_step(e,dt)
	e.flash=maxf(0.,e.flash-dt)
	var hover=e.k in ["weaver","warden"]
	var h=(.26+.1*sin(e.age*5.+e.lane)) if hover else -.052+walk*walk*(.028 if e.k=="tank" else .094)
	e.actor.position=Vector3(sin(e.age*5.7+e.lane)*.035,h,-e.flash*1.32)
	if not floating:
		e.actor.position=Vector3(.026*walk,-.018+.031*walk*walk,-e.flash*.46)
		e.actor.rotation.z=.031*walk
	space_ranks(e)
	e.actor.modulate=Color(1.066,1.06,1.06).lerp(Color(1.6,1.53,1.32),e.flash*11.)
	if e==g.boss:
		if g.survival.live: e.actor.scale=Vector3.ONE
		if g.ops.chief>=0:
			g.encounter.frame_boss(e,dt)
			g.ops.pose(e,attack_time if specials>0 else -1.)
			return
		var active_cast=specials>0 and (not g.survival.live or not g.encounter.escort_cast)
		if g.stage<4: Attacks.windup(e,attack_time if active_cast else -1.)
		if g.opening.live and g.opening.phase>1:
			var final=g.opening.phase==3
			var glow=Color(.52,-.13,-.16,0) if final else Color(.28,.04,.0,0)
			e.actor.modulate+=glow*(.74+.25*sin(g.clock*(13. if final else 7.)))
		if e.k=="warden":
			var far=smoothstep(7.,14.,-n.position.z)
			e.actor.scale=Vector3.ONE*(1.-.14*far)
			e.actor.position.y-=.18*far
			e.actor.position.z+=.39*far
		if g.survival.live:
			g.survival.animate_boss(e,attack_time,0 if g.encounter.escort_cast else g.encounter.last_actual_cast)
			g.encounter.frame_boss(e,dt)
		return
	if e.has("spec"): return
	if e.has("elite"):
		g.elites.animate(e)
		return
	e.recoil=maxf(0.,e.recoil-dt)
	if e.k in ["tank","weaver","rifleman"] and not e.has("escort_role"):
		if e.age<.65:
			e.actor.position.z-=.36*e.age
		elif not e.fired and not g.boss and n.position.z<-2:
			e.fired=true
			if alerts.is_empty() and not g.opening.live and (e.k!="rifleman" or e.row==1):
				e.recoil=.2
				if e.k!="rifleman": Attacks.pose(e,0)
				warn(g.x,1.32-g.stage*.002,1+int(g.stage>=41),.82,"INCOMING",Attacks.origin(g,e,0),e.k)
		else: e.actor.position.z-=maxf(0.,.88-e.age)
	Attacks.attack_pose(e,walk)
	if e.k in ["runner","hound","ram","crawler","guard","rifleman"] and not e.has("van_role"):
		var plant=1.-absf(walk)
		e.actor.position.x+=walk*.028
		e.actor.rotation.z=(.067 if e.k in ["hound","guard","rifleman"] else .023)*walk
		e.shade.scale=Vector3.ONE*(.84+plant*.16)
	elif e.k=="weaver":
		e.actor.rotation.z=.085*sin(e.age*2.2)
		e.shade.scale=Vector3.ONE*(.92-.08*sin(e.age*5.+e.lane))
	if g.survival.live and (e.k=="rifleman" or e.has("escort_role") or e.has("van_role")): g.survival.rifle_pose(e)
	if n.position.z>-3.2:
		var lunge=clampf((n.position.z+3.2)/5,0,1)
		e.actor.position.y+=sin(lunge*PI)*(.12 if e.k in ["ram","runner"] else .046)
		e.actor.position.x+=clampf(g.x*g.breadth-n.position.x,-.55,.55)*lunge

func update_attacks(dt):
	# Resolve simultaneous missiles as one dodge. The safe half of a
	# double strike cannot grant a counter if its partner connected.
	var resolved=false
	var struck=false
	var precise=false
	for a in alerts.duplicate():
		if a.has("elite_id") and (not a.released or a.elite_id in [2,4,6,7,8]) and not g.encounter.alive_source(a):
			g.encounter.escort_cancel+=1
			alerts.erase(a)
			continue
		if a.has("pod") and not a.released and not g.rig.intact(a.pod):
			alerts.erase(a)
			continue
		if a.has("specialist") and not g.tactics.mission.track(a):
			alerts.erase(a)
			continue
		if a.has("escort_origin") and not a.released and not g.encounter.alive_source(a):
			g.encounter.escort_cancel+=1
			alerts.erase(a)
			continue
		if a.has("rifle_sources") and not a.released and not g.survival.rifle_still_aiming(a):
			g.survival.rifle_cancels+=1
			alerts.erase(a)
			continue
		var inside=absf(g.x-a.x)<a.radius
		if a.ttl<=.42 and inside: a.risk=true
		a.ttl-=dt
		var release=float(g.survival.threat_shape(a)) if g.survival.live else float(Attacks.RELEASE[a.kind])
		if not a.released and a.duration-a.ttl>=release:
			if a.has("rifle_sources") and not g.survival.finish_rifle_release(a):
				g.survival.rifle_cancels+=1
				alerts.erase(a)
				continue
			a.released=true
			if a.has("escort_origin"): g.encounter.begin_escort_round(a)
			elif g.boss and not a.get("from_unit",false):
				if g.ops.chief<0 and g.stage<4:Attacks.windup(g.boss,Attacks.RELEASE[a.kind])
				a.source=g.rig.socket(a.pod) if a.has("pod") else Attacks.origin(g,g.boss,a.side)
			if g.survival.live: g.survival.aim_plan(a)
			if a.has("gunship"):
				raid.launched+=1
				flash_gun(a.source)
				g.cue("missile" if a.kind=="titan" else "rotary")
			elif a.has("pod"):
				if a.first_barrel:g.cue(["missile","drill","warden","cannon","rotary"][a.attachment-3])
			elif a.side<=0: g.cue(("missile" if a.kind=="tank" else ("rifle" if a.kind=="rifleman" else "alarm")) if a.has("survival") else ("drill" if a.kind=="atlas" else a.kind))
		if a.ttl>0.: continue
		resolved=true
		if a.has("elite_id"): g.elites.landed(a,inside)
		if a.has("specialist"): g.tactics.mission.resolved(a,inside)
		if not a.has("visual_targets"): g.blast(Vector3(a.x*g.breadth,.1,2.24),1.12)
		elif not inside: g.survival.empty_lane_impact(a)
		if inside:
			struck=true
			strikes+=1
			if a.has("gunship"): raid.hits+=1
			if a.has("survival"): g.survival.hostile_hits+=1
			if a.has("rifle_sources"): g.survival.rifle_hits+=1
			if a.has("escort_origin"): g.encounter.escort_hits+=1
			var covered=not g.survival.live and (g.defense.jam>0. or g.defense.guard_left>0.)
			var cost=g.ops.impact(a.payload,a.amount) if a.has("payload") and not covered else a.amount
			if not g.survival.live and g.defense.jam>0.:cost=0
			damage_squad(cost,a.get("survival","boss" if g.boss else "burst"),a.x,a)
		else:
			dodged+=1
			if a.has("rifle_sources"): g.survival.rifle_dodges+=1
			if a.has("escort_origin"): g.encounter.escort_dodges+=1
			precise=precise or a.risk
		alerts.erase(a)
		if g.mode!="run": return
	if resolved:
		combo=0 if struck else combo+1
		best_combo=maxi(best_combo,combo)
		if not struck and g.opening.live: g.opening.avoided(precise)
		elif not struck:g.defense.charge(14. if precise else 10.)
		if not struck and precise:
			perfects+=1
			counter=true
			reward_time=.89
			g.cue("counter")
		elif not struck and combo>1:
			message("DODGE  x%d"%combo)
	shielded=false
	if g.boss==null: return
	var boss=g.boss
	var pos=boss.n.position
	boss_clock+=dt
	attack_time+=dt
	if boss.k=="warden":
		shielded=fmod(boss_clock,3.2)<1.75 and g.opening.core<=0.
		if g.opening.live:
			if g.opening.phase==2: shielded=g.encounter.guard>0.
			elif g.rig.destroyed>=2: shielded=false
	var interval=2.76-.004*g.stage
	if g.survival.live:
		g.survival.boss_pattern(dt)
		return
	if g.ops.chief>=0:
		if boss_clock<.75 or not alerts.is_empty() or (specials>0 and attack_time<2.68-.12*g.ops.front):return
		attack_time=0.
		specials+=1
		g.ops.pattern()
		return
	if boss_clock<.2 or attack_time<interval and specials>0: return
	attack_time=0
	specials+=1
	var source=pos+Vector3.UP*2.3
	match boss.k:
		"atlas":
			if g.opening.live and g.opening.phase==3:
				var safe=1 if g.x<=0 else -1
				warn(0,1.21,5,1.18,"FINAL SLAM",source,"atlas",safe)
				warn(-2.1*safe,1.21,5,1.1,"FINAL SLAM",source,"atlas",-safe)
			elif specials%2==1:
				warn(g.x,1.28,4,1.25,"FIST SLAM",source,"atlas")
			else:
				for side in [-1,1]:
					warn(2.12*side,1.44,4,1.24,"HOLD CENTER",source,"atlas",side)
		"drill":
			warn(g.x,1.18,3,1.12,"DRILL STRIKE",source,"drill")
		"titan":
			var safe=1 if g.x<=0 else -1
			warn(0,1.42,3,1.12,"TWIN STRIKE",source,"titan",safe)
			warn(-2.1*safe,1.42,3,1.09,"TWIN STRIKE",source,"titan",-safe)
		"warden":
			warn(g.x,1.34,2,.91,"FLANK SHIELD",source,"warden")

func incoming(e,damage):
	if g.elites: damage=g.elites.incoming(e,damage)
	if g.ops.front>=0:damage=g.ops.incoming(e,damage)
	if e.has("captain") and absf(g.x-e.lane)>.98: return damage*.38
	if e==g.boss and g.survival.live:
		if shielded and absf(g.x-e.n.position.x/g.breadth)<=1.6 and g.opening.core<=0.:
			shield_hits+=1
			return g.survival.incoming(e,damage*(.47 if g.opening.phase==2 else .81))
		return g.survival.incoming(e,damage)
	if e==g.boss and shielded and absf(g.x-e.n.position.x/g.breadth)<=1.6 and (not g.opening.live or g.opening.core<=0.):
		shield_hits+=1
		return damage*.26
	return g.survival.incoming(e,damage) if g.survival.live else damage

func paint_world():
	if g.stage>=4: draw_air_fire()
	if raid: raid.paint(g)
	if g.elites: g.elites.paint()
	var mid=g.hud.size.x*.5
	var h=g.hud.size.y
	if shielded and g.boss: Attacks.shield(g)
	for a in alerts: Attacks.lane(g,a)
	if g.stage>=4 and copter.visible and air_counterhits>0 and not g.cam.is_position_behind(copter.global_position):
		var screen:Vector2=g.cam.unproject_position(copter.global_position+Vector3.UP*.78)
		if air_integrity<.55:
			var engine=g.cam.unproject_position(harbor_airframe.to_global(Vector3(0,.24,.61)))
			for i in 8:
				var u=fmod(air_age*1.65+i*.125,1.)
				var drift=Vector2(sin(i*3.+air_age)*9.,-45.)*u
				g.hud.draw_circle(engine+drift,3.+8.*u,Color("302f36",.55*(1.-u)))
		if Rect2(Vector2(50.,75.),g.hud.size-Vector2(100.,179.)).has_point(screen):
			var ink=Color("ff8064") if air_retreat else Color("ffc477")
			g.box(screen.x,screen.y,41.,8.,Color("112539"),4)
			var filled=37.*air_integrity
			if filled>0.: g.box(screen.x-18.5+filled*.5,screen.y,filled,4.,ink,2)
	if impact>0.:
		for j in 6:
			var edge=Color(1.,.16,.045,impact*(1.-j/6.))
			g.hud.draw_rect(Rect2(0,0,6*(j+1),h),edge)
			g.hud.draw_rect(Rect2(mid*2-6*(j+1),0,6*(j+1),h),edge)
	for b in blocks:
		var p=g.cam.unproject_position(b.n.position+Vector3.UP*2.56)
		if g.opening.live:
			g.box(p.x,p.y,43,5,g.navy,2)
			g.box(p.x-20.+20.*b.hp/7.,p.y,40.*b.hp/7.,3,g.amber,2)
			continue
		g.box(p.x,p.y,85,24,g.navy)
		g.label_at(p.x,p.y,"MK +1" if rank<3 else "ARMOR",12,g.amber)
		g.box(p.x,p.y+14,83,6,g.navy)
		var w=b.hp*11.0
		g.box(p.x-38.5+w/2,p.y+14,w,4,g.amber,2)

func paint():
	paint_world()
	var mid=g.hud.size.x*.5
	if alerts.size():
		var a=alerts[0]
		var alert_y=60. if g.boss else 49.
		var window=a.ttl<=.42 and alerts.any(func(warning): return absf(g.x-warning.x)<warning.radius)
		var title="DODGE NOW" if window else a.name
		if g.survival.live and g.defense.guard_left>a.ttl: title="GUARD ACTIVE"
		if a.kind=="warden" and not a.has("payload") and not window and g.boss and absf(g.x-g.boss.n.position.x/g.breadth)>1.6:
			title="FLANKED"
		var width=208.*a.ttl/a.duration
		g.box(mid,alert_y,231,25,Color("9b2426") if not window else Color("ffd04a"))
		g.label_at(mid,alert_y-2,"%s   %.1fs"%[title,ceilf(a.ttl*10.)/10.],11 if title.length()>25 else 14,g.navy if window else Color.WHITE)
		g.box(mid-104+width*.5,alert_y+9,maxf(width,1.),3,Color("fff2ca") if not window else g.navy,1)
	elif shielded:
		var open=absf(g.x-g.boss.n.position.x/g.breadth)>1.6
		g.box(mid,60,231,24,Color("09585e") if open else Color("592c9c"))
		var shield_hint="FLANKED  /  BREAK ARMOR" if open and g.survival.live else ("FLANKED  /  FULL DAMAGE" if open else "SHIELD  /  FLANK")
		g.label_at(mid,60,shield_hint,13)
	if g.mode!="run": return
	if reward_time>0 or counter:
		var block=g.survival.live and g.defense.perfect and g.defense.guard_left>.40
		g.lanes.notice("GUARD   /   2x COUNTER" if block else "PERFECT   /   2x COUNTER",Color("83fff6"))
	elif message_time>0. and alerts.is_empty():
		g.lanes.notice(announcement,Color("95faff"))
