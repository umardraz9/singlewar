extends RefCounted
# Each squad brings at most one support unit. Combat uses the existing
# warning queue, so extra attacks cannot overlap a boss or seal all exits.
const ROSTER=[
	["shield","sniper","gunner","shield","sniper","gunner"],
	["sniper","medic","shield","gunner","sniper","medic"],
	["shield","gunner","medic","drone","sniper","shield"],
	["gunner","drone","medic","sniper","shield","gunner"],
	["sniper","drone","shield","gunner","medic","sniper"],
	["shield","gunner","medic","shield","sniper"],
	["sniper","sniper","gunner","sniper","sniper"],
	["medic","drone","gunner","medic","shield"],
	["drone","shield","sniper","gunner","medic"],
	["gunner","drone","shield","medic","sniper"]]
const MODEL={"shield":"guard","sniper":"rifleman","gunner":"guard","medic":"guard","drone":"weaver"}
const TAG={"shield":"FLANK","sniper":"SNIPER","gunner":"GUNNER","medic":"MEDIC","drone":"DRONE"}
const HUE={"shield":"81d3ff","sniper":"ff958d","gunner":"ffbb64","medic":"7afbb4","drone":"f6a4ff"}
const DIVE_TIME=2.85
var g
var unit=null
var corpse=""
var raised=0
var interrupts=0
var casts={}
var appeared={}
var hits={}
var shots=0
var next_shot=0.
var suppressed=0.
var side=1.

func reset(game):
	g=game
	unit=null
	corpse=""
	raised=0
	interrupts=0
	casts={}
	appeared={}
	hits={}
	shots=0
	next_shot=0.
	suppressed=0.
	side=1.

func spawn(index:int):
	if index%2==0 or unit!=null or index>=12: return
	var role=ROSTER[(g.stage-1)%10][(index/2)%ROSTER[(g.stage-1)%10].size()]
	side=-1. if (index/2+g.stage)%2 else 1.
	var pos=0. if role in ["shield","drone"] else side*2.12
	var e=g.enemy(MODEL[role],pos,-11.8,0,index)
	e.specialist=role
	e.survival_role=role
	e.n.scale*=1.45
	e.hp=(23.+3.5*g.combat_tier+12.*g.late+index*2.)*(1.38 if role=="shield" else 1.)
	e.max=e.hp
	e.speed=1.
	unit=e
	suppressed=0.
	corpse=""
	shots=0
	next_shot=g.clock+.57
	appeared[role]=int(appeared.get(role,0))+1

func active()->bool:
	return unit!=null and is_instance_valid(unit.n) and unit.hp>0. and not unit.get("retreat",false)

func reserved()->bool:
	return active() and unit.specialist in ["sniper","gunner","drone"] and shots==0 and not g.survival.recovery() and not g.tactics.pending

func move(e,dt):
	var n=e.n
	var reach=-5.6 if e.specialist=="shield" else -8.2
	if e.specialist=="drone" and e.has("dive"):
		var u=clampf((g.clock-e.dive)/DIVE_TIME,0.,1.)
		n.position.z=lerpf(e.start_z,1.2,u*(.56+.44*u))
		n.position.x=sin(u*TAU)*.42*g.breadth
	else:
		if e.age>4.8 and not reserved(): reach=2.1
		n.position.z=move_toward(n.position.z,reach,dt*2.9)
	if e.specialist=="shield": n.position.x=move_toward(n.position.x,g.x*g.breadth,dt*.34*g.breadth)

func priority(e)->float:
	if e.specialist=="drone": return 18. if absf(g.x)<.85 else -4.
	var aligned=absf(g.x-e.n.position.x/g.breadth)<1.02
	if e.specialist=="shield": return 7. if not aligned else 0.
	return 13. if aligned else (-1. if e.specialist!="drone" else 0.)

func modify(e,amount:float)->float:
	if not active(): return amount
	if e==unit and unit.specialist=="drone":
		# The exposed intake faces the center. A basic squad can intercept
		# without a shop purchase, even if it missed the early gold crates.
		if absf(g.x)<.85: return maxf(8.,amount*1.45)
		return amount*(.13 if g.tactics.ammo>0. or g.opening.beam>0. else .035)
	if g.tactics.ammo>0. or g.opening.beam>0.: return amount
	var dx=absf(g.x-unit.n.position.x/g.breadth)
	if unit.specialist=="shield" and dx<1.20:
		if e==unit: return amount*.28
		if e.n.position.z<unit.n.position.z and absf(e.n.position.x-unit.n.position.x)<1.68*g.breadth: return amount*.44
	if e==unit and dx>1.08 and unit.age<3.4 and unit.specialist!="shield":
		return amount*.20
	return amount

func fallen(e):
	if e.has("specialist"):
		if e==unit:
			if e.has("dive"):
				interrupts+=1
				g.opening.marker(e.n.position+Vector3.UP,"INTERCEPTED",Color("83ffce"))
				g.survival.add_meter(1,18.)
			unit=null
			suppressed=0.
		e.erase("dive")
		return
	if active() and unit.specialist=="medic" and e.k in ["rifleman","guard","runner"] and not e.has("captain"):
		corpse=e.k

func update(dt:float):
	# A dead gunner must never hold the next upgrade screen closed.
	suppressed=maxf(0.,suppressed-dt)
	if unit!=null and (not active() or unit not in g.mobs):
		unit.erase("dive")
		unit=null
	if not active() or g.boss or g.survival.approaching(): return
	var role=unit.specialist
	if diving():
		if g.clock-unit.dive<DIVE_TIME: return
		var e=unit
		e.erase("dive")
		unit=null
		g.blast(e.n.position,1.38)
		g.cue("boom")
		g.mobs.erase(e)
		e.n.queue_free()
		hits.drone=int(hits.get("drone",0))+1
		g.survival.damage(2,"drone",g.x)
		return
	if role=="medic":
		if shots==0 and unit.age>.94 and corpse!="" and g.mobs.size()<g.opening.ACTIVE_LIMIT:
			var e=g.enemy(corpse,unit.lane*.7,unit.n.position.z+.55)
			e.hp*=.72
			e.max=e.hp
			g.opening.marker(e.n.position+Vector3.UP,"REVIVED",Color(HUE.medic))
			shots+=1
			raised+=1
		return
	if suppressed>0.:
		if g.clock>=next_shot and unit.has("fire_x"):
			next_shot=g.clock+.28
			var x=unit.fire_x
			var p=Vector3(x*g.breadth,.3,.6)
			g.convoy.fire(g.survival.rifle_origin(unit),p,Color("ff7640"))
			g.cue("crossfire")
			if absf(x-g.x)<1.13:
				g.survival.frontline(x,1.25,[113.,76.],1.,"Gunner fire")
		return
	if not reserved() or g.clock<next_shot or g.medkit.active() or not g.convoy.alerts.is_empty(): return
	if role=="drone":
		unit.dive=g.clock
		unit.start_z=unit.n.position.z
		casts[role]=int(casts.get(role,0))+1
		g.cue("alarm")
		return
	var kind="mark" if role=="sniper" else "sweep"
	var title="TRACKING / WAIT" if role=="sniper" else "GUNNER / LEAVE LANE"
	var ttl=1.72 if role=="sniper" else 1.45
	g.survival.warn_role(kind,title,g.x,ttl,1.13,g.survival.rifle_origin(unit))
	var a=g.convoy.alerts.back()
	if g.stage>=4 and role=="gunner": g.survival.harbor_lock(a,true)
	a.specialist=role
	a.shooter=unit
	unit.rifle_aim_until=g.clock+ttl-a.flight
	casts[role]=int(casts.get(role,0))+1
	shots=1

func diving()->bool:
	return active() and unit.has("dive")

func jam_drone():
	if diving():
		var e=unit
		e.jammed=true
		g.hit(e,e.hp+1.,e.n.position+Vector3.UP*.65)

func track(a)->bool:
	var e=a.shooter
	if not a.released and not g.survival.rifle_living(e):
		interrupts+=1
		g.opening.marker(g.team[0].position+Vector3.UP,"INTERRUPTED",Color("94ffde"))
		return false
	if not a.released: a.source=g.survival.rifle_origin(e)
	if a.specialist=="sniper" and not a.get("locked",false):
		# Lead a moving squad from its visible lateral motion. After the
		# lock, the shot never follows a correction or reads player input.
		var lead=0. if g.stage==1 else g.bank*1.56
		a.x=clampf(g.x+lead,-2.3,2.3)
		if a.ttl<=(.93 if g.stage>=4 else (.81 if g.stage==1 else .66)):
			a.locked=true
			if g.stage<4: a.name="LOCKED / MOVE"
			g.cue("alarm")
	return true

func resolved(a,inside:bool):
	if inside: hits[a.specialist]=int(hits.get(a.specialist,0))+1
	var e=a.shooter
	if not g.survival.rifle_living(e): return
	if a.specialist=="gunner":
		suppressed=1.18
		e.fire_x=a.x
		next_shot=g.clock+.14
		g.survival.next_fire=maxf(g.survival.next_fire,g.clock+1.28)
		g.survival.next_rifle=maxf(g.survival.next_rifle,g.clock+1.28)

func paint():
	if not active(): return
	var role=unit.specialist
	var tint=Color(HUE[role])
	if diving():
		for sign_x in [-1.,1.]:
			var dx=sign_x*.85*g.breadth
			g.hud.draw_dashed_line(g.cam.unproject_position(Vector3(dx,.1,-7.)),g.cam.unproject_position(Vector3(dx,.1,4.)),Color("78ffee"),2.,9.,true)
	var p=g.cam.unproject_position(unit.n.position+Vector3.UP*1.85)
	if p.y<173.: return
	var x=clampf(p.x,41.,g.hud.size.x-41.)
	g.box(x,p.y-10.,74.,18.,g.navy,6)
	g.label_at(x,p.y-10.,TAG[role],11,tint)
	if role=="shield":
		var at=g.cam.unproject_position(unit.n.position+Vector3.UP*.65)
		g.hud.draw_arc(at,22.,.25,PI-.25,20,tint,3.,true)
	if role=="sniper" and not g.convoy.alerts.is_empty():
		var a=g.convoy.alerts[0]
		if a.get("specialist","")=="sniper":
			var end=g.cam.unproject_position(Vector3(a.x*g.breadth,1.,4.))
			g.hud.draw_dashed_line(p,end,Color("ff6969"),1.9,6.,true)
			g.hud.draw_arc(end,14.,0,TAU,22,Color("ff6969"),2.,true)
	if suppressed>0. and unit.has("fire_x"):
		for i in [-1.,1.]:
			var x0=(unit.fire_x+i*1.13)*g.breadth
			g.hud.draw_dashed_line(g.cam.unproject_position(Vector3(x0,.1,-6.)),g.cam.unproject_position(Vector3(x0,.1,4.)),Color("ff924c"),3.,8.,true)
