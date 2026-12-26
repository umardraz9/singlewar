extends RefCounted
# Shared art and combat rules for the four fronts after Sunbreak.
static var SHEET:Texture2D:
	get:
		if SHEET==null: SHEET=load("res://battle/relay.png")
		return SHEET
const NAMES=["Bastion","Vesper","Glacier","Cinder"]
const ALLIES=["Breacher","Hacker","Torch","Aegis"]
const ENEMIES=["Bulwark","Jammer","Frost gunner","Bomber"]
const REGIONS=[
	Rect2(0,29,312,266),Rect2(316,1,294,302),Rect2(628,5,311,295),Rect2(943,9,309,288),
	Rect2(4,318,307,299),Rect2(316,317,308,300),Rect2(629,302,309,322),Rect2(946,298,307,323),
	Rect2(31,638,277,298),Rect2(331,621,265,315),Rect2(655,627,267,309),Rect2(991,626,233,310),
	Rect2(19,945,287,308),Rect2(346,941,221,312),Rect2(661,945,277,308),Rect2(944,945,305,308)]
var g
var front=-1
var chief=-1
var jam=0.
var frost=0.
var barrier=0.
var casts=0
var recruits=0

func reset(owner):
	g=owner
	front=int(g.cfg.get("specialist",-1))
	chief=NAMES.find(g.cfg.get("villain",""))
	jam=0.
	frost=0.
	barrier=0.
	casts=0
	recruits=0

static func portrait(m,cfg,pos,span):
	var id=NAMES.find(cfg.get("villain",""))
	if id>=0: m.artwork(SHEET,REGIONS[id*2],pos,span)
	else: m.artwork(m.Art.sheet(cfg.boss),m.Art.HOSTILES[cfg.boss],pos,span)

static func apply(sprite,id,span):
	var rect=REGIONS[id]
	sprite.texture=SHEET
	sprite.region_rect=rect
	sprite.pixel_size=span/maxf(rect.size.x,rect.size.y)
	sprite.offset=Vector2(0,rect.size.y*.5)

func enlist(n):
	if front<0 or n.battle_role<3: return
	if recruits%4==0:
		n.specialty=posmod(front-int(recruits/4),front+1)
		apply(n.body,12+n.specialty,1.50)
	recruits+=1

func has(which):
	for n in g.team:
		if n.specialty==which: return true
	return false

func wave(index):
	if front<0:return
	for i in (2 if index%2 or g.stage%10==0 else 1):
		var type=front if i==0 else (index%(front+1))
		var lane=(1.87 if (index+i)%2 else -1.87)
		var unit=g.enemy("guard",lane,-9.3-i*1.8,0)
		unit.spec=type
		unit.hp*=2.6
		unit.max=unit.hp
		unit.speed*=1.19
		unit.cast_at=.56+.54*i
		apply(unit.actor,8+type,1.58)

func mount(e):
	if chief<0:return
	# Compensate for slower base archetypes and the allied damage bonuses.
	e.hp*=[1.38,1.,1.75,1.10][chief]*(1.18+.095*front+(.35 if g.stage%10==0 else 0.))
	e.max=e.hp
	e.speed*=1.32
	apply(e.actor,chief*2,1.52)

func update(dt):
	jam=maxf(0.,jam-dt)
	frost=maxf(0.,frost-dt)
	barrier=maxf(0.,barrier-dt)

func activate(e):
	if not e.has("spec") or e.age<e.cast_at or g.boss or not g.convoy.alerts.is_empty():return
	e.cast_at=e.age+3.6
	var type=e.spec
	if type==0:return
	var kind=["atlas","warden","drill","titan"][type]
	warning(g.x,1.32,2 if type!=3 else 4,ENEMIES[type].to_upper(),e.actor.global_position+Vector3.UP*.6,kind,0,type)
	casts+=1

func warning(lane,delay,cost,label,source,kind,side,type):
	g.convoy.warn(lane,delay,cost,1.04,label,source,kind,side)
	var a=g.convoy.alerts.back()
	a.payload=type
	a.from_unit=not g.boss

func pattern():
	var c=g.convoy
	var e=g.boss
	var source=e.n.position+Vector3.UP*2.15
	var n=c.specials
	var safe=1
	var hard=e.hp<e.max*.45
	var delay=1.44-.045*front-(.1 if hard else 0.)
	var cost=3+int(hard)+int(g.stage%10==0)
	var label=["QUAKE","STATIC FIELD","ICE FRACTURE","INFERNO"][chief]
	if chief==0: safe=1 if n%2==1 else (0 if g.x>=0 else 2)
	if chief==1: safe=2 if n%2 else 0
	if chief==2: safe=0 if g.x>=0. else 2
	if chief==3: safe=1 if n%2==0 else (2 if g.x<=0. else 0)
	if n%3==0 and not hard:
		warning(g.x,delay,cost+1,label,source,e.k,0,chief)
	else:
		for i in 3:
			if i!=safe:warning((i-1)*2.26,delay,cost,label+" / SAFE "+["LEFT","CENTER","RIGHT"][safe],source,e.k,-1 if i<safe else 1,chief)
	if chief==3 and hard and g.mobs.size()<5: # final reinforcements
		var unit=g.enemy("runner",[-2.,2.][n%2],-8.)
		unit.hp*=3.
		unit.max=unit.hp
	casts+=1

func impact(type,cost):
	match type:
		1:
			jam=1. if has(1) else 3.8
			g.convoy.air_wait=maxf(g.convoy.air_wait,jam)
			g.convoy.message("RADIO JAMMED")
		2:
			frost=.65 if has(2) else 2.8
			g.convoy.message("FROZEN GUNS")
		3:
			if barrier<=0. and has(3):
				barrier=5.
				g.convoy.message("AEGIS / BLAST BLOCKED")
				return maxi(0,cost-3)
	return cost

func incoming(e,amount):
	var type=chief if e==g.boss else e.get("spec",-1)
	if type==0:
		if has(0):return amount*1.28
		if absf(g.x-e.n.position.x/g.breadth)<1.38:return amount*.43
	if type==2 and has(2):return amount*1.32
	return amount

func pose(e,t):
	var frame=1 if t>=.15 and t<.9 else 0
	apply(e.actor,chief*2+frame,1.58)
	e.actor.rotation.z=.053*sin(e.age*3.) if chief==1 else .0
	if chief==1:e.actor.position.y+=.41+.32*sin(e.age*3.)
	if frame==1:e.actor.modulate+=Color(.23,.11,.06,0)
