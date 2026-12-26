extends RefCounted
# Each column is a pair of sprites. IDs always refer to sheet order, not unlock order.
static var textures={}
static func sheet(id:int)->Texture2D:
	var group=floori(id/3.)
	if not textures.has(group):
		textures[group]=load("res://battle/elite_v%d.png"%(group+1))
	return textures[group]

const FRIENDS=["Arc Trooper","Lancer","Salvo","Beacon","Rampart","Hornet","Tempest","Mirage","Orbit"]
const ENEMIES=["Marshal","Welder","Reaper","Tracker","Bull","Mortar","Phantom","Anchor","Swarm"]
const JOIN=[9,16,28,6,14,22,32,38,45]
const ARRIVE=[5,13,24,8,17,26,34,42,47]
const CD=[8.,10.,14.,12.,14.,10.,12.,16.,18.]
const TIPS=["Hold a lane to chain lightning through four nearby targets.","Pierces five enemies in a line. Heavy armor stops the shot.","Three rockets blast up to six targets in a cluster.","Marks one enemy for 3s. Your squad deals 20% extra damage to it.","Blocks one incoming rifle volley every 14s.","A drone fires for 2s. It hunts mortars and medics first.","Sweeps across five targets over 1.2s.","A decoy draws away an aimed shot. Blasts still hit.","Pulls up to four light enemies into one lane."]
const COUNTERS=["Take down the flag before two guards arrive.","Destroy the welder before it patches the current plate.","Dodge the blade and fire during recovery.","Change lanes when the targeting lens lights up.","Fire from the side or dodge the shield bash.","Leave the marked spot before the shell lands.","The copy cannot shoot. Follow the dust under the real one.","Dodge the hammer. Attack during the long recovery.","Shoot the controller to disable all three drones."]
const CYAN=Color("68edff")
const GOLD=Color("ffbf54")
const PINK=Color("ff695a")
var g
var charged_at=0.
var lock_time=0.
var flashes=[]
var captain=null
var called=false
var stopped=false
var calls=0
var shots=0
var last_chain=0
var allies=[]
var enemies=[]
var turn=0
var reloads={}
var bursts=[]
var tagged=null
var tag_until=0.

func _init(game):
	g=game
	allies=pool(JOIN,0)
	enemies=pool(ARRIVE,1)
	# Decode the selected groups at deployment, never on the first shot.
	for id in allies+enemies: sheet(id)

func pool(levels:Array,side:int)->Array:
	if g.stage==4: return [0]
	var roll=RandomNumberGenerator.new()
	roll.seed=int(g.cfg.seed)*31+g.menu.clears[g.stage-1]*47+side*13
	var recent=[]
	var earlier=[]
	var result=[]
	var chapter=floori((g.stage-1)/10.)
	for id in levels.size():
		if levels[id]==g.stage: result.append(id)
		elif levels[id]<g.stage:
			if levels[id]>chapter*10: recent.append(id)
			else: earlier.append(id)
	var limit=1 if chapter==0 else chapter+1
	while result.size()<limit and not (recent.is_empty() and earlier.is_empty()):
		var options=recent if earlier.is_empty() or (not recent.is_empty() and roll.randf()<.6) else earlier
		result.append(options.pop_at(roll.randi_range(0,options.size()-1)))
	return result

static func region(id:int,side:int)->Rect2:
	var split=[501,506,512,512,512,509,512,512,512][id]
	return Rect2(512*(id%3),0 if side==0 else split,512,split if side==0 else 1024-split)

static func lesson(id:int,side:int)->Array:
	var level=(JOIN if side==0 else ARRIVE)[id]
	return [(FRIENDS if side==0 else ENEMIES)[id],(TIPS if side==0 else COUNTERS)[id],"Stage %02d   /   %s"%[level,("Recharge %ds"%int(CD[id])) if side==0 else "Boss escort"]]

func outfit(sprite:Sprite3D,id:int,side:int,height:float):
	sprite.texture=sheet(id)
	sprite.region_enabled=true
	sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.region_rect=region(id,side)
	sprite.pixel_size=height/512.
	sprite.offset=Vector2(0.,sprite.region_rect.size.y*.5-10.)

func enlist(n):
	var support=0
	var offense=0
	for soldier in g.team:
		if soldier.specialty<4: continue
		if soldier.specialty-4 in [3,4,7,8]: support+=1
		else: offense+=1
	for i in allies.size():
		var id=allies[turn%allies.size()]
		turn+=1
		if g.ops.has(4+id): continue
		if (support>=1 if id in [3,4,7,8] else offense>=2): continue
		n.specialty=4+id
		outfit(n.body,id,0,1.61)
		if not g.testing: n.fit_specialist(id)
		g.opening.marker(g.team[0].position+Vector3(1.28,1.36,0.),FRIENDS[id].to_upper(),CYAN)
		g.cue("upgrade")
		return

func ready(id:int)->bool:
	return g.clock>=(charged_at if id==0 else reloads.get(id,0.))

func consume(id:int):
	reloads[id]=g.clock+CD[id]
	if id==0: charged_at=reloads[id]

func intercept(role:String,event:Dictionary)->bool:
	if event.get("deflected",false): return true
	if g.defense.guard_left>0.: return false
	var id=7 if role=="mark" or event.has("lead_lock") else (4 if role in ["burst","rifle_fire"] else -1)
	if id<0 or not ready(id) or not g.ops.has(4+id): return false
	consume(id)
	if not event.is_empty(): event.deflected=true
	var p=g.team[0].position+Vector3.UP*1.16
	g.opening.marker(p,"DECOY" if id==7 else "BLOCK",CYAN)
	beam(p+Vector3(-.8,0.,0.),p+Vector3(.8,0.,0.),CYAN)
	g.cue("counter")
	return true

func incoming(e,damage):
	if e.get("elite",-1)>=0 and e.age<1.25 and g.second_front:
		damage*=.45+.55*smoothstep(.45,1.25,e.age)
	if e==tagged and g.clock<tag_until: damage*=1.2
	if e.get("recover",0.)>g.clock: damage*=1.45
	elif e.get("elite",-1)==4 and absf(g.x-e.lane)<1.: damage*=.43
	return damage

func beam(a:Vector3,b:Vector3,color:Color,arc=false):
	if not g.testing: flashes.append({"a":a,"b":b,"color":color,"arc":arc,"left":.27})

func strike(origin:Vector3,e,id:int):
	if e not in g.mobs or g.mode!="run": return
	var point=e.n.position+Vector3.UP*(1.9 if e==g.boss else .84)
	beam(origin,point,CYAN if id==0 else GOLD,id==0)
	if id==2: g.blast(point,.56)
	var power=3.4 if id==5 else (8. if id==6 else 9.)
	g.hit(e,26. if e==g.boss else power*g.cfg.health,point)

func fire(n,id:int,units:Array):
	var start=n.position+Vector3.UP*1.12
	var victims=[]
	var point=start
	var limit=[4,5,6,1,0,1,5,0,4][id]
	for j in limit:
		var best=null
		var distance=INF
		for e in units:
			if e in victims: continue
			if e==g.boss and (j>0 or id==8 or g.opening.core<=0.): continue
			if id==8 and (e.k not in ["rifleman","runner","crawler","hound"] or e.has("escort_role") or e.has("specialist") or e.has("van_role")): continue
			var p=e.n.position
			var lane=p.x/g.breadth
			if j==0 and id not in [3,5] and absf(lane-g.x)>1.15: continue
			if id==1 and absf(lane-g.x)>.72: continue
			var d=Vector2((p.x-point.x)/g.breadth,p.z-point.z).length()
			if j>0 and id in [0,2,8] and d>3.25: continue
			if id==5 and (e.get("elite",-1)==5 or e.get("survival_role","")=="medic" or e.get("specialist","") in ["mortar","medic","healer"]): d-=30.
			if id==3 and (e.has("elite") or e.has("spec") or e==g.boss): d-=25.
			if d<distance:
				best=e
				distance=d
		if best==null: break
		victims.append(best)
		if j==0 or id==0: point=best.n.position
		if best==g.boss or (id==1 and best.k in ["tank","guard","ram"]): break
	if victims.is_empty(): return
	var first=victims[0]
	if victims.size()==1 and first!=g.boss and id in [0,2,6,8]: return
	consume(id)
	if not g.testing:
		start=n.muzzle_point(g)
		n.shot_time=g.clock
	match id:
		3:
			tagged=first
			tag_until=g.clock+3.
			beam(start,point+Vector3.UP,CYAN)
		8:
			for e in victims:
				beam(e.n.position+Vector3.UP,point+Vector3.UP,CYAN,true)
				e.lane=point.x/g.breadth
				e.merge_from_bay=true
			g.cue("arc")
		2,5,6:
			var count=5 if id==5 else (3 if id==2 else victims.size())
			for i in count:
				bursts.append({"at":g.clock+i*(.5 if id==5 else (.16 if id==2 else .3)),"unit":n,"id":id,"targets":victims,"index":i})
		_:
			if id==0:
				shots+=1
				last_chain=victims.size()
			g.cue("arc" if id==0 else "rifle")
			for e in victims:
				strike(start,e,id)
				if g.mode!="run": return
				start=e.n.position+Vector3.UP*.84

func volley():
	for b in bursts.duplicate():
		if b.at>g.clock: continue
		bursts.erase(b)
		if not is_instance_valid(b.unit) or b.unit not in g.team: continue
		var start=b.unit.position+Vector3.UP*1.18
		if not g.testing and b.id!=5:
			start=b.unit.muzzle_point(g)
			b.unit.shot_time=g.clock
		if b.id==5: start+=Vector3(.55,.95,-.55)
		var targets=b.targets
		if b.id==2:
			# Three rocket paths. Each target takes one blast even when clustered.
			start.x+=(b.index-1)*.32
			if b.index>=targets.size() and targets[0] in g.mobs: beam(start,targets[0].n.position+Vector3.UP,GOLD)
			for i in range(b.index,targets.size(),3):
				strike(start,targets[i],2)
				if g.mode!="run": return
		else:
			strike(start,targets[0 if b.id==5 else b.index],b.id)
		if g.mode!="run": return
		g.cue("missile" if b.id==2 else "rotary")

func deploy(e,slot=0):
	if slot>=enemies.size(): return
	var id=enemies[slot]
	e.elite=id
	e.rifle_ready=g.clock+.35
	e.hp=54. if g.stage<=5 else 225.+g.stage*4.5
	e.max=e.hp
	e.recover=0.
	e.action_end=0.
	e.channel=0.
	e.channel_max=0.
	e.plate=g.opening.phase
	if id in [0,1]:
		e.channel_max=3.45 if id==0 else 2.
		e.channel=g.clock+e.channel_max
		e.rifle_ready=INF
	if id==0:
		captain=e
		e.marshal=true
		e.call_at=e.channel
		if g.stage<=5:
			e.escort_side=-1.
			e.lane=-2.22
			e.n.position.x=e.lane*g.breadth
	outfit(e.actor,id,1,1.65)
	if id==6:
		e.copy=e.actor.duplicate()
		e.n.add_child(e.copy)
		e.copy.modulate=Color(.85,.92,1.,.79)
	g.convoy.message(ENEMIES[id].to_upper()+"  /  "+("LEFT" if e.escort_side<0. else "RIGHT"))

func interrupt(e):
	if not e.has("elite"): return
	if e.elite==0:
		captain=null
		if not called: stopped=true
	if e.channel>0.:
		g.opening.marker(e.n.position+Vector3.UP*2.,"CALL STOPPED" if e.elite==0 else "REPAIR STOPPED",CYAN)

func channel(e):
	if e.channel<=0. or g.clock<e.channel: return
	e.channel=0.
	var guard=g.encounter
	if e.elite==1:
		if guard.guard<=0. or e.plate!=g.opening.phase: return
		var restored=minf(guard.guard_max*.15,guard.guard_max-guard.guard)
		if restored<=0.: return
		guard.guard+=restored
		beam(muzzle(e),g.boss.n.position+Vector3.UP*1.6,GOLD,true)
		g.opening.marker(g.boss.n.position+Vector3.UP*2.,"PLATE +%d"%roundi(restored),GOLD)
	elif not called and not (g.opening.phase==3 and g.opening.core>0.):
		called=true
		calls+=1
		for side in [-1.,1.]:
			var unit=g.enemy("guard",side*1.68,-11.8)
			unit.hp=17.+g.stage*.34
			unit.max=unit.hp
			unit.reinforcement=true
		g.convoy.message("MARSHAL  /  GUARDS INBOUND")
		g.cue("alarm")

func muzzle(e)->Vector3:
	return e.n.position+Vector3.UP*e.n.scale.y*1.08

func cast(e)->bool:
	var id=e.elite
	if id<2: return false
	var role=["","","sweep","mark","sweep","rocket","mark","siege","drone"][id]
	var duration=[0.,0.,1.45,1.42,1.55,1.6,1.48,1.8,1.64][id]
	var label=["","","BLADE DASH","TRACKER","SHIELD BASH","MORTAR","PHANTOM","HAMMER","DRONE WAVE"][id]
	g.survival.warn_role(role,label,g.x,duration,1.21 if id in [5,7] else 1.04,muzzle(e))
	var a=g.convoy.alerts.back()
	a.elite_id=id
	a.escort_origin=true
	a.escort_actor=e
	a.from_unit=true
	if role=="mark": a.name=label+(" CMD" if a.lead_lock else " SQUAD")
	e.rifle_ready=g.clock+6.6
	e.action_end=g.clock+duration
	e.windup=duration
	e.aim_lane=g.x
	return true

func landed(a,inside):
	var e=a.escort_actor
	if e not in g.mobs: return
	if e.elite in [2,4,7]:
		e.recover=g.clock+(.45 if inside else 1.5)
		if not inside: g.opening.marker(muzzle(e),"EXPOSED",GOLD)

func animate(e):
	var actor=e.actor
	actor.rotation.z+=.006*sin(e.age*3.)
	var elapsed=g.clock-e.get("rifle_released_at",-10.)
	if elapsed>=0. and elapsed<.22:
		actor.position.z-=.18*exp(-elapsed*14.)
	if e.elite in [3,5,6,8] and e.action_end>g.clock:
		var crouch=sin(PI*(e.action_end-g.clock)/e.windup)
		actor.position.y-=.09*crouch
		actor.rotation.z-=.085*crouch*e.escort_side
	if e.channel>0. or e.action_end>g.clock:
		actor.modulate+=Color(.36,.12,.02,0)*absf(sin(g.clock*9.))
	if e.elite==6:
		e.copy.position=actor.position+Vector3(-e.n.position.x*2./e.n.scale.x,.08,0.)
		e.copy.flip_h=not actor.flip_h
	if e.elite not in [2,4,7]: return
	if e.action_end<=0.: return
	# Keep the same contact instant. Retrace the stroke with zero velocity
	# at both ends, even when the contact frame falls between two ticks.
	var age=g.clock-e.action_end
	if age>=.44: return
	var u=clampf(1.+age/e.windup,0.,1.)
	var back=smoothstep(0.,.44,age)
	var push=smoothstep(.60,1.,u)*(1.-back)
	var brace=sin(PI*u)
	actor.rotation.z+=e.escort_side*(.105*brace+.083*push)
	actor.position.y-=.048*push
	if e.elite==7:
		actor.position.y+=.088*brace
	else:
		var path=Vector3(e.aim_lane*g.breadth-e.n.position.x,0.,-e.n.position.z-.9)
		actor.position+=path*push/e.n.scale.y
		actor.position.x+=.031*sin(push*TAU*1.5)*push

func tick(dt:float):
	if g.boss:
		for e in g.encounter.live_escorts():
			if e.has("elite"): channel(e)
	for flash in flashes.duplicate():
		flash.left-=dt
		if flash.left<=0.: flashes.erase(flash)
	if tagged!=null and (tag_until<=g.clock or tagged not in g.mobs): tagged=null
	lock_time=lock_time+dt if absf(g.x-g.target)<=.26 else 0.
	for n in g.team:
		var id=n.specialty-4
		if id<0 or id in [4,7] or not ready(id): continue
		if lock_time<.4 and id not in [3,5]: continue
		fire(n,id,g.mobs.filter(func(e):return g.targetable(e)))
		if g.mode!="run": return
	volley()

func show_special(a):
	var id=a.elite_id
	var e=a.escort_actor
	var u=clampf(1.-a.ttl/a.duration,0.,1.)
	var flight=clampf(1.-a.ttl/a.flight,0.,1.)
	var finish=Vector3(a.x*g.breadth,.14,2.24)
	if id==8:
		# Steer three independent drones toward one shared impact, with one warning.
		for i in range(-1,2):
			var p=a.source.lerp(finish,flight)
			p.y+=(1.-flight)*(1.85+.14*sin(g.clock*11.+i*3.)+.45*abs(i))
			p.x+=i*(1.08+.15*sin(5.*u))*(1.-flight*.8)
			var v=g.cam.unproject_position(p)
			var r=3.+2.*flight
			var normal=Vector2.RIGHT.rotated(.18*sin(8.*u+i*2.))
			for side in [-1.,1.]:
				var wing=v+normal*side*r*1.35
				g.hud.draw_line(wing-normal*r,wing+normal*r,Color("111c2b"),3.,true)
				g.hud.draw_circle(wing,1.6,GOLD)
			g.hud.draw_circle(v,r+1.,Color("391821"))
			g.hud.draw_circle(v,r*.7,GOLD)
			g.hud.draw_circle(v,r*.32,Color.WHITE)
		return
	if id==7 and a.released:
		var contact=a.source.lerp(finish,flight)
		contact.y=.15
		var v=g.cam.unproject_position(contact)
		var ring=PackedVector2Array()
		for k in 21:
			ring.append(v+Vector2.from_angle(TAU*k/20.)*Vector2(1.,.32)*(12.+22.*flight))
		g.hud.draw_polyline(ring,Color("482b20"),5.,true)
		g.hud.draw_polyline(ring,GOLD,2.4,true)
		return
	if e not in g.mobs: return
	var center=g.cam.unproject_position(e.actor.global_position+Vector3.UP*e.n.scale.y)
	if id in [3,6] and not a.released:
		var light=center+Vector2(0.,-5.)
		g.hud.draw_circle(light,6.+3.*sin(u*23.),Color(PINK,.35))
		g.hud.draw_line(light-Vector2(10.,0.),light+Vector2(10.,0.),PINK,1.6,true)
		g.hud.draw_circle(light,2.4,Color.WHITE)
	elif id in [2,4] and u>.58:
		var r=9.+u*17.
		for side in [-1.,1.]:
			var tip=center+Vector2(side*r,r*.42)
			g.hud.draw_line(tip,tip+Vector2(-side*4.,-r),Color(PINK,.48),4.,true)
			g.hud.draw_line(tip,tip+Vector2(-side*4.,-r),GOLD,1.5,true)

func paint():
	if g.boss:
		for e in g.encounter.live_escorts():
			if not e.has("elite"): continue
			var pos=g.cam.unproject_position(e.n.position+Vector3.UP*e.n.scale.y*1.78)
			if e.channel>0.:
				var fraction=clampf((e.channel-g.clock)/e.channel_max,0.,1.)
				g.box(pos.x,pos.y,61.,8.,Color("291625"),4)
				if fraction>.01: g.box(pos.x-28.+28.*fraction,pos.y,56.*fraction,4.,GOLD,2)
			if e.elite==6:
				var foot=g.cam.unproject_position(e.n.position)
				for j in 5:
					var t=fposmod(e.age*2.+j*.2,1.)
					g.hud.draw_circle(foot+Vector2(sin(j*4.)*14.*t,-11.*t),2.+3.*t,Color(GOLD,.8-t*.8))
	if tagged!=null and tagged in g.mobs:
		var target=g.cam.unproject_position(tagged.n.position+Vector3.UP*tagged.n.scale.y)
		g.hud.draw_arc(target,14.,0.,TAU,24,CYAN,2.,true)
	for n in g.team:
		if n.specialty<4: continue
		if n.specialty==9 and reloads.get(5,0.)-g.clock>7.95:
			var p=g.cam.unproject_position(n.position+Vector3(.55,2.13,-.55))
			g.hud.draw_line(p-Vector2(8,0),p+Vector2(8,0),Color("0d3442"),5.)
			g.hud.draw_circle(p,3.,CYAN)
		if ready(n.specialty-4):
			var p=g.cam.unproject_position(n.muzzle_point(g))
			g.hud.draw_circle(p,4.+sin(g.clock*7.),Color(CYAN,.58))
	for flash in flashes:
		var a=g.cam.unproject_position(flash.a)
		var b=g.cam.unproject_position(flash.b)
		var path=PackedVector2Array([a])
		if flash.arc:
			for i in range(1,9):
				path.append(a.lerp(b,i/9.)+(b-a).normalized().orthogonal()*sin(i*15.3+flash.left*48.)*5.)
		path.append(b)
		var alpha=flash.left/.27
		g.hud.draw_polyline(path,Color(flash.color,alpha*.58),6.,true)
		g.hud.draw_polyline(path,Color("eaffff",alpha),2.,true)
		g.hud.draw_circle(b,6.*alpha,Color(flash.color,alpha))
