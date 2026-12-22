extends RefCounted
# Interactive first-five boss posture: existing hull HP, destructible stage
# plates, finite escorts, and real exposure windows tied to player action.
const PLATE=[164.,176.,193.,207.,245.]
var thresholds=[.65,.30]
const MINT=Color("88f7dc")
const SAND=Color("ffd77a")
const PALE=Color("ff9b68")
var g
var guard=0.
var guard_max=1.
var regroup=0.
var cracks=0
var broken=0
var escorts_deployed=0
var escorts_down=0
var escort_bursts=0
var escort_fires=0
var escort_cancel=0
var escort_hits=0
var escort_dodges=0
var escort_ready=0.
var last_actual_cast=0
var escort_cast=false
var guard_rollovers=0
var boss_start=-1.
var last_open=-1.
var time_open=0.
var max_guard=0.
var measured_finish=0.
var involved_phases={}
var guard_shot_work=0.
var dodge_work=0.
var escort_work=0.
var view_shift=0.
var dive=0.
var armored_wave=false
var rush=0.
var riposte=0.

func reset(game):
	g=game
	thresholds=[.70,.35] if g.stage==4 or g.second_front else [.65,.30]
	guard=0.
	guard_max=1.
	regroup=0.
	cracks=0
	broken=0
	escorts_deployed=0
	escorts_down=0
	escort_bursts=0
	escort_fires=0
	escort_cancel=0
	escort_hits=0
	escort_dodges=0
	escort_ready=0.
	last_actual_cast=0
	escort_cast=false
	guard_rollovers=0
	boss_start=-1.
	last_open=-1.
	time_open=0.
	max_guard=0.
	measured_finish=0.
	involved_phases.clear()
	guard_shot_work=0.
	dodge_work=0.
	escort_work=0.
	view_shift=0.
	dive=0.
	armored_wave=false
	rush=0.
	riposte=0.

func plate_strength():
	if not g.second_front: return 245. if g.stage==4 else PLATE[g.boss_profile-1]
	# Later squads start seven strong. Size the plates by stage, not the recycled boss skin.
	return (290.+(g.stage-6)*4.75)*(1.09 if g.stage%10==0 else 1.)

func begin():
	boss_start=g.clock
	involved_phases[1]=true
	guard_max=plate_strength()
	max_guard=guard_max
	guard=guard_max
	regroup=.63
	escort_ready=g.clock+1.37
	last_open=-1.

func live_escorts()->Array:
	return g.mobs.filter(func(e):return e.has("escort_role") and is_instance_valid(e.n) and e.hp>0.)

func finish():
	if boss_start>=0.: measured_finish=g.clock-boss_start

func reinforcement():
	var phase: int=g.opening.phase
	if g.boss_profile==4 and phase>=2 and not armored_wave and g.convoy.alerts.is_empty():
		armored_wave=true
		for side in [-1.,1.]:
			var tank=g.enemy("tank",side*2.32,-8.05,0)
			tank.flank_tank=true
			tank.hp=42.
			tank.max=tank.hp
			tank.speed=1.33
			tank.reinforcement=true
		g.convoy.message("FLANK TANKS")
		return
	var goal=1
	if g.boss_profile>1 and phase>=(3 if g.boss_profile<=3 else 2): goal=2
	if g.stage>10: goal=maxi(goal,1+int(phase>=2)+int(phase==3 and g.stage>=31))
	if g.opening.phase==3 and g.opening.core>0.: return
	if escorts_deployed>=goal or g.clock<escort_ready or not g.convoy.alerts.is_empty(): return
	if boss_start<0. or g.clock-boss_start<1.25: return
	if live_escorts().size()>=2: return
	# Finish a queued launcher chain first so the new escort gets one
	# unobstructed warning slot, even against a very fast squad.
	if g.elites and escorts_deployed<g.elites.enemies.size() and g.elites.enemies[escorts_deployed]>=2:
		if not g.rig.chain.is_empty() or g.survival.follow_up or close_window() or g.opening.core>0.: return
	var side=-1. if (g.boss_profile+escorts_deployed)%2 else 1.
	var role="RIFLE ESCORT" if escorts_deployed==0 else "PULSE ESCORT"
	var lane=side*2.22
	var depth=minf(-12.55,g.boss.n.position.z-3.13)
	var e=g.enemy("rifleman" if escorts_deployed==0 else "guard",lane,depth,0)
	e.escort_role=role
	e.escort_dock=minf(-9.05,g.boss.n.position.z-2.40)
	e.escort_side=side
	e.escort_since=g.clock
	e.escort_flash=.15
	e.rifle_ready=g.clock+1.24
	e.hp=(23. if escorts_deployed==0 else 35.)+g.boss_profile*3.
	e.max=e.hp
	e.n.scale*=1.71 if escorts_deployed==0 else 1.67
	if g.elites:
		g.elites.deploy(e,escorts_deployed)
		# Announce the escort on entry. Waiting for every third boss cast
		# allowed a full squad to erase it before the first windup.
		if e.get("elite",-1)>=2:
			start_special(e)
	escorts_deployed+=1
	escort_ready=g.clock+10.0
	if not g.testing: g.burst(e.n.position+Vector3.UP,MINT)
	if not e.has("elite"): g.convoy.message("ESCORT INBOUND  /  "+("LEFT" if side<0. else "RIGHT"))

func move(e,dt: float)->bool:
	if e==g.boss:
		# It approaches visibly, then fights from a safe berth. Lanes remain
		# the danger source; a longer fight never turns into a hidden collision.
		var berth=-(8.55 if g.boss_profile==1 else (9.15 if g.boss_profile<=3 else 9.55))
		berth+=.68*(g.opening.phase-1)
		var casting=last_actual_cast>0 and not escort_cast and not g.convoy.alerts.is_empty()
		var thrust=0.
		var dash=0.
		var aim=0.
		dive=0.
		if casting:
			var attack=g.convoy.alerts[0]
			var u=clampf(1.-attack.ttl/attack.duration,0.,1.)
			thrust=([.38,.85,2.05] if g.stage==4 else [.38,.77,1.38])[g.opening.phase-1]*sin(PI*u)
			if not attack.has("pod") and not attack.has("escort_origin"):
				aim=attack.x if g.convoy.alerts.size()==1 else (attack.x+g.convoy.alerts[1].x)*.5
				if g.boss_profile==2:
					dive=smoothstep(.03,.33,u)*(1.-smoothstep(.56,.84,u))
					dash=2.5*smoothstep(.28,.78,u)
				elif g.boss_profile==5 and attack.name.begins_with("FINAL CHARGE"):
					dash=3.15*smoothstep(.28,.91,u)
		rush=move_toward(rush,dash,dt*6.)
		if g.boss_profile in [2,5]:
			e.n.position.x=move_toward(e.n.position.x,clampf(aim,-1.35,1.35)*g.breadth if dash>.1 else 0.,dt*3.5*g.breadth)
		var speed=6. if rush>0. else (1.48 if e.n.position.z< -11. else .74+g.opening.phase*.95)
		e.n.position.z=move_toward(e.n.position.z,berth+maxf(thrust,rush),dt*speed)
		return true
	if e.has("escort_role"):
		var berth=minf(float(e.escort_dock),g.boss.n.position.z-1.33) if g.boss else float(e.escort_dock)
		var moving=.40 if e.get("rifle_aim_until",0.)>g.clock else 1.
		e.n.position.z=move_toward(e.n.position.z,berth,dt*2.10*moving)
		var wing=float(e.escort_side)*(2.22 if e.has("elite") else 3.27)
		e.n.position.x=move_toward(e.n.position.x,wing*g.breadth,dt*2.65*g.breadth)
		return true
	return false

func paint_burrow():
	if dive<=0. or not g.boss:return
	var center=g.cam.unproject_position(g.boss.n.position)
	var width=center.distance_to(g.cam.unproject_position(g.boss.n.position+Vector3.RIGHT*1.65))
	for j in 3:
		var cycle=fposmod(g.clock*1.65+j/3.,1.)
		var ring=PackedVector2Array()
		for i in 33:
			var angle=TAU*i/32.
			var radius=width*(.35+cycle*.95)*(.96+.08*sin(angle*7.+g.clock*9.))
			ring.append(center+Vector2(cos(angle),sin(angle)*.36)*radius)
		g.hud.draw_polyline(ring,Color("482d24",dive*(1.-cycle)),8.,true)
		g.hud.draw_polyline(ring,Color("ffb34e",dive*(1.-cycle)),2.,true)
	for i in 14:
		var t=fposmod(g.clock*2.+i*.31,1.)
		var pos=center+Vector2(cos(i*2.4)*width*(.39+t),sin(i*2.4)*width*.28-sin(t*PI)*20.)
		g.hud.draw_circle(pos,2.+i%3,Color("ad7646",dive*(1.-t)))

func frame_boss(e,dt: float):
	if dive>0.:
		e.actor.position.y-=dive*e.actor.region_rect.size.y*e.actor.pixel_size*1.12
		e.actor.modulate.a=1.-smoothstep(.38,.72,dive)
	var wings=live_escorts()
	var bias=0.
	if wings.size()==1:
		var side: float=wings[0].escort_side
		# Leave the active shoulder readable without moving the boss's
		# collision, aim lane, AI or world-space attack target.
		var overhang=clampf((e.n.position.x/g.breadth)*side+.57,0.,1.5)
		bias=-side*(.13+overhang*.20)
	view_shift=move_toward(view_shift,bias,dt*.94)
	e.actor.position.x+=view_shift

func target_bias(e)->float:
	if not e.has("escort_role"): return 0.
	return 10.4 if absf(g.x-e.lane)<.84 else 0.

func on_escort_kill(e):
	if not e.has("escort_role"): return
	if g.elites: g.elites.interrupt(e)
	escorts_down+=1
	chip(23. if e.escort_role=="RIFLE ESCORT" else 30.,"escort")
	g.cue("counter")
	g.opening.marker(e.n.position+Vector3.UP,"ESCORT DOWN",MINT)

func brace_profile()->float:
	if g.boss_profile==3 and absf(g.x-g.boss.n.position.x/g.breadth)>1.47: return 1.25 if g.second_front else 1.55
	return 1.

func incoming(e,amount: float)->float:
	if e!=g.boss or boss_start<0.: return amount
	# After a long exchange, dodging lets a depleted squad return a shot.
	if riposte>0.:
		amount+=riposte
		riposte=0.
	if guard>0.:
		# Every real volley visibly works the plate. Capping impulse, not
		# exposure length, keeps giant activations useful without skipping
		# the entire guarded encounter.
		chip(minf(60.,amount)*(.111 if g.second_front else .122)*brace_profile(),"shot")
		if guard>0.: return 0.
		amount*=.38
	var phase: int=g.opening.phase
	# Removing a weapon also helps the player finish the exposed hull.
	var reduced=amount*(.91+.10*g.rig.destroyed)
	if phase<=thresholds.size():
		var line=e.max*float(thresholds[phase-1])
		return minf(reduced,maxf(0.,e.hp-line))
	return reduced

func chip(amount: float,origin: String):
	if not g.boss or guard<=0. or amount<=0.: return
	var used=minf(guard,amount)
	if origin=="shot": guard_shot_work+=used
	elif origin=="dodge": dodge_work+=used
	else: escort_work+=used
	guard=maxf(0.,guard-amount)
	if guard<=0.:
		broken+=1
		last_open=g.clock
		g.opening.core=2.94 if g.boss_profile==5 else 2.73
		g.opening.core_hit=false
		g.convoy.shielded=false
		g.cue("counter")
		g.convoy.message("ARMOR BROKEN  /  HIT THE CORE")
		g.opening.shake=.12
		if not g.testing: g.burst(g.boss.n.position+Vector3.UP*2,MINT)

func dodge(precise: bool)->float:
	if not g.boss: return 0.
	if g.second_front and g.survival.dwell<4.:
		var fatigue=smoothstep(23.+8.*g.late,38.+10.*g.late,g.convoy.boss_clock)
		if fatigue>0.:
			chip(65.*fatigue,"dodge")
			if guard<=0.:
				riposte=g.boss.max*.085*fatigue
				g.opening.marker(g.boss.n.position+Vector3.UP*2.3,"RETURN FIRE",MINT)
	if guard>0.:
		var bonus=1.12 if precise else 1.
		var value=(27. if precise else 19.)*bonus*(.72 if escort_cast else 1.)
		cracks+=1
		chip(value,"dodge")
		if guard>0.: g.convoy.message("ARMOR CRACKED  /  KEEP FIRING")
	elif g.opening.core>0.: return minf(3.15,g.opening.core+(.34 if precise else .14))
	return g.opening.core

func tick(dt):
	if g.boss==null: return
	regroup=maxf(0.,regroup-dt)
	if g.opening.core>0.: time_open+=dt
	if guard<=0. and g.opening.core<=0. and last_open>=0.:
		# Incomplete exposure re-raises only part of the plate; prior
		# work and all health damage persist.
		guard=guard_max*.29
		guard_rollovers+=1
		g.convoy.message("BOSS ARMOR RETURNING")
	reinforcement()

func change_phase():
	if g.boss==null: return
	var ratio: float=g.boss.hp/g.boss.max
	var i=1
	for limit in thresholds:
		if ratio<=float(limit)+.00001: i+=1
	if i<=g.opening.phase: return
	riposte=0.
	g.opening.phase=i
	g.rig.chain.clear()
	g.survival.follow_up=false
	g.survival.phase_cast=0
	involved_phases[i]=true
	guard_max=plate_strength()*(1.+.038*(i-1))
	max_guard=maxf(max_guard,guard_max)
	guard=guard_max
	g.opening.core=0.
	last_open=-1.
	g.opening.core_hit=false
	regroup=.76
	escort_ready=minf(escort_ready,g.clock+1.1)
	g.opening.shake=.145
	g.cue("boss")
	var name="PHASE 2 / OVERDRIVE" if i==2 else "PHASE 3 / LAST STAND"
	g.convoy.message(name)
	if not g.testing: g.burst(g.boss.n.position+Vector3.UP*2,SAND)

func start_special(e):
	if not g.elites.cast(e): return
	escort_bursts+=1
	escort_cast=true
	g.convoy.attack_time=0.
	g.convoy.specials+=1

func offer_escort_attack()->bool:
	if g.boss==null or g.convoy.specials<1: return false
	# Every third cast can come from an escort instead of the boss. Both
	# reserve the same warning slot. No overlay can pursue a safe lane.
	for e in live_escorts():
		if e.rifle_ready>g.clock or e.age<.62: continue
		if e.has("elite"):
			if not g.elites.cast(e): continue
			escort_bursts+=1
			escort_cast=true
			return true
		var role: String=e.escort_role
		var ttl=1.42 if role=="RIFLE ESCORT" else 1.49
		var kind="rifle_fire" if role=="RIFLE ESCORT" else "sweep"
		g.survival.warn_role(kind,role+"  /  DODGE",g.x,ttl,1.07,g.survival.rifle_origin(e))
		var a=g.convoy.alerts.back()
		a.escort_origin=true
		a.escort_actor=e
		a.flight=.84
		if role=="PULSE ESCORT": a.kind="weaver"
		if role=="RIFLE ESCORT":
			a.rifle_sources=[e]
			a.rifle_origins=[]
			a.flight=ttl-.45
		e.rifle_aim_until=g.clock+ttl-a.flight
		e.rifle_ready=g.clock+8.1
		escort_bursts+=1
		escort_cast=true
		return true
	return false

func alive_source(a)->bool:
	if not a.has("escort_origin"): return true
	var e=a.escort_actor
	return g.survival.rifle_living(e)

func begin_escort_round(a):
	if not a.has("escort_origin"): return
	var e=a.escort_actor
	if alive_source(a):
		if not a.has("rifle_sources"):
			a.source=g.survival.rifle_origin(e) if not e.has("elite") else g.elites.muzzle(e)
			e.rifle_aim_until=0.
			e.rifle_released_at=g.clock
			e.rifle_aim_side=1. if e.lane>0. else -1.
		escort_fires+=1

func close_window()->bool:
	return regroup>0. or g.medkit.active()
