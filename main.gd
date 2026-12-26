extends Node3D
const LAST=50
var elites
var ops=preload("res://operations.gd").new()
var menu=preload("res://menu.gd").new()
var convoy=preload("res://convoy.gd").new()
var landscape=preload("res://landscape.gd").new()
var art=preload("res://art.gd").new()
var sunscar=preload("res://sunscar.gd").new()
var weather=preload("res://road_weather.gd").new()
var cam=Camera3D.new()
var hud=Control.new()
var rng=RandomNumberGenerator.new()
var levels=JSON.parse_string(FileAccess.get_file_as_string("res://campaign.json"))
var cfg
var stage=1
var second_front=false
var terrain=1
var combat_tier=1
var late=0.
# Existing rig and movement profiles correspond to the original five bosses.
var boss_profile=1
var unlocked=1
var mode="ready"
var team=[]
var road=[]
var mobs=[]
var gates=[]
var opening=preload("res://opening.gd").new()
var survival=preload("res://survival.gd").new()
var defense=preload("res://defense.gd").new()
var tactics=preload("res://tactics.gd").new()
var rig=preload("res://boss_rig.gd").new()
var compact=preload("res://field_hud.gd").new()
var encounter=preload("res://boss_guard.gd").new()
var medkit=preload("res://field_medkit.gd").new()
var lanes=preload("res://lanes.gd").new()
var breadth=1.
var wounded=0
var effects=[]
var clock=0.0
var wave=0
var cooldown=0.0
var target=0.0
var x=0.0
const Battle=preload("res://battle_art.gd")
var streak=0
var boost=0.
const Soldier=preload("res://squad.gd")
const RATES=[.19,.12,.168,.143]
const DAMAGE=[1.0,1.14,1.95,2.37]
const TINT=["ffbb36","ff7534","29eaff","b889ff"]
var weapon=0
var weapon_flash=0.0
const Gunfire=preload("res://gunfire.gd")
var bank=0.
var stride=0.
var volley=0
var aim_point=Vector3(0,1,-13)
var end_delay=0.0
var sound=preload("res://sound.gd").new()
var fx=preload("res://explosions.gd").new()
var drag=false
var steering_touch=-1
var page=0
var actions=[]
var font=preload("res://ui/Barlow-Bold.ttf")
var navy=Color("0a1e33")
var amber=Color("ffb32a")
var boss=null
var testing=false
var movie_frame=0
var demo=OS.get_cmdline_user_args().has("demo")
var previewing=OS.get_cmdline_user_args().has("preview")
var test_save=false
var review_all=false
var playtest_bridge
const TEST_DIR="user://autopilot/"
const STATS={ # hp, movement, contact cost, size
	"crawler":[3,1,2,1],"runner":[2,1.5,2,.8],"tank":[10,.72,4,1.35],
	"weaver":[4,1.1,2,1],"splitter":[5,.92,3,1.12],"ram":[6,1,4,1.15],
	"rifleman":[2.4,.95,1,1],"guard":[5.1,.82,3,1.08],"hound":[2,1.24,2,.96],
	"atlas":[124,.51,40,3.8],"drill":[95,.54,40,3],"warden":[110,.49,40,3],"titan":[135,.46,40,3.4]}

func spawn(k,p):
	var n=art.make(k)
	add_child(n)
	n.position=p
	return n

func pending_playtest()->bool:
	# The editor can hand an already running game to Autopilot.
	return not test_save and playtest_bridge!=null and playtest_bridge.run_active

func select_save():
	playtest_bridge=get_node_or_null("/root/AutopilotPlaytest")
	var root=get_tree().root
	test_save=root.get_meta("signal_run_test_save",false) or OS.get_environment("AUTOPILOT_RUN_GOING")=="1" or OS.get_cmdline_user_args().has("--test-save")
	if playtest_bridge!=null:
		test_save=test_save or playtest_bridge.run_active or not playtest_bridge.cli_run.is_empty() or not playtest_bridge.cli_url.is_empty()
	if not test_save and not FileAccess.file_exists("user://migration_v1") and OS.get_name() in ["Windows","macOS","Linux"]:
		var success=true
		var old=OS.get_user_data_dir().get_base_dir().path_join("Signal Run")
		for key in ["armory.cfg","review-50.cfg","progress","muted","review-50-muted"]:
			var src=old.path_join(key)
			var dest=OS.get_user_data_dir().path_join(key)
			if FileAccess.file_exists(src) and not FileAccess.file_exists(dest):
				if DirAccess.copy_absolute(src,dest)!=OK:
					success=false
					push_warning("Could not migrate "+key)
		if success:
			var marker=FileAccess.open("user://migration_v1",FileAccess.WRITE)
			if marker: marker.close()
	if test_save:
		# Never fall back to the player's files, even if the directory is unwritable.
		root.set_meta("signal_run_test_save",true)
		menu.save_name=TEST_DIR+"armory.cfg"
		sound.mute_path=TEST_DIR+"muted"
		if DirAccess.make_dir_recursive_absolute(TEST_DIR)!=OK:
			push_warning("Test save folder unavailable. Progress is session-only.")
		root.title="WARBOUND · Test save"
		print("WARBOUND using isolated save ",menu.save_name)
	elif OS.has_feature("campaign_review") or OS.get_cmdline_user_args().has("--review-all") or (OS.has_feature("editor") and FileAccess.file_exists("res://build/review-all.enabled") and OS.get_cmdline_user_args().is_empty()):
		review_all=true
		menu.save_name="user://review-50.cfg"
		sound.mute_path="user://review-50-muted"
		root.title="WARBOUND  |  Review 01-50"
	elif FileAccess.file_exists("user://progress"):
		unlocked=clampi(FileAccess.get_file_as_string("user://progress").to_int(),1,LAST+1)

var portal_hook
var portal_hold=false
var prior_mute=false
func portal_pause(args):
	if portal_hold==bool(args[0]): return
	portal_hold=bool(args[0])
	if portal_hold: prior_mute=AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0,true if portal_hold else prior_mute)
	get_tree().paused=portal_hold

func _ready():
	select_save()
	landscape.build(self)
	sunscar.install(self)
	weather.install(self)
	add_child(convoy)
	convoy.setup(self)
	add_child(sound)
	if OS.has_feature("web"):
		var win=JavaScriptBridge.get_interface("window")
		if win.signalPortal:
			portal_hook=JavaScriptBridge.create_callback(portal_pause)
			win.signalPortal.attach(portal_hook)
			var stored=win.signalPortal.restore()
			if stored is String and not stored.is_empty():
				var profile=ConfigFile.new()
				if profile.parse(stored)==OK: profile.save(menu.save_name)
	add_child(fx)
	fx.art=art
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(paint)
	testing=OS.get_cmdline_user_args().has("check")
	layer.add_child(menu)
	menu.setup(self)
	if review_all: unlocked=maxi(unlocked,LAST)
	reset_run(1 if review_all else mini(unlocked,LAST))
	if demo: reset_run(1)
	if previewing:
		if OS.get_cmdline_user_args().has("opening"):
			await opening_preview()
			return
		await preview()
		return
	if testing:
		verify()
		return
	if review_all:
		menu.open_screen("atlas")
	elif not demo:
		menu.open_screen("home")
		if menu.inspect: screen_test()
		elif OS.get_cmdline_user_args().has("shopcheck"): check_shop()
		else: menu.story.catch_up()

func reset_run(id):
	for list in [mobs,gates]:
		for e in list: e.n.queue_free()
		list.clear()
	for n in team: n.queue_free()
	team.clear()
	effects.clear()
	stage=clampi(id,1,LAST)
	cfg=levels[stage-1]
	second_front=stage>=6
	terrain=1+(stage-1)%5
	combat_tier=mini(stage,10)
	late=clampf((stage-10)/40.,0.,1.)
	boss_profile={"atlas":1,"drill":2,"warden":3,"titan":4}[cfg.boss] if second_front else stage
	elites=preload("res://harbor_elites.gd").new(self) if stage>=4 else null
	ops.reset(self)
	landscape.choose(self,landscape.route(stage))
	sunscar.select(stage)
	convoy.reset()
	survival.reset(self)
	defense.reset(self)
	tactics.reset(self)
	rig.reset(self)
	compact.reset(self)
	encounter.reset(self)
	medkit.reset(self)
	rng.seed=int(cfg.seed)
	mode="ready"
	boss=null
	wave=0
	x=0
	target=0
	weapon=0
	streak=0
	boost=0.
	weapon_flash=0
	bank=0.
	stride=0.
	volley=0
	aim_point=Vector3(0,1,-13)
	end_delay=0
	sound.stop_all()
	sound.set_route(landscape.IDS[landscape.active])
	fx.update(3)
	for j in road.size(): road[j].position.z=9-j*6
	cooldown=0
	clock=0
	drag=false
	steering_touch=-1
	recruit(1,0)
	if stage>=4: recruit(1,2)
	if stage>=8: recruit(1,1)
	if second_front or not survival.live: recruit(7+2*menu.tiers[0]-team.size())
	convoy.armor=menu.tiers[2]
	wounded=0
	resize_road()
	opening.reset(self)
	lanes.reset(self)
	weather.select(terrain)
	next_wave()
	arrange()

func recruit(count, requested_role: int=-1, restored: bool=false):
	for j in mini(count,32-team.size()):
		var n=Soldier.new()
		add_child(n)
		var role: int=survival.recruit_role(requested_role) if survival.live else requested_role
		if role<0:
			role=4
			if stage>=4 and not survival.find_role(2):role=2
			elif stage>=8 and not survival.find_role(1):role=1
		var avatar: int=role if role<3 else maxi(3,team.size())
		n.setup(weapon,avatar,art)
		if survival.live:
			survival.prime(n,role,restored)
			if ops.front>=0 and not restored and n.specialty<0: ops.enlist(n)
		else:
			n.battle_role=role
			ops.enlist(n)
			survival.largest_army=maxi(survival.largest_army,team.size()+1)
		team.append(n)

func resize_road():
	var aspect=hud.size.x/maxf(1.,hud.size.y)
	var width=clampf(.91+(aspect-.56)*.88,.88,1.92)
	if is_equal_approx(width,breadth): return
	var ratio=width/breadth
	breadth=width
	for n in road: n.scale.x=breadth
	for item in sunscar.get_children():
		if item.has_meta("gatehouse"): item.scale.x=breadth
	sunscar.roadside.resize(breadth)
	for e in mobs:
		e.n.position.x*=ratio
		if e!=boss: e.n.scale=Vector3.ONE*STATS[e.k][3]*breadth*.391*(1.69 if e.has("escort_role") else (1.45 if e.has("specialist") else 1.))
	for a in convoy.alerts: a.breadth=breadth

# Short approach before the guns lock on. Splitters release runners inside
# the formation, so those runners are immediately valid targets.

func targetable(e):
	if survival.live:
		if e.get("retreat",false) or e.get("rifle_cover_until",0.)>clock: return false
		if e.has("horde"): return e.age>=.35 and e.n.position.z>=-10.1
		if e.get("specialist","")=="drone" and not e.has("dive") and e.age<.56: return false
		if e==boss: return convoy.boss_clock>=.52 and encounter.dive<.7
		return e.age>=.34+.47*e.row or e.n.position.z>=-3.
	return e.age>=.38+(.25 if wave==1 else .48)*e.row or e.n.position.z>=-3.

func enemy(kind,lane,z,rank_row=0,packet_index=-1):
	var stats=STATS[kind]
	var n=Node3D.new()
	add_child(n)
	n.position=Vector3(lane*breadth,0,z)
	n.scale=Vector3.ONE*stats[3]*(breadth*.391 if stats[3]<3. else 1.)
	var w=Battle.WIDTHS[kind]
	var actor=Battle.card(n,Battle.sheet(kind),Battle.HOSTILES[kind],w)
	var shade
	if sunscar.unit_shadows:
		shade=Node3D.new()
		n.add_child(shade)
		shade.position.y=.023
	else:
		shade=Battle.shadow(n,sunscar.shadow_material,w*1.23,w*.81)
	var hp=stats[0]*cfg.health*(lerpf(.92,1.18,stage/100.) if stats[3]<3. else 1.)
	if opening.live and stats[3]<3.:
		hp*=(.78+.14*mini(wave if packet_index<0 else packet_index,7)+.062*(4. if second_front else stage))
	elif wave>0 and stats[3]<3.: hp*=1.+.17*mini(wave,4)
	var e={"pose":-1,"recoil":0.,"row":rank_row,"actor":actor,"shade":shade,"flash":0.,"age":0.0,"fired":false,"k":kind,"n":n,"hp":hp,"max":hp,"lane":lane,"speed":stats[1],"cost":stats[2]}
	convoy.space_ranks(e)
	mobs.append(e)
	return e

func next_wave():
	if wave==int(cfg.waves):
		boss=enemy(cfg.boss,0,-15)
		boss.hp*=6.25+stage*.016
		if stage>10: boss.hp*=1.45+.22*late
		elif second_front: boss.hp*=1.88+.06*(stage-6)
		elif opening.live: boss.hp*=1.35+.116*stage
		if stage==4: boss.hp*=1.12
		ops.mount(boss)
		boss.max=boss.hp
		boss.speed*=.58
		if opening.live:
			boss.speed*=.79
			survival.enter_boss()
			rig.mount()
		lanes.sentinel.hide()
	elif opening.live:
		opening.spawn_wave()
		if ops.front>=0: ops.wave(wave)
	else:
		var rows=int(cfg.ranks)+(1 if wave==0 else 0)
		var front=-5.25 if wave==0 else -9.25
		for row in rows:
			for j in 6:
				var kind=cfg.types[rng.randi_range(0,cfg.types.size()-1)]
				if row==0:
					kind=["hound","guard","rifleman","rifleman","guard","hound"][j]
				elif row==1 and j==2: kind="rifleman"
				elif row<3 and j%2==0: kind="rifleman"
				var lane=(j-2.5)*.585+(.12 if row%2 else -.06)+rng.randf_range(-.041,.041)
				enemy(kind,lane,front-row*1.38-rng.randf()*.24,row)
		ops.wave(wave)
	wave+=1

func arrange(dt=0.):
	resize_road()
	var density=clampf((team.size()-7.)/19.,0.,1.)
	var center=x*breadth
	var unit=clampf(breadth*.67,.67,1.)
	var flank=(1.49+.32*unit)*unit
	convoy.hull.scale=Vector3.ONE*unit*(1.-density*.24)
	# Keep new specialists beside the tank without changing casualty or recruitment order.
	var flank_slots={}
	if second_front:
		var free=[5,6,3,4].filter(func(k):return k<team.size() and team[k].specialty<4 and team[k].battle_role>=3)
		for k in range(7,team.size()):
			if free.is_empty(): break
			if team[k].specialty<4: continue
			var swap=free.pop_front()
			flank_slots[k]=swap
			flank_slots[swap]=k
	for member in team.size():
		var i=int(flank_slots.get(member,member))
		var dx=0.
		var z=4.06
		var size=unit
		if i<3:
			dx=[0.,-1.89,1.89][i]*unit
			size*=1.08
		elif i<7:
			dx=flank*(1. if i<5 else .81)*(-1 if i%2 else 1)
			z=-.14 if i<5 else 1.42
			size*=.89-density*.24
		else:
			var row=floori((i-7)/6.)
			var count=mini(6,team.size()-7-6*row)
			var half=(count-1)*.425*unit
			var origin=clampf(center,-3.4*breadth+half,3.4*breadth-half)
			dx=origin-center+((i-7)%6-(count-1)*.5)*.85*unit
			z=-.74-row*.65
			size*=.65
		var bound=breadth*3.56
		var desired=Vector3(clampf(center+dx,-bound,bound),0,z)
		if dt>0. and team[member].position.z!=0.:
			team[member].position=team[member].position.lerp(desired,1.-exp(-dt*(28.-z*1.6)))
		else: team[member].position=desired
		team[member].scale=Vector3.ONE*size
	sunscar.compose(hud.size.x/maxf(hud.size.y,1))
	if dt==0.: animate_squad(0.)

func animate_squad(dt):
	if testing: return
	for i in team.size(): team[i].pose(self,i,dt,stride)

func _process(dt):
	if pending_playtest():
		# Discard the live player state before accepting automated input. Stay
		# isolated across restarts and disconnects until this process exits.
		get_tree().root.set_meta("signal_run_test_save",true)
		get_tree().reload_current_scene()
		return
	if previewing or testing: return
	sound.stage_music(opening.live and mode in ["run","paused"],boss!=null,opening.phase,dt,mode=="paused",tactics.choosing)
	if demo:
		movie_frame+=1
		# Jump over repeated waves for a short tour of the five missions.
		const clips={226:[2,0.],376:[3,3.4],556:[4,2.2],751:[5,53.3]}
		if movie_frame in clips:
			var clip=clips[movie_frame]
			reset_run(clip[0])
			testing=true
			for j in roundi(clip[1]*30.): drive(j,false)
			testing=false
			effects.clear()
		if mode in ["ready","run"]:
			drive(movie_frame,false)
		elif end_delay>0:
			opening.finish()
			end_delay=maxf(0.,end_delay-dt)
			fx.update(dt)
			update_trails(dt)
			if end_delay<=0: menu.queue_redraw()
		elif movie_frame>751 and mode=="won":
			end_delay-=dt
			if end_delay< -1.65: get_tree().quit()
		hud.queue_redraw()
		return
	if mode in menu.PAGES or menu.inspect: return
	if tactics.choosing:
		hud.queue_redraw()
		return
	if mode=="run":
		var dir=int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		if dir: target=clampf(target+dir*dt*7,-2.3,2.3)
		tick(minf(dt,.08)*(.18 if compact.expanded else 1.))
	elif mode in ["won","lost"]:
		if end_delay>0:
			menu.queue_redraw()
			opening.finish()
		var finish_dt=dt*.32 if mode=="won" and second_front and end_delay>.95 else dt
		end_delay=maxf(0,end_delay-dt)
		fx.update(finish_dt)
		update_trails(finish_dt)
	elif mode=="ready":
		arrange()
	hud.queue_redraw()

func tick(dt):
	if tactics.choosing: return
	clock+=dt
	if ops.front>=0:ops.update(dt)
	if opening.live and boss: rig.update_lock(dt)
	if opening.live: weather.update(dt)
	boost=maxf(0.,boost-dt)
	var prev=x
	x=move_toward(x,target,dt*10)
	bank=lerpf(bank,(x-prev)/maxf(.001,dt*10.),1.-exp(-dt*15.))
	stride+=dt*(11.87+1.64*absf(bank))
	for n in road:
		n.position.z+=dt*4
		if n.position.z>=12: n.position.z-=78
	if opening.live:
		opening.tick(dt)
		if tactics.choosing: return
		tactics.update(dt)
		if mode!="run": return
	elif wave<=cfg.waves and clock>=wave*4.3: next_wave()
	weapon_flash=maxf(0,weapon_flash-dt)
	if not testing:
		fx.update(dt)
		update_trails(dt)
	lanes.update(dt)
	convoy.update_movement(dt)
	if mode!="run": return
	convoy.support(dt)
	if mode!="run": return
	arrange(dt)
	defense.tick(dt)
	if elites and mode=="run": elites.tick(dt)
	if survival.live:
		if mode!="run": return
	var best=null
	var score=-INF
	for e in mobs.duplicate():
		var n=e.n
		if survival.live and e.get("retreat",false):
			n.position.z-=dt*7.6
			convoy.backstep(e,dt)
			e.actor.modulate.a=maxf(0.,e.actor.modulate.a-dt*1.15)
			if e.actor.modulate.a<=0. or n.position.z< -24.:
				mobs.erase(e)
				n.queue_free()
			continue
		if e.has("merge_from_bay"):
			n.position.x=move_toward(n.position.x,e.lane*breadth,dt*2.3*breadth)
			if is_equal_approx(n.position.x,e.lane*breadth): e.erase("merge_from_bay")
		var motion=survival.rifle_motion(e) if survival.live else 1.
		if e==boss and ops.chief>=0 and not opening.live and n.position.z>=-7.:
			n.position.z=-7.+.43*sin(e.age*2.)
		elif e.has("raider"): survival.move_raider(e,dt)
		elif e.has("specialist"): tactics.mission.move(e,dt)
		elif not survival.live or not encounter.move(e,dt):
			n.position.z+=motion*dt*(3.15 if e==boss else 1.89)*cfg.speed*e.speed*(1.75 if e.k=="ram" and n.position.z>-5 else 1.0)
		if e.k in ["weaver","warden","titan"] and not e.has("specialist"):
			n.position.x=breadth*(e.lane*.5+sin(clock*2.2)*(.87 if e.k=="weaver" else 1.34))
		convoy.animate(e,dt)
		if e.has("raider"): survival.clash(e)
		if e.has("spec"): ops.activate(e)
		if survival.live:
			survival.hostile(e,dt)
			if e.get("detonated",false):
				mobs.erase(e)
				n.queue_free()
				if mode!="run": return
				continue
		if n.position.z>=1.85:
			# Added infantry must actually reach the player's lane; multiple
			# reinforcements cannot stack invisible contact on the same frame.
			if opening.live and e.get("reinforcement",false):
				if absf(x-e.lane)>1.03 or clock<opening.reinforcement_contact_at:
					mobs.erase(e)
					n.queue_free()
					continue
				opening.reinforcement_contact_at=clock+.48
			if opening.live: opening.breaches+=1
			convoy.damage_squad(e.cost,"breach",e.lane)
			blast(n.position,.8)
			mobs.erase(e)
			n.queue_free()
			if mode!="run": return
			continue
		var priority=n.position.z-abs(x-n.position.x/breadth)*.45
		if opening.live and e==boss and rig.selected>=0 and rig.target()==rig.selected: priority+=25.
		if survival.live: priority+=encounter.target_bias(e)
		if e.has("specialist"): priority+=tactics.mission.priority(e)
		if stage==9 and e.has("raider") and absf(x-e.lane)<1.18:priority+=6.
		if e.has("captain") and absf(x-e.lane)<.95: priority+=4.
		if priority>score and targetable(e):
			score=priority
			best=e
	cooldown=maxf(-dt,cooldown-dt)
	if best!=null:
		aim_point=best.actor.global_position+Vector3.UP*best.n.scale.y*.55
		if opening.live and best==boss:
			aim_point=best.actor.global_position+cam.global_basis.y*best.actor.region_rect.size.y*best.actor.pixel_size*best.n.scale.y*.54
			if rig.target()>=0: aim_point=rig.socket(rig.target())
	if best!=null and cooldown<=0:
		var surge=opening.live and defense.surge>0.
		cooldown+=RATES[weapon]*(.63 if opening.rally>0 else 1.)/(1.30 if tactics.has(1) else 1.)/(1.35 if surge else 1.)
		if ops.frost>0.:cooldown+=RATES[weapon]*.48
		var counter=convoy.counter
		convoy.counter=false
		volley+=1
		var p=best.n.position+Vector3.UP*best.n.scale.y*.48
		var strength=survival.squad_strength() if survival.live else minf(team.size(),14.)+maxf(0.,team.size()-14.)*.45
		var damage=strength*.155*(1+stage*.019)*DAMAGE[weapon]*(1+.10*menu.tiers[1])*(1.18 if boost>0 else 1.)*(1.55 if abs(p.x/breadth-x)<1.18*(1.+.1*menu.tiers[6]) else 1.0)
		if counter: damage*=2.
		if x>=lanes.THRESHOLD and gates.any(lanes.in_range): damage*=.71
		var precision=volley%5==0 and survival.find_role(2)!=null
		if precision: damage*=1.52
		if opening.live:
			survival.train()
			damage*=tactics.volley(best,p)
			if best==boss: damage=rig.strike(damage)
			opening.impact(best,precision,counter,p)
			if best==boss and opening.core>0: damage*=2.
		cue(Soldier.GUNS[weapon])
		if counter or (volley%3==0 and (best==boss or best.k in ["tank","guard","ram"])): cue("metal")
		if not testing:
			# Rotate through the ranks so every soldier fires. Damage is
			# resolved once per volley, independent of frame rate and VFX.
			var count=mini(team.size(),7)
			for j in count:
				var i=0 if j==0 else 1+((volley*(count-1)+j-1)%(team.size()-1))
				if team[i].battle_role==2 and team[i].firing_at>=0.: continue
				if survival.live and team[i].battle_hp<team[i].battle_max*.37 and (i+volley)%3==0: continue
				var spread=Vector3(sin(i*7.1+volley)*.19,cos(i*4.6+volley)*.115,0.)
				team[i].schedule(clock+.011*j,aim_point+spread,counter or (precision and (team[i].battle_role==2 if second_front else i==2)))
		# The squad fans out across the nearest ranks. Use lane coordinates
		# for splash so viewport size never affects combat balance.
		var fan=[4,3,4,5][weapon] if absf(x)<lanes.THRESHOLD else 2
		if best.has("horde") and opening.beam<=0. and not surge: fan=mini(fan,2)
		if best!=boss:
			for other in mobs.duplicate():
				if other==best or other==boss or not targetable(other): continue
				var q=other.n.position+Vector3.UP*.5
				var gap=Vector2((p.x-q.x)/breadth,p.z-q.z)
				if gap.length()<(2.65 if weapon<3 else 4.):
					if weapon>=2 and fan>3: tracer(p,q)
					hit(other,damage*(.78 if weapon<2 else .52),q)
					fan-=1
					if fan==0: break
		hit(best,damage,p)
	animate_squad(dt)

func round_fx(muzzle,point,index,counter,tier):
	# Budget cosmetic tracers only. Damage, recoil, enemy warnings and
	# commander shots still run for the full squad on every device.
	if web_canvas and not counter and index>=4 and effects.size()>=14:
		if (index+volley)%3!=0 or effects.size()>=24: return
	var tint=Color("47ffdf") if counter or (opening.live and defense.surge>0.) else (Color("46dfff") if boost>0. else Color(TINT[tier]))
	effects.append({"a":muzzle,"b":point,"life":.205,"color":tint,"tier":tier,"counter":counter,"eject":index%3==0,"angle":index*1.67})

func cue(key):
	if not testing: sound.play(key)

func blast(p,size):
	if not testing:
		fx.blast(p,size)
		effects.append({"a":p,"life":.37,"blast":minf(size,2.5)})

func boost_duration():
	return 3.+.5*menu.tiers[5]

func hit(e,damage,p):
	if opening.live and not testing: weather.hit(p)
	e.hp-=convoy.incoming(e,damage)
	e.flash=.085
	if e.hp>0:
		if survival.live and e==boss: survival.phase_health()
		return
	if e!=boss and boost<=0.:
		streak+=1
		if streak==8:
			boost=boost_duration()
			streak=0
			cue("upgrade")
			burst(convoy.hull.position+Vector3.UP,Color("7ffeff"))
	if opening.live and e!=boss:
		tactics.mission.fallen(e)
		opening.on_kill(e)
	if opening.live and e.has("van_role"):
		if not testing: burst(p,Color("d2af82"))
		cue("hit")
	else:
		blast(p+e.actor.position*e.n.scale,e.n.scale.x*(1. if e==boss else .59))
		cue("boss" if e==boss else ("boom" if e.k in ["tank","ram","splitter"] else "break"))
	if e.k=="splitter":
		for s in [-1,1]: enemy("runner",clampf(p.x/breadth+s*.46,-1.57,1.57),p.z-1)
	e.n.queue_free()
	mobs.erase(e)
	if e==boss:
		boss=null
		convoy.alerts.clear()
		mode="won"
		end_delay=.77
		if opening.live:
			opening.falling_boss(e)
			if demo:
				menu.reward=120+(opening.star_count-1)*30
				opening.bonus=menu.reward-120
		else: cue("victory")
		var next_unlock=maxi(unlocked,stage+1)
		if not testing and not demo and not previewing and not menu.inspect:
			menu.earn(not menu.completed(stage),next_unlock)
		else:
			unlocked=next_unlock

func tracer(a,b):
	if not testing: effects.append({"a":a,"b":b,"life":.153,"color":Color(TINT[weapon]),"shot":true})

func update_trails(dt):
	for f in effects.duplicate():
		f.life-=dt
		if f.life<=0: effects.erase(f)

func burst(p,c):
	if not testing: effects.append({"a":p,"life":.39,"color":c,"burst":true})

func _input(ev):
	if pending_playtest(): return
	if demo or previewing or testing or end_delay>0 or ev.device==InputEvent.DEVICE_ID_EMULATION: return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode==KEY_M:
		sound.toggle()
		menu.queue_redraw()
		return
	if ev is InputEventScreenTouch and not ev.pressed and ev.index==steering_touch:
		steering_touch=-1
	if tactics.choosing:
		if ev is InputEventKey and ev.pressed and not ev.echo:
			if ev.keycode in [KEY_1,KEY_2,KEY_3]: tactics.choose(ev.keycode-KEY_1)
		elif ev is InputEventScreenTouch and ev.pressed: press(ev.position,false)
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT: press(ev.position,false)
		return
	if not mode in ["run","ready"]:
		menu.handle(ev)
		return
	if compact.expanded and ev is InputEventKey and ev.pressed and ev.keycode==KEY_ESCAPE:
		compact.expanded=false
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode in [KEY_F,KEY_B,KEY_H,KEY_G,KEY_E,KEY_Q,KEY_R]:
			compact.expanded=false
		if opening.live and boss and ev.keycode in [KEY_Q,KEY_R]:
			rig.select(0 if ev.keycode==KEY_Q else 1)
		if ev.keycode==KEY_F: opening.activate()
		if ev.keycode==KEY_B: survival.tank_special()
		if ev.keycode==KEY_G: defense.guard()
		if ev.keycode==KEY_E: defense.emergency()
		if ev.keycode==KEY_H: convoy.launch()
		if ev.keycode in [KEY_ESCAPE,KEY_P]:
			if mode=="run":
				compact.expanded=false
				steering_touch=-1
				mode="paused"
			elif mode=="paused": mode="run"
		if ev.keycode in [KEY_SPACE,KEY_ENTER]:
			if mode=="ready" or mode=="paused": mode="run"
			elif mode in ["won","lost"]: advance()
	if ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT:
		drag=ev.pressed
		if drag: press(ev.position)
	elif ev is InputEventMouseMotion and drag and mode=="run": steer(ev.position)
	elif ev is InputEventScreenTouch and ev.pressed:
		var can_steer=steering_touch<0
		if not press(ev.position,can_steer) and can_steer and mode=="run":
			steering_touch=ev.index
	elif ev is InputEventScreenDrag and ev.index==steering_touch and mode=="run": steer(ev.position)

func steer(p):
	var center=hud.size.x*.5
	target=clampf((p.x-center)/minf(395.,center*.76)*2.3,-2.3,2.3)

func advance():
	if mode=="won" and stage==LAST:
		menu.open_screen("atlas")
		return
	reset_run(stage+1 if mode=="won" else stage)
	mode="run"

func press(p,can_steer=true)->bool:
	if tactics.choosing:
		for a in actions:
			if a.key=="tactic" and a.rect.has_point(p): return tactics.choose(a.index)
		return true
	for a in actions:
		if a.rect.has_point(p):
			drag=false
			if a.key=="inactive": return true
			if a.key!="support": compact.expanded=false
			match a.key:
				"support": compact.expanded=not compact.expanded
				"pod": rig.select(a.index)
				"hero": opening.activate()
				"barrage": survival.tank_special()
				"guard": defense.guard()
				"pulse": defense.emergency()
				"air": convoy.launch()
				"mute": sound.toggle()
				"pause":
					steering_touch=-1
					mode="paused"
				"go": mode="run"
				"retry": advance()
				"map": menu.open_screen("atlas")
			return true
	if compact.expanded:
		compact.expanded=false
		return true
	if can_steer and mode in ["run","ready"]:
		mode="run"
		steer(p)
	return false

# A shared white mask atlas lets the web canvas batch adjacent colored
# plates. Flat style boxes rebuild a rounded polygon for every meter tick.
var web_plates:Texture2D
var web_canvas=OS.has_feature("web")
func build_plate_atlas():
	var image=Image.create(256,384,false,Image.FORMAT_RGBA8)
	image.fill(Color(1.,1.,1.,0.))
	for radius in range(1,25):
		var offset=Vector2i(((radius-1)%4)*64,floori((radius-1)/4.)*64)
		var extent=radius*2+2
		for y in extent:
			for x in extent:
				var dx=maxf(0.,absf(x+.5-extent*.5)-1.)
				var dy=maxf(0.,absf(y+.5-extent*.5)-1.)
				var opacity=clampf(radius+.5-sqrt(dx*dx+dy*dy),0.,1.)
				image.set_pixel(offset.x+x,offset.y+y,Color(1.,1.,1.,opacity))
	web_plates=ImageTexture.create_from_image(image)

var box_styles={}
func box(cx,cy,w,h,c,r=10):
	if web_canvas:
		var bounds=Rect2(cx-w*.5,cy-h*.5,w,h)
		if w<=0. or h<=0.: return bounds
		var radius=mini(24,mini(int(r),floori(minf(w,h)*.5)))
		if radius<=1:
			hud.draw_rect(bounds,c)
		else:
			if not web_plates: build_plate_atlas()
			var offset=Vector2(((radius-1)%4)*64,floori((radius-1)/4.)*64)
			var src=Rect2(offset,Vector2.ONE*(radius*2+2))
			var inset=Vector2.ONE*radius
			RenderingServer.canvas_item_add_nine_patch(hud.get_canvas_item(),bounds,src,web_plates.get_rid(),inset,inset,RenderingServer.NINE_PATCH_STRETCH,RenderingServer.NINE_PATCH_STRETCH,true,c)
		return bounds
	var key=Vector2i(c.to_rgba32(),r)
	var style=box_styles.get(key)
	if not style:
		style=StyleBoxFlat.new()
		style.bg_color=c
		style.set_corner_radius_all(r)
		# Animated tints must not grow the cache indefinitely.
		if box_styles.size()<128: box_styles[key]=style
	var rect=Rect2(cx-w*.5,cy-h*.5,w,h)
	hud.draw_style_box(style,rect)
	return rect

func label_at(cx,cy,t,sz=18,col=Color.WHITE):
	hud.draw_string(font,Vector2(cx-180,cy+sz*.34),str(t),HORIZONTAL_ALIGNMENT_CENTER,360,sz,col)

func button(cx,cy,w,t,key,col=Color("196d85")):
	var rect=box(cx,cy,w,46,col)
	label_at(cx,cy,t,17,navy if col==amber else Color.WHITE)
	if key!=null: actions.append({"rect":rect,"key":key})

func paint():
	actions.clear()
	if mode in menu.PAGES: return
	var mid=hud.size.x/2
	var h=hud.size.y
	var y=h/2
	for enemy_unit in mobs:
		if enemy_unit==boss or enemy_unit.hp>=enemy_unit.max: continue
		var sprite=enemy_unit.actor
		var cap=sprite.global_position+cam.global_basis.y*sprite.pixel_size*sprite.region_rect.size.y*enemy_unit.n.scale.y
		var at=cam.unproject_position(cap)
		var hp_width=clampf(34.+cap.z,20.,36.)
		hud.draw_line(at+Vector2(-hp_width*.5,-4),at+Vector2(hp_width*.5,-4),navy,5.)
		hud.draw_line(at+Vector2(-hp_width*.5,-4),at+Vector2(hp_width*(enemy_unit.hp/enemy_unit.max-.5),-4),Color("ff6945"),3.)
	lanes.paint()
	for f in effects:
		if f.has("tier"):
			Gunfire.draw(self,f)
			continue
		var p=cam.unproject_position(f.a)
		if f.has("blast"):
			Gunfire.explosion(self,f,p)
			continue
		if f.has("burst"):
			Gunfire.shimmer(self,f,p)
			continue
		var q=cam.unproject_position(f.b)
		var t=1-f.life/.153
		var a=p.lerp(q,maxf(0,t-.16))
		var b=p.lerp(q,t)
		if t<.35:
			Gunfire.glow(hud,p,30.*(1.-t),Color(f.color,.76))
			hud.draw_circle(p,7,Color(f.color,.41))
			hud.draw_circle(p,4,Color("fffde1"))
		hud.draw_line(a,b,Color(f.color,.29),9,true)
		if boost>0: hud.draw_line(a,b,Color("44faff66"),13,true)
		hud.draw_circle(b,2.45,Color("fffade"))
		if t>.72: hud.draw_circle(q,4,Color(f.color,.75))
		hud.draw_line(a,b,f.color,3,true)
		hud.draw_line(a,b,Color.WHITE,1,true)
	if end_delay>0: return
	if tactics.choosing:
		compact.expanded=false
		tactics.paint_choice()
		return
	if mode in ["paused","lost","won"]: return
	if mode=="run":
		compact.paint()
		return
	if boss!=null:
		var cast=convoy.shielded or not convoy.alerts.is_empty()
		var top=22 if cast else 33
		box(mid,41,253,72 if cast else 48,navy,13)
		var life=231*clampf(boss.hp/boss.max,0,1)
		box(mid,top+18,231,7,Color("411f38"),4)
		box(mid-115.5+life/2,top+18,life,7,Color("ff4250"),4)
		label_at(mid,top,"%s    /    %d%%"%[cfg.get("villain",boss.k).to_upper(),ceili(boss.hp/boss.max*100)],16)
	else:
		box(mid,35,265,50,navy,14)
		label_at(mid,26,"STAGE %02d    /    %s"%[stage,cfg.zone.to_upper()],15)
		box(mid,47,222,6,Color("364e65"),3)
		var progress=222*(opening.progress_ratio() if opening.live else minf(clock/(cfg.waves*4.3),1))
		if progress>0: box(mid-111+progress/2,47,progress,6,amber,3)
		for j in 4:
			var pos=Vector2(mid-111+j*74,47)
			hud.draw_circle(pos,5,Color.WHITE)
			hud.draw_circle(pos,3.5,amber if j*74<=progress else Color("334761"))
	if mode=="ready":
		convoy.paint()
		hud_icon("muted" if sound.muted else "sound",mid*2-38,43,"mute")
		if mode=="ready":
			box(mid,h-100,254,52,Color("bc530c"),14)
			button(mid,h-105,254,"DEPLOY    »","go",amber)
			button(37,43,46,"LV","map")
			box(mid,97,180,30,navy)
			label_at(mid,97,landscape.LABELS[landscape.active],14,amber)
			box(mid,h-157,277,34,navy)
			label_at(mid,h-157,"DRAG OR USE ARROWS TO STEER",14)
		return

func hud_icon(key,x,y,id):
	var rect=box(x,y,48,48,navy,15)
	hud.draw_texture_rect(menu.icons[key],Rect2(x-12,y-12,24,24),false)
	actions.append({"rect":rect,"key":id})

func screen_test():
	reset_run(1)
	for id in ["home","atlas","store","guide","offer","paused","won","run"]:
		menu.open_screen("store" if id=="offer" else id)
		if id=="offer": menu.modal=1
		if id=="won": menu.reward=120
		await get_tree().process_frame
		await capture(str(int(hud.size.x))+id)
		if id=="guide":
			menu.action("learn2")
			menu.action("lesson7")
			await get_tree().process_frame
			await capture(str(int(hud.size.x))+"enemies")
			menu.action("learn3")
			menu.action("lesson2")
			await get_tree().process_frame
			await capture(str(int(hud.size.x))+"units")
		if id=="store":
			menu.action("shop1")
			await get_tree().process_frame
			await capture(str(int(hud.size.x))+"specialists")
			menu.action("item4")
			await get_tree().process_frame
			await capture(str(int(hud.size.x))+"medic")
			menu.action("cancel")
			menu.action("shop0")
		if id=="atlas":
			menu.action("chapters")
			await get_tree().process_frame
			await capture(str(int(hud.size.x))+"chapters")
			menu.action("cancel")
			for n in [1,2,3,4]:
				menu.page=n
				menu.chosen=n*10+1
				menu.queue_redraw()
				await get_tree().process_frame
				await capture(str(int(hud.size.x))+"map"+str(n+1))
	get_tree().quit()

func opening_preview():
	sound.muted=true
	var prefix="phone/" if hud.size.x<700 else ""
	for id in [1,2,3,4,5]:
		reset_run(id)
		mode="run"
		for step in 3300:
			drive(step,false)
			var tag=""
			if step==12: tag="intro%d"%id
			if id==1 and step==133: tag="recruit"
			if id==3 and step==166: tag="breach"
			if id==4 and step==122: tag="mortar"
			if id==5 and step==474: tag="crown"
			if id==5 and boss and convoy.specials==2 and roundi(convoy.attack_time*30)==18: tag="slam"
			if id==5 and boss and opening.strikes==2 and opening.core>1.1 and opening.core<=1.135: tag="exposed"
			if tag!="":
				hud.queue_redraw()
				await capture(prefix+tag)
			if mode!="run" or id<5 and step>177: break
			if step%144==0: await get_tree().process_frame
		if id==5:
			end_delay=0.
			menu.reward=180
			opening.bonus=60
			menu.queue_redraw()
			hud.queue_redraw()
			await get_tree().process_frame
			await capture(prefix+"stars")
	get_tree().quit()

func preview():
	sound.muted=true
	reset_run(1)
	for i in [2,3,4,5,1]:
		reset_run(i)
		mode="run"
		hud.queue_redraw()
		await capture("field%d"%i)
	await capture("preview")
	reset_run(3)
	mode="run"
	for i in 14: tick(1./30.)
	hud.queue_redraw()
	await capture("crossing")
	reset_run(1)
	for step in 717:
		drive(step,true)
		if step in [3,12,23,25,48,83,143,163,221,252,318,413,537,545,570,590,610,620,635]:
			hud.queue_redraw()
			await capture("frame%d"%step)
	for id in [1,2,3,6,10,LAST]:
		reset_run(id)
		for step in 3300:
			drive(step,false)
			if boss and convoy.specials==1:
				var frame=roundi(convoy.attack_time*30.)
				if frame in [9,19,27,33,46]:
					hud.queue_redraw()
					await capture("attack%d_%d"%[id,frame])
					if frame==19: await capture("boss%d"%id)
				if frame>46: break
			if mode!="run": break
	reset_run(4)
	mode="run"
	recruit(25)
	target=2.3
	for step in 28: tick(1./30)
	hud.queue_redraw()
	await capture("platoon")
	get_tree().quit()

func capture(tag):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/"+tag+".png")

func drive(_step,upgrading):
	if mode=="ready": mode="run"
	if mode!="run": return
	if opening.live:
		if tactics.choosing: tactics.choose((stage+tactics.picks.size())%3)
		opening.helm()
		tick(1./30.)
		return
	if clock>=4.29 and (clock<10 or boss!=null) and convoy.air_wait<=0: convoy.launch()
	if convoy.alerts.size() and convoy.alerts[0].ttl<.38:
		for safe in [-2.26,0.,2.26]:
			if convoy.alerts.all(func(a): return absf(safe-a.x)>a.radius+.03):
				target=safe
				break
	elif gates.any(lanes.in_range) and (upgrading or weapon<3 or team.size()<20):
		target=2.3
	elif convoy.blocks.size():
		target=0.
	elif convoy.shielded and boss!=null:
		target=2.28 if boss.n.position.x<0 else -2.28
	elif team.size()<11 and not upgrading and not boss:
		target=-2.26
	else: target=0.
	tick(1.0/30)

func verify():
	testing=true
	var fails=[]
	var hits=0
	var breaks=0
	var attacks=0
	var deflected=0
	var perfects=0
	for id in range(1,LAST+1):
		reset_run(id)
		mode="run"
		for step in 6600:
			if mode!="run": break
			drive(step,false)
		hits+=convoy.dodged
		breaks+=convoy.destroyed
		attacks+=convoy.specials
		deflected+=convoy.shield_hits
		perfects+=convoy.perfects
		if mode!="won" or convoy.sorties==0 or convoy.cannons==0: fails.append(id)
		await get_tree().process_frame
	print("Dodges / blocks / boss casts / shield reductions: ",[hits,breaks,attacks,deflected])
	print("Perfect dodges: ",perfects)
	print("50 stage check, failed: ",fails)
	for id in [1,5,8,11,20,25,30,40,45,LAST]:
		reset_run(id)
		for step in 6600:
			drive(step,true)
			if mode in ["won","lost"]: break
		print("Weapons run ",id," / tank ",convoy.rank," / tier ",weapon+1," / ", mode)
		if weapon<3 or convoy.rank!=3 or mode!="won": fails.append(id)
		await get_tree().process_frame
	if not verify_fronts(): fails.append("new fronts")
	if not verify_skills(): fails.append("hero skills")
	if not verify_lanes(): fails.append("lane rewards")
	if not verify_counters(): fails.append("perfect dodge")
	if not verify_support(): fails.append("support")
	if not verify_survival_support(): fails.append("survival support")
	print("Final failures: ",fails)
	get_tree().quit(0 if fails.is_empty() else 1)

func check_shop():
	testing=true
	sound.muted=true
	menu.save_name="user://auto_test_%d.cfg"%Time.get_ticks_usec()
	unlocked=8
	reset_run(8)
	menu.tiers.fill(0)
	menu.restore()
	var ok=menu.cash==1140
	menu.cash=0
	menu.purchase(0)
	ok=ok and menu.cash==0 and menu.tiers[0]==0
	# Migrate an existing four-item profile without losing its balance.
	var legacy=ConfigFile.new()
	legacy.set_value("base","gold",845)
	legacy.set_value("base","unlocked",8)
	for i in 4: legacy.set_value("gear",str(i),i)
	legacy.save(menu.save_name)
	menu.restore()
	ok=ok and menu.cash==845 and menu.tiers==[0,1,2,3,0,0,0,0] and unlocked==8
	menu.tiers.fill(0)
	menu.action("shop1")
	menu.action("item4")
	menu.action("cancel")
	ok=ok and menu.cash==845 and menu.modal==-1 and menu.shop_tab==1
	menu.action("learn2")
	menu.action("lesson8")
	menu.action("nextnote")
	ok=ok and menu.entry==0 and menu.guide_tab==2
	menu.cash=9000
	for i in menu.ITEMS.size():
		for j in 4: menu.purchase(i)
	menu.cash=0
	menu.tiers.fill(0)
	menu.restore()
	ok=ok and menu.cash==1000 and menu.tiers==[3,3,3,3,3,3,3,3]
	menu.action("deploy")
	convoy.launch()
	ok=ok and team.size()==13 and convoy.armor==3 and convoy.air_wait==10
	ok=ok and convoy.rescues==3 and boost_duration()==4.5 and survival.live
	# Armor protects the tank and each rescue prevents one fatal troop hit.
	reset_run(11)
	mode="run"
	ok=ok and survival.tank_armor==830. and convoy.rescues==3
	for i in 3: survival.hit_actor(team.back(),5000.,"shop")
	ok=ok and convoy.rescues==0 and team.size()==13 and team.back().battle_hp>0.
	survival.hit_actor(team.back(),5000.,"shop")
	ok=ok and team.size()==12
	menu.earn(true)
	menu.earn(false)
	ok=ok and menu.cash==1150
	stage=10
	menu.earn(true)
	ok=ok and menu.cash==1350
	menu.open_screen("home")
	menu.action("atlas")
	menu.action("chapters")
	menu.action("chapter1")
	ok=ok and menu.chosen==11 and menu.page==1 and menu.modal==-1
	menu.action("level11")
	menu.action("deploy")
	ok=ok and mode=="atlas"
	menu.action("left")
	menu.action("level7")
	menu.action("deploy")
	ok=ok and mode=="run" and stage==7
	mode="won"
	menu.action("home")
	ok=ok and stage==8 and mode=="home"
	reset_run(1)
	mode="won"
	opening.star_count=3
	menu.earn(true,8)
	ok=ok and menu.reward==180
	menu.stars.fill(0)
	menu.restore()
	ok=ok and menu.stars[0]==3
	menu.earn(false,8)
	ok=ok and menu.reward==30
	DirAccess.remove_absolute(ProjectSettings.globalize_path(menu.save_name))
	print("Shop, cap, reward and persistence test: ",ok)
	get_tree().quit(0 if ok else 1)

func verify_fronts():
	if levels.size()!=LAST:return false
	for i in LAST:
		var data=levels[i]
		if int(data.stage)!=i+1:return false
		if i<10:
			if data.has("villain") or data.has("specialist"):return false
		elif ops.NAMES.find(data.villain)<0 or int(data.specialist)!=floori(i/10.)-1:return false
	for chapter in 4:
		reset_run(11+10*chapter)
		if ops.chief!=chapter or not ops.has(chapter):return false
		var unit=mobs.back()
		if unit.get("spec",-1)!=chapter:return false
		if chapter==0 and not is_equal_approx(ops.incoming(unit,100.),128.):return false
		if chapter==2 and not is_equal_approx(ops.incoming(unit,100.),132.):return false
		var cost=ops.impact(chapter,4)
		if chapter==1 and convoy.air_wait!=1.:return false
		if chapter==2 and ops.frost!=.65:return false
		if chapter==3 and (cost!=1 or ops.impact(chapter,4)!=4):return false
		if chapter==3:
			ops.update(5.1)
			if ops.impact(3,4)!=1:return false
			recruit(12)
			for j in 4:
				if not ops.has(j):return false
	reset_run(10)
	return ops.front==-1 and ops.chief==-1 and ops.frost==0. and ops.barrier==0.

func verify_skills():
	reset_run(2)
	if team.size()!=1 or survival.find_role(1) or survival.find_role(2):return false
	reset_run(4)
	if team.size()!=2 or survival.find_role(1) or not survival.find_role(2):return false
	# Exercise the complete legacy ability set in an isolated test fixture.
	recruit(1,1)
	recruit(4)
	mode="run"
	opening.activate()
	if opening.casts!=0: return false
	if survival.find_role(0)==null or survival.find_role(1)==null or survival.find_role(2)==null: return false
	x=2.
	var total=0.
	for e in mobs: total+=e.hp
	survival.meters[2]=100.
	opening.activate()
	var after=0.
	for e in mobs: after+=e.hp
	if after>=total or survival.meters[2]>0.: return false
	x=-2.
	var fallen_role=int(team[team.size()-1].battle_role)
	survival.hit_actor(team[team.size()-1],5000.,"test")
	survival.hit_actor(survival.find_role(0),370.,"test")
	var injured=survival.leader_fraction()
	survival.meters[0]=100.
	opening.activate()
	if team.size()!=7 or wounded!=0 or survival.leader_fraction()<=injured or team[team.size()-1].battle_role!=fallen_role: return false
	x=0.
	survival.meters[1]=100.
	opening.activate()
	if opening.rally!=5. or survival.shield!=5. or opening.casts!=3: return false
	survival.hit_actor(survival.find_role(1),5000.,"test")
	if survival.find_role(1)!=null or survival.power_ready(0): return false
	survival.hit_actor(survival.find_role(0),5000.,"test")
	if mode!="lost" or team.is_empty(): return false
	reset_run(11)
	return opening.live and survival.live and opening.rally==0. and survival.find_role(1)!=null and ops.has(0)

func verify_lanes():
	reset_run(1)
	mode="run"
	target=-2.3
	for step in 39: tick(1./30.)
	if lanes.singles!=1 or team.size()!=4 or weapon!=0: return false
	var old_hp=survival.leader_fraction()
	convoy.damage_squad(2,"burst",x)
	tick(1./30.)
	if team.size()!=4 or survival.leader_fraction()!=old_hp or lanes.heals!=0: return false
	if not team.any(func(n):return n.battle_role!=0 and n.battle_hp<n.battle_max): return false
	reset_run(1)
	mode="run"
	target=2.3
	for step in 35: tick(1./30.)
	if weapon!=1 or team.size()!=1 or convoy.rank!=1 or convoy.armor!=0: return false
	reset_run(LAST)
	mode="run"
	var gold=gates.filter(func(a):return not a.blue)[0]
	lanes.award(gold)
	if lanes.crates!=1 or team.size()!=7 or weapon!=1 or convoy.rank!=1: return false
	lanes.add(false,-10.)
	var refit=gates.back()
	refit.refit=true
	lanes.award(refit)
	if convoy.rank!=2: return false
	reset_run(3)
	mode="run"
	for step in 55: tick(1./30.)
	return lanes.crates==0 and lanes.singles==0 and volley>=5 and team.size()==1

func verify_counters():
	reset_run(1)
	recruit(6)
	mode="run"
	# A player already outside the lane gets a regular dodge.
	x=2.
	convoy.warn(0.,.2,1,1.,"TEST",Vector3.ZERO)
	convoy.update_attacks(.21)
	if convoy.counter or convoy.combo!=1: return false
	# Crossing into the second strike is a hit, never a perfect dodge.
	x=0.
	for lane in [0.,2.]:
		convoy.warn(lane,.3,1,1.,"TEST",Vector3.ZERO)
	convoy.update_attacks(.1)
	x=2.
	convoy.update_attacks(.21)
	if convoy.counter or convoy.combo!=0 or convoy.strikes!=1: return false
	convoy.warn(x,.4,1,1.,"TEST",Vector3.ZERO)
	convoy.update_attacks(.1)
	x=0.
	convoy.update_attacks(.31)
	if not convoy.counter or convoy.perfects!=1: return false
	var victim=enemy("tank",0,-2.)
	var hp=victim.hp
	tick(1./30.)
	var expected=survival.squad_strength()*.155*1.019*1.55*2.
	if convoy.counter or not is_equal_approx(hp-victim.hp,expected): return false
	reset_run(1)
	return convoy.perfects==0 and not convoy.counter and convoy.combo==0

func verify_support():
	reset_run(11)
	mode="run"
	convoy.launch()
	convoy.launch()
	if convoy.sorties!=1: return false
	convoy.debris()
	var b=convoy.blocks[0]
	x=b.n.position.x
	b.n.position.z=.61
	convoy.update_movement(.03)
	if not convoy.blocks.is_empty() or survival.damage_events==0: return false
	var previous=survival.leader_fraction()
	convoy.warn(x,.02,1,1,"TEST",Vector3.ZERO)
	convoy.update_attacks(.03)
	if convoy.strikes!=1 or survival.leader_fraction()!=previous: return false
	for ally in team.slice(1): survival.hit_actor(ally,5000.,"support")
	if not survival.isolated() or survival.last_stand_until<=clock: return false
	clock=survival.last_stand_until+.1
	survival.hit_actor(team[0],5000.,"support")
	if mode!="lost": return false
	reset_run(1)
	mode="run"
	for i in 8:
		var victim=enemy("crawler",0,-9)
		hit(victim,100,victim.n.position)
	if boost!=3. or streak!=0: return false
	reset_run(1)
	return boost==0. and streak==0 and convoy.armor==0 and convoy.rank==1 and convoy.air_wait==0 and convoy.alerts.is_empty()






func verify_survival_support():
	reset_run(4)
	mode="run"
	survival.change_tank(6000.,"test")
	if not survival.tank_down or survival.tank_hp!=0 or not convoy.blocks.is_empty(): return false
	var old=convoy.cannons
	convoy.support(2.)
	if convoy.cannons!=old or survival.tank_special(): return false
	survival.gold_pickup(false)
	if survival.tank_down or survival.tank_hp<=0: return false
	survival.tank_power=100.
	if not survival.tank_special() or survival.tank_casts!=1 or survival.tank_power>0.: return false
	# Threats hit the intended lane on arrival, not at launch.
	x=0.
	var previous=survival.leader_fraction()
	survival.warn_role("mark","TEST MARK",0.,1.2,.88,Vector3(0,1,-5))
	convoy.update_attacks(.64)
	if survival.leader_fraction()!=previous: return false
	x=2.
	convoy.update_attacks(.60)
	if survival.leader_fraction()!=previous or opening.dodges<1: return false
	reset_run(5)
	mode="run"
	wave=int(cfg.waves)
	next_wave()
	for phase in [2,3]:
		boss.hp=boss.max*[.65,.30][phase-2]
		survival.phase_health()
		if opening.phase!=phase: return false
	return survival.atlas_seen==3
