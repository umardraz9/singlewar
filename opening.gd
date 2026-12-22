extends RefCounted
# The opening missions use the same hit, steering and support systems as the
# rest of the campaign. All clocks advance in simulation time, including FX.
var g
var live=false
var next_wave=0.
var wave_time=0.
var inbound=[]
var road_lull=0.
const ACTIVE_LIMIT=30
const STAGED_LIMIT=40
const HORDE_CAP=60
const Column=preload("res://reinforcement_column.gd")
var column
var reserve_call={}
var reinforcement_plans=[]
var reinforcement_arrivals=0
var reinforcement_commits=0
var reinforcement_contact_at=0.
var van_serial=0
var charge: float:
	get: return g.survival.meters[skill()] if live and g else 0.
	set(v):
		if live and g: g.survival.meters[skill()]=clampf(v,0.,100.)
var rally=0.
var core=0.
var core_hit=false
var phase=1
var strikes=0
var hunts=0
var dodges=0
var casts=0
var breaches=0
var next_shell=0.
var markers=[]
var beam=0.
var shake=0.
var next_crit=0.
var objective_done=false
var result=""
var bonus=0
var blast_count=0
var finish_pos=Vector3.ZERO
var kills=0
var star_count=0
const CYAN=Color("61f5e2")
const HONEY=Color("ffd153")
const TIPS=[
	"Collect blue +1 blocks on the left",
	"Track the gold targets on the flanks",
	"Hold center to blow up the walls",
	"Leave the marked lane before impact",
	"Dodge, then fire at the exposed core",
	"Dodge eight attacks to protect the convoy",
	"Line up with the snipers and use Pierce",
	"Collect green SOS signals on the left",
	"Stop runners before they hit the squad",
	"Tap both launchers to focus your fire"]
const SKILLS=["RESCUE","RALLY","PIERCE"]

var wreck:Sprite3D
var wreck_origin=Vector3.ZERO

func reset(game):
	if is_instance_valid(wreck):
		wreck.queue_free()
		wreck=null
	g=game
	live=g.stage<=g.LAST
	next_wave=0.
	wave_time=0.
	for item in inbound:
		if is_instance_valid(item.e.n): item.e.n.queue_free()
	inbound.clear()
	road_lull=0.
	reserve_call.clear()
	reinforcement_plans.clear()
	reinforcement_arrivals=0
	reinforcement_commits=0
	reinforcement_contact_at=0.
	van_serial=0
	if column: column.reset()
	if live and not g.testing and (not column or column.trucks.is_empty()):
		if column: column.queue_free()
		column=Column.new()
		column.install(g)
	rally=0.
	core=0.
	core_hit=false
	phase=1
	strikes=0
	hunts=0
	dodges=0
	casts=0
	breaches=0
	next_shell=3.3
	markers.clear()
	beam=0.
	shake=0.
	next_crit=0.
	objective_done=false
	result=""
	bonus=0
	blast_count=0
	kills=0
	star_count=0
	if live:
		g.convoy.block_time=4.5 if g.stage==3 else 8.4

func progress():
	if g.stage>10:
		match g.cfg.goal:
			"Recruit pickups":return g.lanes.singles
			"Break weapons":return g.rig.destroyed
			"Core hits":return strikes
			_:return dodges
	if g.second_front:
		match g.stage:
			6:return dodges
			7,9:return hunts
			8:return g.lanes.patrols
			10:return g.rig.destroyed
	return [g.lanes.singles,hunts,g.convoy.destroyed,dodges,strikes][g.stage-1]

func skill()->int:
	var preferred=0 if g.x<=-g.lanes.THRESHOLD else (2 if g.x>=g.lanes.THRESHOLD else 1)
	return g.survival.active_power(preferred)

func activate():
	if g.mode!="run": return
	if g.survival.use_power(skill()):
		if not g.testing: g.burst(g.convoy.hull.position+Vector3.UP,CYAN)
		casts+=1

func marker(p,label,tint):
	if g.testing: return
	if markers.size()>=5: markers.pop_front()
	markers.append({"p":p,"label":label,"tint":tint,"time":.77})

func on_kill(e):
	kills+=1
	if e.has("van_role") and not g.testing: g.weather.van_down(e)
	if e.has("escort_role"): g.encounter.on_escort_kill(e)
	if g.stage==7 and e.get("specialist","")=="sniper":
		hunts+=1
		marker(e.n.position+Vector3.UP,"SNIPER DOWN",HONEY)
	elif g.stage==9 and e.has("raider") and not e.has("swung"):
		hunts+=1
	if e.has("captain"):
		if not g.second_front:hunts+=1
		g.cue("counter")
		marker(e.n.position+Vector3.UP,"CAPTAIN",HONEY)
		shake=.1
	if absf(g.x)<g.lanes.THRESHOLD: g.survival.add_meter(1,1.05)

func avoided(precise: bool=false):
	g.defense.clean_dodge(g.convoy.combo)
	dodges+=1
	g.survival.dodged()
	if g.boss:
		core=g.survival.counter_window(precise)
		g.convoy.shielded=false
		core_hit=false
		g.cue("counter")

func impact(e,precision,counter,p):
	if e==g.boss and core>0. and not core_hit:
		core_hit=true
		strikes+=1
		shake=.12
		if not g.testing: g.burst(p,HONEY)
	if (precision or counter) and next_crit<=0. and e!=g.boss:
		next_crit=.86
		marker(p,"COUNTER" if counter else "CRIT",CYAN if counter else HONEY)
		if not g.testing: g.burst(p,CYAN if counter else HONEY)

func falling_boss(e):
	g.encounter.finish()
	if g.stage>=4 and not g.testing:
		# Keep just the visual after the enemy leaves the target list.
		wreck=e.actor.duplicate()
		g.add_child(wreck)
		wreck.global_transform=e.actor.global_transform
		wreck_origin=wreck.position
	finish_pos=e.n.position+Vector3.UP*1.85
	star_count=1+int(progress()>=g.cfg.quota)+int(g.team.size()>=12)
	result=g.cfg.goal+"  %d/%d    •    Army  %d/11"%[mini(progress(),int(g.cfg.quota)),g.cfg.quota,g.team.size()-1]
	g.end_delay=1.28
	shake=.2

func finish():
	if not live or g.mode!="won": return
	if is_instance_valid(wreck):
		var u=clampf((1.28-g.end_delay)/.94,0.,1.)
		var fall=smoothstep(.16,.92,u)
		wreck.position=wreck_origin+Vector3(.56*fall,-2.9*fall,1.2*fall)
		wreck.rotation.z=.07*sin(u*35.)*(1.-u)-.62*fall
		wreck.modulate=Color.WHITE.lerp(Color("412c28"),fall)
		wreck.modulate.a=1.-smoothstep(.61,1.,u)
		if u>=1.:
			wreck.queue_free()
			wreck=null
	if blast_count<5 and g.end_delay<1.21-blast_count*.165:
		var offset=Vector3(cos(blast_count*2.4)*1.44,sin(blast_count*2.4)*1.2,0)
		g.blast(finish_pos+offset,1.42)
		if blast_count%2==0: g.cue("boom")
		blast_count+=1
	if g.end_delay<=.37 and blast_count==5:
		blast_count+=1
		g.cue("victory")

func tick(dt):
	wave_time+=dt
	if column: column.advance(dt)
	stage_reinforcements()
	advance_inbound(dt)
	road_lull=road_lull+dt if g.mobs.is_empty() and inbound.is_empty() else 0.
	rally=maxf(0.,rally-dt)
	core=maxf(0.,core-dt)
	beam=maxf(0.,beam-dt)
	shake=maxf(0.,shake-dt)
	next_crit=maxf(0.,next_crit-dt)
	for i in range(markers.size()-1,-1,-1):
		markers[i].time-=dt
		if markers[i].time<=0: markers.remove_at(i)
	g.medkit.tick(dt)
	g.survival.update(dt)
	if not objective_done and progress()>=g.cfg.quota:
		objective_done=true
		g.cue("upgrade")
		g.convoy.message("OBJECTIVE COMPLETE")
	if g.boss:
		g.encounter.tick(dt)
		g.survival.phase_health()
		return
	# Rally ranks in scheduled beats; never collapse an intentional recovery
	# gap just because an experienced player clears the road early.
	if g.wave<g.cfg.waves and (wave_time>=next_wave or (road_lull>=.44 and wave_time>=next_wave-.47)) and reserve_call.is_empty() and inbound.size()<=5 and g.mobs.size()<=ACTIVE_LIMIT-6:
		if g.tactics.offer(): return
		g.next_wave()
	elif g.wave==g.cfg.waves and reserve_call.is_empty() and inbound.is_empty() and g.convoy.alerts.is_empty() and (g.survival.approaching() or wave_time>=next_wave+1.1 or (road_lull>=.26 and wave_time>=next_wave-.36)):
		if g.survival.approach(dt): g.next_wave()

func progress_ratio():
	return minf(1.,(g.wave-1+minf(1.,wave_time/maxf(.1,next_wave)))/g.cfg.waves)

func spawn_wave():
	var index=g.wave
	g.weather.formation(index)
	if g.terrain==4 and index==0 and column: column.signal_incoming(1,-1.)
	wave_time=0.
	next_wave=g.survival.rhythm(index)
	var nrows=3 if index<2 else (5 if index%4==3 else 4)
	if g.survival.recovery() and index>=3: nrows=3
	var columns=6
	var side=-1 if index%2==0 else 1
	var front=-7.8 if index==0 else -8.1
	if index>0 and index%4==1:
		columns=4
		front=-7.1
	# Three massed pushes with skirmish waves between them.
	var finale=index==int(g.cfg.waves)-1
	var horde=index in [2,6] or finale
	if horde:
		columns=9 if finale and g.stage>=4 else 8
		nrows=4+int(g.stage>=3 or finale)+int(finale and g.stage>=4)
		front=-7.25
		next_wave=8.8 if finale else 7.5
		g.convoy.message("FINAL PUSH" if finale else "HORDE INBOUND")
		g.cue("alarm")
	for row in nrows:
		for j in columns:
			if horde and g.mobs.size()+inbound.size()>=HORDE_CAP-2: break
			var col=j-(columns-1)*.5
			var lane=col*.571+(.11 if row%2 else -.06)
			var depth=row*1.22
			var kind=g.cfg.types[g.rng.randi_range(0,g.cfg.types.size()-1)]
			if row==0: kind="hound" if absf(col)>1.8 else ("guard" if absf(col)>1. else "rifleman")
			if index==0 and g.stage==1 and row==0 and absf(col)>1.8: kind="crawler"
			var captain=false
			match g.stage if g.stage<=10 else g.terrain+5:
				6:
					if row==0 and j%2==0:kind="guard"
					if row==1:kind="rifleman"
				7:
					if row==0 and j==0:kind="guard"
					if row==1:kind="rifleman"
					lane+=side*.41
				8:
					depth+=absf(col)*.57
					if row==1 and j==1:kind="weaver"
				9:
					if row==0 and j in [0,columns-1]:kind="runner"
					if row==1:kind="guard"
				10:
					if row==1 and j%3==0:kind="tank"
					if row==2 and j==2:kind="splitter"
					depth+=(2.6-absf(col))*.5
				1:
					if index<2 and row>0: kind="rifleman" if j%3 else "crawler"
				2:
					lane+=side*.65 if columns==4 else 0.
					captain=index%2==0 and row==0 and j==(0 if index%4==0 else columns-1)
					if captain: kind="guard"
					elif row==1: kind="runner"
				3:
					if row==0 and index%2==1: kind="guard"
					if row==2 and j==2: kind="ram"
				4:
					if row==1 and j%3==0: kind="tank"
					depth+=absf(col)*.66
				5:
					if row==1 and j==1: kind="weaver"
					if row==2 and j==2: kind="splitter"
					if row==0 and index%3==2: kind="ram"
					depth+=(2.5-absf(col))*.54
			if horde:
				lane=col*(4.18/(columns-1))+(.09 if row%2 else -.09)
				depth=row*(13.8/(nrows-1))+absf(col)*(.23 if g.stage!=5 else -.16)
				if row==0 and not captain: kind="guard" if j%3==0 else "rifleman"
				elif row>0:
					kind="guard" if (j+row)%5==0 else "rifleman"
					if g.stage>=3 and row==2 and j in [1,columns-2]: kind="tank"
					if (row==1 and j==0) or (row==nrows-1 and j==columns-1): kind="runner"
			var z=front-depth-g.rng.randf()*.22
			var reserve=row>0
			# March the same roster into the fight from a visible rear column.
			# Nothing teleports forward: reservists become targetable on entry.
			var depth_start=z-(4.10+row*1.12 if reserve else 0.)
			var bay_shift: float=g.weather.deploy_x(index,row,j,depth_start,lane) if reserve else 0.
			var arrive=g.clock
			var disembark: Dictionary={}
			if reserve:
				var fraction=(float(row-1)+(.31 if j%2==0 else .95))/float(nrows-1)
				arrive=g.clock+.56+maxf(.35,next_wave-.64)*fraction
				disembark=g.weather.release_pose(row,j,kind,arrive)
			var van_role: String=""
			var actual_kind=kind
			if not disembark.is_empty():
				van_role=["rifleman","scout","heavy"][van_serial%3]
				van_serial+=1
				actual_kind="guard" if van_role=="heavy" else "rifleman"
			if horde and van_role.is_empty():
				reserve=false
				depth_start=z
				bay_shift=0.
			var e=g.enemy(actual_kind,lane+bay_shift,depth_start,row,index)
			e.lane=lane
			if g.stage==9 and not horde and row==0 and kind=="runner":
				e.raider=true
				e.speed=2.7
				e.hp=24.
				e.max=e.hp
				e.n.scale*=1.21
			if horde and not reserve:
				e.horde=true
				e.reinforcement=true
				e.speed=1.10
				e.hp*=1.75+.10*(4 if g.second_front else g.stage)
				if kind=="runner":
					e.raider=true
					e.speed=3.8
					e.hp=32.+g.combat_tier*3.
					e.n.scale*=1.28
				e.max=e.hp
			if reserve:
				e.actor.modulate.a=.56
				g.mobs.erase(e)
				if not van_role.is_empty():
					# Same timed reserve slot; a human actor all the way into combat.
					e.van_role=van_role
					e.van_motion="unload"
					e.van_release=disembark
					e.van_slot=van_serial
					e.hp*=float(g.STATS[kind][0])/float(g.STATS[actual_kind][0])*(1.04 if van_role=="heavy" else (.93 if van_role=="scout" else 1.))
					e.max=e.hp
					e.cost=g.STATS[kind][2]
					e.speed=float(g.STATS[kind][1])*(.91 if van_role=="heavy" else (1.04 if van_role=="scout" else .96))
					g.weather.mark_infantry(e)
				inbound.append({"e":e,"due":arrive,"start":g.clock,"bay_shift":bay_shift,"van_pose":disembark})
			if captain:
				e.captain=true
				e.hp*=3.6
				e.max=e.hp
				e.n.scale*=1.38
			if columns==4: e.speed*=1.13

	g.tactics.mission.spawn(index)
	if horde: return
	# A 2× or 3× arrival counts the normal 4–6 fighter vanguard plus one or
	# two same-size detachments. The full lineup is never spawned at contact.
	var extra=0
	if index>=1 and index<int(g.cfg.waves)-1:
		extra=int(index%3!=0 or index>=4)
		if index in [4,8,11] and g.stage>=2: extra=2
		if g.second_front and g.team.size()>=22:extra=2
	if extra==0: return
	var convoy_side=1. if g.terrain==3 else (-1. if g.terrain==4 else float(side))
	var arrival_delay=.94 if g.stage==1 else .76
	reserve_call={"index":index,"packets":extra,"columns":columns,"side":convoy_side,"at":g.clock+arrival_delay}
	reinforcement_plans.append(Vector2i(columns,(extra+1)*columns))
	if column: column.signal_incoming(extra,convoy_side)

func stage_reinforcements():
	if reserve_call.is_empty() or g.clock<float(reserve_call.at): return
	var plan=reserve_call
	var count=int(plan.columns)
	var packets=int(plan.packets)
	if inbound.size()+count*packets>STAGED_LIMIT: return
	reserve_call={}
	var side=float(plan.side)
	for row in packets:
		for j in count:
			# Outer wings are readable past the stock central lines, then
			# quietly narrow into the lane as the detachment approaches.
			var wing=int(j>=count/2)
			var rung=j%int(count/2)
			var lane=(1.13+rung*.57)*(1. if wing==1 else -1.)+side*.13
			var lead_lane=lane+side*(.19 if row==0 else -.15)
			var z=-16.35-row*2.22-absf(lane)*.41-rung*.48
			var e=g.enemy("guard" if (j+row)%4==3 else "rifleman",lead_lane,z,row+1,int(plan.index))
			e.reinforcement=true
			e.reserve_packet=int(plan.index)
			e.hp*=.76
			e.max=e.hp
			e.speed*=.88
			e.lane=lane
			e.actor.modulate.a=.72
			g.mobs.erase(e)
			var comes=g.clock+1.32+row*.79+(j%3)*.21
			inbound.append({"e":e,"due":comes,"start":g.clock,"bay_shift":lead_lane-lane,"van_pose":{}})
			reinforcement_arrivals+=1

func advance_inbound(dt: float):
	if inbound.is_empty(): return
	var promoted=0
	var front=0
	for active in g.mobs:
		if active.n.position.z> -10.4 and not active.get("retreat",false): front+=1
	for item in inbound.duplicate():
		var e=item.e
		var n=e.n
		if not is_instance_valid(n):
			inbound.erase(item)
			continue
		n.position.z=move_toward(n.position.z,-7.9,dt*(2.55+.36*e.speed))
		var merge=smoothstep(.09,1.,clampf((g.clock-item.start)/maxf(.1,item.due-item.start),0.,1.))
		n.position.x=(e.lane+item.bay_shift*(1.-merge))*g.breadth
		g.convoy.animate(e,dt)
		e.actor.modulate.a=lerpf(.56,.94,smoothstep(0.,.68,e.age))
		g.weather.apply_release_pose(e,item.get("van_pose",{}))
		if e.has("van_role") and e.van_motion=="unload" and g.weather.stage_clock>=float(e.van_release.done):
			e.van_motion="advance"
		var extra=bool(e.get("reinforcement",false))
		var ready=g.clock>=float(item.due)
		if extra and front<=2 and n.position.z>=-15.8 and g.clock-float(item.start)>=.81: ready=true
		if not ready or g.mobs.size()>=ACTIVE_LIMIT or promoted>=4: continue
		if extra:
			reinforcement_commits+=1
			front+=1
		e.fired=false
		e.actor.modulate.a=1.
		if e.has("van_role"): e.van_motion="formation"
		g.mobs.append(e)
		inbound.erase(item)
		promoted+=1

func on_deck_van()->Array:
	var result=[]
	if g.terrain not in [3,4] or g.mobs.size()>=ACTIVE_LIMIT: return result
	for item in inbound:
		var e=item.e
		if not e.has("van_role") or e.van_motion!="advance" or e.n.position.z< -19.0: continue
		# The troop has physically cleared the door and is visible on the
		# approach, but may still be outside its final formation lane.
		if not g.survival.rifle_visible(e): continue
		result.append(item)
	return result

func bring_forward_rifle(van_only: bool=false):
	if g.mobs.size()>=ACTIVE_LIMIT: return null
	var pool=on_deck_van() if van_only else inbound.duplicate()
	for item in pool:
		var e=item.e
		if not van_only:
			if (e.k!="rifleman" and not e.has("van_role")) or e.age<.32 or e.n.position.z< -17.4: continue
			if e.has("van_role") and e.van_motion!="advance": continue
			if not g.survival.rifle_visible(e) or absf(e.n.position.x/g.breadth-e.lane)>.36: continue
		# An existing far soldier joins this volley; no extra spawn or jump.
		inbound.erase(item)
		e.actor.modulate.a=1.
		# Briefly finish the existing distant rank approach before auto-targeting.
		e.rifle_cover_until=g.clock+.24
		if not is_equal_approx(e.n.position.x,e.lane*g.breadth): e.merge_from_bay=true
		if e.has("van_role"): e.van_motion="formation"
		g.mobs.append(e)
		if e.get("reinforcement",false): reinforcement_commits+=1
		return e
	return null

func helm():
	g.survival.steering()

func draw_ring(pos,r,tint):
	var hud=g.hud
	hud.draw_circle(pos,r*.92,Color(tint,.09))
	for j in 4:
		var a=j*PI*.5+g.clock*1.8
		hud.draw_arc(pos,r,a,a+1.12,12,Color("31172e"),4.,true)
		hud.draw_arc(pos,r,a,a+1.12,12,tint,2.,true)
		var d=Vector2.from_angle(a+.56)
		hud.draw_line(pos+d*(r-3),pos+d*(r+4),tint,2.,true)

func paint_world():
	var hud=g.hud
	for e in g.mobs:
		if e!=g.boss and not e.has("captain"): continue
		var head=e.actor.global_position+g.cam.global_basis.y*e.actor.region_rect.size.y*e.actor.pixel_size*e.n.scale.y*.54
		var pos=g.cam.unproject_position(head)
		if e.has("captain"):
			draw_ring(pos,clampf(28.+e.n.position.z,13.,27.),HONEY)
		elif core>0.:
			draw_ring(pos,24.+3.*sin(g.clock*11.),CYAN)
	if beam>0. and not g.team.is_empty():
		var shooter=g.survival.find_role(2) if g.second_front else null
		var source=shooter if shooter else g.team[mini(2,g.team.size()-1)]
		var a=g.cam.unproject_position(source.position+Vector3.UP)
		for dir in [-1.,0.,1.]:
			var b=g.cam.unproject_position(Vector3(dir*2.,1.,-15))
			hud.draw_line(a,b,Color(CYAN,beam*1.7),beam*56.,true)
			hud.draw_line(a,b,Color(Color.WHITE,beam*3.),beam*15.,true)
	for m in markers:
		if m.label in ["FULL","CRIT","+1","ARMOR + GUARD"]: continue
		var p=g.cam.unproject_position(m.p)-Vector2(0,14+(.77-m.time)*39)
		var alpha=clampf(m.time*4.,0.,1.)
		g.label_at(p.x+1,p.y+2,m.label,17,Color(g.navy,alpha))
		g.label_at(p.x,p.y,m.label,17,Color(m.tint,alpha))
