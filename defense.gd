extends RefCounted
# Shared defense controls. Skirmish fire is limited to the opening missions.
# Each shot locks a real target and a point on the road before release.
const GUARD_TIME=1.8
const GUARD_WAIT=10.
const CYAN=Color("6ae8ff")
const GREEN=Color("86ffbf")
const ORANGE=Color("ff954c")
var g
var bursts=[]
var next_burst=0.
var guard_left=0.
var guard_wait=0.
var perfect=false
var pulse=30.
var pulse_fx=0.
var jam=0.
var volley_count=0
var launched=0
var connected=0
var evaded=0
var down=0
var guards=0
var parries=0
var pulses=0
var prevented=0.
var warned=false
var surge=0.
var surges=0
var followups=0
var next_mark=0.
var marks=0
var mark_hits=0

func reset(game):
	g=game
	bursts.clear()
	next_burst=4.4 if g.stage==1 else 3.65
	guard_left=0.
	guard_wait=0.
	perfect=false
	pulse=30.
	pulse_fx=0.
	jam=0.
	volley_count=0
	launched=0
	connected=0
	evaded=0
	down=0
	guards=0
	parries=0
	pulses=0
	prevented=0.
	warned=false
	surge=0.
	surges=0
	followups=0
	next_mark=10. if g.stage==1 else 8.
	marks=0
	mark_hits=0

func clean_dodge(combo:int):
	if combo<=0 or combo%3!=0: return
	surges+=1
	surge=2.4
	g.cue("upgrade")

func charge(value:float):
	pulse=minf(100.,pulse+value)

func guard()->bool:
	if g.mode!="run" or guard_wait>0.: return false
	guards+=1
	guard_left=GUARD_TIME
	guard_wait=GUARD_WAIT
	perfect=false
	g.cue("guard")
	return true

func protect(amount:float)->float:
	if guard_left<=0.: return amount
	if not perfect and guard_left>=GUARD_TIME-.42:
		perfect=true
		parries+=1
		charge(18.)
		g.convoy.counter=true
		g.convoy.reward_time=.89
		g.cue("counter")
		if g.survival.live:g.opening.marker(g.team[0].position+Vector3.UP*1.85,"PERFECT GUARD",CYAN)
	var saved=amount*(1. if perfect and guard_left>=GUARD_TIME-.42 else .84)
	prevented+=saved
	return amount-saved

func emergency()->bool:
	if g.mode!="run": return false
	if pulse<100.:
		g.convoy.message("DODGE OR BLOCK TO CHARGE")
		return false
	var s=g.survival
	pulse=0.
	pulses+=1
	pulse_fx=.78
	jam=2.5
	bursts.clear()
	if not s.live:
		s.reinforce(2)
		g.cue("pulse")
		g.convoy.message("PULSE  /  BLAST COVER")
		return true
	for n in g.team:
		s.restore_health(n,220. if n.battle_role==0 else 265.,55.)
	g.tactics.mission.jam_drone()
	s.repair(230.,75.,false)
	if g.tactics.has(3): g.tactics.revive()
	g.opening.marker(g.team[0].position+Vector3.UP*1.85,"EMERGENCY PULSE",GREEN)
	g.cue("pulse")
	g.convoy.message("PULSE  /  SQUAD HEALED")
	return true

func tick(dt:float):
	surge=maxf(0.,surge-dt)
	guard_wait=maxf(0.,guard_wait-dt)
	guard_left=maxf(0.,guard_left-dt)
	pulse_fx=maxf(0.,pulse_fx-dt)
	jam=maxf(0.,jam-dt)
	if not g.survival.live:
		g.survival.tick_support(dt)
		return
	if g.survival.approaching():
		bursts.clear()
		return
	for b in bursts.duplicate():
		b.age+=dt
		if not b.launched:
			if not g.survival.rifle_living(b.shooter):
				bursts.erase(b)
				next_burst=minf(next_burst,g.clock+.35)
				continue
			b.from=g.survival.rifle_origin(b.shooter)
			# The second shooter corrects once, then commits to that spot.
			if b.correct and b.age>=.43:
				b.correct=false
				if b.target not in g.team or g.convoy.alerts.size()>1 or g.medkit.active() or g.tactics.mission.diving() or g.boss:
					bursts.erase(b)
					continue
				# Preserve the escape route when a lane strike is pending.
				if g.convoy.alerts.is_empty(): b.to=g.survival.impact_world(b.target)
				followups+=1
			if b.age<b.windup: continue
			b.launched=true
			b.shooter.rifle_released_at=g.clock
			b.shooter.rifle_aim_side=-1. if b.shooter.actor.flip_h else 1.
			launched+=1
			if b.sound: g.cue("crossfire")
		while b.hits<b.count and b.age>=b.windup+b.flight+b.hits*.095:
			b.hits+=1
			land(b)
			if g.mode!="run": return
		if b.hits==b.count: bursts.erase(b)
	if jam>0. or g.clock<next_burst or g.medkit.active() or g.tactics.pending or g.tactics.mission.diving(): return
	if g.boss:
		if g.encounter.close_window() or g.opening.core>0.: return
	elif g.clock>7. and g.survival.recovery(): return
	# Never send an extra volley into the announced escape from a boss combo.
	if g.convoy.alerts.size()>1: return
	if g.stage>=4 and not g.convoy.alerts.is_empty() and g.convoy.alerts[0].has("gunship"): return
	var before=bursts.size()
	if not send_burst():
		next_burst=g.clock+.16
		return
	var pace=[2.05,1.76,1.53,1.34,1.19,1.40,1.35,1.30,1.27,1.22][g.combat_tier-1]
	if g.stage>=4 and g.team.size()>=9: pace*=.84
	var staggered=bursts.size()>before and bursts.back().correct
	next_burst=g.clock+pace+(.31 if staggered else 0.)+(.48 if volley_count%3==0 else 0.)

func send_burst()->bool:
	var s=g.survival
	var shooters=[]
	for e in g.mobs:
		if e.has("specialist"): continue
		if e==g.boss or e.get("retreat",false) or e.k not in ["rifleman","guard"]: continue
		if e.has("van_role") and e.van_motion!="formation": continue
		if e.n.position.z> -3.4 or e.n.position.z< -16.8 or e.age<.08: continue
		if e.get("rifle_ready",0.)>g.clock or e.get("rifle_aim_until",0.)>g.clock: continue
		if not s.rifle_visible(e): continue
		shooters.append(e)
	if not g.boss and shooters.size()<2 and g.clock+.48<s.next_rifle:
		var reserve=g.opening.bring_forward_rifle()
		if reserve: shooters.append(reserve)
	if shooters.is_empty(): return false
	shooters.sort_custom(func(a,b):return a.n.position.z<b.n.position.z)
	# Prefer exposed, hurt troops, especially along the front of a large squad.
	var front=s.eligible_frontline(g.x,3.8,true)
	if g.stage!=4: front.sort_custom(func(a,b):return exposure(a)<exposure(b))
	if front.is_empty(): front=[g.team.back()]
	volley_count+=1
	var marked=g.clock>=next_mark and s.leader_fraction()>.34 and g.convoy.alerts.is_empty() and not g.boss
	var double=not marked and volley_count%[5,3,2,2,2,2,2,2,2,2][g.combat_tier-1]==0 and (g.stage>1 or g.clock>10.)
	var count=mini(2 if double else 1,mini(shooters.size(),front.size()))
	var pair=count==2 and not g.boss and g.clock>9.
	# Replace one burst, never add a simultaneous shooter. Freeze the
	# front soldier's location at the start of the visible windup.
	if marked:
		marks+=1
		next_mark=g.clock+[12.,10.,9.,8.,7.,8.,7.8,7.6,7.4,7.][g.combat_tier-1]
	for i in count:
		var stagger=i==1 and pair
		var e=shooters.pop_back() if i==(0 if pair else 1) else shooters.pop_front()
		var hunting=marked and i==0
		var n=front[i]
		var heavy=e.k=="guard"
		var windup=(.21 if heavy else .14)+i*.08
		if hunting: windup=.51
		if stagger:
			windup+=.43
		var rounds=3 if hunting else (4 if heavy else 3)
		var strength=(109.+g.combat_tier*9.)*(.58 if n.battle_role==0 else (1.7 if hunting else 1.19))
		if g.stage>=4:
			if n.battle_role==0: strength*=.8
			elif g.team.size()>=6:
				# A full, undodged three-round burst can drop a regular.
				strength*=1.35 if g.team.size()>=9 else 1.18
		e.rifle_aim_until=g.clock+windup
		e.rifle_ready=g.clock+1.45
		bursts.append({"age":0.,"shooter":e,"target":n,"from":s.rifle_origin(e),
			"to":s.impact_world(n),"windup":windup,"flight":.49,"hits":0,
			"power":strength,"count":rounds,"launched":false,"sound":i==0 or stagger,"correct":stagger,"marked":hunting})
	if not warned:
		warned=true
		g.convoy.message("MOVE OR TAP GUARD")
	return true

func marked_shot():
	for b in bursts:
		if b.get("marked",false): return b
	return null

func exposure(n)->float:
	return n.position.z*.45+absf(n.position.x/g.breadth-g.x)*.28+2.9*n.battle_hp/n.battle_max

func land(b):
	var n=b.target
	if not is_instance_valid(n) or n not in g.team: return
	if n.battle_role==0 and (g.team.size()>1 or g.clock<g.survival.last_stand_until): return
	var s=g.survival
	var p=s.impact_world(n)
	if absf(p.x-b.to.x)>.78*g.breadth or absf(p.z-b.to.z)>1.15:
		evaded+=1
		if b.hits==b.count: charge(2.)
		return
	if g.elites and g.elites.intercept("mark" if b.get("marked",false) else "burst",b): return
	connected+=1
	if b.get("marked",false): mark_hits+=1
	s.last_damage=g.clock
	if s.first_damage<0.: s.first_damage=g.clock
	s.hit_actor(n,b.power,"Commander lost: move or guard against bursts",false)
	if n not in g.team:
		down+=1
		if g.mode=="run": g.cue("hit")

func paint_rounds():
	var hud=g.hud
	for b in bursts:
		var a=g.cam.unproject_position(b.from)
		var p=g.cam.unproject_position(b.to)
		var ink=CYAN if guard_left>0. else (Color("ff5651") if b.get("marked",false) else ORANGE)
		var age=b.age-b.windup
		var r=clampf(15.-age*8.,9.,18.)
		for i in 4:
			var t=PI*.5*i
			hud.draw_arc(p,r,t+.21,t+1.30,7,Color("321b2dbb"),4.,true)
			hud.draw_arc(p,r,t+.21,t+1.30,7,ink,2.,true)
		if age<0.:
			hud.draw_dashed_line(a,p,Color(ink,.85),2. if b.get("marked",false) else 1.5,5.,true)
			hud.draw_circle(a,5.,ORANGE)
			continue
		for i in b.count:
			var u=(age-.095*i)/b.flight
			if u<0. or u>=1.: continue
			if u<.12:
				hud.draw_circle(a,9.,Color(ORANGE,.4))
				hud.draw_circle(a,4.,Color("fff5b9"))
			var tip=g.cam.unproject_position(b.from.lerp(b.to,u))
			var tail=g.cam.unproject_position(b.from.lerp(b.to,maxf(0.,u-.18)))
			hud.draw_line(tail,tip,Color("ff46189c"),6.,true)
			hud.draw_line(tail,tip,Color("ffbf55"),2.6,true)
			hud.draw_circle(tip,2.1,Color.WHITE)
	if guard_left<=0. and pulse_fx<=0.: return
	var center=g.cam.unproject_position(Vector3(g.x*g.breadth,.58,1.3))
	var reach=clampf(g.cam.unproject_position(Vector3(g.x*g.breadth+2.9,.58,1.3)).distance_to(center),90.,240.)
	if pulse_fx>0.:
		var t=1.-pulse_fx/.78
		for k in [0.,.17]:
			if t<k: continue
			var radius=reach*(.36+(t-k)*2.42)
			hud.draw_arc(center,radius,0.,TAU,72,Color(GREEN,(1.-t)*.26),12.,true)
			hud.draw_arc(center,radius,0.,TAU,72,Color(GREEN,1.-t),2.5,true)
	if guard_left>0.:
		var opacity=clampf(guard_left*3.,0.,1.)
		for j in 12:
			var line=PackedVector2Array()
			for i in 6:
				var angle=(j+.18*i)*TAU/12.+g.clock*.53
				line.append(center+Vector2(cos(angle)*reach,sin(angle)*reach*.72))
			hud.draw_polyline(line,Color(CYAN,.26*opacity),9.,true)
			hud.draw_polyline(line,Color(CYAN,opacity),2.5,true)
