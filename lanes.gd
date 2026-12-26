extends RefCounted
const Art=preload("res://battle_art.gd")
const SIDE=2.78
const THRESHOLD=1.56
const STOP=2.24
# Stage 1-5 only: move blue pickups inward without changing lane controls.
const OPENING_BLUE_INSET=.24
const OPENING_BLUE_PITCH=2.88
const OPENING_GOLD_INSET=.18
var blue_serial=0
var bundles=0
var patrols=0
var gold_serial=0
var g
var sentinel
var banner
var crates=0
var singles=0
var heals=0
var next_heal=0.
var shot_delay=0.
var flash=0.
var supply_at=0.
var rescue_at=0.
var harbor_rng=RandomNumberGenerator.new()
var harbor_relief_at=0.
var harbor_card_plate:ImageTexture
var harbor_group_bag:Array[int]=[]
var harbor_previous=0

func reset(game):
	g=game
	if sentinel: sentinel.queue_free()
	sentinel=Node3D.new()
	g.add_child(sentinel)
	sentinel.position=Vector3(0,0,-15.)
	banner=Art.card(sentinel,Art.sheet(g.cfg.boss),Art.HOSTILES[g.cfg.boss],1.)
	if g.ops.chief>=0:g.ops.apply(banner,g.ops.chief*2,1.)
	Art.shadow(sentinel,g.sunscar.shadow_material,1.18,.48)
	crates=0
	singles=0
	heals=0
	next_heal=0.
	shot_delay=0.
	flash=0.
	blue_serial=0
	rescue_at=0.
	bundles=0
	patrols=0
	gold_serial=0
	if g.terrain==4:
		harbor_rng.seed=int(g.cfg.seed)+42071
		if not g.testing: harbor_rng.randomize()
		harbor_group_bag.clear()
		harbor_previous=0
		harbor_relief_at=7.
		var z=-1.06
		for i in 4:
			add(true,z)
			z-=blue_pitch()
	else:
		for i in 6: add(true,(-1.06 if g.opening.live else .47)-blue_pitch()*i)
	if g.opening.live:
		add(false,-6.15)
		supply_at=4.8
	else:
		add(false,-1.98)
		add(false,-14.02)
	layout()

func shuffle_harbor(bag:Array[int]):
	for i in range(bag.size()-1,0,-1):
		var j=harbor_rng.randi_range(0,i)
		var a=bag[i]
		bag[i]=bag[j]
		bag[j]=a

func next_harbor_group()->int:
	if blue_serial<=4: return 1
	if harbor_group_bag.is_empty():
		var big=3 if harbor_rng.randf()<.76 else 4
		harbor_group_bag.assign([1,1,1,1,1,1,1,1,1,1,1,1,1,2,2,big])
		shuffle_harbor(harbor_group_bag)
	if harbor_previous>1 and harbor_group_bag.back()>1:
		for i in harbor_group_bag.size()-1:
			if harbor_group_bag[i]==1:
				var previous=harbor_group_bag.back()
				harbor_group_bag[harbor_group_bag.size()-1]=harbor_group_bag[i]
				harbor_group_bag[i]=previous
				break
	harbor_previous=harbor_group_bag.pop_back()
	return harbor_previous

func blue_pitch()->float:
	if g.terrain==4: return harbor_rng.randf_range(3.90,6.15)
	return OPENING_BLUE_PITCH if g.opening.live else 3.16

func blue_entry()->float:
	return -THRESHOLD+(OPENING_BLUE_INSET if g.opening.live else 0.)

func gold_entry()->float:
	return THRESHOLD-(OPENING_GOLD_INSET if g.opening.live else 0.)

func add(blue,z):
	var n=Node3D.new()
	g.add_child(n)
	n.position.z=z
	var sprite=Art.card(n,Art.REWARDS,Art.BLUE if blue else (Rect2(741,350,995,449) if g.opening.live else Art.GOLD),1.)
	Art.shadow(n,g.sunscar.shadow_material,1.25,.69)
	var a={"n":n,"sprite":sprite,"blue":blue,"hits":0,"goal":6+floori((g.stage-1)/25.)}
	if not blue and g.second_front:
		gold_serial+=1
		a.goal=mini(12,6+g.weapon*2)
		a.refit=gold_serial==3 or (gold_serial%4==3 and g.weapon==3)
	if blue and g.opening.live:
		blue_serial+=1
		if g.stage==8 and blue_serial%6==2 and not g.boss:a.patrol=true
		if g.second_front and blue_serial%5==3:a.pair=true
		a.supply=blue_serial%4==0 or g.boss!=null
		if g.terrain==4:
			a.harbor_amount=next_harbor_group()
			if a.harbor_amount>1:
				a.supply=false
				a.bundle=true
				sprite.hide()
		elif blue_serial==1 or blue_serial%9==5:
			a.bundle=true
			sprite.hide()
	g.gates.append(a)

func resting()->bool:
	return g.second_front and g.survival.lane==0 and g.survival.dwell>5.5

func send_rescue():
	# A single group can be picked up from either side, even in a boss fight.
	if g.gates.any(func(a):return a.has("rescue")): return
	rescue_at=g.clock+4.4
	for side in [-1,1]:
		if resting() and side<0:continue
		add(true,-4.1)
		var a=g.gates.back()
		a.rescue=side
		a.bundle=true
		a.sprite.hide()
	layout()

func layout():
	for a in g.gates:
		a.n.position.x=((-SIDE+(OPENING_BLUE_INSET if g.opening.live else 0.)) if a.blue else (SIDE-(OPENING_GOLD_INSET if g.opening.live else 0.)))*g.breadth
		if a.has("rescue"): a.n.position.x=a.rescue*1.87*g.breadth
		var size=(.73 if a.blue else 1.61)*g.breadth
		a.n.scale=Vector3.ONE*size
		a.sprite.position.y=(.025+.022*sin(g.clock*4.+a.n.position.z)) if a.blue else 0.
		a.sprite.modulate=Color.WHITE if a.blue else Color.WHITE.lerp(Color(1.45,1.36,1.12),flash)
	# Early missions reveal boss art only when the actual encounter starts.
	sentinel.visible=not g.opening.live and g.boss==null and g.wave<=g.cfg.waves
	var ratio=banner.region_rect.size.aspect()
	sentinel.scale=Vector3.ONE*minf(5.02*ratio,6.48)
	banner.position.y=.028+.013*sin(g.clock*3.)
	banner.rotation.z=sin(g.clock*2.2)*.017

func in_range(a):
	return not a.blue and a.n.position.z>=-8. and a.n.position.z<STOP

func reward_count(a)->int:
	if a.has("harbor_amount") and not a.has("rescue"): return int(a.harbor_amount)
	if a.get("bundle",false):return 3
	if not g.second_front:return 1
	if g.team.size()<=5:return 3
	return 2 if a.has("pair") else 1

func recover_patrol(p):
	patrols+=1
	var s=g.survival
	var previous=g.team.size()
	for j in 2:
		if g.team.size()>=32:break
		var role=1 if s.fallen.has(1) else (2 if s.fallen.has(2) else 4)
		if s.fallen.has(role):s.fallen.erase(role)
		g.recruit(1,role,true)
	g.wounded=s.fallen.size()
	var medic=s.find_role(1)
	if medic:
		for ally in g.team.slice(maxi(0,previous-2)):
			s.restore_health(ally,210.,30.)
		s.add_meter(0,22.)
		if not g.testing:
			g.burst(medic.position+Vector3.UP,Color("62ffc3"))
			g.effects.append({"a":medic.position+Vector3.UP,"b":p+Vector3.UP*.4,"life":.15,"color":Color("62ffc3"),"shot":true})
	g.opening.marker(p+Vector3.UP,"PATROL SAVED",Color("62ffc3"))

func award(a):
	var p=a.n.position
	var solo=g.survival.live and g.team.size()==1
	if a.blue:
		var before=g.team.size()
		var bundle=bool(a.get("bundle",false))
		var kind=g.tactics.blue_kind(a) if g.survival.live else ""
		if kind=="PATROL":recover_patrol(p)
		elif kind!="": g.tactics.supply(kind,p)
		else:
			singles+=1
			if a.has("rescue"):
				for role in [1,2,3]:
					if g.team.size()>=32: break
					if g.survival.fallen.has(role):
						g.survival.fallen.erase(role)
						g.recruit(1,role,true)
					else: g.recruit(1)
				g.wounded=g.survival.fallen.size()
			else:
				var count=reward_count(a)+(2*g.menu.tiers[0] if g.opening.live and not g.second_front and singles==1 else 0)
				g.recruit(count) # Card limits apply before the purchased bonus.
			if g.survival.live: g.survival.blue_pickup()
		g.cue("join")
		if g.opening.live and kind=="":
			var gained=g.team.size()-before
			if bundle:
				bundles+=1
				if gained>0: g.convoy.message("REINFORCEMENTS  /  +%d"%gained)
			g.opening.marker(p+Vector3.UP,"+%d"%gained if gained>0 else "FULL",Color("75ecff"))
	elif g.second_front and (a.refit or g.survival.tank_down):
		crates+=1
		g.convoy.upgrade()
		g.convoy.message("TANK REFIT  /  MK %d"%g.convoy.rank)
		g.cue("upgrade")
	elif g.opening.live:
		var power_only=g.weapon>=3
		if g.weapon<3:
			g.weapon+=1
			for actor in g.team: actor.equip(g.weapon)
			g.convoy.message(g.Soldier.GUNS[g.weapon].to_upper()+"  ONLINE")
		else:
			g.tactics.take_cache()
		if g.second_front:g.survival.add_meter(2,25.)
		else:g.survival.gold_pickup(power_only)
		crates+=1
		g.opening.shake=.095
		g.cue("upgrade")
		g.blast(p,.64)
	else:
		crates+=1
		g.recruit(6)
		g.weapon=mini(3,g.weapon+1)
		for actor in g.team: actor.equip(g.weapon)
		g.convoy.upgrade()
		g.convoy.message("+6   /   "+g.Soldier.GUNS[g.weapon].to_upper()+"   /   MK "+str(g.convoy.rank))
		g.blast(p,.68)
	if solo and g.team.size()>1: g.survival.recoveries+=1
	if not g.testing: g.burst(p,Color.CYAN if a.blue else g.amber)
	a.n.queue_free()
	g.gates.erase(a)

func harbor_relief()->bool:
	if g.terrain!=4: return false
	if g.gates.any(func(a):return a.has("harbor_critical")): return true
	if g.clock<harbor_relief_at or g.team.size()>5 or g.team.is_empty(): return false
	if g.gates.any(func(a):return a.has("rescue")): return false
	var chosen={}
	for a in g.gates:
		if not a.blue or a.has("rescue"): continue
		var z:float=a.n.position.z
		if z>-2.15 or z< -9.5: continue
		if chosen.is_empty() or z>chosen.n.position.z: chosen=a
	if chosen.is_empty():
		add(true,-5.80)
		chosen=g.gates.back()
	chosen.harbor_amount=5
	chosen.harbor_critical=true
	chosen.supply=false
	chosen.bundle=true
	chosen.sprite.hide()
	harbor_relief_at=g.clock+20.
	return true

func update(dt):
	var relief=harbor_relief()
	if not relief and g.survival.isolated() and g.survival.last_stands>0 and g.clock>=rescue_at: send_rescue()
	shot_delay=maxf(-dt,shot_delay-dt)
	flash=maxf(0.,flash-dt*8.)
	next_heal=maxf(0.,next_heal-dt)
	if not g.survival.live and g.survival.find_role(1) and g.wounded>0 and g.team.size()<32 and next_heal<=0.:
		next_heal=4.8
		g.wounded-=1
		heals+=1
		g.recruit(1)
		g.convoy.message("MEDIC   /   +1")
		if not g.testing: g.burst(g.survival.find_role(1).position+Vector3.UP,Color("82ff83"))
	for a in g.gates.duplicate():
		a.n.position.z+=dt*(3.16 if a.blue else 2.8)
		if a.n.position.z>=STOP:
			var pickup=g.x>=gold_entry() if a.get("rescue",0)==1 else g.x<=blue_entry()
			if a.blue and pickup:
				award(a)
			else:
				a.n.queue_free()
				g.gates.erase(a)
		elif in_range(a) and g.x>=gold_entry() and shot_delay<=0. and (not g.opening.live or not g.survival.approaching()):
			shot_delay+=.147
			flash=1.
			a.hits+=1
			g.cue("rifle")
			if not g.testing:
				var source=g.survival.find_role(2)
				if not source:source=g.team[0]
				var point=a.n.position+Vector3.UP*a.n.scale.y*.27
				if g.opening.live:
					# Pick the ally actually aligned behind this right-hand
					# target; regular auto-aim and damage stay untouched.
					var best=INF
					for ally in g.team:
						var distance=absf(ally.position.x-point.x)+maxf(0.,point.z-ally.position.z+.26)*3.
						if distance>=best: continue
						best=distance
						source=ally
				source.schedule(g.clock,point,false)
				var muzzle=g.convoy.muzzle(0.)
				if not g.opening.live or (not g.survival.tank_down and absf(muzzle.x-point.x)<.45*g.breadth):
					g.convoy.fire(muzzle,point,Color("ffcc44"))
			if a.hits==a.goal: award(a)
	# Keep the pitch of the stream independent of reward timing.
	if g.boss==null:
		if g.opening.live and g.clock>=supply_at:
			add(false,-14.02)
			supply_at+=8.7 if g.second_front else 7.4
		for blue in ([true] if g.opening.live else [true,false]):
			if blue and resting():continue
			var far=STOP
			for a in g.gates:
				if a.blue==blue and not a.has("rescue"): far=minf(far,a.n.position.z)
			if far>(-12. if blue else -4.):
				if g.second_front and blue and far==STOP:far=-1.
				add(blue,far-(blue_pitch() if blue else 12.04))
	layout()

# Keep the web font atlas small as crate labels approach the camera.
func label_size(value:float,upper:int)->int:
	var size=clampi(roundi(value),10,upper)
	return size-(size%2) if g.web_canvas else size

func paint():
	for a in g.gates:
		if a.blue:
			if g.opening.live:
				var kind=g.tactics.blue_kind(a)
				if g.terrain==4 and kind=="" and not g.web_canvas:
					paint_harbor_card(a)
				else:
					if a.has("harbor_number"): a.harbor_number.hide()
					a.sprite.visible=kind=="" and reward_count(a)==1
					if not a.sprite.visible:paint_bundle(a,kind)
			continue
		var p=g.cam.unproject_position(a.n.position)
		var w=p.distance_to(g.cam.unproject_position(a.n.position+g.cam.global_basis.x*a.n.scale.x))
		var y=p.y-w*.286
		if g.opening.live:
			var title="REPAIR" if g.survival.tank_down else (g.Soldier.GUNS[g.weapon+1].to_upper() if g.weapon<3 else g.tactics.lane(2))
			if a.get("refit",false):title="REFIT"
			var label_w=maxf(w*.86,60.)
			var tag_h=clampf(w*.21,16.,31.)
			var cy=p.y-w*.44-tag_h*.5
			p.x=clampf(p.x,label_w*.5+3.,g.hud.size.x-label_w*.5-3.)
			g.box(p.x,cy,label_w+3,tag_h+3,Color("522907"),7)
			g.box(p.x,cy-1,label_w,tag_h,g.amber,6)
			g.label_at(p.x,cy-1,title,label_size(label_w*.172,18),g.navy)
		var unit=maxf(1.,w*.044)
		if w>=105.:
			var center=Vector2(p.x-w*.17,y)
			g.hud.draw_arc(center,w*.044,0,TAU,24,Color.WHITE,2.,true)
			for j in 4:
				var d=Vector2.from_angle(j*PI*.5)
				g.hud.draw_line(center+d*w*.029,center+d*w*.065,Color.WHITE,1.5,true)
		g.label_at(p.x+(w*.04 if w>=105. else 0.),y,"%d/%d"%[a.hits,a.goal],label_size(w*.135,32))
		var pitch=w*.54/a.goal
		for j in a.goal:
			g.box(p.x-w*.27+(j+.5)*pitch,p.y-w*.174,pitch*.88,unit,Color("ffca15") if j<a.hits else Color("616370"),1)


func harbor_plate()->ImageTexture:
	if harbor_card_plate!=null: return harbor_card_plate
	var image=Art.REWARDS.get_image().get_region(Rect2i(Art.BLUE))
	# Keep the original frame, icon and plus sign. Only cover the old
	# digit with the surrounding blue panel before placing the new glyph.
	for y in range(381,559):
		var dark=image.get_pixel(343,y)
		var light=image.get_pixel(458,y)
		for x in range(344,458):
			image.set_pixel(x,y,dark.lerp(light,float(x-343)/115.))
	image.generate_mipmaps()
	harbor_card_plate=ImageTexture.create_from_image(image)
	return harbor_card_plate

func paint_harbor_card(a):
	a.sprite.show()
	var count=reward_count(a)
	if count<=1:
		if a.has("harbor_number"): a.harbor_number.hide()
		return
	if not a.has("harbor_number"):
		var digit=Label3D.new()
		digit.name="RecruitCount"
		digit.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		digit.shaded=false
		digit.font=g.font
		digit.font_size=191
		digit.pixel_size=a.sprite.pixel_size
		digit.modulate=Color("f1fbff")
		digit.outline_modulate=Color("063b73")
		digit.outline_size=8
		digit.render_priority=1
		a.n.add_child(digit)
		a.harbor_number=digit
		a.sprite.texture=harbor_plate()
		a.sprite.region_rect=Rect2(Vector2.ZERO,Art.BLUE.size)
	a.harbor_number.text=str(count)
	a.harbor_number.position=a.sprite.position+g.cam.global_basis.x*.109+g.cam.global_basis.y*.320+g.cam.global_basis.z*.032
	a.harbor_number.show()

func paint_bundle(a,kind=""):
	if g.cam.is_position_behind(a.n.position): return
	var p=g.cam.unproject_position(a.n.position+Vector3.UP*.38)
	if p.y<157. or p.y>g.hud.size.y-92.: return
	var w=clampf(p.distance_to(g.cam.unproject_position(a.n.position+Vector3.UP*.38+g.cam.global_basis.x*a.n.scale.x))*.90,25.,48.)
	g.box(p.x,p.y+1,w+4,w*.72+4,Color("071d40"),7)
	var tint=Color("83ffbc") if kind in ["HEAL","PATROL"] else Color("52edfb")
	g.box(p.x,p.y,w,w*.72,tint,6)
	g.box(p.x,p.y-1,w-4.,w*.72-4.,Color("0b345b"),5)
	if kind=="HEAL":
		g.box(p.x,p.y,w*.45,w*.14,tint,1)
		g.box(p.x,p.y,w*.14,w*.45,tint,1)
	elif kind=="ARMOR":
		var shield=PackedVector2Array()
		for v in [Vector2(-.2,-.16),Vector2(0,-.23),Vector2(.2,-.16),Vector2(.17,.08),Vector2(0,.22),Vector2(-.17,.08)]: shield.append(p+v*w)
		g.hud.draw_colored_polygon(shield,tint)
	elif kind=="PATROL": g.label_at(p.x,p.y-1,"SOS",roundi(w*.38),tint)
	else: g.label_at(p.x,p.y-1,"+%d"%reward_count(a),roundi(w*.44),Color("edffff"))

func notice(title,tint):
	var w=g.hud.size.x
	var y=144. if w<790. else (134. if g.opening.live else 89.)
	var cx=w*.5 if w<790. else (w-167. if g.opening.live else w-201.)
	g.box(cx,y,222,28,g.navy,12)
	g.label_at(cx,y,title,14,tint)
