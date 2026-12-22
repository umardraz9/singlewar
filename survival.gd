extends RefCounted
# Opening campaign trial. Stages 11+ never enter this module's simulation.
const Attacks=preload("res://attacks.gd")
const RED=Color("ff7860")
const GOLD=Color("ffda85")
const MINT=Color("7cf2cf")
const ICE=Color("95e6ff")
const HEALTH=[1000.,750.,650.,1400.,570.]
const ARMOR=[200.,100.,100.,350.,85.]
const NAMES=["COMMANDER","MEDIC","SNIPER","GUNNER","SOLDIER"]
const SITES=[-2.28,0.,2.28]
const ROLE_FOR_POWER=[1,0,2]
const PACE=[4.5,4.72,4.94,5.24,5.55]
const RADIO=[
	"RECRUIT LEFT  /  DODGE MARKED LANES",
	"FLANK THE CAPTAINS  /  PROTECT THE MEDIC",
	"BREAK COVER & KEEP THE TANK ONLINE",
	"MOVE EARLY AGAINST ROCKETS AND MARKS",
	"SAVE A POWER FOR ATLAS'S OPEN CORE"]
var phase_cast=0
var clashes=0
var close_hits=0

var g
var live=false
var meters: Array[float]=[0.,0.,0.]
var cooldowns: Array[float]=[0.,0.,0.]
var fallen: Array[int]=[]
var bodies=[]
var ally_impacts=[]
var loss_badge=0
var loss_badge_left=0.
var next_role=0
var tank_hp=2500.
var tank_armor=500.
var tank_power=0.
var tank_down=false
var tank_casts=0
var lane=1
var dwell=0.
var next_fire=0.
var next_rifle=0.
var rifles_since_side=0
var rifle_pressure_lane=0.
var rifle_pressure_until=0.
var rifle_pressure_hits=0
var van_volleys={}
var rifle_warns=0
var rifle_shots=0
var rifle_cancels=0
var rifle_hits=0
var rifle_dodges=0
var last_damage=-30.
var low_alert=0.
var pulse_wait=0.
var tank_flash=0.
var shield=0.
var next_triage=0.
var precision_turn={}
var harbor_joined=0
var harbor_returned=0
var recovers=0
var repair_count=0
var threats=0
var hostile_hits=0
var damage_events=0
var casualty_count=0
var captures=0
var atlas_seen=0
var entry_left=-1.
var boss_pattern_phase=0
var follow_up=false
var chains=0
var atlas_final_clear=false
var final_casts=0
var cause=""
var beat=""
var beat_until=0.
var last_beat=-1
var air_lane=0.
var strongest=0.
var first_damage=-1.
var first_danger=-1.
var first_casualty=-1.
var min_lead=1.
var min_tank=1.
var light_warnings=0
var rotation_start=0
var last_stand_until=-1.
var regroup_ready=0.
var last_stands=0
var largest_army=0
var recoveries=0
var veterans_lost=0
var top_rank=0

func reset(game):
	g=game
	live=g.stage<=g.LAST
	for b in bodies:
		if is_instance_valid(b.n): b.n.queue_free()
	bodies.clear()
	ally_impacts.clear()
	loss_badge=0
	loss_badge_left=0.
	fallen.clear()
	meters=[0.,0.,0.]
	cooldowns=[0.,0.,0.]
	next_role=0
	tank_hp=2500.
	tank_armor=500.+float(g.menu.tiers[2])*110.
	tank_power=0.
	tank_down=false
	tank_casts=0
	lane=1
	dwell=0.
	next_fire=[7.76,7.27,7.45,6.5,6.5,6.7,6.5,6.6,6.4,6.3][g.combat_tier-1] if live else 0.
	next_rifle=7.2 if g.stage==1 else 6.6
	rifles_since_side=0
	rifle_pressure_lane=0.
	rifle_pressure_until=0.
	rifle_pressure_hits=0
	van_volleys.clear()
	rifle_warns=0
	rifle_shots=0
	rifle_cancels=0
	rifle_hits=0
	rifle_dodges=0
	last_damage=-30.
	low_alert=0.
	pulse_wait=0.
	tank_flash=0.
	shield=0.
	next_triage=0.
	precision_turn.clear()
	harbor_joined=0
	harbor_returned=0
	recovers=0
	repair_count=0
	threats=0
	hostile_hits=0
	damage_events=0
	casualty_count=0
	captures=0
	phase_cast=0
	clashes=0
	close_hits=0
	atlas_seen=0
	entry_left=-1.
	boss_pattern_phase=0
	follow_up=false
	chains=0
	atlas_final_clear=false
	final_casts=0
	cause=""
	beat=""
	beat_until=0.
	last_beat=-1
	air_lane=0.
	strongest=0.
	first_damage=-1.
	first_danger=-1.
	first_casualty=-1.
	min_lead=1.
	min_tank=1.
	light_warnings=0
	rotation_start=0
	last_stand_until=-1.
	regroup_ready=0.
	last_stands=0
	largest_army=0
	recoveries=0
	veterans_lost=0
	top_rank=0

func recruit_role(requested: int)->int:
	if requested>=0: return requested
	var role=3 if next_role<2 else 4
	next_role+=1
	return role

func prime(n,role: int,restored: bool):
	if g.stage>=4 and role!=0 and g.mode=="run":
		if restored: harbor_returned+=1
		else:
			harbor_joined+=1
			if role>=3 and harbor_joined%5==1:
				g.elites.enlist(n)
			elif g.stage==4 and role>=3 and harbor_joined%5==2:
				var id=1 if not g.ops.has(1) else 3
				if not g.ops.has(id):
					n.specialty=id
					g.ops.apply(n.body,12+id,1.50)
					if id==3:
						for ally in eligible_frontline(g.x,3.8).slice(0,3):
							ally.battle_armor+=110.
					g.opening.marker(g.team[0].position+Vector3.UP*1.8,"HACKER +35% AA" if id==1 else "AEGIS +110 ARMOR",Color("76ece4"))
	# prime runs just before the new actor is appended (leader excluded).
	largest_army=maxi(largest_army,g.team.size())
	n.battle_max=HEALTH[role]
	n.battle_hp=n.battle_max*(.61 if restored else 1.)
	n.battle_armor=armor_limit(role)*(.38 if restored else 1.)
	n.battle_role=role
	n.battle_flash=0.

func armor_limit(role:int)->float:
	return ARMOR[role]*(1.25 if g.tactics.has(0) else 1.)

func decorated(minimum:int=1)->int:
	var count=0
	for n in g.team:
		if n.veterancy>=minimum: count+=1
	return count

func train():
	# Rotate credit through living gunners and riflemen. It is earned on
	# actual volleys, independently of frame rate and visual shot limits.
	var credits=0
	for j in g.team.size():
		rotation_start=(rotation_start+1)%g.team.size()
		var n=g.team[rotation_start]
		if n.battle_role<3: continue
		credits+=1
		if n.veterancy<2: n.experience+=1
		if n.veterancy<2 and n.experience in [12,40]:
			n.veterancy+=1
			n.promoted_at=g.clock
			n.battle_armor+=35.
			if n.veterancy>top_rank:
				top_rank=n.veterancy
				g.cue("upgrade")
				g.convoy.message("VETERAN  +12% FIRE" if top_rank==1 else "ELITE  +25% FIRE")
		if credits==2: break

func find_role(role: int):
	for n in g.team:
		if n.battle_role==role: return n
	return null

func leader_fraction()->float:
	var n=find_role(0)
	return n.battle_hp/n.battle_max if n else 0.

func active_power(preferred: int)->int:
	if find_role(ROLE_FOR_POWER[preferred]): return preferred
	return 1

func power_ready(which: int)->bool:
	return meters[which]>=99.99 and cooldowns[which]<=0. and find_role(ROLE_FOR_POWER[which])!=null

func add_meter(which: int, amount: float):
	if find_role(ROLE_FOR_POWER[which]): meters[which]=minf(100.,meters[which]+amount)

func squad_strength()->float:
	var result=0.
	for n in g.team:
		var hp=n.battle_hp/n.battle_max
		result+=(1.13 if n.battle_role in [0,2,3] else 1.)*(.62 if hp<.37 else 1.)*[1.,1.12,1.25][n.veterancy]
	return minf(result,14.)+maxf(0.,result-14.)*.36

func change_tank(amount: float, note: String):
	if amount<=0. or tank_down: return
	amount=g.defense.protect(amount)
	if amount<=0.: return
	var absorb=minf(tank_armor,amount*.66)
	tank_armor-=absorb
	tank_hp=maxf(0.,tank_hp-amount+absorb)
	tank_flash=.38
	min_tank=minf(min_tank,tank_hp/2500.)
	if tank_hp==0.:
		tank_down=true
		g.convoy.chassis.modulate=Color("514f51")
		g.blast(g.convoy.hull.position,.93)
		g.cue("boom")
		g.convoy.message("TANK DISABLED  /  GOLD REPAIR")
	elif tank_hp<700. and note!="": g.convoy.message("TANK CRITICAL")

func repair(amount: float, armor: float, allow_restart: bool):
	if tank_down and not allow_restart: return
	var reboot=tank_down
	var before=tank_hp
	tank_hp=minf(2500.,tank_hp+amount)
	tank_armor=minf((625. if g.tactics.has(0) else 500.)+110.*g.menu.tiers[2],tank_armor+armor)
	if reboot and tank_hp>0.:
		tank_down=false
		g.convoy.chassis.modulate=Color.WHITE
		g.convoy.message("TANK BACK ONLINE")
	if tank_hp>before: repair_count+=1

func eligible_frontline(attack_lane: float, radius: float, focused: bool=false)->Array:
	# Share actual near-lane forward ranks between the shot trace and damage.
	# A depleted formation still screens the leader when the whole lane is hit.
	var eligible=[]
	var road_width=maxf(.01,g.breadth)
	for n in g.team:
		if n.battle_role==0: continue
		var off=absf(n.position.x/road_width-attack_lane)
		if off>radius: continue
		var exposure=off*.83+n.position.z*.26-(.14 if n.battle_role>=3 else 0.)-(.24*(1.-n.battle_hp/n.battle_max) if focused else 0.)
		if g.stage>=4:
			# Rows nearest the threat take priority; lateral alignment and
			# vulnerability only break ties within the same rank.
			var rank=roundi(n.position.z*2.)
			exposure=rank*10.+off*.83-(.24*(1.-n.battle_hp/n.battle_max) if focused else 0.)
		eligible.append({"n":n,"exposure":exposure,"order":eligible.size()})
	if eligible.is_empty() and absf(g.x-attack_lane)<radius and g.team.size()>1:
		var nearest=g.team[1]
		for i in range(2,g.team.size()):
			if absf(g.team[i].position.x/road_width-attack_lane)<absf(nearest.position.x/road_width-attack_lane): nearest=g.team[i]
		return [nearest]
	eligible.sort_custom(func(a,b): return a.order<b.order if is_equal_approx(a.exposure,b.exposure) else a.exposure<b.exposure)
	return eligible.map(func(item): return item.n)

const BOSS_HIT_RADIUS=1.67

func boss_visual_endpoint(a) -> Vector3:
	var road=Vector3(a.x*a.breadth,.13,2.24)
	# Damage is resolved against the formation in the marked lane, not
	# against the commander position where the warning was first placed.
	if absf(g.x-a.x)>=a.radius: return road
	var front=eligible_frontline(a.x,BOSS_HIT_RADIUS)
	if not front.is_empty(): return impact_world(front[0])
	if isolated():
		var lead=find_role(0)
		if is_instance_valid(lead): return impact_world(lead)
	return road

func harbor_lock(a,gunner:bool):
	# Announce the target before release. Never substitute the leader
	# for a soldier who falls before impact.
	var turn=int(precision_turn.get(gunner,0))
	precision_turn[gunner]=turn+1
	a.lead_lock=isolated() or (turn%2==int(gunner) and leader_fraction()>.34 and g.clock>=last_stand_until)
	a.name=("GUN" if gunner else "SNIPE")+(" CMD" if a.lead_lock else " SQUAD")

func aim_plan(a):
	if a.has("lead_lock"):
		a.visual_targets=[]
		a.aim_radius=a.radius
		a.aim_team=g.x
		a.fixed_impact=Vector3(a.x*a.breadth,.16,2.)
		a.commander_trace=a.lead_lock
		var targets=[find_role(0)] if a.lead_lock else eligible_frontline(a.x,a.radius)
		for n in targets.slice(0,2 if a.survival=="sweep" else 1):
			if n: a.visual_targets.append({"n":n,"world":impact_world(n)})
		return
	var role: String=a.get("survival","boss" if g.boss else "burst")
	if role=="boss" and not a.get("from_unit",false) and not a.has("escort_origin"):
		a.boss_aim=true
		return
	if not role in ["rifle_fire","sweep","burst","drone","mark"]: return
	var radius=1.25
	if role=="sweep": radius=1.58
	elif role=="drone": radius=1.48
	var focused=role=="rifle_fire" and not g.boss and rifle_pressure_hits>0 and g.clock<=rifle_pressure_until and absf(a.x-rifle_pressure_lane)<=.58
	var count=4 if focused or role in ["sweep","drone"] else 3
	var front=eligible_frontline(a.x,radius,focused)
	if role=="mark": count=1
	a.aim_radius=radius
	a.aim_team=g.x
	a.visual_targets=[]
	for n in front.slice(0,count):
		a.visual_targets.append({"n":n,"world":impact_world(n)})
	a.commander_trace=role=="mark" and g.team.size()==1
	# Empty lane, or an uncovered Commander genuinely in the lane.
	if g.team.size()==1 and absf(g.x-a.x)<a.radius:
		var commander=find_role(0)
		if commander: a.visual_targets.append({"n":commander,"world":impact_world(commander)})
	a.fixed_impact=Vector3(a.x*a.breadth,.16,-.48 if role!="mark" else 3.7)

func impact_world(n)->Vector3:
	return n.position+Vector3.UP*n.scale.y*(1.13 if n.battle_role==0 else .94)

func visual_endpoint(a,slot:int)->Vector3:
	if not a.has("visual_targets") or a.visual_targets.is_empty(): return a.get("fixed_impact",Vector3(a.x*a.breadth,.19,2.24))
	var locked=a.visual_targets[slot%a.visual_targets.size()]
	var n=locked.n
	if absf(g.x-a.x)<a.radius and is_instance_valid(n) and n in g.team and absf(n.position.x/maxf(.01,g.breadth)-a.x)<=a.aim_radius:
		return impact_world(n)
	# Don't bend projectiles toward somebody who got out of a marked lane.
	return locked.world if absf(a.aim_team-a.x)<a.radius else a.fixed_impact

func frontline(attack_lane: float, radius: float, amounts: Array, force: float, reason: String, focused: bool=false, event: Dictionary={})->int:
	var eligible=eligible_frontline(attack_lane,radius,focused)
	var chosen=[]
	for target in event.get("visual_targets",[]):
		var n=target.n
		if not is_instance_valid(n) or n not in eligible or n in chosen: continue
		chosen.append(n)
	for n in eligible:
		if n not in chosen: chosen.append(n)
	var count=mini(amounts.size(),chosen.size())
	if not event.is_empty(): event.applied_troops=[]
	for i in count:
		if not event.is_empty(): event.applied_troops.append(chosen[i].get_instance_id())
		hit_actor(chosen[i],float(amounts[i])*force*1.32,reason,false)
	return count

func add_impact(world:Vector3,armored:bool,down:bool,n=null):
	if g.testing: return
	if ally_impacts.size()>=18: ally_impacts.pop_front()
	var duration=.93 if down else .31
	ally_impacts.append({"world":world,"duration":duration,"left":duration,"armored":armored,"down":down,"n":n})

func empty_lane_impact(a):
	if a.has("visual_targets"):
		var p=visual_endpoint(a,0)
		add_impact(Vector3(p.x,.08,p.z),false,false)

func isolated()->bool:
	return live and g.team.size()==1

func army_fraction()->float:
	if g.team.size()<=1: return leader_fraction()
	var strength=0.
	for n in g.team:
		if n.battle_role!=0: strength+=n.battle_hp/n.battle_max
	return clampf(strength/maxi(1,largest_army),0.,1.)

func regroup():
	last_stands+=1
	if g.clock>=regroup_ready:
		last_stand_until=g.clock+(3. if g.stage==4 or g.second_front else 3.2)
		regroup_ready=g.clock+12.
	g.lanes.send_rescue()
	g.cue("alarm")

func hit_actor(n, amount: float, reason: String, report_down: bool=true, bright_commander: bool=true):
	if n==null or not is_instance_valid(n) or n not in g.team or amount<=0.: return
	if g.clock<last_stand_until and (g.stage<4 or n.battle_role==0): return
	var cover=.67 if shield>0. else 1.
	var dmg=g.defense.protect(amount)*cover
	if dmg<=0.: return
	g.defense.charge(dmg*.017)
	var absorb=minf(n.battle_armor,dmg*.53)
	n.battle_armor-=absorb
	n.battle_hp=maxf(0.,n.battle_hp-dmg+absorb)
	if n.battle_hp<=0. and n.battle_role!=0 and g.convoy.rescues>0:
		g.convoy.rescues-=1
		n.battle_hp=n.battle_max*.4
		g.opening.marker(n.position+Vector3.UP*1.4,"RESCUED",MINT)
	n.battle_flash=.40 if n.battle_role!=0 or bright_commander else .15
	if not g.testing:
		if n.battle_role==0:
			if bright_commander:
				g.opening.marker(n.position+Vector3.UP*1.62,"-%d"%roundi(dmg-absorb),GOLD if absorb>0. else RED)
				add_impact(impact_world(n),absorb>0. or shield>0.,false,n)
		else:
			n.battle_hit_dir=signf(n.position.x-g.x*g.breadth)
			if n.battle_hit_dir==0.: n.battle_hit_dir=1.
			add_impact(impact_world(n),absorb>0. or shield>0.,n.battle_hp<=0.,n)
	if n.battle_role==0:
		min_lead=minf(min_lead,leader_fraction())
		if leader_fraction()<=.36 and low_alert<=0.:
			g.convoy.message("COMMANDER CRITICAL  /  MOVE & HEAL")
			g.cue("alarm")
			low_alert=3.8
	if n.battle_hp>0.: return
	var p: Vector3=n.position
	var role: int=n.battle_role
	if first_casualty<0.: first_casualty=g.clock
	casualty_count+=1
	if n.veterancy>0: veterans_lost+=1
	if not g.testing:
		n.firing_at=-1.
		n.gun.hide()
		n.body.modulate=Color("949eae")
		bodies.append({"n":n,"time":1.04})
	else: n.queue_free()
	g.team.erase(n)
	if role==0:
		cause=reason
		g.mode="lost"
		g.end_delay=.7
		g.boss=null
		g.convoy.alerts.clear()
		g.cue("defeat")
		return
	fallen.append(role)
	if isolated(): regroup()
	g.defense.charge(10.)
	loss_badge=loss_badge+1 if loss_badge_left>.62 else 1
	loss_badge_left=1.32
	g.wounded=fallen.size()
	if role<=2:
		var i=ROLE_FOR_POWER.find(role)
		if i>=0: meters[i]=0.
	if report_down: g.convoy.message(NAMES[role]+" DOWN")

func damage(cost: int, role: String, attack_lane: float, event: Dictionary={}):
	if not live or g.mode!="run" or g.team.is_empty(): return
	if g.elites and g.elites.intercept(role,event): return
	damage_events+=1
	if first_damage<0.: first_damage=g.clock
	last_damage=g.clock
	if g.defense.guard_left<=0.:
		g.convoy.impact=.13 if role in ["rifle_fire","burst","sweep"] else .27
		g.streak=0
	var lead=find_role(0)
	var pressure=1.32+.035*(g.combat_tier-6)+.12*g.late if g.second_front else 1.+.08*(g.combat_tier-1)
	var repeat=1.+.56*smoothstep(2.35,7.1,dwell)
	var force=pressure*repeat
	if g.stage>=4:
		# Suppression ramps against a stationary formation. Solo damage
		# starts fresh so the last escort never hands over a lethal combo.
		if isolated(): force=pressure*(.72 if leader_fraction()<.4 else .81)
		elif g.team.size()>=9: force*=1.+.18*smoothstep(1.4,4.,dwell)
	var reason="Commander lost: dodge highlighted lanes"
	var down_before=fallen.size()
	var lead_damage=0.
	var exposed=isolated()
	var lead_reason=reason
	if event.has("lead_lock"):
		for target in event.get("visual_targets",[]):
			var actor=target.n
			if not is_instance_valid(actor) or actor not in g.team: continue
			var power=185. if event.lead_lock else (525. if role=="mark" else 396.)
			hit_actor(actor,power*pressure,"Commander lost: dodge or guard the marked shot")
			if g.mode!="run": return
		if g.defense.guard_left<=0.: g.cue("hit")
		return
	match role:
		"mark":
			frontline(attack_lane,1.25,[525.],force,reason,true,event)
			lead_damage=268.
			lead_reason="Commander lost: leave the sniper mark"
		"air_rocket":
			frontline(attack_lane,1.46,[495.,420.,355.,265.],force,reason)
			lead_damage=205.
			lead_reason="Commander lost: evade the air strike"
			change_tank(115.*force,role)
		"rocket","siege":
			change_tank((485. if g.stage>=3 else 370.)*force,role)
			frontline(attack_lane,1.60,[425.,325.,232.,165.],force,reason)
			lead_damage=215. if tank_down else 133.
			lead_reason="Commander lost: evade the siege volley"
		"rifle_fire":
			next_fire=maxf(next_fire,g.clock+2.05)
			var concentrated=0
			if not g.boss:
				if g.clock>rifle_pressure_until or absf(attack_lane-rifle_pressure_lane)>.58: rifle_pressure_hits=0
				rifle_pressure_lane=attack_lane
				rifle_pressure_until=g.clock+7.4
				rifle_pressure_hits+=1
				concentrated=rifle_pressure_hits-1
			var payload=[416.,278.,158.] if concentrated==0 else ([476.,372.,268.,146.] if concentrated==1 else [498.,394.,301.,180.])
			frontline(attack_lane,1.25,payload,force,reason,concentrated>0,event)
			lead_damage=172.
			lead_reason="Commander lost: move off the rifle line"
			change_tank(51.*force,role)
		"sweep":
			frontline(attack_lane,1.58,[414.,338.,252.,168.],force,reason,false,event)
			lead_damage=216.
			lead_reason="Commander lost: move out of the sweep"
			change_tank(86.*force,role)
		"rush","breach":
			frontline(attack_lane,1.40,[326.+cost*34.,249.+cost*21.,174.],force,reason)
			lead_damage=87.+cost*26.
			lead_reason="Commander lost: stop breaches before contact"
			if role=="rush": change_tank(165.*force,role)
		"boss":
			frontline(attack_lane,BOSS_HIT_RADIUS,[371.+cost*32.,320.+cost*18.,248.+cost*10.,185.,139.],force,reason)
			lead_damage=180.+cost*38.
			lead_reason="Commander lost: dodge the boss telegraph"
			change_tank((60.+cost*52.)*force,role)
		"drone":
			lead_reason="Commander lost: intercept drones in center"
			frontline(attack_lane,1.48,[414.,332.,225.,149.],force,reason,false,event)
			lead_damage=181.+cost*14.
			change_tank(101.*force,role)
		_:
			frontline(attack_lane,1.25,[356.+cost*24.,269.,154.],force,reason,false,event)
			lead_damage=151.+cost*15.
			change_tank(101.*force,role)
	# Resolve a strike once. A shot that killed the last escort cannot
	# also hit the commander behind them.
	if exposed and g.clock>=last_stand_until:
		hit_actor(lead,lead_damage*force,lead_reason)
	if g.mode=="run":
		var down=fallen.size()-down_before
		if down>0:
			g.convoy.message(NAMES[fallen.back()]+" DOWN" if down==1 else "%d ALLIES DOWN"%down)
		if g.defense.guard_left<=0.: g.cue("hit")
	var now=leader_fraction()
	if first_danger<0. and (now<=.56 or g.team.size()<=4 or tank_down): first_danger=g.clock

func restore_health(n,hp: float,armor: float):
	if n==null: return
	n.battle_hp=minf(n.battle_max,n.battle_hp+hp)
	n.battle_armor=minf(armor_limit(n.battle_role)+n.veterancy*35.,n.battle_armor+armor)

func triage(limit: int, broad: bool):
	var medic=find_role(1)
	if medic==null: return
	if g.second_front:next_triage=g.clock+10.
	var before=0
	while before<limit and not fallen.is_empty() and g.team.size()<32:
		var role=fallen.pop_front()
		g.recruit(1,role,true)
		before+=1
	g.wounded=fallen.size()
	recovers+=before
	restore_health(find_role(0),285. if broad else 155.,105. if broad else 52.)
	var healed=0
	for n in g.team:
		if n.battle_role==0: continue
		if broad or (healed<2 and n.battle_hp<n.battle_max*.65):
			restore_health(n,255. if broad else 145.,68. if broad else 34.)
			healed+=1
	repair(210.,100. if broad else 30.,false)
	g.cue("join")
	if not g.testing and medic:
		g.burst(medic.position+Vector3.UP,MINT)
		if g.second_front and before>0:
			g.opening.marker(medic.position+Vector3.UP,"SOL  +%d"%before,MINT)
			for ally in g.team.slice(g.team.size()-before):
				g.effects.append({"a":medic.position+Vector3.UP,"b":ally.position+Vector3.UP,"life":.15,"color":MINT,"shot":true})
	g.convoy.message(("RESCUE  /  +%d"%before) if before>0 else "MEDIC  /  HEALTH RESTORED")

func blue_pickup():
	captures+=1
	add_meter(0,11.)
	if (captures%3==0 or leader_fraction()<.42) and g.clock-last_damage>2.25 and dwell<4.65:
		restore_health(find_role(0),105.,38.)
		repair(120.,47.,false)
		g.opening.marker(g.team[0].position+Vector3.UP,"MED KIT",MINT)

func gold_pickup(power_only: bool):
	add_meter(2,40. if power_only else 21.)
	tank_power=minf(100.,tank_power+(38. if g.tactics.has(5) else 19.))
	repair(465.,220.,true)

func convoy_upgrade():
	repair(420.,122.,true)
	tank_power=minf(100.,tank_power+(36. if g.tactics.has(5) else 18.))

# Later stages track lost soldiers and armor instead of individual hit points.
func reinforce(limit:int):
	var returned=mini(limit,mini(g.wounded,32-g.team.size()))
	g.recruit(returned)
	g.wounded-=returned
	g.convoy.armor=mini(6,g.convoy.armor+1)
	g.cue("join")
	g.convoy.message("RESCUE  /  +%d TROOPS"%returned if returned else "RESCUE  /  ARMOR")

func tick_support(dt:float):
	shield=maxf(0.,shield-dt)
	g.opening.rally=maxf(0.,g.opening.rally-dt)
	g.opening.beam=maxf(0.,g.opening.beam-dt)
	loss_badge_left=maxf(0.,loss_badge_left-dt)
	tank_power=minf(100.,tank_power+dt*6.)
	var current=g.opening.skill()
	for i in 3:
		cooldowns[i]=maxf(0.,cooldowns[i]-dt)
		add_meter(i,dt*(8. if i==current else 4.))

func use_power(which: int)->bool:
	if not power_ready(which):
		g.convoy.message("POWER NOT READY")
		return false
	if which==2 and (approaching() or g.mobs.is_empty()): return false
	meters[which]=0.
	cooldowns[which]=10. if g.second_front and which==0 else 1.3
	match which:
		0:
			if live:triage(1 if g.second_front else 3,true)
			else:reinforce(3)
		1:
			g.opening.rally=5.
			shield=5.
			g.cue("upgrade")
			g.convoy.message("WAR CRY  /  RAPID FIRE & COVER")
		2:
			g.opening.beam=.31
			g.opening.shake=.14
			g.cue("nova")
			var targets=g.mobs.duplicate()
			targets.sort_custom(func(a,b): return a.n.position.z>b.n.position.z)
			var count=0
			for e in targets:
				if e!=g.boss and (absf(e.n.position.x/g.breadth-g.x)>1.80 or count>=11): continue
				var p=e.n.position+Vector3.UP*.50
				if not g.testing: g.tracer(find_role(2).position+Vector3.UP,p)
				if e==g.boss and g.opening.core>0.: g.opening.impact(e,true,false,p)
				g.hit(e,152. if e==g.boss else 11.+g.weapon*2.,p)
				count+=1
				if g.mode!="run": break
			g.convoy.message("PIERCE  /  LINE BREAK")
	return true

func tank_special()->bool:
	if tank_down or tank_power<99.99 or g.mobs.is_empty() or g.mode!="run" or approaching(): return false
	tank_casts+=1
	tank_power=0.
	g.cue("cannon")
	g.opening.shake=.14
	var hit_count=0
	for e in g.mobs.duplicate():
		if absf(e.n.position.x/g.breadth-g.x)>1.69 and e!=g.boss: continue
		var p=e.n.position+Vector3.UP*.49
		if not g.testing:
			g.convoy.fire(g.convoy.muzzle(float(hit_count%3)-1.),p,GOLD)
			g.blast(p,.68)
		g.hit(e,89. if e==g.boss else 10.6,p)
		hit_count+=1
		if g.mode!="run" or hit_count>=10: break
	g.convoy.message("TANK BARRAGE")
	return true

func air_victim(victim):
	var nearest=null
	for e in g.mobs:
		if not g.targetable(e) or absf(e.n.position.x/g.breadth-air_lane)>1.58: continue
		if nearest==null or e.n.position.z>nearest.n.position.z: nearest=e
	return nearest if nearest else (victim if g.boss else null)

func rhythm(index: int)->float:
	var v: float=PACE[g.terrain-1]
	return v+(.7 if index in [3,7] else (-.39 if index%3==2 else 0.))

func recovery()->bool:
	var t=g.clock
	return g.boss==null and (t<6. or (t>=18.5 and t<23.8) or (t>=37.5 and t<42.4))

func update(dt: float):
	var band=0 if g.x<=-g.lanes.THRESHOLD else (2 if g.x>=g.lanes.THRESHOLD else 1)
	if band!=lane:
		lane=band
		dwell=0.
	else: dwell+=dt
	for i in 3: cooldowns[i]=maxf(0.,cooldowns[i]-dt)
	shield=maxf(0.,shield-dt)
	loss_badge_left=maxf(0.,loss_badge_left-dt)
	for i in range(ally_impacts.size()-1,-1,-1):
		var fx=ally_impacts[i]
		fx.left-=dt
		if fx.left<=0.: ally_impacts.remove_at(i)
	low_alert=maxf(0.,low_alert-dt)
	pulse_wait=maxf(0.,pulse_wait-dt)
	if leader_fraction()<.36 and pulse_wait<=0.:
		pulse_wait=.98
		g.cue("heartbeat")
	tank_flash=maxf(0.,tank_flash-dt)
	for n in g.team:
		n.battle_flash=maxf(0.,n.battle_flash-dt)
		if not g.testing:
			var frac: float=n.battle_hp/n.battle_max
			n.body.modulate=Color.WHITE.lerp(Color("a7a8a3"),clampf((.58-frac)*.8,0.,.36)).lerp(Color("ffd09a"),clampf(n.battle_flash*1.80,0.,.65))
	if not g.testing:
		var c=g.convoy
		if tank_down: c.chassis.modulate=Color("514f51")
		else: c.chassis.modulate=Color.WHITE.lerp(Color("afa39b"),clampf((.5-tank_hp/2500.)*.9,0.,.43)).lerp(Color("ffaa80"),tank_flash*.75)
		if tank_hp<725. and fmod(g.clock,.49)<dt: g.sunscar.footfall(c.hull.position+Vector3(-.28,.21,.39))
	for i in range(bodies.size()-1,-1,-1):
		var b=bodies[i]
		b.time-=dt
		if b.time<=0.:
			b.n.queue_free()
			bodies.remove_at(i)
		else:
			b.n.body.rotation.z=lerpf(b.n.body.rotation.z,-1.49*b.n.battle_hit_dir,dt*10.)
			b.n.body.position.y=lerpf(b.n.body.position.y,-.18,dt*8.)
			b.n.body.modulate.a=minf(1.,b.time/.26)
			b.n.body.modulate.a=clampf(b.time*3.5,0.,1.)
			if b.n.legs: b.n.legs.modulate=b.n.body.modulate
			b.n.position.z+=dt*1.35
	var has_targets=not g.mobs.is_empty()
	if has_targets:
		add_meter(0,dt*(3.4 if band==0 else 1.63))
		add_meter(1,dt*(5.9 if band==1 else 1.18))
		add_meter(2,dt*(4.5 if band==2 else 1.43))
		tank_power=minf(100.,tank_power+dt*(2.4 if band==1 else .85)*(2. if g.tactics.has(5) else 1.))
	if recovery() and g.clock>=next_triage and g.clock>8. and g.clock-last_damage>2.55 and find_role(1) and dwell<5.8:
		if not fallen.is_empty() or leader_fraction()<.72:
			next_triage=g.clock+(10. if g.second_front else 8.3)
			triage(1,false)
	if g.boss==null and not approaching():
		var beat_id=0 if g.clock<6. else (1 if g.clock<18.5 else (2 if g.clock<23.8 else (3 if g.clock<37.5 else (4 if g.clock<42.4 else 5))))
		if beat_id!=last_beat:
			last_beat=beat_id
			beat=[RADIO[g.boss_profile-1],"GUARD JUST BEFORE IMPACT FOR 2x FIRE","EMERGENCY PULSE  /  HEAL & JAM BURSTS","BLUE CROSSES HEAL  /  SHIELDS REFIT","GOLD CRATES  /  AMMO & AIR SUPPORT","LAST PUSH  /  HOLD THE ROAD"][beat_id]
			beat_until=g.clock+2.0
		cast_hostile()

func classify(e):
	if e.has("survival_role"): return e.survival_role
	var role="grunt"
	var tag=e.row+roundi(absf(e.lane)*12.)+g.wave
	match e.k:
		"rifleman": role="mark" if g.stage>=2 and tag%5==0 else ("sweep" if g.stage>=3 and tag%5==1 else "burst")
		"tank": role="siege"
		"weaver": role="drone"
		"ram","hound": role="rush"
		"guard": role="medic" if g.stage in [2,5,8,9,10] and tag%4==0 and e.row>0 else "shield"
		"splitter": role="rocket"
	if e.has("captain"): role="mark"
	if e.has("van_role"): role="van_infantry"
	e.survival_role=role
	e.role_clock=2.7+fposmod(e.lane*7.44+e.row*1.23,2.9)
	return role

func move_raider(e,dt):
	if e.has("swing"): return
	e.n.position.z+=dt*e.speed*1.89
	# Sprint up a flank, then commit to one position. No tracking mid-swing.
	if e.n.position.z>=-8.:
		e.lane=move_toward(e.lane,g.x,dt*3.6)
		e.n.position.x=e.lane*g.breadth
	var reach=-.95-clampf((g.team.size()-8.)/6.,0.,3.)*.65
	if e.n.position.z>=reach:
		e.swing=g.clock
		e.n.position.z=reach
		clashes+=1

func clash(e):
	if not e.has("swing"): return
	var t=g.clock-e.swing
	var lunge=sin(PI*clampf((t-.20)/.46,0.,1.))
	e.actor.position.z+=lunge*.86
	e.actor.rotation.z=lunge*.44
	e.actor.modulate+=Color(.52,.08,.01,0)
	if t>=.41 and not e.has("swung"):
		e.swung=true
		if absf(e.lane-g.x)<1.12:
			var front=eligible_frontline(e.lane,1.25,true)
			if not front.is_empty():
				last_damage=g.clock
				hit_actor(front[0],610.+g.combat_tier*32.,"Close combat")
				g.cue("hit")
			else: damage(2,"rush",e.lane)
			close_hits+=1
			g.opening.shake=.10
	if t>.69: e.retreat=true

func hostile(e,dt: float):
	if e==g.boss or e.has("specialist"): return
	var role=classify(e)
	e.role_clock-=dt
	if role=="medic" and e.role_clock<=0. and e.n.position.z>-13.:
		e.role_clock=4.2
		for other in g.mobs:
			if other!=e and other!=g.boss and other.hp<other.max and absf(other.lane-e.lane)<1.2 and absf(e.n.position.z-other.n.position.z)<2.8:
				other.hp=minf(other.max,other.hp+2.4+g.combat_tier*.38)
				g.opening.marker(other.n.position+Vector3.UP,"ENEMY HEAL",MINT)
				break
	elif role=="rush" and g.clock>7.2 and e.n.position.z>.72 and e.age>=.5 and not e.has("detonated"):
		if absf(g.x-e.n.position.x/g.breadth)<1.05:
			e.detonated=true
			damage(2,"rush",e.lane)
			g.blast(e.n.position,1.1)

func incoming(e, amount: float)->float:
	if e==g.boss: return g.encounter.incoming(e,amount)
	if e.has("raider") and not e.has("swung") and g.opening.beam<=0.:
		# A flanking shot bypasses the charging guard's frontal armor.
		if absf(g.x-e.lane)<1.35: amount*=.47 if g.stage==9 else .10
	if e.get("jammed",false): return amount
	amount=g.tactics.mission.modify(e,amount)
	if g.tactics.ammo>0.: return amount
	if e.get("rifle_aim_until",0.)>g.clock and e.n.position.z< -7.: amount*=.64
	if g.stage>=3 and e.get("survival_role","")!="shield":
		for other in g.mobs:
			if other.get("survival_role","")=="shield" and other.hp>0. and other.n.position.z>e.n.position.z and absf(other.lane-e.lane)<.5 and other.n.position.z-e.n.position.z<3.8:
				# Center hits cover; flanking and piercing defeat it.
				return amount*(.61 if absf(g.x-e.lane)<.88 and g.opening.beam<=0. else 1.)
	return amount

func warn_role(role: String, key: String, lane_x: float, ttl: float, radius: float, source: Vector3, side: int=0):
	g.convoy.warn(lane_x,ttl,2,radius,key,source,("weaver" if role=="drone" else ("tank" if role in ["rocket","siege"] else "rifleman")),side)
	var a=g.convoy.alerts.back()
	a.survival=role
	if g.stage>=4 and role=="mark": harbor_lock(a,false)
	a.flight=.48 if role in ["rocket","siege","drone"] else (.38 if role=="sweep" else .32)
	a.released=false
	threats+=1


func cast_hostile():
	if g.defense.marked_shot(): return
	if g.tactics.pending or g.tactics.mission.reserved() or g.tactics.mission.diving(): return
	if not g.convoy.alerts.is_empty() or g.medkit.active(): return
	if g.wave>=g.cfg.waves and g.opening.wave_time>=g.opening.next_wave-.78: return
	if g.clock<6.55 or (recovery() and dwell<3.15): return
	# Live advance-rifles have priority in some warning slots, never a
	# second overlapping lane threat. Keep the strong side threats.
	var staged_van=false
	if g.terrain in [3,4] and g.clock+.72>=next_rifle: staged_van=not g.opening.on_deck_van().is_empty()
	if (g.clock>=next_rifle or staged_van) and (rifles_since_side<2 or g.clock+.12<next_fire):
		if queue_rifle():
			next_rifle=g.clock+[3.08,2.86,2.65,2.46,2.32,2.45,2.42,2.40,2.35,2.30][g.combat_tier-1]
			next_fire=maxf(next_fire,g.clock+1.61)
			rifles_since_side+=1
			return
		next_rifle=g.clock+.18
	if g.clock<next_fire or g.clock<7.: return
	var candidates=[]
	for e in g.mobs:
		if e.has("specialist"): continue
		if e.n.position.z< -15. or e.n.position.z>-.96 or e.age<.62: continue
		var role=classify(e)
		if role not in ["burst","sweep","mark","siege","rocket","drone"] or e.role_clock>0.: continue
		candidates.append(e)
	var p=g.x
	var role="burst"
	var source=Vector3(p*g.breadth,1.08,-10.)
	var title="RIFLE BURST"
	if not candidates.is_empty():
		var best=-INF
		var caster=null
		for e in candidates:
			var r: String=e.survival_role
			var unique=["burst","mark","sweep","rocket","siege","drone"].find(r)
			var rank=(float(unique)*.52+e.n.position.z*.09)-absf(e.lane-g.x)*.12
			if rank>best:
				best=rank
				caster=e
		role=caster.survival_role
		caster.role_clock=3.9
		caster.recoil=.2
		source=caster.actor.global_position+Vector3.UP*maxf(.55,caster.n.scale.y*1.25)
	else:
		# A dug-in lane can be bracketed by an offscreen enemy emplacement
		# even after clearing its forward rank. It has the same visible cue.
		if dwell<2.95:
			next_fire=g.clock+.28
			return
		role="sweep" if g.stage<=3 else "rocket"
		source.x=(-3.4 if p>=0. else 3.4)*g.breadth
		light_warnings+=1
	var committed=dwell>=3.65
	var t=(1.31 if role=="mark" else (1.54 if role in ["rocket","siege","drone"] else 1.24))+.12*int(g.stage==1)
	match role:
		"mark": title="SNIPER  /  TAKE COVER"
		"sweep": title="SUPPRESSION SWEEP"
		"rocket": title="ROCKET  /  TANK TARGETED"
		"siege": title="ENEMY TANK  /  SHELL"
		"drone": title="DRONE STRIKE"
	warn_role(role,title,p,t,1.02 if role=="mark" else 1.13,source)
	rifles_since_side=0
	if committed and g.stage>=3 and role in ["sweep","rocket","siege"]:
		var next_lane=0. if absf(p)>1.10 else (-2.23 if (g.wave+threats)%2 else 2.23)
		warn_role(role,title,next_lane,t,1.05,source,1)
	next_fire=g.clock+(3.23-.16*(g.combat_tier-1) if committed else 4.35-.18*(g.combat_tier-1))+(.64 if recovery() and not committed else 0.)

func rifle_candidates():
	var result=[]
	for e in g.mobs:
		if e.has("specialist"): continue
		if e==g.boss or (e.k!="rifleman" and not e.has("van_role")) or e.get("retreat",false): continue
		if e.has("van_role") and e.van_motion!="formation": continue
		if e.n.position.z< -16.9 or e.n.position.z> -3.3 or e.age<.13: continue
		if e.get("rifle_ready",0.)>g.clock: continue
		if not rifle_visible(e): continue
		result.append(e)
	result.sort_custom(func(a,b): return a.n.position.z<b.n.position.z)
	return result

func rifle_visible(e)->bool:
	var point=rifle_origin(e)
	if g.cam.is_position_behind(point): return false
	var at=g.cam.unproject_position(point)
	return at.x>=8. and at.x<=g.hud.size.x-8. and at.y>=155. and at.y<=g.hud.size.y-185.

func queue_rifle()->bool:
	var candidates=rifle_candidates()
	var veterans=candidates.filter(func(e): return e.has("van_role"))
	veterans.sort_custom(func(a,b):
		var ashot=int(van_volleys.get(a.van_role,0))
		var bshot=int(van_volleys.get(b.van_role,0))
		return ashot<bshot if ashot!=bshot else a.n.position.z<b.n.position.z)
	var chosen=[]
	if not veterans.is_empty(): chosen.append(veterans[0])
	elif g.terrain in [3,4]:
		var landed=g.opening.bring_forward_rifle(true)
		if landed: chosen.append(landed)
	for e in candidates:
		if chosen.size()>=3: break
		if e in chosen: continue
		chosen.append(e)
	for slot in mini(2,3-chosen.size()):
		var reserve=g.opening.bring_forward_rifle()
		if reserve: chosen.append(reserve)
	if chosen.is_empty(): return false
	var style: String=chosen[0].get("van_role","")
	var ttl=1.43 if g.stage<=2 else 1.34
	var windup=.36
	var target=float(g.x)
	var reinforced=g.clock<rifle_pressure_until and rifle_pressure_hits>0 and absf(target-rifle_pressure_lane)<=.58
	var title="RIFLES  /  CHANGE LANES" if reinforced else "ONCOMING RIFLES  /  DODGE"
	match style:
		"rifleman": title="VAN INFANTRY  /  DODGE"
		"heavy":
			title="HEAVY VOLLEY  /  DODGE"
			ttl=1.57
			windup=.50
		"scout":
			title="SCOUT BURST  /  DODGE"
			windup=.28
	warn_role("rifle_fire",title,target,ttl,1.07,rifle_origin(chosen[0]))
	var a=g.convoy.alerts.back()
	a.flight=ttl-windup
	a.rifle_sources=chosen
	a.rifle_origins=[]
	a.rifle_styles=[]
	for e in chosen:
		e.rifle_aim_until=g.clock+windup
		e.rifle_ready=g.clock+(4.08 if e.get("van_role","")=="heavy" else 3.45)
	rifle_warns+=1
	return true

func rifle_origin(e)->Vector3:
	if e.has("van_role") and g.weather.has_method("van_fire_origin"): return g.weather.van_fire_origin(e)
	var side=-1. if e.actor.flip_h else 1.
	var actor=e.actor
	var h=actor.pixel_size*actor.region_rect.size.y*e.n.scale.y
	return actor.global_position+g.cam.global_basis.y*h*.57+g.cam.global_basis.x*(.23*side*h)

func rifle_living(e)->bool:
	return e in g.mobs and is_instance_valid(e.n) and e.hp>0. and not e.get("retreat",false)

func rifle_still_aiming(a)->bool:
	return a.rifle_sources.any(rifle_living)

func finish_rifle_release(a)->bool:
	var i=0
	for e in a.rifle_sources:
		if not rifle_living(e): continue
		var p=rifle_origin(e)
		a.rifle_origins.append(p)
		var style: String=e.get("van_role","")
		if a.has("rifle_styles"): a.rifle_styles.append(style)
		if not style.is_empty(): van_volleys[style]=int(van_volleys.get(style,0))+1
		e.rifle_aim_until=0.
		e.rifle_released_at=g.clock
		e.rifle_aim_side=-1. if e.actor.flip_h else 1.
		i+=1
	if i==0: return false
	a.source=a.rifle_origins[0]
	rifle_shots+=1
	return true

func rifle_motion(e)->float:
	if e.get("rifle_aim_until",0.)>g.clock: return .31
	if g.clock-float(e.get("rifle_released_at",-33.))<.32: return .58
	return 1.

func rifle_pose(e):
	var aiming=e.get("rifle_aim_until",0.)>g.clock
	var age=g.clock-float(e.get("rifle_released_at",-33.))
	if not aiming and age>=.41: return
	var side=-1. if e.actor.flip_h else 1.
	if aiming:
		var pulse=.55+.45*absf(sin(g.clock*13.))
		e.actor.position.y-=.055
		e.actor.rotation.z=side*.115
		e.actor.modulate+=Color(.18,.07,.0,0)*pulse
	else:
		var recoil=exp(-age*8.7)
		e.actor.position.z-=.22*recoil
		e.actor.position.y+=.092*recoil
		e.actor.rotation.z=-float(e.get("rifle_aim_side",side))*.22*recoil
		e.actor.modulate+=Color(.44,.19,.028,0)*recoil

func phase_health():
	g.encounter.change_phase()
	if g.stage==5 and g.boss: atlas_seen=maxi(atlas_seen,g.opening.phase)

func approaching()->bool:
	return entry_left>=0. and g.boss==null

func approach(dt: float)->bool:
	if entry_left<0.:
		entry_left=1.74 if g.terrain==5 else 1.52
		for e in g.mobs: e.retreat=true
		for b in g.convoy.blocks: b.n.queue_free()
		g.convoy.blocks.clear()
		g.effects.clear()
		g.cue("boss")
		g.convoy.message("%s SIGNAL  /  PREPARE"%g.cfg.get("villain",g.cfg.boss).to_upper())
		return false
	entry_left=maxf(0.,entry_left-dt)
	return entry_left==0.

func enter_boss():
	entry_left=-2.
	g.opening.core=0.
	g.opening.core_hit=false
	g.cue("alarm")
	g.convoy.message("%s HAS ARRIVED"%g.cfg.get("villain",g.boss.k).to_upper())
	g.encounter.begin()

func counter_window(precise: bool)->float:
	return g.encounter.dodge(precise)

func animate_titan(e):
	var actor=e.actor
	var c=g.convoy
	var phase:int=g.opening.phase
	actor.rotation.z=.016*sin(e.age*4.3)
	if c.alerts.is_empty() or g.encounter.escort_cast:
		Attacks.pose(e,-1)
		actor.position.y+=.024*sin(e.age*6.)
		return
	var a=c.alerts[0]
	var launch=threat_shape(a)
	var t:float=a.duration-a.ttl-launch
	var wind=smoothstep(0.,launch,a.duration-a.ttl)
	var brace=wind*(1.-smoothstep(0.,.26,t))
	var side=1. if c.alerts.size()>1 or a.side>=0 else -1.
	var kick=exp(-maxf(t,0.)*8.)*smoothstep(-.035,.04,t)
	Attacks.pose(e,(0 if wind<.42 else 1) if t<0. else (2 if t<.26 else 0))
	actor.position.y-=.125*brace
	actor.modulate+=Color(.22,.085,.012,0)*brace
	if a.kind=="drill":
		# Compress, accelerate into the ram and settle as the lane clears.
		var push=smoothstep(-.08,.24,t)*(1.-smoothstep(.26,.88,t))
		actor.position.z+=.57*push-.16*brace
		actor.rotation.z+=side*(.078*brace-.061*push)
		actor.scale.y*=1.-.085*brace+.043*push
	elif a.has("pod"):
		actor.position.z-=.42*kick
		actor.position.y+=.12*kick
		actor.rotation.z+=side*(.045*brace-.105*kick)
	else:
		var pulse=sin(PI*clampf(t/.32,0.,1.))*absf(sin(t*32.))
		actor.position.z-=.19*pulse
		actor.position.x+=.046*pulse*side
		actor.modulate+=Color(.31,.18,.03,0)*pulse
	if phase==3: actor.position.y+=.018*sin(e.age*22.)

func animate_boss(e,elapsed: float,cast_no: int):
	if g.stage==4:
		animate_titan(e)
		return
	var actor=e.actor
	actor.rotation.z=0.
	if cast_no<=0: return
	var release: float=Attacks.RELEASE[e.k]
	var signed_time=elapsed-release
	if signed_time<0.:
		var anticipation=clampf(elapsed/maxf(.03,release),0.,1.)
		actor.position.y-=.16*sin(anticipation*PI)
		actor.rotation.z=(.044 if cast_no%2 else -.044)*sin(anticipation*PI)
	elif signed_time<.68:
		var progress=clampf(signed_time/.68,0.,1.)
		var recoil=exp(-progress*4.3)*(1.-smoothstep(.72,1.,progress))
		var side=1. if cast_no%2 else -1.
		actor.position.z-=recoil*.61
		actor.position.x+=side*recoil*.24
		actor.position.y+=sin(progress*PI)*.22
		actor.rotation.z=-side*recoil*.092
		actor.scale*=Vector3(1.+recoil*.036,1.-recoil*.075,1.)
		actor.modulate+=Color(.16,.10,.038,0)*recoil

func boss_single(c,e,p,title,ttl,damage,radius):
	c.warn(g.x,ttl,damage,radius,title,p,e.k)

func boss_pair(c,e,p,safe:int,title:String,ttl:float,damage:int):
	var name=title+"  /  "+["LEFT SAFE","CENTER SAFE","RIGHT SAFE"][safe]
	var emitted=0
	for i in 3:
		if i==safe: continue
		c.warn(SITES[i],ttl,damage,1.13,name,p,e.k,-1 if emitted==0 else 1)
		emitted+=1

func opposite_lane()->int:
	# Freeze the announced exit when the cast begins, never chase the
	# player with an already marked lane. At 10 units/s all exits can
	# be crossed within .46s, below even the shortest warning.
	if g.x>1.02: return 0
	if g.x< -1.02: return 2
	return 0 if g.convoy.specials%2 else 2

func harbor_cast(c,e,p:Vector3,phase:int):
	follow_up=false
	if phase==2 or (phase==3 and phase_cast%2==0):
		var slot=(phase_cast-1)%2
		if not g.rig.intact(slot): slot=1-slot
		if g.rig.intact(slot):
			g.rig.send(slot,g.x,1.56 if phase==2 else 1.38,3,"TITAN MISSILE")
			if g.rig.intact(1-slot):
				g.rig.send(1-slot,0. if absf(g.x)>1.15 else (-2.28 if slot==0 else 2.28),1.56 if phase==2 else 1.38,3,"TITAN MISSILE")
			return
	if phase==3:
		boss_pair(c,e,p,opposite_lane(),"RAM",1.46,4 if g.rig.destroyed<2 else 3)
		for a in c.alerts: a.kind="drill"
	else:
		warn_role("rifle_fire","TITAN BURST",g.x,1.42,1.1,p)

func boss_pattern(_dt: float):
	var c=g.convoy
	var e=g.boss
	var phase: int=g.opening.phase
	var pace=maxf(2.24,3.55-.13*g.stage-.34*(phase-1))
	var grace=1.18 if g.stage==5 else 1.02
	# Follow a late-phase attack with another aimed strike. Never overlap
	# warnings, interrupt a core opening or chain across a phase change.
	if phase!=boss_pattern_phase or g.opening.core>0. or g.encounter.close_window(): follow_up=false
	if g.rig.continue_attack(): return
	if follow_up and c.alerts.is_empty() and c.attack_time>=1.93:
		follow_up=false
		chains+=1
		c.attack_time=0.
		c.specials+=1
		g.encounter.last_actual_cast+=1
		boss_single(c,e,e.n.position+Vector3.UP*2.3,"FOLLOW-UP  /  MOVE",1.44,3,1.09)
		return
	if c.boss_clock<grace or not c.alerts.is_empty() or (c.attack_time<pace and c.specials>0) or g.encounter.close_window(): return
	c.attack_time=0.
	if c.specials%3==1 and g.encounter.offer_escort_attack():
		c.specials+=1
		return
	g.encounter.escort_cast=false
	g.encounter.last_actual_cast+=1
	c.specials+=1
	boss_pattern_phase=phase
	var pattern: int=g.encounter.last_actual_cast
	follow_up=g.stage>=2 and phase>=2 and g.opening.core<=0. and pattern%3==1
	var p: Vector3=e.n.position+Vector3.UP*2.3
	phase_cast+=1
	if g.ops.chief>=0 and (phase_cast%2==1 or g.rig.destroyed==2):
		follow_up=false
		g.ops.pattern()
		return
	if g.stage==4:
		harbor_cast(c,e,p,phase)
		return
	if g.rig.signature(phase_cast+int(g.stage>10),phase):
		follow_up=false
		return
	# Independent chassis moves survive a disarm. The first cast of each
	# last stand is specific to that boss, even with both sockets wrecked.
	var weak=g.rig.destroyed==2
	var power=2+int(phase>=2)+int(phase==3 and g.stage>=4)-int(weak and phase>1)
	var time=1.62-.055*(phase-1)-.016*g.combat_tier
	var beat=(phase_cast-1)%3
	if g.second_front and g.stage<=10 and phase==3 and beat==0:
		match g.stage:
			6:boss_pair(c,e,p,opposite_lane(),"MIRROR SWEEP",time,power)
			7:boss_single(c,e,p,"BURROW STRIKE",time,power+1,1.28)
			8:boss_pair(c,e,p,1,"TWIN FAULT",time,power)
			9:boss_pair(c,e,p,2 if e.n.position.x<0. else 0,"PRISM WALL",time,power+1)
			10:
				final_casts+=1
				boss_pair(c,e,p,opposite_lane(),"LAST SALVO",time,power+int(not weak))
		return
	if weak and phase==1 and phase_cast==1:
		boss_single(c,e,p,"BODY SLAM",time,2,1.05)
		return
	match g.boss_profile:
		1:
			if beat==0: boss_pair(c,e,p,1,"PINCER SLAM",time,power)
			elif beat==1: boss_single(c,e,p,"FIST SLAM",time,power,1.15)
			else: boss_pair(c,e,p,opposite_lane(),"WIDE SWEEP",time,power)
		2:
			if beat==0: boss_pair(c,e,p,opposite_lane(),"SEISMIC RIFT",time,power)
			elif beat==1: boss_single(c,e,p,"DRILL STRIKE",time,power,1.11)
			else: boss_pair(c,e,p,1,"OUTER DRILLS",time,power)
		3:
			if beat==2: boss_single(c,e,p,"SHIELD LASH",time,power,1.08)
			else: boss_pair(c,e,p,0 if beat==0 else 2,"PRISM SWEEP",time,power)
		4:
			if beat==0: boss_pair(c,e,p,1,"TIDAL CRUSH",time,power)
			elif beat==1: boss_pair(c,e,p,opposite_lane(),"HULL SWEEP",time,power)
			else: boss_single(c,e,p,"ANCHOR SLAM",time,power,1.14)
		5:
			if phase==3:
				final_casts+=1
				boss_pair(c,e,p,opposite_lane() if final_casts%2 else 1,"FINAL CHARGE",time,power)
			elif beat==1: boss_pair(c,e,p,1,"ATLAS SWEEP",time,power)
			else: boss_single(c,e,p,"ATLAS FIST",time,power,1.14)

func dodged():
	g.defense.charge(4.)
	rifle_pressure_hits=0
	add_meter(1,15.)
	add_meter(0,6.)
	add_meter(2,9.)
	tank_power=minf(100.,tank_power+(20. if g.tactics.has(5) else 10.))

func threat_shape(a)->float:
	return a.duration-a.flight if a.has("survival") else Attacks.RELEASE[a.kind]

func steering():
	# Test pilot uses only the same buttons, telegraphs and abilities as a player.
	var c=g.convoy
	var goal=0.
	if g.boss:
		if c.shielded: goal=-2.28 if g.boss.n.position.x>0. else 2.28
		elif leader_fraction()<.56 and power_ready(0): goal=-2.28
		elif power_ready(2) and g.opening.core>0.: goal=2.28
		elif g.opening.core<=0. and not g.encounter.live_escorts().is_empty(): goal=g.encounter.live_escorts()[0].lane
	elif (leader_fraction()<.68 and power_ready(0)) or (g.team.size()<12 and g.clock<2.9):
		goal=-2.28
	elif g.gates.any(g.lanes.in_range) and (g.weapon<3 or tank_hp<1050.):
		goal=2.28
	elif c.blocks.is_empty() and g.team.size()<16 and g.lanes.singles<13: goal=-2.28
	elif power_ready(2) and g.mobs.size()>=8: goal=2.28
	if not c.alerts.is_empty():
		var ttl: float=c.alerts[0].ttl
		if ttl<(.51 if c.alerts[0].get("specialist","")=="sniper" else .72):
			var best=-INF
			for x in SITES:
				if not c.alerts.all(func(a): return absf(x-a.x)>a.radius+.045): continue
				var score=4.-absf(x-goal)*.9-absf(x-g.x)*.18
				if score>best:
					goal=x
					best=score
	if c.alerts.is_empty() and dwell>3.25 and (g.boss==null or c.shielded):
		if absf(goal-g.x)<.7: goal=-2.28 if g.x>=-.4 and (leader_fraction()<.83 or g.team.size()<15) else (2.28 if absf(g.x)<.8 else 0.)
	if g.medkit.active(): goal=g.medkit.lane
	if g.tactics.mission.diving(): goal=0.
	g.target=goal
	if g.clock>4.7 and c.air_wait<=0. and (g.boss or g.mobs.size()>12): c.launch()
	var which: int=g.opening.skill()
	if power_ready(which) and (which==1 or which==0 and (leader_fraction()<.83 or not fallen.is_empty()) or which==2 and (g.mobs.size()>7 or g.boss)):
		g.opening.activate()
	if tank_power>=100. and (g.boss and g.opening.core>0. or g.mobs.size()>=11): tank_special()

func paint_ally_impacts():
	for fx in ally_impacts:
		var world: Vector3=fx.world
		if g.cam.is_position_behind(world): continue
		var p=g.cam.unproject_position(world)
		var remaining=fx.left/fx.duration
		var ink=ICE if fx.armored else GOLD
		var r=(13. if fx.down else 8.)+(1.-remaining)*8.
		var a=clampf(remaining*1.43,0.,1.)
		g.hud.draw_circle(p,r+3.,Color("152237",.27*a))
		g.hud.draw_arc(p,r,-.80,2.35,14,Color(ink,.91*a),1.9,true)
		g.hud.draw_arc(p,r,2.75,4.96,12,Color(ink,.82*a),1.9,true)
		if fx.down:
			var up=p+Vector2(0,-r-5.)
			up.y-=22.*(1.-remaining)
			g.hud.draw_circle(up,11.,Color(Color("671c24"),a*.94))
			g.label_at(up.x,up.y,"−1",14,Color(Color.WHITE,a))
		elif remaining>.25:
			for i in 4:
				var ray=Vector2.from_angle(PI*.5*i+.4)
				g.hud.draw_line(p+ray*4.,p+ray*(r+3.),Color("ffead0",a),1.65,true)

func paint_world():
	if not live or g.mode!="run" or g.team.is_empty(): return
	g.defense.paint_rounds()
	for e in g.mobs:
		if not e.has("raider") or e.get("swung",false) or e.n.position.z< -7.: continue
		var foot=g.cam.unproject_position(e.n.position)
		var progress=clampf((g.clock-e.swing)/.41,0.,1.) if e.has("swing") else 0.
		var tint=RED if e.has("swing") else GOLD
		g.hud.draw_arc(foot,14.,.2,PI-.2,16,Color("2e1011"),5.,true)
		g.hud.draw_arc(foot,14.,.2,PI-.2,16,tint,2.,true)
		if progress>0.:g.hud.draw_arc(foot,14.,PI,PI+PI*progress,16,RED,3.,true)
	paint_ally_impacts()
	for n in g.team:
		if n.veterancy>0 and g.clock-n.promoted_at<.82:
			var dt=g.clock-n.promoted_at
			var at=g.cam.unproject_position(n.position+Vector3.UP*n.scale.y*1.5)
			g.compact.chevrons(at.x,at.y-dt*19.,n.veterancy,5.,minf(1.,(.82-dt)*3.))
		if n.battle_flash>.08 or (n.battle_role in [1,2,3] and n.battle_hp<n.battle_max*.36):
			var ht=(493. if n.legs else n.body.region_rect.size.y)*n.body.pixel_size*n.scale.y
			var top=n.body.global_position+g.cam.global_basis.y*ht
			if g.cam.is_position_behind(top): continue
			var p=g.cam.unproject_position(top)
			var width=38. if n.battle_role==0 else 23.
			var hp: float=n.battle_hp/n.battle_max
			var color=RED if hp<.36 else (GOLD if hp<.6 else MINT)
			g.box(p.x,p.y-8,width+4,8,g.navy,3)
			g.box(p.x-width*(1.-hp)*.5,p.y-8,maxf(1.,width*hp),4,color,2)
			if n.battle_armor>1.: g.hud.draw_line(p+Vector2(-width*.5,-4),p+Vector2(-width*.5+width*minf(1.,n.battle_armor/maxf(1.,ARMOR[n.battle_role])),-4),ICE,1.3,true)
	var h=g.hud.size.y
	var leader_hp=leader_fraction()

	if leader_hp<.36:
		var opacity=.14*(1.-clampf(pulse_wait/.98,0.,1.))+.055
		for x in [0.,g.hud.size.x-5.]:
			g.hud.draw_rect(Rect2(x,0.,5.,h),Color(RED,opacity))
