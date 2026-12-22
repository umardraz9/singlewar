extends RefCounted
# Register each painted keyframe at its feet. A cast is driven by the same
# countdown as its gameplay hit, even on a frame that crosses the release.
const Art=preload("res://battle_art.gd")
const CASTS=preload("res://battle/casts.png")
const ATTACK=preload("res://battle/pounce.png")
const FRAMES={
	"atlas":[Rect2(540,456,456,520),Rect2(1026,450,508,532),Art.HOSTILES.atlas],
	"drill":[Rect2(3,13,408,353),Rect2(420,0,409,358),Rect2(840,27,413,377)],
	"warden":[Rect2(29,412,356,394),Rect2(419,403,409,408),Rect2(832,423,421,387)],
	"titan":[Rect2(14,830,388,410),Rect2(419,835,407,406),Rect2(833,816,421,426)],
	"crawler":[Rect2(8,4,505,460)],"runner":[Rect2(556,0,424,482)],
	"tank":[Rect2(1025,0,510,473)],"weaver":[Rect2(0,488,508,454)],
	"splitter":[Rect2(510,488,510,518)],"ram":[Rect2(1031,490,486,487)]}
const SCALE={"atlas":[.85,.9,1.],"drill":[.97,1.,1.06],"warden":[.83,1.,1.09],"titan":[.94,1.,1.055],
	"crawler":[1.04],"runner":[.88],"tank":[1.],"weaver":[.93],"splitter":[1.06],"ram":[1.01]}
const RELEASE={"atlas":.64,"rifleman":0.,"drill":.54,"titan":.55,"warden":.6,"tank":0.,"weaver":0.,"test":0.}
const COLORS={"atlas":"ff6319","rifleman":"ff9c30","drill":"ff9527","titan":"ff4723","warden":"c763ff","tank":"ffb129","weaver":"c560ff","test":"ff7341"}

static func pose(e,frame):
	if frame==e.pose: return
	e.pose=frame
	var actor=e.actor
	var rect=Art.HOSTILES[e.k] if frame<0 else FRAMES[e.k][frame]
	actor.texture=Art.sheet(e.k) if frame<0 or e.k=="atlas" else (CASTS if SCALE[e.k].size()==3 else ATTACK)
	actor.region_rect=rect
	actor.offset=Vector2(0,rect.size.y*.5)
	actor.pixel_size=Art.WIDTHS[e.k]*(1. if frame<0 else SCALE[e.k][frame])/rect.size.x

static func windup(e,t):
	var release=RELEASE[e.k]
	var frame=-1
	if t>=0.:
		if t<.19: frame=0
		elif t<release: frame=1
		elif t<release+.25: frame=2
		elif t<release+.42: frame=0
	pose(e,frame)
	var actor=e.actor
	# Brace, release, then settle back into the walk.
	if t<0.: return
	var strike=maxf(0.,t-release)
	var thrust=sin(PI*clampf(strike/.38,0.,1.))
	actor.position.z+=(-.11*sin(PI*minf(t/release,1.))+.34*thrust) if e.k=="drill" else -.13*thrust
	if e.k=="warden": actor.position.y+=.117*sin(minf(t/.89,1.)*PI)
	if frame==1: actor.modulate+=Color(.21,.115,.046,0)*sin(PI*t/release)

static func attack_pose(e,walk):
	var step=-1
	var z=e.n.position.z
	match e.k:
		"hound","guard","rifleman":
			e.actor.flip_h=e.lane>0
			e.actor.position.y+=walk*walk*(.043 if e.k=="hound" else .009)
			e.actor.rotation.z=.045*walk
		"crawler":
			if z>-4.8 or walk>.72:
				step=0
			e.actor.flip_h=e.lane>0.
		"runner","ram":
			if walk>.1 or z>-3.2:
				step=0
			e.actor.flip_h=e.lane>0.
			e.actor.position.y+=.028*maxf(0.,walk)
		"splitter":
			if walk>.47 or e.hp<e.max*.48: step=0
		"weaver":
			if walk>.33 or e.recoil>0: step=0
		"tank":
			if e.recoil>0: step=0
	pose(e,step)
	e.actor.position.z-=.24*sin(e.recoil*PI/.2)

static func origin(g,e,side):
	var actor=e.actor
	var height=actor.region_rect.size.y*actor.pixel_size*e.n.scale.y*actor.scale.y
	var offsets={"atlas":Vector2(.28*side,.79),"rifleman":Vector2(.25,.57),"titan":Vector2(side*.324,.759),"warden":Vector2(0,.61),
		"tank":Vector2(0,.65),"weaver":Vector2(0,.24),"drill":Vector2(0,.12)}
	var port=offsets[e.k]
	return actor.global_position+g.cam.global_basis.y*height*port.y+g.cam.global_basis.x*port.x*actor.pixel_size*actor.region_rect.size.x*e.n.scale.x

static func point(g,a,u):
	var endpoint=g.survival.visual_endpoint(a,0) if a.has("visual_targets") else Vector3(a.x*a.breadth,.13,2.24)
	var boss_aim:bool=a.get("boss_aim",false)
	if boss_aim: endpoint=g.survival.boss_visual_endpoint(a)
	var pos=a.source.lerp(endpoint,u)
	if a.has("attachment"):
		match a.attachment:
			3:
				pos.y+=2.2*sin(PI*u)
				pos.x+=a.side*.62*sin(PI*u)
			4:
				pos.y=lerpf(a.source.y,.14,smoothstep(0.,.19,u))
				if boss_aim: pos.y=lerpf(pos.y,endpoint.y,smoothstep(.72,1.,u))
			5: pos.x+=.42*sin(TAU*u)
			6:
				pos.y+=2.8*sin(PI*u)
				pos.x+=a.side*sin(PI*u)
		return pos
	if a.has("survival"):
		var arc=1.39 if a.survival in ["rocket","siege"] else (.57 if a.survival=="drone" else .08)
		pos.y+=sin(PI*u)*arc
		return pos
	match a.kind:
		"drill": pos.y=lerpf(.14,endpoint.y,smoothstep(.72,1.,u)) if boss_aim else .14
		"warden":
			pos.x+=sin(u*TAU)*.64
			pos.y+=.49*sin(PI*u)
		"titan":
			pos.x+=a.side*1.11*sin(PI*u)
			pos.y+=1.18*sin(PI*u)
		_: pos.y+=1.61*sin(PI*u)
	return pos


static func rifle_show(g,a):
	var hud=g.hud
	var cam=g.cam
	if not a.released:
		for e in a.rifle_sources:
			if not g.survival.rifle_living(e): continue
			var pos=cam.unproject_position(g.survival.rifle_origin(e))
			var flash=.32+.23*absf(sin(g.clock*17.))
			hud.draw_circle(pos,6.3,Color(1.,.24,.031,flash))
			hud.draw_circle(pos,2.2,Color("fff0b7"))
		return
	var u=clampf(1.-a.ttl/float(a.flight),0.,1.)
	for i in a.rifle_origins.size():
		var origin: Vector3=a.rifle_origins[i]
		var styles=a.get("rifle_styles",[])
		var style: String=styles[i] if i<styles.size() else ""
		var rim=Color("ff9d48") if style=="heavy" else (Color("f294b1") if style=="scout" else Color("fff2a0"))
		var flash=1.-smoothstep(.11,.42,u)
		var source=cam.unproject_position(origin)
		if flash>0.:
			hud.draw_circle(source,9.,Color(1.,.25,.035,.33*flash))
			hud.draw_circle(source,4.6,Color("ffad51",flash))
			hud.draw_circle(source,2.5,Color("fffcc4",flash))
		for j in (2 if style=="heavy" else 3):
			var target=g.survival.visual_endpoint(a,i+j) if a.has("visual_targets") else Vector3(a.x*a.breadth+(i-1)*.16,.28,2.19)
			var phase=(u-j*.15)/(1.-j*.15)
			if phase<0. or phase>1.: continue
			var lead=origin.lerp(target,phase)
			var tail=origin.lerp(target,maxf(0.,phase-.133+.020*j))
			var a_screen=cam.unproject_position(tail)
			var b_screen=cam.unproject_position(lead)
			hud.draw_line(a_screen,b_screen,Color(rim,.28),5.2 if style=="heavy" else 4.25,true)
			hud.draw_line(a_screen,b_screen,rim,2.10 if style=="heavy" else 1.68,true)
			hud.draw_circle(b_screen,2.30,rim)

static func projectile(g,a):
	# Blade, shield, hammer and drone attacks have their own moving visuals.
	if a.get("elite_id",-1) in [2,4,7,8]: return
	if a.has("rifle_sources"):
		rifle_show(g,a)
		return
	var hud=g.hud
	var cam=g.cam
	var tint=Color(COLORS[a.kind])
	var u=1.-a.ttl/(float(a.flight) if a.has("flight") else a.duration-RELEASE[a.kind])
	if not a.released or u<0.: return
	if a.get("attachment",0)==7:
		for j in 6:
			var v=(u-j*.092)/(1.-j*.092)
			if v<0.: continue
			var lateral=g.cam.global_basis.x*(j%3-1)*.29*v
			var lead=cam.unproject_position(point(g,a,v)+lateral)
			var rear=cam.unproject_position(point(g,a,maxf(0.,v-.14))+lateral)
			hud.draw_line(rear,lead,Color("ff360966"),8.,true)
			hud.draw_line(rear,lead,Color("ffcb52"),3.,true)
			hud.draw_circle(lead,2.7,Color("ffffcd"))
		return
	var p=cam.unproject_position(point(g,a,u))
	if g.opening.live and g.boss and not a.has("survival") and not a.has("pod") and g.stage in [1,5]:
		# A fist or dash drives a visible wave along the actual danger strip.
		for i in 3:
			var f=maxf(0.,u-.055*i)
			var z=lerpf(-6.,2.24,f)
			var ridge=PackedVector2Array()
			for j in 13:
				var offset=(j-6)/6.
				ridge.append(track_point(g,a,offset,z-.55*offset*offset))
			hud.draw_polyline(ridge,Color("ff4b257a"),8.-i,true)
			hud.draw_polyline(ridge,Color("fff2bd") if i==0 else Color("ff9836"),2.,true)
		return
	if a.get("attachment",0)==5:
		var start=cam.unproject_position(a.source)
		hud.draw_line(start,p,Color("bc4aff60"),10.,true)
		hud.draw_line(start,p,Color("eebaff"),2.5,true)
	if a.get("attachment",0)==6:
		var center=cam.unproject_position(point(g,a,1.))
		hud.draw_arc(center,17.+(1.-u)*15.,0.,TAU,24,Color("ffc36b"),2.,true)
	var size=lerpf(3.0,5.5,u) if a.has("survival") and a.survival not in ["rocket","siege"] else lerpf(5.,12.,u)
	var last=p
	for i in range(1,10):
		var t=maxf(0.,u-.022*i)
		var tail=cam.unproject_position(point(g,a,t))
		var fade=1.-i*.099
		if a.kind=="drill":
			var w=Vector3.RIGHT*a.breadth*a.radius*fade*.92
			var left=cam.unproject_position(point(g,a,t)-w)
			var right=cam.unproject_position(point(g,a,t)+w)
			var ridge=tail-Vector2(0,(7.+9.*absf(sin(i*34.+g.clock*22.)))*fade)
			hud.draw_polyline(PackedVector2Array([left,ridge,right]),Color(tint,fade),4.,true)
			hud.draw_circle(ridge,3.*fade,Color("fff295"))
		else:
			hud.draw_line(last,tail,Color(tint,fade*.42),size*1.52*fade,true)
			hud.draw_line(last,tail,Color("fff3d7",fade),size*.5*fade,true)
		last=tail
	if a.kind=="drill": return
	hud.draw_circle(p,size*1.75,Color(tint,.22))
	hud.draw_circle(p,size,tint)
	hud.draw_circle(p,size*.61,Color("ffffd9"))
	if a.kind in ["weaver","warden"]:
		for j in 3:
			var angle=11.*g.clock+TAU*j/3.
			hud.draw_arc(p,size*1.57,angle,angle+1.28,10,Color("f6baff"),2.,true)
	elif a.kind=="titan":
		var dir=(p-last).normalized()
		var right=dir.orthogonal()
		for s in [-1,1]:
			var tip=p+size*(right*s*.75-dir*1.04)
			hud.draw_colored_polygon(PackedVector2Array([tip,p-dir*size*.67,p+dir*size*.17]),Color("b23424"))
		hud.draw_line(p-dir*size*.86,p+dir*size*.41,Color("292232"),size*.98,true)
		hud.draw_line(p-dir*size*.68,p+dir*size*.5,Color("c4daed"),size*.62,true)
		hud.draw_colored_polygon(PackedVector2Array([p+size*(dir*.39-right*.48),p+size*(dir*.39+right*.48),p+size*dir*1.37]),Color("ff5533"))
		hud.draw_circle(p-dir*size*.93,size*.36,Color("fff599"))

static func shield(g):
	var boss=g.boss
	var sprite=boss.actor
	var center=g.cam.unproject_position(sprite.global_position)
	var height=sprite.region_rect.size.y*sprite.pixel_size*sprite.scale.y*boss.n.scale.y
	var top=g.cam.unproject_position(sprite.global_position+g.cam.global_basis.y*height)
	var active=absf(g.x-boss.n.position.x/g.breadth)<=1.6
	var radius=center.distance_to(top)*(.56 if active else .4)
	center=center.lerp(top,.46)
	var tint=Color("d299ff") if active else Color("4effd6")
	g.hud.draw_circle(center,radius,Color(tint,.108 if active else .028))
	for j in 6:
		var angle=j*PI/3.+g.clock*.65
		var arc=.93 if active else .42
		g.hud.draw_arc(center,radius,angle,angle+arc,12,Color(tint,.26),5.,true)
		g.hud.draw_arc(center,radius,angle,angle+arc,12,tint,1.6,true)
		g.hud.draw_circle(center+Vector2.from_angle(angle)*radius,2.2,Color.WHITE)

static func track_point(g,a,lateral: float,depth: float)->Vector2:
	return g.cam.unproject_position(Vector3((a.x+lateral*a.radius)*g.breadth,.1,depth))

static func lane(g,a):
	# Keep the warning anchored on the attack line, independent of damage radius.
	var hud=g.hud
	var target=track_point(g,a,0.,2.24)
	var remaining=clampf(float(a.ttl)/a.duration,0.,1.)
	var edge=Color("ffcc64") if a.ttl<=.42 else Color("ff9366")
	var outline=Color("24161b",.92)
	var r=13.
	hud.draw_arc(target,r,0.,TAU,32,outline,4.5,true)
	if remaining>.015:
		hud.draw_arc(target,r,-PI*.5,-PI*.5+TAU*remaining,32,edge,2.,true)
	for i in 4:
		var d=Vector2.from_angle(i*PI*.5)
		hud.draw_line(target+d*8.,target+d*17.,outline,4.,true)
		hud.draw_line(target+d*8.,target+d*17.,edge,2.,true)
	hud.draw_circle(target,3.,outline)
	hud.draw_circle(target,1.8,edge)
	projectile(g,a)
