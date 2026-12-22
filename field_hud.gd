extends RefCounted
# One combat surface for the entire campaign.
const Art=preload("res://battle_art.gd")
const SHEET=preload("res://battle/vanguard.png")
const REGIONS=[Rect2(25,12,363,378),Rect2(442,12,366,378),Rect2(862,12,363,378),
	Rect2(31,404,360,381),Rect2(428,398,394,415),Rect2(859,402,373,404),
	Rect2(15,818,390,420),Rect2(425,821,390,425),Rect2(843,826,405,407)]
const DARK=Color("08192be9")
const RIM=Color("8ab4d976")
const GOLD=Color("ffcf5d")
const MINT=Color("70ffd6")
const RED=Color("ff7357")
const ICE=Color("86ddff")
var expanded=false
var g
var hud
var w=0.
var h=0.

func reset(game):
	g=game
	hud=g.hud
	expanded=false

func sprite(id:int,pos:Vector2,diameter:float,tint=Color.WHITE):
	var src=REGIONS[id]
	var extent=src.size*diameter/maxf(src.size.x,src.size.y)
	hud.draw_texture_rect_region(SHEET,Rect2(pos-extent*.5,extent),src,tint)

func plate(x,y,width,height,radius=12):
	g.box(x,y+2,width,height,Color("03132277"),radius)
	g.box(x,y,width,height,RIM,radius)
	g.box(x,y,width-2,height-2,DARK,maxi(1,radius-1))

func meter(x,y,width,height,fraction,tint):
	g.box(x,y,width,height,Color("324557"),3)
	var amount=clampf(fraction,0.,1.)*width
	if amount>.5:g.box(x-(width-amount)*.5,y,amount,height,tint,3)

func button(id,key,x,y,r,progress,active=false):
	var p=Vector2(x,y)
	var color=[ICE,GOLD,MINT][id]
	var ready=progress>=.999
	hud.draw_circle(p+Vector2(0,2),r+2,Color("041121b0"))
	hud.draw_circle(p,r+1,Color("091a2b"))
	if active:
		hud.draw_circle(p,r+6,Color(color,.20))
	sprite(id,p,2*r,Color.WHITE if ready or active else Color(.56,.62,.69))
	if progress>0. and not ready:
		hud.draw_arc(p,r-1,-PI*.5,-PI*.5+TAU*progress,44,color,3.,true)
	if active:
		hud.draw_arc(p,r+2.,0.,TAU,44,color,2.,true)
	g.actions.append({"rect":Rect2(p-Vector2.ONE*(r+3.),Vector2.ONE*(r+3.)*2.),"key":key})

func chevrons(x,y,rank,size,alpha=1.):
	for i in rank:
		var p=Vector2(x,y+i*size*.64)
		var pts=PackedVector2Array([p+Vector2(-size,size*.55),p,p+Vector2(size,size*.55)])
		hud.draw_polyline(pts,Color(DARK,alpha),size*.72,true)
		hud.draw_polyline(pts,Color(GOLD,alpha),size*.38,true)

func header():
	var mid=w*.5
	var x=32.
	var y=32.
	hud.draw_circle(Vector2(x,y),20.,DARK)
	for offset in [-4,4]:g.box(x+offset,y,4,15,Color.WHITE,2)
	g.actions.append({"key":"pause","rect":Rect2(7,7,50,50)})
	if g.boss:
		var e=g.encounter
		var core=g.opening.core
		var life=g.boss.hp/g.boss.max
		plate(mid,33,225,43,14)
		g.label_at(mid,23,g.cfg.get("villain",g.boss.k).to_upper()+"    "+str(ceili(life*100.))+"%"+("    •    CORE %.1fs"%core if core>0. else ""),13,MINT if core>0. else Color.WHITE)
		meter(mid,36,196,6,life,RED)
		if not g.opening.live:return
		for threshold in e.thresholds:
			g.box(mid-98.+threshold*196.,36,2.,8.,DARK,1)
		meter(mid,44,196,3,core/3.15 if core>0. else e.guard/e.guard_max,MINT if core>0. else GOLD)
	else:
		plate(mid,30,184,30,15)
		g.label_at(mid-68.,30,"%02d"%g.stage,16,GOLD)
		meter(mid+15.,30,126.,6,g.opening.progress_ratio() if g.opening.live else minf(1.,g.clock/(4.3*g.cfg.waves)),MINT)
		for i in [1,2,3]:
			g.box(mid-48+i*31.5,30,2,8,DARK,1)

func clear_at(lane:float,margin=0.)->bool:
	for shot in g.convoy.alerts:
		if absf(lane-shot.x)<shot.radius+margin: return false
	return true

func escape_hint()->String:
	if clear_at(g.x): return "CLEAR"
	var best=INF
	var hint="DODGE"
	for lane in g.survival.SITES:
		if not clear_at(lane,.04): continue
		# Favor a lane the player is already moving toward on a tie.
		var distance=absf(lane-g.x)+absf(lane-g.target)*.12
		if distance<best:
			best=distance
			hint="LEFT" if lane<0. else ("RIGHT" if lane>0. else "CENTER")
	return hint

func notice():
	var c=g.convoy
	var m=g.tactics.mission
	var title=""
	var tint=Color.WHITE
	var fraction=-1.
	var urgent=false
	var mark=g.defense.marked_shot()
	if g.survival.isolated() and g.clock<g.survival.last_stand_until and c.alerts.is_empty() and not m.diving() and not mark:
		title="REBUILD +3  •  EITHER SIDE"
		if g.lanes.resting():title="REBUILD +3  •  RIGHT"
		tint=ICE
		fraction=(g.survival.last_stand_until-g.clock)/3.2
	elif m.diving():
		var left=maxf(0.,m.DIVE_TIME-g.clock+m.unit.dive)
		title="HOLD CENTER • DRONE" if absf(g.x)>=.85 else "INTERCEPTING"
		if g.defense.guard_left>=left: title="GUARD ACTIVE"
		fraction=left/m.DIVE_TIME
		urgent=true
	elif not c.alerts.is_empty():
		var a=c.alerts[0]
		urgent=true
		var tracking=a.get("specialist","")=="sniper" and not a.get("locked",false)
		var hint="WAIT" if tracking else escape_hint()
		title=a.name.get_slice("/",0).strip_edges()+" • "+hint
		if hint=="CLEAR":
			urgent=false
			tint=MINT
		if g.defense.guard_left>=a.ttl:
			title="GUARD ACTIVE"
			tint=ICE
			urgent=false
		elif not g.opening.live and g.defense.jam>=a.ttl:title="PULSE ACTIVE"
		fraction=a.ttl/a.duration
	elif mark and absf(g.x*g.breadth-mark.to.x)<.78*g.breadth:
		var duration=mark.windup+mark.flight+.095*(mark.count-1)
		fraction=clampf(1.-mark.age/duration,0.,1.)
		urgent=true
		title="GUARD ACTIVE" if g.defense.guard_left>=duration-mark.age else "MOVE OR GUARD"
	elif g.lanes.resting():
		title="MOVE RIGHT  •  REBUILD" if g.survival.isolated() else "CHANGE LANES TO RESUPPLY"
		tint=ICE
	elif g.survival.isolated():
		title="LEFT  •  RECRUIT +3" if g.survival.last_stands==0 else "RECRUIT ON EITHER SIDE"
		tint=GOLD
	elif g.medkit.active():
		title="MEDKIT   "+("LEFT" if g.medkit.lane< -1 else ("RIGHT" if g.medkit.lane>1 else "CENTER"))
		tint=MINT
	elif g.stage==8 and g.lanes.patrols<g.cfg.quota and g.gates.any(func(a):return a.has("patrol") and a.n.position.z> -3.):
		title="SOS LEFT  •  PATROLS %d/%d"%[g.lanes.patrols,g.cfg.quota]
		tint=MINT
	elif g.opening.live and g.boss and c.boss_clock<3.0 and g.rig.selected<0:
		title="Tap a weapon to target it"
		tint=GOLD
	elif not g.opening.live and c.shielded:
		title="FLANK SHIELD" if absf(g.x-g.boss.n.position.x/g.breadth)<=1.6 else "FLANKED"
		tint=ICE
	elif g.defense.surge>0.:
		title="3 DODGES • RAPID FIRE"
		tint=MINT
		fraction=g.defense.surge/2.4
	elif c.reward_time>0.:
		title="COUNTER  ×2"
		tint=MINT
	elif c.message_time>0. and c.announcement=="DODGE OR BLOCK TO CHARGE":
		title="Pulse %d%% • Dodge or block to charge"%floori(g.defense.pulse)
		tint=MINT
	elif c.message_time>0. and not c.announcement.begins_with("DODGE ") and not c.announcement.begins_with("ARMOR ") and not c.announcement.begins_with("BOSS ARMOR"):
		title=c.announcement.replace("  /  "," • ")
		tint=MINT
	elif not g.opening.live and g.clock<3.7:
		title="Drag to steer  •  Star opens support"
	elif g.opening.live and g.clock<3.7:
		title="Drag or tap to steer" if g.stage==1 else (g.opening.TIPS[g.stage-1] if g.stage<=10 else g.cfg.goal.to_upper()+" x%d"%g.cfg.quota)
	elif g.stage==1 and g.clock<7.:
		title="Hold center for +40% fire"
	elif g.stage==1 and g.clock>12. and g.clock<15.:
		title="Tap the gold star for support"
	if title.is_empty(): return
	var y=74. if g.boss else 65.
	var extent=clampf(g.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+36.,118.,w-34.)
	var bg=Color("9e3027f5") if urgent else DARK
	if title=="GUARD ACTIVE": bg=Color("105470")
	g.box(w*.5,y,extent,27.,bg,13)
	g.label_at(w*.5,y-1.,title,13,tint)
	if fraction>=0.:
		var span=extent-26.
		g.box(w*.5-span*(1.-fraction)*.5,y+10.,span*fraction,2.,GOLD,1)

func needs_target()->bool:
	return g.second_front and (g.mobs.is_empty() or g.survival.approaching())

func status():
	var y=h-43.
	var x=91.
	var s=g.survival
	var hp=s.army_fraction() if s.live else float(g.team.size())/maxi(1,s.largest_army)
	var color=RED if hp<.35 else (GOLD if hp<.62 else MINT)
	plate(x,y,160,50,17)
	preload("res://story.gd").portrait(hud,Vector2(x-55,y),42)
	if not s.live:
		g.label_at(x-10,y-6,"%02d"%g.team.size(),16,Color.WHITE)
		g.label_at(x+37,y-6,"BOOST" if g.boost>0. else g.Soldier.GUNS[g.weapon].to_upper(),12,MINT if g.boost>0. else GOLD)
	elif s.isolated():
		g.label_at(x+19,y-6,"SOLO    %d%%"%ceili(hp*100.),14,RED)
	else:
		g.label_at(x-12,y-6,"ARMY",12,ICE)
		g.label_at(x+17,y-6,str(g.team.size()-1),17,RED if s.loss_badge_left>.78 else Color.WHITE)
		chevrons(x+39,y-10,2,5.)
		g.label_at(x+56,y-6,str(s.decorated()),14,GOLD)
	meter(x+19,y+10,101.,6.,hp,ICE if g.clock<s.last_stand_until else color)
	if s.loss_badge_left>0.:
		var fade=minf(s.loss_badge_left*4.,1.)
		g.box(x-12,y-39,103,22,Color(Color("8d2526"),fade),11)
		g.label_at(x-12,y-39,"%d FALLEN"%s.loss_badge,13,Color(Color.WHITE,fade))
	var d=g.defense
	var space=65.
	var guard=d.guard_left>0.
	var pulse=d.jam>0.
	button(0,"guard",w-46.-space*2,y,27.,d.guard_left/d.GUARD_TIME if guard else 1.-d.guard_wait/d.GUARD_WAIT,guard)
	button(1,"support",w-46.-space,y,30.,1.,expanded)
	button(2,"pulse",w-46.,y,27.,d.jam/2.5 if pulse else floorf(d.pulse)*.01,pulse)
	var skill=g.opening.skill()
	var blocked=needs_target()
	var ready=int(g.convoy.air_wait<=0.)+int(s.power_ready(skill) and (skill!=2 or not blocked))+int(s.tank_power>=100. and not s.tank_down and not blocked)
	if ready and not expanded:
		hud.draw_circle(Vector2(w-89.,y-21.),9.5,DARK)
		g.label_at(w-89.,y-21,str(ready),12,GOLD)
	if expanded: tray(y-91.)
	elif s.loss_badge_left<=0. and (g.tactics.ammo>0. or g.tactics.rockets>0):
		var str_ammo="AP  %.1fs"%g.tactics.ammo if g.tactics.ammo>0. else "ROCKETS  %d"%g.tactics.rockets
		g.box(x,h-83.,91.,20.,DARK,9)
		g.label_at(x,h-83.,str_ammo,11,GOLD)

func tray(y):
	var x=w-151.
	var c=g.convoy
	var s=g.survival
	var skill=g.opening.skill()
	var colors=[MINT,GOLD,ICE]
	var titles=[g.opening.SKILLS[skill],"BARRAGE","AIR"]
	var values=[s.meters[skill],s.tank_power,100. if c.air_wait<=0. else 0.]
	var keys=["hero","barrage","air"]
	var shortcuts=["F","B","H"]
	plate(x,y,280.,101.,19)
	for i in 3:
		var cx=x+(i-1)*90.
		var available=[s.power_ready(skill),s.tank_power>=100. and not s.tank_down,c.air_wait<=0.][i]
		var no_target=available and (i==1 or (i==0 and skill==2)) and needs_target()
		if no_target:available=false
		var color=colors[i] if available else Color("b5c5ce")
		g.box(cx,y,85.,89.,Color(colors[i],.15 if available else .04),13)
		if i==0: preload("res://story.gd").portrait(hud,Vector2(cx,y-18.),36)
		else: Art.icon(hud,Art.ARMOR,Art.TANKS[c.rank-1] if i==1 else Art.HELI,Vector2(cx,y-18.),34 if i==1 else 57)
		g.label_at(cx,y+11,titles[i]+("  ["+shortcuts[i]+"]" if w>790. else ""),12,color)
		var note="READY" if available else ("%ds"%ceili(c.air_wait) if i==2 else "%d%%"%floori(values[i]))
		if i==0 and s.cooldowns[skill]>0.:note="%ds"%ceili(s.cooldowns[skill])
		if no_target:note="NO TARGET"
		if i==1 and s.tank_down:note="OFFLINE"
		g.label_at(cx,y+29,note,11,color)
		# A disabled tile still consumes a tap so it never moves the squad.
		g.actions.push_front({"key":keys[i] if available else "inactive","rect":Rect2(cx-44.,y-45.,88.,90.)})

func paint():
	w=hud.size.x
	h=hud.size.y
	g.convoy.paint_world()
	if g.opening.live:
		g.encounter.paint_burrow()
		g.rig.paint(self)
		if g.elites and g.boss:
			for a in g.convoy.alerts:
				if a.has("elite_id"): g.elites.show_special(a)
		g.opening.paint_world()
		g.survival.paint_world()
		g.tactics.mission.paint()
		g.medkit.paint()
	else:
		g.defense.paint_rounds()
	header()
	notice()
	status()

