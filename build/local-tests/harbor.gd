extends SceneTree
var g
var checks={}
var details={}
func _initialize(): call_deferred("run")
func start():
	g.reset_run(4)
	g.mode="run"
func pickup():
	var a=g.gates.filter(func(i):return i.blue)[0]
	var before=g.team.size()
	g.x=g.lanes.blue_entry()-.2
	a.n.position.z=g.lanes.STOP
	g.lanes.update(0.)
	return g.team.size()-before
func shop():
	var gained=[]
	for rank in 4:
		g.menu.tiers[0]=rank
		start()
		gained.append(pickup())
	g.menu.tiers.fill(0)
	details.shop=gained
	checks.first_pickup=gained==[1,3,5,7]
func survival():
	start()
	var s=g.survival
	var lead=g.team[0]
	var hp=lead.battle_hp
	g.clock=10.
	for i in 6:
		if g.team.size()==1: break
		s.damage(4,"boss",0.)
	checks.screen=g.team.size()==1 and lead.battle_hp==hp and s.casualty_count==1
	g.clock+=2.9
	s.damage(3,"boss",0.)
	checks.grace=lead.battle_hp==hp
	g.clock+=.2
	s.damage(3,"boss",0.)
	checks.exposed=lead.battle_hp<hp and g.mode=="run"
	checks.rebuild=pickup()>0 and g.team.size()>1
	start()
	for i in 20:
		g.clock+=1.
		s.damage(4,"boss",0.)
		if g.mode=="lost": break
	checks.lethal=g.mode=="lost"
	for gunner in [false,true]:
		start()
		g.recruit(5)
		g.arrange()
		var command=g.team[0]
		var passed=true
		for i in 2:
			var role="sweep" if gunner else "mark"
			s.warn_role(role,"TEST",0.,1.5,1.13,Vector3.ZERO)
			var a=g.convoy.alerts.back()
			if gunner: s.harbor_lock(a,true)
			var before=command.battle_hp+command.battle_armor
			g.convoy.update_attacks(1.23)
			var expected=i==int(gunner)
			passed=passed and a.lead_lock==expected and (a.visual_targets[0].n==command)==expected
			g.convoy.update_attacks(.3)
			passed=passed and (command.battle_hp+command.battle_armor<before)==expected
		checks["gunner" if gunner else "sniper"]=passed

func helicopter():
	for attackers in [0,3]:
		start()
		var c=g.convoy
		for i in attackers+1:
			var e=g.enemy("tank" if i==0 else "rifleman",float(i-1),-7.-i)
			e.age=2.
			e.hp=1000.
			e.max=e.hp
		g.survival.tank_down=true
		c.launch()
		for i in 210:
			g.clock+=1./30.
			c.update_movement(1./30.)
			c.support(1./30.)
		if attackers==0:
			checks.rocket=c.harbor_rockets>0 and c.salvo.is_empty() and not c.air_retreat
			details.passes=c.air_passes
			checks.utility=c.harbor_rotor.get_child_count()==4 and c.harbor_ports.size()==2 and c.harbor_tail.position.z>2.4 and c.air_passes>=4
		else:
			checks.retreat=c.air_retreat and c.air_integrity<=.23 and not c.copter.visible
func raid():
	start()
	g.recruit(12)
	g.arrange()
	g.clock=24.
	var c=g.convoy
	var r=c.raid
	var hp=g.team[0].battle_hp
	var warning=false
	var dodged=false
	for i in 420:
		g.clock+=1./30.
		if dodged: g.x=1.85*cos(maxf(0.,r.age-2.)*.59)
		r.tick(c,1./30.)
		if not c.alerts.is_empty():
			var a=c.alerts.front()
			if a.kind=="titan":
				warning=a.duration>=1.8
				g.x=2.25
			elif not dodged: g.x=0.
		c.update_attacks(1./30.)
		if r.launched==2 and c.alerts.is_empty(): dodged=r.hits==1
		if r.finished: break
	checks.air_screen=r.hits>0 and g.survival.casualty_count>0 and g.team[0].battle_hp==hp
	checks.air_dodge=warning and dodged
	checks.air_crash=r.finished and r.hp<=0. and not r.body.visible

func titan():
	start()
	g.wave=int(g.cfg.waves)
	g.next_wave()
	var c=g.convoy
	var s=g.survival
	s.phase_cast=1
	s.harbor_cast(c,g.boss,Vector3.ZERO,1)
	c.animate(g.boss,.01)
	checks.brace=g.boss.pose==0
	c.alerts.front().ttl=.29
	c.animate(g.boss,.01)
	checks.release_pose=g.boss.pose==2
	checks.burst=c.alerts.back().get("survival","")=="rifle_fire"
	c.alerts.clear()
	g.boss.hp=.70*g.boss.max
	s.phase_health()
	s.phase_cast=1
	s.harbor_cast(c,g.boss,Vector3.ZERO,2)
	checks.missiles=g.opening.phase==2 and c.alerts.size()==2
	for slot in 2:
		g.rig.select(slot)
		for i in 30:
			if g.rig.intact(slot): g.rig.strike(22.)
	checks.disarm=c.alerts.is_empty() and g.rig.destroyed==2
	g.boss.hp=.35*g.boss.max
	s.phase_health()
	s.phase_cast=2
	s.harbor_cast(c,g.boss,Vector3.ZERO,3)
	checks.ram=g.opening.phase==3 and c.alerts.size()==2 and c.alerts.all(func(a):return a.kind=="drill" and not a.has("pod"))
func snapshot(label:String):
	g.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/local-tests/"+label+".png")

func elite_trial():
	start()
	g.recruit(1)
	g.arrange()
	for e in g.mobs: e.n.queue_free()
	g.mobs.clear()
	for i in 5:
		var unit=g.enemy("rifleman",0.,-4.-i)
		unit.age=1.
		unit.hp=1.
	g.elites.tick(.41)
	checks.arc=g.ops.has(4) and g.elites.last_chain==4 and g.mobs.size()==1
	g.elites.tick(.41)
	checks.arc_charge=g.elites.shots==1 and g.elites.charged_at>g.clock+7.
	for cancel in [true,false]:
		start()
		g.wave=int(g.cfg.waves)
		g.next_wave()
		g.clock+=2.
		g.encounter.reinforcement()
		var m=g.elites.captain
		if m==null:
			checks.marshal=false
			return
		if cancel: g.hit(m,1000.,m.n.position)
		var before=g.mobs.size()
		g.clock+=4.
		g.elites.tick(.1)
		g.elites.tick(.1)
		if cancel: checks.interrupt=g.elites.stopped and g.mobs.size()==before
		else: checks.reserves=g.elites.calls==1 and g.mobs.size()==before+2
	if OS.get_cmdline_user_args().has("portraits"):
		g.testing=false
		g.recruit(5)
		g.arrange()
		g.boss.n.position.z=-9.
		g.elites.captain.n.position.z=-8.
		g.convoy.animate(g.elites.captain,.035)
		await snapshot("elite-pair")
		g.testing=true

func battle():
	var render=OS.get_cmdline_user_args().has("capture") and DisplayServer.get_name()!="headless"
	if render: g.testing=false
	var flight=false
	var titan_frames=[]

	start()
	var phases=[]
	for i in 6000:
		if g.mode!="run": break
		g.drive(i,false)
		if render and not flight and g.convoy.air_passes>=1 and g.convoy.air_burst>.14:
			flight=true
			await snapshot("utility")
		if render and g.boss and g.boss.pose==2 and not g.opening.phase in titan_frames:
			titan_frames.append(g.opening.phase)
			await snapshot("titan"+str(g.opening.phase))
		if g.boss and not g.opening.phase in phases: phases.append(g.opening.phase)
		if i%240==0: await process_frame
	if render and g.mode=="won":
		g.demo=false
		for i in 18: g._process(1./30.)
		g.demo=true
		await snapshot("titan-fall")
	var s=g.survival
	var leader=int(s.find_role(0)!=null)
	var alive=g.team.size()-leader
	var fallen=s.casualty_count+leader-1
	details.battle={"arc_shots":g.elites.shots,"calls":g.elites.calls,"stopped":g.elites.stopped,"air_attacks":g.convoy.raid.launched,"air_hits":g.convoy.raid.hits,"air_down":g.convoy.raid.hp<=0.,"result":g.mode,"seconds":snappedf(g.clock,.1),"boss_seconds":snappedf(g.convoy.boss_clock,.1),"phases":phases,"pods":g.rig.destroyed,"losses":fallen,"joined":s.harbor_joined,"back":s.harbor_returned,"alive":alive,"rockets":g.convoy.harbor_rockets}
	checks.completed=g.mode=="won" and phases==[1,2,3]
	checks.accounting=1+s.harbor_joined+s.harbor_returned-fallen==alive
func run():
	g=load("res://main.tscn").instantiate()
	g.demo=true
	root.add_child(g)
	g.set_process(false)
	g.menu.set_process(false)
	g.testing=true
	g.sound.muted=true
	if not g.test_save or g.menu.save_name!="user://autopilot/armory.cfg":
		quit(3)
		return
	g.menu.tiers.fill(0)
	var suite=OS.get_cmdline_user_args()[-1]
	for name in ["shop","survival","helicopter","titan","battle"]:
		if suite=="all" or suite==name:
			await call(name)
			if name=="helicopter": raid()
			if name=="titan": await elite_trial()
			await process_frame
	var ok=not checks.is_empty() and not false in checks.values()
	print("LOCAL_RESULT ",JSON.stringify({"pass":ok,"level":4,"suite":suite,"checks":checks,"details":details}))
	quit(0 if ok else 2)

