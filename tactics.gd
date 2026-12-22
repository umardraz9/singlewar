extends RefCounted
# The opening five missions own these picks for one run. No profile data.
const Art=preload("res://battle_art.gd")
const HEAD=preload("res://ui/Barlow-BlackItalic.ttf")
const FONT=preload("res://ui/Barlow-Bold.ttf")
const HUES=[Color("72f6c6"),Color("ffce62"),Color("66d9ff")]
const TITLES=["Iron Battalion","Overdrive","Air Dominion","Field Hospital","Core Hunter","Siege Battery"]
const PERKS=["+25% armor","30% faster fire","+3s air support","Rescue +2 allies","+60% core damage","2x barrage charge"]
const COPY=["Refit current and new troops","Speed up every squad volley","Also cut air cooldown by 3s","Up to two now and per Pulse","Boost fire on the exposed core","Start with a full tank barrage"]
const LOOT=["AP AMMO","ROCKETS","AIR DROP"]
var g
var live=false
var choosing=false
var pending=false
var picks=[]
var offers=0
var focus=0.
var ammo=0.
var rockets=0
var cache=0
var left_stock=0.
var gold_stock=0.
var focus_hits=0
var heals=0
var refits=0
var loot_taken=[0,0,0]
var mission=preload("res://specialists.gd").new()

func reset(game):
	g=game
	live=g.survival.live
	choosing=false
	pending=false
	picks=[]
	offers=0
	focus=0.
	ammo=0.
	rockets=0
	cache=0
	left_stock=0.
	gold_stock=0.
	focus_hits=0
	heals=0
	refits=0
	loot_taken=[0,0,0]
	mission.reset(g)

func has(id:int)->bool:
	return live and id in picks

func offer()->bool:
	if not live or picks.size()>=2 or g.boss or g.mode!="run": return false
	if g.wave!=(4 if picks.is_empty() else int(g.cfg.waves)-3): return false
	pending=true
	if not g.convoy.alerts.is_empty() or not g.defense.bursts.is_empty() or g.medkit.active() or mission.suppressed>0. or mission.diving(): return true
	choosing=true
	pending=false
	offers+=1
	g.steering_touch=-1
	g.drag=false
	g.actions.clear()
	g.cue("upgrade")
	return true

func choose(index:int)->bool:
	if not live or not choosing or g.mode!="run" or index<0 or index>2: return false
	var id=picks.size()*3+index
	picks.append(id)
	choosing=false
	g.actions.clear()
	var s=g.survival
	match id:
		0:
			for n in g.team: n.battle_armor+=s.ARMOR[n.battle_role]*.25
			s.tank_armor+=125.
		2:
			g.convoy.air_wait=maxf(0.,g.convoy.air_wait-3.)
			if g.convoy.air_time>0.: g.convoy.air_time+=3.
		3: revive()
		5: s.tank_power=100.
	g.convoy.message(TITLES[id].to_upper()+" ONLINE")
	g.cue("join")
	return true

func revive():
	var s=g.survival
	for j in 2:
		if s.fallen.is_empty() or g.team.size()>=32: break
		g.recruit(1,s.fallen.pop_front(),true)
		s.recovers+=1
	g.wounded=s.fallen.size()

func update(dt:float):
	ammo=maxf(0.,ammo-dt)
	focus=minf(1.,focus+dt/.72) if absf(g.x)<.85 else 0.
	mission.update(dt)
	if not g.boss: return
	left_stock-=dt
	gold_stock-=dt
	if left_stock<=0. and not g.lanes.resting():
		left_stock=5.4
		g.lanes.add(true,-13.)
	if gold_stock<=0. and (not g.second_front or not g.gates.any(func(a):return not a.blue and a.n.position.z< -5.)):
		gold_stock=9.4
		g.lanes.add(false,-14.)

func blue_kind(a)->String:
	if a.has("harbor_critical"): return ""
	if a.has("patrol") and not a.has("rescue"):return "PATROL"
	if a.has("rescue") or g.survival.isolated() or (g.second_front and g.team.size()<=5): return ""
	var full=g.team.size()>=32
	if not full and not a.get("supply",false): return ""
	var s=g.survival
	if s.leader_fraction()<.76 or g.team.any(func(n):return n.battle_hp<n.battle_max*.66): return "HEAL"
	if full or g.team.size()>=18: return "ARMOR"
	return ""

func supply(kind:String,p:Vector3):
	var s=g.survival
	if kind=="HEAL":
		heals+=1
		var hurt=g.team.duplicate()
		hurt.sort_custom(func(a,b):return a.battle_hp/a.battle_max<b.battle_hp/b.battle_max)
		for n in hurt.slice(0,4):
			s.restore_health(n,80. if n.battle_role==0 else 165.,0.)
	else:
		refits+=1
		for n in g.team: s.restore_health(n,0.,16.)
		s.repair(0.,45.,false)
		g.defense.guard_wait=maxf(0.,g.defense.guard_wait-.9)
		g.defense.charge(4.)
	s.add_meter(0,5.)
	g.opening.marker(p+Vector3.UP,"FIELD HEAL" if kind=="HEAL" else "ARMOR + GUARD",HUES[0])

func take_cache():
	match cache:
		0: ammo=7.
		1: rockets=4
		2: g.convoy.launch(true)
	loot_taken[cache]+=1
	g.convoy.message(["AP ROUNDS  /  7s","4 ROCKETS","AIR DROP  /  GUNSHIP"][cache])
	cache=(cache+1)%3

func lane(i:int)->String:
	if i==0:
		var nearest=null
		for a in g.gates:
			if a.blue and (nearest==null or a.n.position.z>nearest.n.position.z): nearest=a
		if nearest!=null:
			var kind=blue_kind(nearest)
			if kind!="": return kind
		elif g.boss: return "SUPPLY"
		return "RECRUIT"
	if i==1:
		if mission.diving(): return "INTERCEPT"
		if g.opening.core>0.: return "CORE x2"
		return "FOCUS +40%" if focus>=1. else "FOCUS"
	if g.survival.tank_down: return "REPAIR"
	if g.weapon<3: return "UPGRADE"
	return LOOT[cache]

func volley(target,p:Vector3)->float:
	var mult=1.
	if focus>=1.:
		mult=1.4
		focus_hits+=1
	if ammo>0.: mult*=1.45
	if rockets>0:
		rockets-=1
		g.convoy.fire(g.convoy.muzzle(0.),p,HUES[1])
		g.blast(p,.61)
		g.cue("missile")
		mult*=2.6
	if target==g.boss and g.opening.core>0. and has(4): mult*=1.6
	return mult

func text(x:float,y:float,t:String,size:int,col:Color,head=false,center=false):
	var font=HEAD if head else FONT
	var pos=x-font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5 if center else x
	g.hud.draw_string(font,Vector2(pos,y+size*.34),t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func icon(id:int,x:float,y:float,w:float):
	var tex=Art.KIT
	var region=Art.COMMANDER
	match id:
		0: tex=Art.ARMOR;region=Art.TANKS[2]
		1: region=Art.GUNS[1]
		2: tex=Art.ARMOR;region=Art.HELI
		3: region=Art.COMMANDER
		4: region=Art.GUNS[3]
		5: tex=Art.ARMOR;region=Art.TANKS[1]
	Art.icon(g.hud,tex,region,Vector2(x,y),w*minf(1.,region.size.aspect()))

func paint_choice():
	var h=g.hud.size.y
	var w=g.hud.size.x
	var x=w*.5
	var y=h*.5
	var desktop=w>=820.
	var span=minf(891.,w-28.) if desktop else minf(452.,w-26.)
	var ink=Color("07192d")
	g.hud.draw_rect(Rect2(0,0,w,h),Color("031022c9"))
	var step=picks.size()
	var top=y-(206. if desktop else 254.)
	g.box(x,top,188,26,Color("143150"),13)
	text(x,top,"WAVE %02d    /    UPGRADE %d OF 2"%[g.wave,step+1],12,HUES[2],false,true)
	text(x,top+46,"TACTICAL UPGRADE",39 if desktop else 33,Color.WHITE,true,true)
	text(x,top+81,"Choose one for the rest of this mission",16,Color("c6def4"),false,true)
	for i in 3:
		var id=i+step*3
		var tint=HUES[i]
		var cx=x+(i-1)*(span/3.) if desktop else x
		var cy=top+231. if desktop else top+170.+i*124.
		var width=span/3.-13. if desktop else span
		var height=249. if desktop else 112.
		var l=cx-width*.5
		var r=cx+width*.5
		g.box(cx,cy+5,width,height,ink,17)
		var rect=g.box(cx,cy,width,height,tint,17)
		g.box(cx,cy,width-3.,height-3.,Color("102740"),16)
		var ix=cx if desktop else l+48.
		var iy=cy-55. if desktop else cy
		var radius=49. if desktop else 35.
		g.hud.draw_circle(Vector2(ix,iy),radius,Color(tint,.10))
		g.hud.draw_arc(Vector2(ix,iy),radius,.4,5.65,40,Color(tint,.55),2.,true)
		icon(id,ix,iy,radius*1.79)
		var tx=cx if desktop else l+95.
		text(tx,cy+(19. if desktop else -26.),TITLES[id],24 if desktop else 21,Color.WHITE,true,desktop)
		text(tx,cy+(49. if desktop else 1.),PERKS[id],17,tint,false,desktop)
		text(tx,cy+(73. if desktop else 26.),COPY[id],13,Color("c6def4"),false,desktop)
		if desktop:
			g.box(cx,cy+103,width-24.,27,tint,8)
			text(cx,cy+103,"SELECT   ["+str(i+1)+"]",13,ink,false,true)
		else:
			g.box(r-23.,cy,25.,30.,tint,8)
			text(r-23.,cy,str(i+1),14,ink,false,true)
		g.actions.append({"rect":rect,"key":"tactic","index":i})
	text(x,top+(387. if desktop else 512.),"BATTLE PAUSED     /     TAP OR PRESS 1, 2, 3",12,Color("b5d4ea"),false,true)
