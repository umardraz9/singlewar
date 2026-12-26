extends Control
# Artwork is static. All labels, nodes, credits and interactive targets are drawn at runtime.
static var HERO:Texture2D:
	get:
		if HERO==null: HERO=load("res://ui/command.png")
		return HERO
const MAPS=["map","jungle","snow","port","volcano"]
const CHAPTERS=["Three Knocks","Break the Wall","Silent Skies","Icebound","Last Crossing"]
var story=preload("res://story.gd").new()
var check_story=false
var current_art:Texture2D
var map_index=-1
static var GEAR:Texture2D:
	get:
		if GEAR==null: GEAR=load("res://ui/store.png")
		return GEAR
const HEAD=preload("res://ui/Barlow-BlackItalic.ttf")
const BOLD=preload("res://ui/Barlow-Bold.ttf")
const BODY=preload("res://ui/Barlow-SemiBold.ttf")
const INK=Color("081726")
const PANEL=Color("102740")
const ICE=Color("bed4e5")
const GOLD=Color("ffb32a")
const MINT=Color("54edd4")
const EDGE=Color("38536d")
const WHITE=Color.WHITE
const SAVE="user://armory.cfg"
const ITEMS=["Reinforcements","Rapid fire","Tank plating","Air command","Field medic","Power cell","Target scope","Heavy cannon"]
const DETAIL=["Extra soldiers","Squad damage","Starting armor","Air cooldown","Troops saved","Overdrive","Aim tolerance","Tank damage"]
const COST=[150,300,550]
const PAGES=["home","atlas","store","guide"]
const NAMES=["Lobby","Campaign","Shop","Field guide"]
const NAV=["home","map","shop","book"]
var game
var icons={}
var targets=[]
var page=0
var chosen=1
var modal=-1
var cash=300
var tiers=[0,0,0,0,0,0,0,0]
var reward=0
const Elite=preload("res://harbor_elites.gd")
var clears=Array(range(50)).map(func(_i):return 0)
var first_win=false
var stars=Array(range(50)).map(func(_i):return 0)
var toast=""
var toast_time=0.0
# Several controls can invoke the same action, especially in the footer.
# Keep focus on one physical control and resolve its action on activation.
var focus_index=-1
var focus_id:String:
	get: return targets[focus_index].key if focus_index>=0 and focus_index<targets.size() else ""
var over=""
var held=""
var glow={}
var w=0.0
var h=0.0
var small=false
var lmargin=24.0
var fade_x
var fade_y
var halo
var shop_tab=0
var guide_tab=0
var entry=0
var press_at=Vector2.ZERO
var time=0.
const KIT=preload("res://ui/kit.png")
static var TITLE:Texture2D:
	get:
		if TITLE==null: TITLE=load("res://ui/warbound-logo.png")
		return TITLE
const Art=preload("res://battle_art.gd")
const STEEL=Color("486788")
const SUB=Color("b3ccdf")
const HONEY=Color("ffcb45")
const SKY=Color("65e1ff")
const ACCENTS=[MINT,HONEY,SKY,Color("9bafff"),Color("ff876f"),Color("43deff"),Color("cf87ff"),Color("ffa441")]
const COPY=["+2 troops per rank on first pickup (1–5) or at start.","Add 10% squad damage per rank.","Add 110 tank armor per rank.","Call the gunship one second sooner.","Prevent one troop loss per rank.","Extend Overdrive by 0.5s per rank.","Widen the aim bonus zone 10% per rank.","Add 10% tank damage per rank."]
var previous=""
var inspect=false
var save_name=SAVE

func setup(owner_game):
	game=owner_game
	story.setup(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for key in NAV+["next","prev","play","lock","check","close","sound","muted","pin","flag","star","pause","plus","shield","bolt","aim"]:
		icons[key]=load("res://ui/"+key+".svg")
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	fade_x=gradient(Vector2.RIGHT,[.0,.2,.52,1.0],[.72,.47,.0,.0])
	fade_y=gradient(Vector2.DOWN,[.0,.19,.56,.92,1.],[.71,.08,.03,.84,1.])
	halo=gradient(Vector2.RIGHT,[0.,.45,1.],[1.,.4,0.])
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(1.,.5)
	halo.gradient.colors=PackedColorArray([WHITE,Color(WHITE,.4),Color(WHITE,0.)])
	inspect=OS.get_cmdline_user_args().has("screens")
	if not game.demo and not game.previewing and not game.testing and not inspect:
		restore()

func gradient(dir,offsets,alpha):
	var t=GradientTexture2D.new()
	t.gradient=Gradient.new()
	var colors=PackedColorArray()
	for a in alpha: colors.append(Color(INK,a))
	t.gradient.offsets=PackedFloat32Array(offsets)
	t.gradient.colors=colors
	t.fill_to=dir
	t.width=256
	t.height=256
	return t

func restore():
	var cfg=ConfigFile.new()
	cash=300+120*(game.unlocked-1)
	if cfg.load(save_name)==OK:
		game.unlocked=clampi(int(cfg.get_value("base","unlocked",game.unlocked)),1,game.LAST+1)
		story.seen=int(cfg.get_value("story","seen",0))
		cash=maxi(0,int(cfg.get_value("base","gold",300+120*(game.unlocked-1))))
		for i in clears.size(): clears[i]=maxi(0,int(cfg.get_value("clears",str(i+1),0)))
		for i in stars.size(): stars[i]=clampi(int(cfg.get_value("missions",str(i+1),0)),0,3)
		for i in ITEMS.size(): tiers[i]=clampi(int(cfg.get_value("gear",str(i),0)),0,3)

func persist():
	if game.pending_playtest(): return false
	var cfg=ConfigFile.new()
	cfg.load(save_name)
	cfg.set_value("story","seen",story.seen)
	cfg.set_value("base","gold",cash)
	cfg.set_value("base","unlocked",maxi(game.unlocked,int(cfg.get_value("base","unlocked",1))))
	for i in clears.size(): cfg.set_value("clears",str(i+1),clears[i])
	for i in stars.size(): cfg.set_value("missions",str(i+1),stars[i])
	for i in ITEMS.size(): cfg.set_value("gear",str(i),tiers[i])
	var temporary=save_name+".tmp"
	if cfg.save(temporary)!=OK: return false
	var source=ProjectSettings.globalize_path(temporary)
	if DirAccess.rename_absolute(source,ProjectSettings.globalize_path(save_name))==OK:
		if OS.has_feature("web"):
			var win=JavaScriptBridge.get_interface("window")
			if win.signalPortal: win.signalPortal.save(cfg.encode_to_text())
		return true
	DirAccess.remove_absolute(source)
	return false

func earn(first,next_unlock=-1):
	first_win=first
	clears[game.stage-1]+=1
	reward=(200 if game.stage%10==0 else 120) if first else 30
	if game.opening.live and game.mode=="won" and game.stage<=game.LAST:
		var i=game.stage-1
		var earned=game.opening.star_count
		game.opening.bonus=maxi(0,earned-maxi(stars[i],1))*30
		stars[i]=maxi(stars[i],earned)
		reward+=game.opening.bonus
	cash+=reward
	check_story=true
	if next_unlock>=0: game.unlocked=next_unlock
	if not persist(): notify("Progress and credits are session-only")

func purchase(i):
	if i<0 or i>=ITEMS.size() or tiers[i]>=3: return
	var price=COST[tiers[i]]
	if cash<price:
		notify("Win battles to earn more credits")
		return
	cash-=price
	tiers[i]+=1
	if not persist():
		tiers[i]-=1
		cash+=price
		notify("Unable to save. Credits returned.")
		return
	modal=-1
	game.cue("upgrade")
	notify(ITEMS[i]+" upgraded to level "+str(tiers[i]))

func benefit(i,level):
	return [str(7+2*level),"+%d%%"%(10*level),str(110*level),"%d sec"%(13-level),str(level),"%.1f sec"%(3.+.5*level),"+%d%%"%(10*level),"+%d%%"%(10*level)][i]

func notify(msg):
	toast=msg
	toast_time=2.3

func open_screen(id):
	modal=-1
	focus_index=-1
	held=""
	over=""
	targets.clear()
	game.drag=false
	game.steering_touch=-1
	if not game.review_all and game.mode=="won" and id in PAGES: game.stage=mini(game.unlocked,game.LAST)
	game.mode=id
	game.visible=not id in PAGES
	if id=="atlas":
		chosen=game.stage
		page=floori((chosen-1)/10.0)
	if id in PAGES: game.sound.stop_all()
	queue_redraw()
	game.hud.queue_redraw()

var deploying=false
var battle_materials_ready=false
var infantry_ready=false

func action(id):
	if deploying: return
	held=""
	focus_index=-1
	targets.clear()
	match id:
		"home","atlas","store","guide": open_screen(id)
		"sound": game.sound.toggle()
		"resume": open_screen("run")
		"chapters": modal=99
		"journal":
			story.library=true
			story.tab=0
		"nextnote": entry=wrapi(entry+1,0,INDEX[guide_tab].size())
		"backnote": entry=wrapi(entry-1,0,INDEX[guide_tab].size())
		"cancel","cancel_done": modal=-1
		"buy": purchase(modal)
		"deploy","next","again":
			var level=chosen if game.mode=="atlas" else game.stage
			if id=="next": level+=1
			if level>game.unlocked or level>game.LAST:
				queue_redraw()
				return
			# Give the browser a chance to paint before the first GL shader pass.
			var browser=JavaScriptBridge.get_interface("window") if OS.has_feature("web") else null
			if browser and browser.warboundDeploy:
				deploying=true
				browser.warboundDeploy(level)
				await RenderingServer.frame_post_draw
				await get_tree().process_frame
			game.reset_run(level)
			open_screen("run")
			if deploying:
				# Draw tiny copies once behind the overlay. WebGL otherwise stops
				# mid-wave to link the bird, spark, weapon and aircraft materials.
				var preview:Node3D
				if not battle_materials_ready:
					preview=Node3D.new()
					game.cam.add_child(preview)
					for model in [game.convoy.harbor_airframe,game.sunscar.air.flock]:
						var sample=model.duplicate()
						preview.add_child(sample)
						sample.transform=Transform3D.IDENTITY
						sample.show()
					preview.add_child(game.art.make("spark"))
					preview.add_child(game.art.make("rifle"))
					preview.position=Vector3(0.,0.,-3.)
					preview.scale=Vector3.ONE*.002
					preview.show()
					battle_materials_ready=true
				# The van troops use a different billboard from the regular squad.
				var infantry_sample:Sprite3D
				if game.terrain in [3,4] and not infantry_ready:
					var infantry=game.weather.infantry
					var poses=infantry.load_role("rifleman")
					if not poses.is_empty():
						infantry_sample=infantry.soldier_card()
						infantry_sample.texture=poses[0]
						infantry_sample.position=Vector3(0.,0.,-2.)
						infantry_sample.pixel_size=.00001
						game.cam.add_child(infantry_sample)
						infantry_ready=true
				await RenderingServer.frame_post_draw
				if infantry_sample: infantry_sample.queue_free()
				if preview: preview.queue_free()
				browser.warboundDeploy(0)
				deploying=false
			if OS.has_feature("web"):
				var win=JavaScriptBridge.get_interface("window")
				if win.signalPortal: win.signalPortal.start()
			game.cue("join")
			toast_time=0
		"left","right":
			page=clampi(page+(1 if id=="right" else -1),0,MAPS.size()-1)
			chosen=clampi(game.unlocked,1+page*10,10+page*10)
		_:
			if id.begins_with("chapter"):
				page=clampi(int(id.substr(7)),0,MAPS.size()-1)
				chosen=clampi(game.unlocked,1+page*10,10+page*10)
				modal=-1
			elif id.begins_with("shop"): shop_tab=int(id.substr(4))
			elif id.begins_with("learn"):
				guide_tab=int(id.substr(5))
				entry=0
			elif id.begins_with("lesson"): entry=int(id.substr(6))
			elif id.begins_with("level"):
				chosen=clampi(int(id.substr(5)),1,game.LAST)
				if chosen<=game.unlocked: game.stage=chosen
			elif id.begins_with("item"):
				modal=int(id.substr(4))
	if not id in ["sound","deploy","next","again","buy"]: game.cue("tap")
	queue_redraw()

func find_id(p):
	for item in targets:
		if item.area.has_point(p): return item.key
	return ""

func handle(ev):
	if deploying: return
	if story.index>=0 or story.library:
		story.control(ev)
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode in [KEY_ESCAPE,KEY_P]:
			if modal>=0: action("cancel")
			elif game.mode=="paused": action("resume")
			else: action("home")
		elif ev.keycode in [KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT] and not targets.is_empty():
			var reverse=ev.shift_pressed or ev.keycode in [KEY_LEFT,KEY_UP]
			if focus_index<0 or focus_index>=targets.size():
				focus_index=targets.size()-1 if reverse else 0
			else:
				focus_index=wrapi(focus_index+(-1 if reverse else 1),0,targets.size())
		elif ev.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			if focus_id!="": action(focus_id)
			elif modal<0:
				match game.mode:
					"home","atlas": action("deploy")
					"paused": action("resume")
					"lost": action("again")
					"won": action("next" if game.stage<game.LAST else "atlas")
	elif ev is InputEventMouseMotion:
		over=find_id(ev.position)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if over!="" else Input.CURSOR_ARROW)
	elif (ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.index==0):
		var id=find_id(ev.position)
		if ev.pressed:
			press_at=ev.position
			held=id
			focus_index=-1
		else:
			var delta=ev.position-press_at
			if modal<0 and absf(delta.x)>maxf(66.,absf(delta.y)*1.45):
				if game.mode=="atlas": action("right" if delta.x<0 else "left")
				elif game.mode=="store": action("shop1" if delta.x<0 else "shop0")
				elif game.mode=="guide": action("nextnote" if delta.x<0 else "backnote")
			elif held==id and id!="": action(id)
			held=""
	queue_redraw()

func _process(dt):
	if check_story and game.mode=="won" and game.end_delay<=0.:
		check_story=false
		story.catch_up()
	story.update(dt)
	if previous!=game.mode:
		targets.clear()
		previous=game.mode
		over=""
		focus_index=-1
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		queue_redraw()
	if game.mode in ["ready","run"]: return
	time+=dt
	if game.mode in ["home","atlas","guide"] and int(time*24.)!=int((time-dt)*24.): queue_redraw()
	if toast_time>0:
		toast_time-=dt
		queue_redraw()
	for t in targets:
		var v=glow.get(t.key,0.0)
		var goal=1.0 if t.key==over else 0.0
		if v!=goal:
			glow[t.key]=move_toward(v,goal,dt*7)
			queue_redraw()

func target(r,key):
	targets.append({"area":r,"key":key})

func panel(r,c,rad=14,border=Color.TRANSPARENT,weight=1):
	var b=StyleBoxFlat.new()
	b.bg_color=c
	b.set_corner_radius_all(rad)
	if border.a>0:
		b.border_color=border
		b.set_border_width_all(weight)
	draw_style_box(b,r)

func text_at(x,y,t,sz=18,c=WHITE,f=BOLD,center=false):
	var px=x-f.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5 if center else x
	draw_string(f,Vector2(round(px),round(y+(f.get_ascent(sz)-f.get_descent(sz))*.5)),t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func icon(key,x,y,s,c=WHITE):
	draw_texture_rect(icons[key],Rect2(x-s/2,y-s/2,s,s),false,c)

func kit(i,x,y,sz):
	var u=i%4
	var v=floori(i/4.)
	var src=Rect2([0,315,627,944][u],[0,314,630,938][v],[311,309,309,310][u],[308,307,301,316][v])
	draw_texture_rect_region(KIT,Rect2(x-sz*.5,y-sz*.5,sz,sz),src)

func artwork(sheet,rect,center,span):
	var dims=rect.size*(span/maxf(rect.size.x,rect.size.y))
	draw_texture_rect_region(sheet,Rect2(center-dims*.5,dims),rect)

func coin(x,y,r):
	kit(12,x,y,2.3*r)

func aura(x,y,sx,sy,col):
	draw_texture_rect(halo,Rect2(x-sx*.5,y-sy*.5,sx,sy),false,col)

func plate(r,fill,edge=STEEL,rad=15):
	panel(Rect2(r.position+Vector2(0,4),r.size),Color("030b19b0"),rad)
	panel(r,fill,rad,edge)
	draw_line(r.position+Vector2(rad,1),Vector2(r.end.x-rad,r.position.y+1),Color("d1f3ff35"),1.)

func photo(tex,anchor=.5,vertical=.5):
	var full=tex.get_size()
	var size_src=size/maxf(w/full.x,h/full.y)
	var origin=(full-size_src)*Vector2(anchor,vertical)
	draw_texture_rect_region(tex,Rect2(Vector2.ZERO,size),Rect2(origin,size_src))
	var zoom=size/size_src
	return Rect2(-origin*zoom,full*zoom)

func btn(r,key,label,bright=false,sym=""):
	var c=HONEY if bright else Color("183650")
	var fg=INK if bright else WHITE
	panel(Rect2(r.position+Vector2(0,4),r.size),Color("ba580c") if bright else Color("050f20"),12)
	panel(r,c,12,Color("ffdd75") if bright else EDGE,2)
	panel(Rect2(r.position+Vector2(3,2),Vector2(r.size.x-6,r.size.y*.46)),Color("ffffff28"),10)
	var mid=r.get_center()
	text_at(mid.x-(11 if sym!="" else 0),mid.y,label,24 if bright else 18,fg,HEAD if bright else BOLD,true)
	if sym!="": icon(sym,r.end.x-29,mid.y,22,fg)
	target(r,key)

func _draw():
	targets.clear()
	if game.mode in ["ready","run"] or game.end_delay>0: return
	w=size.x
	h=size.y
	small=w<805
	lmargin=14 if small else clampf(w*.045,32,90)
	if story.index>=0 or story.library:
		story.paint()
		return
	if game.mode in PAGES:
		match game.mode:
			"home": lobby()
			"atlas": atlas()
			"store": shop()
			"guide": guide()
		topbar()
		footer()
		if modal>=0:
			targets.clear()
			if modal==99: chapters()
			else: confirm_buy()
	else: results()
	for t in targets:
		var v=glow.get(t.key,0.0)
		if held==t.key: panel(t.area,Color(INK,.3),12)
		elif v>0: panel(t.area,Color(1,1,1,v*.115),12)
	if focus_id!="": panel(targets[focus_index].area.grow(3),Color.TRANSPARENT,14,MINT,3)
	if toast_time>0:
		panel(Rect2(w*.5-182,h-143,364,46),INK,12,MINT)
		text_at(w*.5,h-120,toast,16,MINT,BOLD,true)

func topbar():
	var x=lmargin
	var right=w-x
	if game.mode=="home":
		var log_box=Rect2(x,16,167,52)
		plate(log_box,Color("0b2035e8"))
		story.image_in(0,Rect2(x+7,22,40,40),Vector2(.51,.2),1.6)
		text_at(x+56,32,"Mira   •   %d/3"%(1+int(game.unlocked>=4)+int(game.unlocked>=8)),16)
		icon("play",x+62,53,12,HONEY)
		text_at(x+75,53,"RADIO LOG",13,HONEY)
		target(log_box,"journal")
	else:
		plate(Rect2(x,18,46,46),Color("0c2238ec"))
		icon("prev",x+23,41,21)
		target(Rect2(x,18,46,46),"home")
		var heading={"atlas":"CAMPAIGN","store":"SUPPLY SHOP","guide":"FIELD GUIDE"}[game.mode]
		text_at(x+60,42,heading,20 if small else 33,WHITE,HEAD)
	var slot=Rect2(right-161,20,106,42)
	plate(slot,Color("07192cf0"),Color("668ca5"),21)
	coin(right-144,41,16)
	text_at(right-97,41,str(cash),17,WHITE,BOLD,true)
	if game.mode!="store": target(slot.grow(2),"store")
	var r=Rect2(right-44,19,44,44)
	plate(r,Color("102840ec"))
	icon("muted" if game.sound.muted else "sound",right-22,41,22)
	target(r,"sound")

func footer():
	var cell=minf(940.,w-6)/4.
	var cy=h-39
	draw_rect(Rect2(0,h-81,w,81),Color("061525f9"))
	draw_line(Vector2(0,h-81),Vector2(w,h-81),Color("5683a0"),2.)
	for i in 4:
		var x=w*.5+(i-1.5)*cell
		var on=game.mode==PAGES[i]
		var r=Rect2(x-cell*.48,h-80,cell*.96,80)
		if on:
			panel(r,Color("163751"),9)
			draw_line(Vector2(x-cell*.42,h-80),Vector2(x+cell*.42,h-80),HONEY,3.)
			aura(x,cy-9,cell,90,Color("53cbff55"))
		if w<730:
			kit(i,x,cy-16,53 if on else 41)
			text_at(x,cy+19,NAMES[i],16,HONEY if on else ICE,BOLD,true)
		else:
			var tw=BOLD.get_string_size(NAMES[i],HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
			kit(i,x-tw*.5-11,cy-2,58 if on else 46)
			text_at(x+25,cy,NAMES[i],20,HONEY if on else ICE,BOLD,true)
		target(r,PAGES[i])

func completed(level:int)->bool:
	return clears[level-1]>0 if game.review_all else level<game.unlocked

func finished_count(start:int,count:int)->int:
	if not game.review_all: return clampi(game.unlocked-1-start,0,count)
	var done=0
	for i in range(start,start+count): done+=int(clears[i]>0)
	return done

func payout(level):
	return 30 if completed(level) else (200 if level%10==0 else 120)

func lobby():
	var stage=game.stage
	var cfg=game.levels[stage-1]
	var width=minf(411.,w-30.) if small else clampf(w*.36,335.,470.)
	var x=(w-width)*.5 if small else maxf(lmargin,w*.062)
	var base=h-112.
	var top=base-201.
	var dst=Vector2(w,top+50. if small else h-78.)
	draw_rect(Rect2(Vector2.ZERO,size),INK)
	if game.unlocked<8:
		story.image_in(0 if game.unlocked<4 else 1,Rect2(Vector2.ZERO,dst),Vector2(.54,.21))
	else:
		var full=HERO.get_size()
		var src=dst/maxf(dst.x/full.x,dst.y/full.y)
		draw_texture_rect_region(HERO,Rect2(Vector2.ZERO,dst),Rect2((full-src)*Vector2(.713 if small else .63,.075),src))
	draw_texture_rect(fade_y,Rect2(Vector2.ZERO,dst),false)
	if not small: draw_texture_rect(fade_x,Rect2(Vector2.ZERO,dst),false)
	for i in 20:
		var f=fmod(time*.093+i*.261,1.)
		var pos=Vector2(w*(.5+.48*sin(9.17*i+f*.41)),dst.y*(1.-.57*f))
		draw_circle(pos,1.+i%3*.6,Color(1.,.76,.24,sin(PI*f)*.68))
	var logo_w=width*1.023 if not small else minf(270.,width*.72)
	var logo_y=(top+74.)*.5 if not small else top-logo_w*.25-9
	draw_texture_rect(TITLE,Rect2(x+width*.5-logo_w*.5,logo_y-logo_w*.25,logo_w,logo_w*.5),false)
	var card=Rect2(x,top,width,201.)
	plate(card,Color("0b2136f7"),Color("5787a4"),19)
	target(Rect2(x+5,top+5,width-10,107),"atlas")
	panel(Rect2(x+17,top+16,92,23),Color("104861"),6)
	text_at(x+63,top+27,"STAGE  %02d"%stage,14,SKY,BOLD,true)
	text_at(x+119,top+27,"%d WAVES"%cfg.waves,13,SUB)
	text_at(x+18,top+60,game.landscape.LABELS[game.landscape.route(stage)].capitalize(),30,WHITE,HEAD)
	icon("flag",x+27,top+93,16,MINT)
	text_at(x+44,top+93,cfg.zone,16,ICE,BODY)
	var bx=x+width-72
	aura(bx,top+57,130,119,Color("f7592a69"))
	game.ops.portrait(self,cfg,Vector2(bx,top+47),76)
	text_at(bx,top+94,cfg.get("villain",cfg.boss).to_upper(),14,Color("ffb391"),BOLD,true)
	icon("next",card.end.x-17,top+56,17,SUB)
	btn(Rect2(x+14,base-77,width-28,59),"deploy","REPLAY" if completed(stage) else "DEPLOY",true)
	coin(x+width-87,base-48,13)
	text_at(x+width-69,base-48,"+%d"%payout(stage),16,INK)
	if not small:
		var right=w-lmargin
		plate(Rect2(right-191,base-44,191,44),Color("071929da"))
		kit(13,right-168,base-24,46)
		text_at(right-137,base-23,"%d / 50 cleared"%finished_count(0,50),17)
		icon("next",right-17,base-23,16,HONEY)
		target(Rect2(right-191,base-44,191,44),"atlas")

func chapter_name(i):
	return CHAPTERS[i]

func route_points():
	var path=PackedVector2Array()
	var low=h-233.
	var width=minf(w,1490.)
	var heights=[.92,.71,.78,.51,.22,.41,.68,.57,.26,.07]
	var compact=[Vector2(.27,1.),Vector2(.59,1.),Vector2(.82,.81),Vector2(.52,.71),Vector2(.15,.68),Vector2(.34,.40),Vector2(.66,.46),Vector2(.82,.23),Vector2(.46,.12),Vector2(.17,.01)]
	for i in 10:
		var v=compact[i] if small else Vector2(.08+i*.092,heights[i])
		if page%2: v.x=1.-v.x
		path.append(Vector2(w*.5+width*(v.x-.5),lerpf(208.,low,v.y)))
	return path

func road_segment(points,index):
	var a=points[index]
	var b=points[index+1]
	var start=points[maxi(0,index-1)]
	var end=points[mini(9,index+2)]
	var road=PackedVector2Array()
	for n in 21: road.append(a.cubic_interpolate(b,start,end,n/20.))
	var clear=completed(page*10+index+1)
	draw_polyline(road,Color("122136b9"),20.,true)
	draw_polyline(road,Color("bcffee") if clear else Color("f4e1b8"),14.,true)
	draw_polyline(road,Color("0ea18c") if clear else Color("9d8059"),10.,true)
	for n in [3,8,13,18]: draw_line(road[n],road[n+2],Color("fff3d4"),2.6,true)

var patrol=preload("res://map_patrol.gd").new()

func atlas():
	if map_index!=page:
		map_index=page
		current_art=load("res://ui/"+MAPS[page]+".png")
	var map_rect=photo(current_art,.32+.035*page)
	patrol.paint(self,map_rect)
	draw_texture_rect(fade_y,Rect2(Vector2.ZERO,size),false)
	var cx=w*.5
	var cw=minf(w-24,505.)
	var cy=112.
	plate(Rect2(cx-cw*.5,cy-29,cw,58),Color("0a2237f5"),Color("6591b1"),16)
	var cleared=finished_count(page*10,10)
	for i in 4:
		panel(Rect2(cx+cw*.5-82+(i%2)*8,cy-7+floori(i/2.)*8,6,6),SKY,1)
	text_at(cx,cy-12,("%s  %02d   /   05        %d CLEARED"%["REVIEW" if game.review_all else "CHAPTER",page+1,cleared]),13,SKY,BOLD,true)
	text_at(cx,cy+10,chapter_name(page).to_upper(),22,WHITE,HEAD,true)
	for side in [-1,1]:
		var ax=cx+side*(cw*.5-30)
		var ok=page>0 if side<0 else page<MAPS.size()-1
		var area=Rect2(ax-23,cy-23,46,46)
		panel(area,Color("214262") if ok else Color("112940"),11)
		icon("prev" if side<0 else "next",ax,cy,24,HONEY if ok else STEEL)
		if ok: target(area,"left" if side<0 else "right")
	target(Rect2(cx-cw*.5+55,cy-26,cw-110,52),"chapters")
	var path=route_points()
	for i in 9: road_segment(path,i)
	for i in 10:
		var stage=page*10+i+1
		var done=completed(stage)
		var on=stage==chosen
		var active=on if game.review_all else stage==game.unlocked
		var p=path[i]
		var span=clampf(w*.149,54.,65.) if small else clampf(w*.077,59,93)
		if i==9: span*=1.055 if small else 1.1
		if on: span*=1.1
		var mark=p+Vector2(0,-span*.27)
		aura(p.x,p.y,span*1.62,span*.75,Color("001121ec"))
		if on:
			var pulse=.5+.5*sin(time*4.)
			aura(p.x,p.y-12,span*1.9,span*1.81,Color(1.,.72,.14,.7))
			draw_set_transform(p,0,Vector2(1.,.53))
			draw_circle(Vector2.ZERO,span*(.64+pulse*.065),Color(1.,.94,.58,.78-pulse*.49),false,3.,true)
			draw_circle(Vector2.ZERO,span*.594,HONEY,false,5.,true)
			draw_set_transform(Vector2.ZERO)
		if (page>0 and i==9) or (i in [2,4,8] and not done and not active):
			var enemy=game.levels[stage-1]
			aura(mark.x,mark.y,span*1.25,span*1.26,Color("370e08dd"))
			game.ops.portrait(self,enemy,mark,span*.95)
		else: kit(7 if i==9 else (5 if done else (4 if active or game.review_all else 6)),mark.x,mark.y,span)
		var badge=Rect2(p.x-26,p.y+span*.09,52,25)
		var fill=HONEY if on else (Color("087568") if done else Color("102639"))
		var edge=Color("fff3a2") if on else (MINT if done else (Color("ff8b6a") if i==9 else Color("a7c5d3")))
		panel(badge.grow(2),INK,10)
		panel(badge,fill,9,edge)
		text_at(p.x-(6 if not active else 0),badge.get_center().y,str(stage),16,INK if on else WHITE,BOLD,true)
		if not active: icon("check" if done else ("play" if game.review_all else "lock"),p.x+15,badge.get_center().y,14,INK if on else WHITE)
		if active:
			var tip=mark+Vector2(0,-span*.49+sin(time*4.)*3.)
			draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-10,-11),tip+Vector2(10,-11)]),HONEY)
		target(Rect2(p.x-span*.53,p.y-span*.76,span*1.06,span*.86+27),"level%d"%stage)
	var bw=minf(w-24,715)
	var left=cx-bw*.5
	var y=h-146
	var cfg=game.levels[chosen-1]
	var compact=bw<550
	plate(Rect2(left,y-44,bw,88),Color("0b2036fa"),Color("5b87a7"),18)
	var start=left+(81 if compact else 99)
	aura(left+42,y,99,90,Color("f16d3859"))
	game.ops.portrait(self,cfg,Vector2(left+(41 if compact else 49),y),66 if compact else 79)
	text_at(start,y-23,"STAGE %02d    /    %d WAVES"%[chosen,cfg.waves],13,SKY)
	var title=cfg.zone if chosen in [6,7,8,9,10,50] else game.landscape.LABELS[game.landscape.route(chosen)].capitalize()
	text_at(start,y,title,16 if compact and title.length()>14 else (21 if compact else 26),WHITE,HEAD)
	if chosen<=game.LAST and chosen<=game.unlocked:
		for j in 3: icon("star",start+7+j*17,y+23,15,HONEY if j<stars[chosen-1] else STEEL)
		text_at(start+57,y+23,cfg.get("villain",cfg.boss).capitalize(),14,ICE,BODY)
	else:
		text_at(start,y+24,cfg.get("villain",cfg.boss).capitalize()+"  "+("boss" if chosen<=game.unlocked else " /  Clear %d first"%(chosen-1)),14,ICE,BODY)
	var width=112 if compact else 171
	var action_rect=Rect2(left+bw-width-13,y-26,width,52)
	if chosen<=game.unlocked:
		if not compact:
			coin(action_rect.position.x-78,y,15)
			text_at(action_rect.position.x-57,y,"+%d"%payout(chosen),16,HONEY)
		btn(action_rect,"deploy","REPLAY" if completed(chosen) else "DEPLOY",true)
	else:
		panel(action_rect,Color("1d3a56"),11,STEEL)
		icon("lock",action_rect.get_center().x-33,y,15,SUB)
		text_at(action_rect.get_center().x+10,y,"LOCKED",15,SUB,BOLD,true)

func chapters():
	draw_rect(Rect2(Vector2.ZERO,size),Color(INK,.85))
	var width=minf(w-24,610.)
	var left=(w-width)*.5
	var cy=h*.5
	plate(Rect2(left,cy-247,width,494),PANEL)
	text_at(left+21,cy-209,"CHAPTERS",27,WHITE,HEAD)
	icon("close",left+width-33,cy-209,23)
	target(Rect2(left+width-56,cy-231,45,45),"cancel")
	var cell=width-32
	for i in CHAPTERS.size():
		var x=left+16
		var y=cy-169+i*78
		var rect=Rect2(x,y,cell,68)
		var done=finished_count(i*10,10)
		panel(rect,Color("1c4159") if page==i else INK,11,HONEY if page==i else STEEL)
		text_at(x+12,y+18,"%02d – %02d"%[i*10+1,i*10+10],14,HONEY if page==i else SKY)
		text_at(x+90,y+18,chapter_name(i),18)
		game.ops.portrait(self,game.levels[i*10+9],Vector2(x+cell-33,y+28),49)
		var detail="Mira   /   Kestrel   /   Sol"
		if i>0:detail=game.ops.ALLIES[i-1]+"   vs   "+game.ops.ENEMIES[i-1]
		text_at(x+12,y+40,detail,15,ICE,BODY)
		panel(Rect2(x+10,y+55,cell-20,4),STEEL,2)
		if done>0: panel(Rect2(x+10,y+55,(cell-20)*done*.1,4),MINT,2)
		target(rect,"chapter%d"%i)

func product(i,x,y,sz):
	if i>=4:
		kit(i+4,x,y,sz)
		return
	var sheet=GEAR.get_size()/2.
	var region=Rect2(Vector2(i%2,floor(i/2.))*sheet,sheet)
	draw_texture_rect_region(GEAR,Rect2(x-sz/2,y-sz/2,sz,sz),region)

func backdrop():
	photo(HERO,.67)
	draw_rect(Rect2(Vector2.ZERO,size),Color(INK,.905))
	aura(w*.5,148,w*1.4,h,Color("12528a9b"))
	for i in range(0,int(w)+720,56): draw_line(Vector2(i,0),Vector2(i-480,h),Color("81cee50a"),1.)

func tabs(options,selected,prefix):
	var width=minf(w-30.,605.)
	var cell=width/options.size()
	var start=(w-width)*.5
	panel(Rect2(start-3,86,width+6,50),Color("071727dd"),13,STEEL)
	for i in options.size():
		var r=Rect2(start+i*cell,89,cell,44)
		if selected==i:
			panel(r,Color("20567b"),11,SKY)
			panel(Rect2(r.get_center().x-23,131,46,3),SKY,1)
		text_at(r.get_center().x,111,options[i],(12 if small else 16) if options.size()>5 else (14 if small else 18),WHITE if selected==i else SUB,BOLD,true)
		target(r,prefix+str(i))

func shop():
	backdrop()
	tabs(["Squad gear","Specialists"],shop_tab,"shop")
	var narrow=w<907
	var columns=2 if narrow else 4
	var pad=12 if narrow else 18
	var width=minf(w-30.,1170.)
	var cw=(width-pad*(columns-1))/columns
	var left=(w-width)/2
	var ch=minf(278.,(h-299.)*.5) if narrow else minf(360.,h-327.)
	var top=155. if narrow else (h-ch)*.5+18.
	for j in 4:
		var i=j+shop_tab*4
		var x=left+(cw+pad)*(j%columns)
		var y=top+floori(float(j)/columns)*(ch+pad)
		var cx=x+cw/2
		var rect=Rect2(x,y,cw,ch)
		var accent=ACCENTS[i]
		plate(rect,Color("0b2037"),accent.lerp(PANEL,.32),15)
		var sz=minf(cw-22.,ch-(111 if narrow else 161))
		var cy=y+(ch-(98 if narrow else 148))*.5
		if i>=4: aura(cx,cy,cw,sz*1.25,Color(accent,.35))
		product(i,cx,cy,sz*.91 if i>=4 else sz)
		var end_y=y+ch
		text_at(cx,end_y-(97 if narrow else 132),ITEMS[i],18 if narrow else 23,WHITE,BOLD,true)
		text_at(cx,end_y-(75 if narrow else 102),DETAIL[i]+"  "+benefit(i,tiers[i]),14 if narrow else 17,ICE,BODY,true)
		for k in 3:
			panel(Rect2(cx-39+k*27,end_y-(60 if narrow else 80),23,5),accent if k<tiers[i] else EDGE,2)
		var offer=Rect2(x+11,end_y-(46 if narrow else 62),cw-22,36 if narrow else 48)
		var done=tiers[i]>=3
		var ok=not done and cash>=COST[tiers[i]]
		panel(offer,Color("164c5d") if ok else Color("24415a"),9,Color("387c8b") if ok else EDGE)
		if not done:
			coin(cx-21,offer.get_center().y,11)
			text_at(cx+9,offer.get_center().y,str(COST[tiers[i]]),18,HONEY,BOLD,true)
			icon("next",offer.end.x-16,offer.get_center().y,14,SUB)
		else: text_at(cx,offer.get_center().y,"MAX LEVEL",14,MINT,BOLD,true)
		target(rect,"item%d"%i)
	text_at(w*.5,h-111,"Permanent upgrades   /   3 ranks each" if narrow else "Permanent upgrades      /      First win  +120      /      Chapter finale  +200      /      Replay  +30",15,ICE,BODY,true)

func confirm_buy():
	draw_rect(Rect2(Vector2.ZERO,size),Color(INK,.84))
	var cx=w/2
	var cy=h/2
	var i=modal
	var tier=tiers[i]
	plate(Rect2(cx-182,cy-224,364,448),Color("0c2035"),ACCENTS[i],22)
	aura(cx,cy-120,300,205,Color(ACCENTS[i],.33))
	product(i,cx,cy-119,154)
	icon("close",cx+146,cy-190,22)
	target(Rect2(cx+120,cy-215,51,51),"cancel")
	text_at(cx,cy-19,ITEMS[i].to_upper(),29,WHITE,HEAD,true)
	text_at(cx,cy+14,COPY[i],16,ICE,BODY,true)
	text_at(cx,cy+41,DETAIL[i],14,SUB)
	var old=benefit(i,tier)
	text_at(cx,cy+66,old+"     >     "+benefit(i,tier+1) if tier<3 else old+"   MAX",23,MINT,BOLD,true)
	var r=Rect2(cx-146,cy+132,292,58)
	if tier<3 and cash>=COST[tier]:
		text_at(cx,cy+104,"Permanent  /  Level %d of 3"%(tier+1),15,ICE,BODY,true)
		btn(r,"buy","UPGRADE     %d"%COST[tier],true)
	elif tier==3: btn(r,"cancel_done","MAX LEVEL")
	else:
		text_at(cx,cy+106,"Need %d more credits"%(COST[tier]-cash),16,GOLD,BOLD,true)
		btn(r,"cancel_done","BACK TO SHOP")

const INDEX=[
	["Steer","Recruit","Armor","Air","Boost","Dodge"],
	["Rifle","Rotary","Arc","Nova","Tank","Gunship"],
	["Crawler","Runner","Tank","Weaver","Splitter","Ram","Drill","Warden","Titan"],
	["Commander","Medic","Scout","Rifleman","Guard","Hound","Atlas"],
	["Bastion","Vesper","Glacier","Cinder","Bulwark","Jammer","Frost","Bomber","Breacher","Hacker","Torch","Aegis"],Elite.FRIENDS,Elite.ENEMIES]
const LESSONS=[
	[
	["Choose a lane","Tap the road, drag, or steer with A and D. The squad fires automatically. Fight in the center to spread fire across more enemies.","Release to hold your lane."],
	["Grow your squad","Blue blocks recruit troops. Gold crates upgrade weapons. Stages 6–10 add tank refits. From 11, gold crates also give six troops.","Watch the count before changing lanes."],
	["Break barricades","Stay centered on the striped wall for two tank shots. Each break adds two armor points and upgrades the tank up to Mk III.","Dodge intact walls to avoid damage."],
	["Call air support","Choose AIR under the gold star or press H. From Stage 4, gun runs alternate with rockets and enemy fire can force a retreat.","Save a pass for the first boss attack."],
	["Trigger Overdrive","Defeat eight enemies without losing a soldier. The meter under the weapon fills, then squad damage rises by 18% for three seconds.","Armor and medics protect your streak."],
	["Perfect dodge","Watch the attack marker and move just before impact. Move the squad center clear before impact to double your next volley.","For a safer escape, leave on red."]],
	[
	["Rifle","Every mission begins with a rifle. A larger squad increases the power of every volley.","First gold crate unlocks Rotary."],
	["Rotary","The spinning barrels fire every 0.12 seconds. The high fire rate is useful against a pack of fast machines.","Next upgrade unlocks Arc."],
	["Arc","Bolts jump to as many as four nearby machines in the center. Each takes 52% of the main hit.","Next upgrade unlocks Nova."],
	["Nova","Energy rounds hit up to five nearby enemies within four units of the target for 52% of the main hit.","At Nova, look for special ammo throughout the campaign."],
	["Escort tank","The tank prioritizes barricades. With a clear road, it fires on the closest enemy. Breaking walls gives faster reloads and two armor points.","Mk III reloads in 0.62 seconds."],
	["Gunship","Each rocket pass lasts six seconds. The 13 second cooldown starts at launch. Air command reduces it by one second per rank.","Use AIR or H when the button lights up."]],
	[
	["Crawler","These armored hounds lunge with their claws. They hit the front rank first. If you lose your last escort, use the brief cover to recruit.","Center your fire on the front rank."],
	["Runner","Fast raptors sprint ahead of the pack. They hit exposed troops on contact but have little armor.","Track the fastest target first."],
	["Siege tank","This machine fires a shell down a marked lane. Its shells damage your tank and front rank.","Leave the targeted lane before impact."],
	["Weaver","Watch the purple wings and the marked lane. A Weaver swerves across the bridge and launches a violet shot.","Dodge the landing zone."],
	["Splitter","The green pods release two runners when the body breaks. They spawn close together and can rush your formation.","Arc and Nova can hit both runners."],
	["Ram","Rhino armor protects a heavy attacker that accelerates near the end of the bridge. A breach can wipe out your front rank.","Focus the horn before the charge."],
	["Drill","Raised claws signal a coming shockwave. The drill slams down and sends a ridge down the marked lane.","Move away from the target before impact."],
	["Warden","The orb curves in flight. The shield reduces damage by 74% when you fire directly ahead. Move to one side until the ring turns mint.","Stay on the flank for full damage."],
	["Titan","Destroy a launcher to interrupt its windup. A missile already in flight can still hit. Watch for the final ram.","Take the single clear outside lane."]],
	[
	["Commander","The gold wings mark your squad center. Line up with an enemy for 55% more damage. The Target scope widens that bonus.","Stages 1–10 • Use Rally in the center."],
	["Field medic","Sol joins after Stage 7. Use Rescue on the left and pick up green SOS signals on Stage 8. Give him a break from damage to recover a fallen ally.","Look for his green medical pack."],
	["Sharpshooter","Kestrel joins after Stage 3. Every fifth volley deals 52% more damage while the scout is with you. She also fires at gold crates.","Stages 4–10 • Use Pierce on the right."],
	["Rifleman","Red riflemen fire from the second rank. Watch the strike marker and move clear before the round arrives.","Their shots get faster in later stages."],
	["Shield guard","A tall red shield marks the tougher infantry. Guards can wound several troops in a breach.","Line up or use a rocket pass."],
	["Steel hound","These quick quadrupeds race down the edges of the center lane. They attack your forward ranks on contact.","Return to the center to spread fire."],
	["Atlas","This giant alternates a targeted fist slam with two strikes covering both outside lanes. Guard or dodge to protect your squad.","Dodge the fist, then return to center."]],
	[
	["Bastion","Quake crushes two lanes. The first strike leaves the middle open. Without a Breacher, shoot the armor from a side lane.","Stage 11   /   Watch for a single aimed slam."],
	["Vesper","Static Field blocks air support. Her shield cycles on and off. Move to a side lane to shoot around it.","Stage 21   /   The safe side alternates."],
	["Glacier","Ice Fracture slows your guns. The spider watches which side you occupy and strikes that side and the center.","Stage 31   /   Cross to the far edge."],
	["Cinder","Inferno forces you between the center and outside lanes. Below 45% health, Cinder sends runners down the bridge.","Stage 41   /   Keep a shield for the last rush."],
	["Bulwark","A front plate absorbs 57% of shots fired head on. Move sideways to expose the guard or recruit a Breacher.","Flank the shield."],
	["Jammer","A violet hit forces air support into cooldown for at least 3.8 seconds without a Hacker. Leave the targeted lane.","Call air support before impact."],
	["Frost gunner","Ice adds 48% to the time between volleys for up to 2.8 seconds. A Torch shortens the freeze.","Dodge the ice strike."],
	["Bomber","A marked explosion hits for four damage. Aegis can absorb three points if its shield is ready.","Keep moving until the warning clears."],
	["Breacher","This ally pierces Bulwark and Bastion armor from any lane and adds 28% damage against both targets.","Joins the ranks from Stage 11."],
	["Hacker","A Hacker cuts a radio jam to one second. Your gunship still needs to finish its normal cooldown.","Joins the ranks from Stage 21."],
	["Torch","Torch shortens a freeze to 0.65 seconds and adds 32% damage against Glacier and Frost gunners.","Joins the ranks from Stage 31."],
	["Aegis","The first blast from a Bomber or Cinder loses three damage. The shield takes five seconds to recharge.","Joins the ranks from Stage 41."]]]
func lesson_image(i,pos,span):
	if guide_tab>=5:
		artwork(Elite.sheet(i),Elite.region(i,guide_tab-5),pos,span)
		return
	if guide_tab==0:
		if i==0: artwork(Art.KIT,Art.GUNS[0],pos,span)
		elif i==1: artwork(Art.REWARDS,Art.BLUE,pos,span)
		elif i==2: artwork(Art.KIT,Art.WALL[0],pos,span)
		elif i==3: artwork(Art.ARMOR,Art.HELI,pos,span)
		else: kit(9 if i==4 else 15,pos.x,pos.y,span*.88)
	elif guide_tab==1:
		if i<4: artwork(Art.KIT,Art.GUNS[i],pos,span)
		else: artwork(Art.ARMOR,Art.TANKS[2] if i==4 else Art.HELI,pos,span)
	elif guide_tab==4:
		var slot=i+4 if i>=4 else 2*i+int(span>56 and fmod(time,2.)>1.2)
		artwork(game.ops.SHEET,game.ops.REGIONS[slot],pos,span)
	elif guide_tab==3:
		if i<3:
			var squad=preload("res://squad.gd")
			artwork(squad.hero_sheet(i),Rect2(0,0,512,512),pos,span)
		else:
			var name=INDEX[3][i].to_lower()
			var rect=Art.HOSTILES[name]
			artwork(Art.LEGION,rect,pos,span*minf(1.,rect.size.aspect()))
	else:
		var kind=INDEX[2][i].to_lower()
		if span>56 and i==entry and i>=6:
			var attack=preload("res://attacks.gd")
			var phase=fmod(time,3.3)
			if phase<1.8:
				artwork(attack.CASTS,attack.FRAMES[kind][mini(2,floori(phase/.6))],pos,span)
				return
		artwork(Art.ENEMIES,Art.HOSTILES[kind],pos,span)

func guide():
	backdrop()
	tabs(["Tactics","Guns","Enemies","Units","Fronts","Allies","Escorts"],guide_tab,"learn")
	var names=INDEX[guide_tab]
	var lesson=Elite.lesson(entry,guide_tab-5) if guide_tab>=5 else LESSONS[guide_tab][entry]
	var col=Color("ff956c") if guide_tab in [2,6] else SKY
	var width=minf(1060.,w-30)
	var x=(w-width)*.5
	var top=156.
	var grid_width=width if small else width*.42
	var space=h-top-107.
	var columns=4 if guide_tab==4 else 3
	var rows=ceili(float(names.size())/columns)
	var row_height=clampf((space-249.)/rows,66.,87.) if small else minf(139.,space/3.)
	var cw=(grid_width-8.*(columns-1))/columns
	for i in names.size():
		var pos=Vector2(x+(cw+8)*(i%columns),top+floori(float(i)/columns)*row_height)
		var r=Rect2(pos,Vector2(cw,row_height-7))
		var on=entry==i
		panel(r,Color("224561") if on else Color("0e243b"),12,HONEY if on else EDGE,2 if on else 1)
		lesson_image(i,r.get_center()-Vector2(0,10),minf(cw-13,row_height-30))
		text_at(r.get_center().x,r.end.y-13,names[i],(14 if small else 17)-int(columns==4),HONEY if on else ICE,BOLD,true)
		target(r,"lesson%d"%i)
	var left=x if small else x+grid_width+24
	var y=top+rows*row_height+4 if small else top
	var dw=x+width-left
	var dh=h-104-y
	var cx=left+dw*.5
	plate(Rect2(left,y,dw,dh),Color("0d2239f9"),STEEL,17)
	var title=lesson[0]
	if small:
		aura(left+43,y+40,84,81,Color(col,.33))
		lesson_image(entry,Vector2(left+44,y+39),62)
		text_at(left+88,y+23,"FIELD NOTE   %02d / %02d"%[entry+1,names.size()],13,col)
		text_at(left+88,y+50,title,23,WHITE,HEAD)
	else:
		text_at(left+22,y+26,"FIELD NOTE   %02d / %02d"%[entry+1,names.size()],14,col)
		var sz=minf(dh-242.,210.)
		aura(cx,y+33+sz*.5,dw*.84,sz*1.38,Color(col,.3))
		lesson_image(entry,Vector2(cx,y+32+sz*.5),sz)
		text_at(cx,y+sz+62,title,32,WHITE,HEAD,true)
	var baseline=y+94 if small else y+minf(dh-242.,210.)+96
	draw_multiline_string(BODY,Vector2(left+19,baseline),lesson[1],HORIZONTAL_ALIGNMENT_CENTER,dw-38,16 if small or dw<500 else 18,5,ICE)
	draw_multiline_string(BOLD,Vector2(left+12,y+dh-72),lesson[2],HORIZONTAL_ALIGNMENT_CENTER,dw-24,15 if small else 17,2,HONEY)
	for side in [-1,1]:
		var area=Rect2(cx+side*(dw*.5-38)-23,y+dh-54,46,45)
		panel(area,Color("1a3952"),9,STEEL)
		icon("prev" if side<0 else "next",area.get_center().x,area.get_center().y,20)
		target(area,"backnote" if side<0 else "nextnote")
	for j in names.size():
		draw_circle(Vector2(cx+(j-(names.size()-1)*.5)*15,y+dh-31),4 if j==entry else 3,HONEY if j==entry else STEEL)

func results():
	var x=w*.5
	var y=h*.5
	var won=game.mode=="won"
	var paused=game.mode=="paused"
	draw_rect(Rect2(Vector2.ZERO,size),Color(INK,.68))
	if paused:
		field_pause(x,y)
		return
	var ally=Elite.JOIN.find(game.stage+1)
	var foe=Elite.ARRIVE.find(game.stage+1)
	var discovery=won and first_win and (ally>=0 or foe>=0)
	if discovery: y-=28.
	panel(Rect2(x-178,y-191,356,440 if discovery else 382),INK,23,EDGE,2)
	if won and game.opening.live:
		for j in 3:
			icon("star",x+(j-1)*45,y-150+(5 if j!=1 else 0),39 if j==1 else 31,GOLD if j<game.opening.star_count else STEEL)
	else: icon("star" if won else ("pause" if paused else "flag"),x,y-146,31,GOLD)
	text_at(x,y-95,"PAUSED" if paused else ("MISSION CLEAR" if won else ("COMMANDER DOWN" if game.survival.live and game.survival.cause!="" else "LINE BREACHED")),33,WHITE,HEAD,true)
	if game.opening.live:
		var op=game.opening
		if won:
			text_at(x,y-58,op.result,16,MINT,BOLD,true)
			text_at(x,y-18,"+%d credits"%reward+("   /   %d star bonus included"%op.bonus if op.bonus else ""),16,GOLD,BOLD,true)
		else:
			text_at(x,y-58,"%s    %d/%d    •    Troops  %d/12"%[game.cfg.goal,mini(op.progress(),int(game.cfg.quota)),game.cfg.quota,game.team.size()],16,ICE,BOLD,true)
			var tip="Guard [G] blocks • Pulse [E] heals" if paused else ("Try a gold crate for a stronger gun." if game.weapon<2 else "Dodge a strike to expose the boss core.")
			if not paused and game.survival.cause!="": tip=game.survival.cause.replace("Commander lost: ","")
			text_at(x,y-16,tip.capitalize(),15,GOLD,BODY,true)
	else:
		text_at(x,y-56,"STAGE %02d   /   %s"%[game.stage,game.cfg.zone.to_upper()],16,ICE,BOLD,true)
		if won:
			coin(x-62,y-15,13)
			text_at(x+14,y-15,"+%d credits"%reward,20,GOLD,BOLD,true)
		else: text_at(x,y-15,"Dodge on gold for double damage.",16,ICE,BODY,true)
	if discovery:
		var unit=maxi(ally,foe)
		var note=Elite.lesson(unit,int(foe>=0))
		var tone=MINT if ally>=0 else Color("ffab73")
		panel(Rect2(x-163,y+155,326,81),Color("132c43"),13,Color(tone,.48))
		artwork(Elite.sheet(unit),Elite.region(unit,int(foe>=0)),Vector2(x-128,y+195),73.)
		text_at(x-93,y+174,("UNLOCKED   /   " if ally>=0 else "NEXT THREAT   /   ")+note[0].to_upper(),14,tone,BOLD)
		draw_multiline_string(BODY,Vector2(x-93,y+197),note[1],HORIZONTAL_ALIGNMENT_LEFT,245,14,3,ICE)
	elif game.stage==4:
		var s=game.survival
		var leader=int(s.find_role(0)!=null)
		text_at(x,y+168,"NEW %d   DOWN %d   BACK %d   LIVE %d   PODS %d"%[s.harbor_joined,s.casualty_count+leader-1,s.harbor_returned,game.team.size()-leader,game.rig.destroyed],12,MINT,BOLD,true)
	elif game.opening.live:
		text_at(x,y+168,"FALLEN %d    VETS %d    ELITES %d    GUNS BROKEN %d"%[game.survival.casualty_count-int(game.survival.find_role(0)==null),game.survival.decorated()-game.survival.decorated(2),game.survival.decorated(2),game.rig.destroyed],13,MINT,BOLD,true)
	else:
		text_at(x,y+168,"PERFECT DODGES  %d      BEST STREAK  %d"%[game.convoy.perfects,game.convoy.best_combo],13,MINT,BOLD,true)
	var last=won and game.stage==game.LAST
	btn(Rect2(x-148,y+18,296,56),"resume" if paused else ("atlas" if last else ("next" if won else "again")),"RESUME" if paused else ("CAMPAIGN CLEAR" if last else ("NEXT STAGE" if won else "RETRY")),true)
	btn(Rect2(x-148,y+94,142,51),"home","Lobby")
	btn(Rect2(x+6,y+94,142,51),"store" if won else "atlas","Shop" if won else "Campaign")

func field_pause(x,y):
	var s=game.survival
	panel(Rect2(x-180,y-239,360,478),INK,22,EDGE,2)
	text_at(x-153,y-198,"PAUSED",31,WHITE,HEAD)
	var area=Rect2(x+108,y-222,46,46)
	panel(area,Color("193855"),14,EDGE)
	icon("muted" if game.sound.muted else "sound",x+131,y-199,22)
	target(area,"sound")
	text_at(x,y-150,"%02d   /   %s"%[game.stage,game.cfg.zone.to_upper()],18,GOLD,BOLD,true)
	if not game.opening.live:
		text_at(x,y-118,"SQUAD %d / 32     •     ARMOR %d"%[game.team.size(),game.convoy.armor],15,MINT,BOLD,true)
		text_at(x,y-87,"Guard blocks attacks for 1.8 seconds",15,ICE,BODY,true)
		text_at(x,y-62,"Pulse restores troops and blocks incoming fire",14,ICE,BODY,true)
		text_at(x,y-35,"Dodge or block to charge Pulse",15,GOLD,BOLD,true)
	else:
		text_at(x,y-122,"%s   %d/%d"%[game.cfg.goal,mini(game.opening.progress(),int(game.cfg.quota)),game.cfg.quota],16,WHITE,BOLD,true)
		text_at(x,y-90,"VETERANS %d     ELITES %d     TANK %d%%"%[s.decorated()-s.decorated(2),s.decorated(2),ceili(s.tank_hp/25.)],14,MINT,BOLD,true)
		text_at(x,y-64,"Squad fire promotes survivors at 12 and 40 XP",14,ICE,BODY,true)
		var names=[]
		for i in game.tactics.picks: names.append(game.tactics.TITLES[i])
		text_at(x,y-35,"  •  ".join(names) if names else "First upgrade after wave 4",15,GOLD,BOLD,true)
	text_at(x,y-3,"Shield  [G]     •     Gold star     •     Pulse  [E]",14,WHITE,BOLD,true)
	text_at(x,y+23,"Tap a boss weapon or press Q / R to focus" if game.opening.live else "Hero [F]     •     Barrage [B]     •     Air [H]",14,ICE,BODY,true)
	text_at(x,y+47,"Drag to steer   •   Hold center for +40% fire" if game.opening.live else "Drag to steer   •   Tap a lane to move",14,ICE,BODY,true)
	btn(Rect2(x-150,y+78,300,56),"resume","RESUME",true)
	btn(Rect2(x-150,y+151,144,51),"home","Lobby")
	btn(Rect2(x+6,y+151,144,51),"atlas","Campaign")

