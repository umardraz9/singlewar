extends RefCounted

# Triangulate a full-size star in local space. Projected endpoints can
# coincide, and a nearly faded flash can be smaller than a screen pixel.
static var flash_shape:=_make_flash()
static var halo:=_make_halo()

static func _make_halo()->GradientTexture2D:
	var tex=GradientTexture2D.new()
	tex.width=96
	tex.height=96
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(1.,.5)
	tex.gradient=Gradient.new()
	tex.gradient.offsets=PackedFloat32Array([0.,.18,.55,1.])
	tex.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.76),Color(1,1,1,.16),Color(1,1,1,0)])
	return tex

static func glow(hud,p,r,c):
	var extent=Vector2.ONE*r
	hud.draw_texture_rect(halo,Rect2(p-extent,extent*2.),false,c)

# Blend registered keyframes and let the last smoke frame disperse.
static func explosion(g,f,p):
	var age=clampf(1.-f.life/.37,0.,1.)
	var reach=p.distance_to(g.cam.unproject_position(f.a+Vector3.RIGHT*f.blast))
	var strength=clampf(f.blast,.32,1.)
	var flare=1.-smoothstep(.0,.61,age)
	var center=p-Vector2(0,reach*age*.55)
	var size=reach*(2.37+.65*age)
	if flare>0. and (not g.web_canvas or g.effects.size()<16):
		glow(g.hud,center,size*.93,Color(1.,.52,.08,.67*flare))
	var r=reach*(.14+1.68*sqrt(age))
	var ellipse=Vector2(1.,.47)
	if not g.web_canvas or g.effects.size()<16:
		g.hud.draw_set_transform(p,0.,ellipse)
		g.hud.draw_arc(Vector2.ZERO,r,0.,TAU,18 if g.web_canvas else 36,Color(1.,.78,.43,.71*(1.-age)*(1.-age)*strength),maxf(1.,(1.-age)*4.),true)
		g.hud.draw_set_transform(Vector2.ZERO)
	var frame=age*5.7
	var tile=mini(5,floori(frame))
	var mix_in=smoothstep(.27,.97,frame-tile) if tile<5 else 0.
	var fade=1.-smoothstep(.71,1.,age)
	var rect=Rect2(center-Vector2.ONE*size*.5,Vector2.ONE*size)
	for i in range(tile,mini(6,tile+2)):
		var weight=(1.-mix_in if i==tile else mix_in)*fade
		if weight<=.01: continue
		var src=Rect2((i%3)*512,floori(i/3.)*512,512,512)
		g.hud.draw_texture_rect_region(g.Battle.BURST,rect,src,Color(1.,1.,1.,weight))
	if age<.21: glow(g.hud,p,reach*1.13,Color(1.,.95,.72,1.-age/.21))

static func _make_flash()->PackedVector2Array:
	var points=PackedVector2Array()
	for i in 12:
		var span=(1.52 if i==0 else .71) if i%2==0 else .24
		points.append(Vector2.from_angle(i*TAU/12.)*span)
	return points

# Draw the visible part of a round in screen space after projecting the
# muzzle and impact. Travel, casing physics and direction are world-space.
static func draw(g,f):
	var hud=g.hud
	var t=clampf(1.-f.life/.205,0.,1.)
	var travel=minf(1.,t*1.72)
	var origin=g.cam.unproject_position(f.a)
	var target=g.cam.unproject_position(f.b)
	var dir=origin.direction_to(target)
	var across=dir.orthogonal()
	var tint=f.color
	var width=2. if f.tier==0 else 3.
	if f.counter: width=5.
	if t<.29:
		var r=(1.-t/.29)*(13. if f.tier==0 else 17.)*(1.35 if f.counter else 1.)
		if r>=.5:
			glow(hud,origin,r*2.05,Color(tint,.54))
			hud.draw_set_transform(origin,dir.angle(),Vector2.ONE*r)
			hud.draw_colored_polygon(flash_shape,tint)
			hud.draw_set_transform(Vector2.ZERO)
			hud.draw_circle(origin,r*.30,Color("fffbe8"))
	# Small brass ejections, alternating with energy discharges on upgrades.
	if f.tier<2 and f.eject and (not g.web_canvas or g.effects.size()<14):
		var v=Vector3(2.2,1.64,.74)
		var p=g.cam.unproject_position(f.a+Vector3.BACK*.47+v*t*.25+Vector3.DOWN*.55*t*t)
		var spin=Vector2.from_angle(13.*t)*2.1
		hud.draw_line(p-spin,p+spin,Color("ffcc61",1.-t*t),2.1,true)
	if travel<1.:
		var nose=origin.lerp(target,travel)
		var tail=origin.lerp(target,maxf(0.,travel-(.34 if f.tier>=2 else .17)))
		hud.draw_line(tail,nose,Color(tint,.25),width*3.1,true)
		hud.draw_line(tail,nose,tint,width*1.54,true)
		hud.draw_line(tail,nose,Color("fffef4"),width*.57,true)
		if f.tier==2:
			var elbow=tail.lerp(nose,.54)+across*4.9
			hud.draw_polyline(PackedVector2Array([tail,elbow,nose]),Color("afffff"),1.45,true)
		elif f.tier==3:
			hud.draw_circle(nose,4.4,tint)
			hud.draw_circle(nose,2.6,Color.WHITE)
	elif f.eject or f.counter:
		var fade=clampf((t-.58)/.42,0.,1.)
		glow(hud,target,(19. if f.counter else 11.)*(1.+fade),Color(tint,.76*(1.-fade)))
		for j in (2 if g.web_canvas else 4):
			var ray=Vector2.from_angle(j*1.86+f.angle)
			var size=sqrt(fade)*(23. if f.counter else 12.)
			hud.draw_line(target+ray*size*.48,target+ray*size,Color(tint,1.-fade),1.9,true)


# One effect per pickup or critical hit. Staggered sparks float up and fade.
static func shimmer(g,f,p):
	var t=clampf(1.-f.life/.39,0.,1.)
	var radius=clampf(p.distance_to(g.cam.unproject_position(f.a+Vector3.RIGHT)),14.,65.)
	var tint=f.color
	var center=p-Vector2(0.,radius*t*.71)
	var hud=g.hud
	if t<.56: glow(hud,center,radius*(.72+t),Color(tint,.64*(1.-t/.56)))
	var rays=5 if g.web_canvas else 9
	for j in rays:
		var u=clampf((t-.042*(j%3))*1.11,0.,1.)
		if u<=0. or u>=1.: continue
		var dir=Vector2.from_angle(j*TAU/rays+.21)
		var ray=dir*Vector2(1.,.74)*radius*(.67+.36*sin(j*4.2))
		var tip=center+ray*(1.-(1.-u)*(1.-u))
		var fade=1.-smoothstep(.32,1.,u)
		hud.draw_line(tip-ray*.21*(1.-u),tip,Color(tint,fade),2.,true)
		var star=Vector2(0.,3.8*sin(PI*u))
		hud.draw_line(tip-star,tip+star,Color(tint,fade),1.3,true)
		hud.draw_circle(tip,1.35*fade,Color(1.,1.,1.,fade))
