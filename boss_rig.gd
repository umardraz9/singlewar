extends RefCounted
# Separate units of durability on the two sockets. Boss hull thresholds,
# escorts, armor and core windows still belong to boss_guard.gd.
const LOADOUT=[[3,3],[4,4],[5,5],[6,6],[7,3]]
const LOCK_TIME=4.
const HEIGHT=[.81,.59,.57,.75,.81]
const WIDTH=[.37,.395,.395,.39,.37]
var g
var hp=[]
var max_hp=1.
var destroyed=0
var selected=-1
var lock_until=0.
var broken_at=[-10.,-10.]
var flash=[-10.,-10.]
var chain=[]
var due=0.
var signature_count=0
var fired=[]
var partial=0

func reset(game):
	g=game
	hp=[]
	destroyed=0
	selected=-1
	lock_until=0.
	broken_at=[-10.,-10.]
	flash=[-10.,-10.]
	chain=[]
	due=0.
	signature_count=0
	fired=[]
	partial=0

func mount():
	if not g.opening.live: return
	max_hp=150.+g.boss_profile*30.
	if g.second_front:max_hp=152.+5.*(g.combat_tier-6)+28.*g.late
	hp=[max_hp,max_hp]

func intact(slot:int)->bool:
	return slot>=0 and slot<hp.size() and hp[slot]>0.

func socket(slot:int)->Vector3:
	var b=g.boss
	var a=b.actor
	var size=a.region_rect.size*a.pixel_size*b.n.scale.x
	var x=size.x*WIDTH[g.boss_profile-1]*(-1 if slot==0 else 1)
	var y=size.y*HEIGHT[g.boss_profile-1]
	return a.global_position+g.cam.global_basis.x*x+g.cam.global_basis.y*y

func select(slot:int):
	if not intact(slot): return
	selected=slot
	lock_until=g.clock+LOCK_TIME
	g.cue("counter")

func update_lock(dt):
	if selected<0: return
	if g.opening.core>0. or g.encounter.dive>=.7: lock_until+=dt
	if g.clock>=lock_until: selected=-1

func target()->int:
	if not g.boss or g.opening.core>0.: return -1
	if lock_until>g.clock and intact(selected): return selected
	if absf(g.x)<1.52: return -1
	var side=0 if g.x<0. else 1
	return side if intact(side) else -1

func strike(amount:float)->float:
	var i=target()
	if i<0: return amount
	var focused=lock_until>g.clock and selected==i
	hp[i]=maxf(0.,hp[i]-minf(amount,22.)*(.70 if focused else .40))
	flash[i]=g.clock
	if hp[i]<=0.:
		destroyed+=1
		broken_at[i]=g.clock
		var p=socket(i)
		g.blast(p,1.18)
		g.cue("boom")
		g.opening.shake=.18
		g.encounter.chip(46.,"weapon")
		g.convoy.message("WEAPON DESTROYED")
		if selected==i:
			selected=-1
			lock_until=0.
		# Shots already in flight remain dangerous. A broken launcher
		# cannot start a new shot or finish an unreleased windup.
		for a in g.convoy.alerts.duplicate():
			if a.get("pod",-1)==i and not a.released:
				g.convoy.alerts.erase(a)
				partial+=1
		chain=chain.filter(func(a):return a.pod!=i)
	return amount*.86

func send(slot:int,lane:float,ttl:float,power:int,title:String):
	var c=g.convoy
	c.warn(lane,ttl,power,1.09,title,socket(slot),g.boss.k,0 if c.alerts.is_empty() else 1)
	var a=c.alerts.back()
	a.pod=slot
	a.attachment=LOADOUT[g.boss_profile-1][slot]
	a.first_barrel=c.alerts.size()==1
	a.side=-1 if slot==0 else 1
	fired.append(title)

func queue(slot:int,x:float,time:float,cost:int,label:String):
	chain.append({"pod":slot,"lane":x,"time":time,"cost":cost,"label":label})

func continue_attack()->bool:
	if chain.is_empty(): return false
	if g.opening.core>0. or g.encounter.close_window():
		chain.clear()
		return false
	if not g.convoy.alerts.is_empty(): return true
	if g.clock<due: return true
	var a=chain.pop_front()
	if not intact(a.pod): return false
	g.convoy.specials+=1
	g.convoy.attack_time=0.
	send(a.pod,a.lane,a.time,a.cost,a.label)
	due=g.clock+a.time+.18
	return true

func signature(pattern:int,phase:int)->bool:
	if hp.is_empty() or destroyed>=2 or g.opening.core>0.: return false
	if phase==3: return false
	if pattern%2==0: return false
	var i=signature_count%2
	if not intact(i): i=1-i
	var x=g.x
	var outer=-2.28 if i==0 else 2.28
	var both=destroyed==0
	signature_count+=1
	match g.boss_profile:
		1:
			# Single locked missile, followed by a slower second launcher.
			send(i,x,1.75,2,"MISSILE LOCK")
			if both: queue(1-i,0. if absf(x)>1.1 else -outer,1.58,2,"SECOND MISSILE")
		2:
			send(i,x,1.52,3,"FAULT LINE")
			queue(i,x,1.38,2,"AFTERSHOCK")
		3:
			var exit=1-i
			send(i,outer,1.64,3,"PRISM  /  "+("LEFT SAFE" if exit==0 else "RIGHT SAFE"))
			if both: send(1-i,0.,1.64,3,"PRISM")
		4:
			send(i,-2.28 if i==0 else 2.28,1.60,3,"MORTARS  /  CENTER")
			if both: send(1-i,-outer,1.60,3,"MORTARS")
			queue(i,0.,1.49,4,"CENTER SHELL")
		5:
			if i==0:
				send(i,x,1.45,3,"CHAIN GUN")
				queue(i,0. if absf(x)>1.1 else outer,1.38,3,"STRAFE")
				if both: queue(1-i,-outer,1.46,3,"ROCKET FINISH")
			else:
				send(i,x,1.50,4,"SIEGE ROCKET")
				if both: queue(1-i,0.,1.43,3,"COVER FIRE")
	due=g.clock+g.convoy.alerts[0].duration+.16
	return true

func paint(ui):
	if not g.boss or hp.is_empty() or g.encounter.dive>=.7: return
	for i in 2:
		var p=g.cam.unproject_position(socket(i))
		var a=g.boss.actor
		var w=a.region_rect.size.x*a.pixel_size*g.boss.n.scale.x
		var size=clampf(p.distance_to(g.cam.unproject_position(socket(i)+g.cam.global_basis.x*w))*.32,31.,74.)
		var broken=not intact(i)
		var winding=g.convoy.alerts.any(func(at):return at.get("pod",-1)==i and not at.released)
		var aimed=target()==i
		var hue=Color("ff7549") if winding else (Color("80fff2") if aimed else Color("ffce68"))
		if broken:
			ui.sprite(8,p,size*.78)
			var t=g.clock-broken_at[i]
			if t<2.:
				for j in 4:
					var age=fmod(t+.19*j,.84)
					g.hud.draw_circle(p+Vector2(sin(age*5.+i)*6.,-age*39.),4.+age*9.,Color("2c2332",.35*(1.-age)))
			continue
		g.hud.draw_circle(p,size*.42,Color("0a1325bd"))
		ui.sprite(LOADOUT[g.boss_profile-1][i],p,size)
		if g.clock-flash[i]<.064: g.hud.draw_circle(p,size*.36,Color("fff0bd66"))
		var r=size*.55
		if selected==i and lock_until>g.clock:
			var left=clampf((lock_until-g.clock)/LOCK_TIME,0.,1.)
			g.hud.draw_arc(p,r-3.,-PI*.5,-PI*.5+TAU*left,48,ui.MINT,2.,true)
		if winding or aimed:
			for j in 4:
				var start=j*PI*.5+.23
				g.hud.draw_arc(p,r,start,start+1.08,10,hue,2.,true)
		if not winding and g.convoy.alerts.any(func(at):return at.get("pod",-1)==i and at.released and at.duration-at.ttl<.91):
			g.hud.draw_circle(p,r*.47,Color(hue,.48))
			g.hud.draw_circle(p,r*.23,Color("fff6ca"))
		var span=size*.77
		var v=p-Vector2(0,r+3.)
		var frac=hp[i]/max_hp
		g.box(v.x,v.y,span+4,6,Color("0b1324"),3)
		g.box(v.x-span*(1.-frac)*.5,v.y,span*frac,3,hue,1)
		var reach=maxf(22.,r)
		g.actions.append({"key":"pod","index":i,"rect":Rect2(p-Vector2.ONE*reach,Vector2.ONE*reach*2.)})

