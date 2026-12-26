extends RefCounted
# A single pre-boss sortie on each campaign stage. The convoy owns the model and warning queue.
var body:Node3D
var rotor:Node3D
var tail:Node3D
var port:Node3D
var skin:StandardMaterial3D
var age=0.
var hp=100.
var shots=0
var next_cast=2.1
var next_round=1.6
var fall=0.
var exit_time=0.
var exit_from=Vector3.ZERO
var exit_side=1.
var entry_x=0.
var entry_side=1.
var finished=false
var launched=0
var hits=0

func build(c):
	body=c.harbor_airframe.duplicate()
	body.name="HarborGunship"
	c.add_child(body)
	rotor=body.get_child(c.harbor_rotor.get_index())
	tail=body.get_child(c.harbor_tail.get_index())
	# Duplicate regenerates internal names. Child order stays identical.
	for tip in c.harbor_ports:
		var mount=body.get_child(tip.get_parent().get_index())
		mount.rotation=Vector3.ZERO
		if tip==c.harbor_ports[0]: port=mount.get_child(tip.get_index())
	body.scale=Vector3.ONE*.85
	skin=c.air_material("952a27")
	var hot=c.air_material("ff702a",.4,.8)
	for part in body.get_children():
		if part is MeshInstance3D:
			if part.material_override==c.harbor_air_skin: part.material_override=skin
			elif part.material_override is StandardMaterial3D and part.material_override.emission_enabled: part.material_override=hot
	for side in [-1.,1.]:
		c.air_box(body,Vector3(side*.68,.02,0),Vector3(.83,.09,.42),skin)
		c.air_oval(body,Vector3(side*.96,-.12,0),Vector3(.23,.23,.66),skin)
		c.air_box(body,Vector3(side*.96,-.12,-.32),Vector3(.14,.12,.05),hot)
	c.air_box(body,Vector3(0,-.08,-1.19),Vector3(.51,.09,.08),hot)
	body.show()
	body.rotation=Vector3(0,PI,0)

func cancel(c):
	for a in c.alerts.duplicate():
		if a.has("gunship") and not a.released: c.alerts.erase(a)

func tick(c,dt:float):
	var g=c.g
	if finished or g.clock<24.: return
	var closing=g.boss!=null or g.survival.approaching()
	if not body:
		if closing: return
		build(c)
		entry_side=-c.air_side if c.air_time>0. else 1.
		# Start just outside the current camera, including landscape and ultrawide.
		entry_x=maxf(6.85*g.breadth,c.screen_edge(Vector3(0,3.85,-18.8))+absf(g.cam.position.x)+3.)
		body.rotation.y=PI-entry_side*atan2(entry_x-1.85*g.breadth,12.)
		g.cue("lift")
		c.message("ENEMY AIR  /  LINE UP TO FIRE")
	age+=dt
	rotor.rotate_y(39.*dt)
	tail.rotate_x(49.*dt)
	if hp<=0.:
		fall+=dt
		body.rotate_z(dt*2.7)
		body.rotate_y(dt*4.)
		body.position+=Vector3(.75,-5.6*fall,1.)*dt
		if body.position.y<=.25:
			g.blast(body.position,2.1)
			g.cue("boom")
			body.hide()
			finished=true
		return
	var limit=mini(3,1+floori(g.stage/2.))
	var leaving_early=g.stage<4 and shots>=limit and age>next_cast-1.5
	if closing or age>=15. or exit_time>0. or leaving_early:
		cancel(c)
		if exit_time==0.:
			exit_from=body.position
			exit_side=1. if exit_from.x>=0. else -1.
		exit_time+=dt
		var u=clampf(exit_time/2.,0.,1.)
		var turn=smoothstep(0.,.61,u)
		var climb=pow(maxf(0.,(u-.2)/.8),2.)
		var yaw=rotate_toward(body.rotation.y,-exit_side*1.05,dt*(1.3+turn*2.6))
		body.rotation=Vector3(lerpf(body.rotation.x,.04,dt*4.),yaw,-exit_side*.38*sin(PI*turn))
		var end=Vector3(0.,exit_from.y+3.3,exit_from.z-8.)
		end.x=exit_side*(c.screen_edge(end)+absf(g.cam.position.x)+3.)
		body.position=exit_from.lerp(end,climb)+Vector3(exit_side*.8,.2,1.2)*sin(PI*u)
		if exit_time>=2.:
			body.hide()
			finished=true
		return
	var entry=1.-smoothstep(0.,2.,age)
	var lane=entry_side*1.85*cos(maxf(0.,age-2.)*.59)
	body.position=Vector3(lerpf(lane*g.breadth,entry_side*entry_x,entry),2.85+.095*sin(age*1.63)+entry,-6.8-12.*entry+.48*sin(age*.82))
	var target:float=g.x
	for a in c.alerts:
		if a.has("gunship"):
			target=a.x

	var heading=PI+atan2(target*g.breadth-body.position.x,2.24-body.position.z)
	heading=lerp_angle(heading,PI-entry_side*atan2(entry_x-1.85*g.breadth,12.),entry)
	var yaw=body.rotation.y+clampf(angle_difference(body.rotation.y,heading)*(1.-exp(-dt*3.4)),-dt*1.46,dt*1.46)
	body.rotation=Vector3(-.06-.10*entry,yaw,entry_side*.25*entry+.14*lane/1.85)
	var aim=body.to_local(Vector3(target*g.breadth,.85,2.24))
	var pivot=port.get_parent()
	pivot.rotation.y=lerpf(pivot.rotation.y,clampf(atan2(-aim.x,maxf(.2,-aim.z)),-.55,.55),1.-exp(-12.*dt))
	pivot.rotation.x=lerpf(pivot.rotation.x,atan2(aim.y,maxf(.2,-aim.z)),1.-exp(-12.*dt))
	for a in c.alerts:
		if a.has("gunship") and not a.released: a.source=port.global_position
	if age>=next_round:
		next_round=age+.45
		var aligned=absf(g.x-lane)<1.15
		var count=mini(4,g.team.size()-1)
		for i in count:
			var origin=g.survival.impact_world(g.team[i+1])
			c.fire(origin,body.global_position,Color("76ece4"))
		var boost=1.35 if g.ops.has(1) else 1.
		hp=maxf(0.,hp-count*(2.35 if aligned else .59)*boost)
		if hp<=0.:
			cancel(c)
			g.blast(body.position,.95)
			g.cue("boom")
			return
	if age<next_cast or shots>=limit or not c.alerts.is_empty(): return
	if g.survival.recovery() or g.defense.jam>0. or g.defense.marked_shot() or g.medkit.active() or g.tactics.pending or g.tactics.mission.reserved() or g.tactics.mission.diving(): return
	var rocket=shots%2==1
	g.survival.warn_role("air_rocket" if rocket else "sweep","AIR ROCKET" if rocket else "AIR BURST",g.x,(1.85 if rocket else 1.55)+maxi(0,4-g.stage)*.12,1.14,port.global_position)
	var a=c.alerts.back()
	a.from_unit=true
	a.gunship=true
	if not rocket: a.attachment=7
	if rocket:
		a.attachment=3
		a.kind="titan"
		a.flight=.65
	shots+=1
	next_cast=age+4.15

func paint(g):
	if not body or not body.visible or g.cam.is_position_behind(body.global_position): return
	var p=g.cam.unproject_position(body.global_position)
	if hp<50.:
		for i in 9:
			var t=fmod(age*1.8+i/9.,1.)
			var offset=Vector2(13.*sin(age*4.+i),-48.)*t
			g.hud.draw_circle(p+offset,3.+10.*t,Color("262536",.68*(1.-t)))
			if t<.3: g.hud.draw_circle(p+offset,4.,Color("ff872b"))
	if hp>0. and exit_time==0. and age>1.:
		var q=g.cam.unproject_position(body.global_position+Vector3.UP*.77)
		g.box(q.x,q.y,44.,6.,Color("271624"),3)
		g.box(q.x-20.+hp*.2,q.y,hp*.4,3.,Color("ff6246"),1)
