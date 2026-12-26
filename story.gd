extends RefCounted
# The journal overlays the lobby or victory screen. No battles run underneath.
static var ART:Texture2D:
	get:
		if ART==null: ART=load("res://ui/story.png")
		return ART
const SCORE=[preload("res://audio/story0.wav"),preload("res://audio/story1.wav"),preload("res://audio/story2.wav"),preload("res://audio/story3.wav")]
# Existing story bits 0..3 stay stable across saves. The journal uses story order.
const AFTER=[0,3,7,50,6,8,9,10]
const ORDER=[0,1,4,2,5,6,7,3]
const PANEL_ID=[0,1,2,3,1,2,0,1]
const TITLES=["Three knocks","The last lookout","One more seat","The crossing","A second signal","The return trip","The transfer","Copper Falls"]
const CAST=["MIRA   /   COMMANDER","KESTREL   /   SCOUT","SOL   /   FIELD MEDIC","MIRA & NOAH   /   HOME",
	"KESTREL   /   BROKEN FRONT","SOL   /   PATROL RADIO","MIRA   /   LAST DEFENSE","KESTREL   /   TITAN'S FORTRESS"]
const LINES=[
	["Three knocks. Our secret code.\nI thought I’d lost my brother.","“Mira? It’s Noah. We’re trapped\nbeyond the last bridge.”","Atlas guards the first crossing.\nI’m bringing you home, Noah."],
	["I watched the last truck leave.\nI was supposed to be on it.","Then a boy on the radio read out\nthe names of everyone left behind.","He knew mine. Give me the high\nground, Mira. I’ll find him."],
	["Noah gave up his seat in my truck\nfor a girl who couldn’t walk.","I promised I’d come back.\nThen the bridge went dark.","My clinic can travel. I’ll keep\nyour people on their feet."],
	["When Cinder fell, the radio\nwent quiet for the first time.","Then came three knocks.\nThis time, on the door.","“Took you long enough, Mira.”\n“You saved me a seat, right?”"],
	["Three knocks. Then another three.\nMira, that’s a second radio.","I see a patrol under the bridge.\nSomeone’s pinned them down.","Two snipers on the ridge.\nGive me a clear line."],
	["I left the engine running.\nI always do, now.","We found Noah’s scarf in the cab.\nOne of the drivers recognized it.","He says the trucks went east.\nWe’re taking the harbor road."],
	["A transfer list. Our family name.\nI had to read it twice.","They moved Noah at dawn.\nTitan has the convoy route.","Take out both launchers.\nI need that map intact."],
	["Mira, look at this fuel receipt.\nA stop at Copper Falls.","Bastion closed the road there.\nBut someone marked a footpath.","Three little dots in the margin.\nYour brother left us a way in."]]
const OBJECTIVE=["DEFEAT ATLAS","PIERCE   /   EVERY FIFTH VOLLEY","RESCUE   /   REVIVES FALLEN TROOPS","ALL 50 MISSIONS COMPLETE",
	"KESTREL   /   HUNT THE SNIPERS","NEXT   /   LAST DEFENSE","NEXT   /   TITAN’S FORTRESS","NEXT   /   BASTION"]
var m
var player=AudioStreamPlayer.new()
var index=-1
var elapsed=0.
var seen=0
var library=false
var cinema=false
var pending=[]
var auto=false
var tab=0

func setup(menu):
	m=menu
	m.add_child(player)
	player.volume_db=-6.

func available(i):
	return m.game.unlocked>AFTER[i]

func catch_up():
	if m.game.review_all and m.game.mode!="won": return
	if m.game.testing or m.inspect or m.game.demo or m.game.previewing:return
	if index>=0 or library:return
	for i in ORDER:
		# Older saves can replay missed transmissions without a backlog on launch.
		if (i>=4 or m.game.review_all) and (m.game.mode!="won" or m.game.stage!=AFTER[i]):continue
		if available(i) and not (seen & (1<<i)):pending.append(i)
	if not pending.is_empty():begin(pending.pop_front(),true)

func begin(i,first=false):
	if not available(i):return
	index=i
	auto=first
	elapsed=0.
	m.held=""
	m.focus_index=-1
	m.targets.clear()
	m.game.sound.stop_all()
	player.stream=SCORE[PANEL_ID[i]]
	player.play()
	player.stream_paused=m.game.sound.muted
	m.queue_redraw()

func finish(skip=false):
	player.stop()
	if auto:
		seen|=1<<index
		if skip:
			for i in pending:seen|=1<<i
			pending.clear()
		if not m.persist():m.notify("Could not save story progress")
	index=-1
	m.held=""
	m.targets.clear()
	if not pending.is_empty():begin(pending.pop_front(),true)
	m.queue_redraw()

func update(dt):
	if index<0:return
	elapsed+=dt
	player.stream_paused=m.game.sound.muted
	if elapsed>=(8.4 if index>=4 else 12.):finish()
	m.queue_redraw()

func control(ev):
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode==KEY_ESCAPE:
			if index>=0:finish(true)
			else:library=false
		elif ev.keycode in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:
			if index>=0:finish()
			else:begin(ORDER[tab])
		elif index<0 and ev.keycode in [KEY_UP,KEY_DOWN]:
			tab=wrapi(tab+(1 if ev.keycode==KEY_DOWN else -1),0,ORDER.size())
	elif (ev is InputEventScreenTouch and ev.index==0) or (ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT):
		var id=m.find_id(ev.position)
		if ev.pressed:m.held=id
		elif id!="" and id==m.held:
			m.held=""
			match id:
				"skip":finish(true)
				"close":library=false
				"sound":m.game.sound.toggle()
				_:
					if id.begins_with("watch"):begin(id.trim_prefix("watch").to_int())
	m.queue_redraw()

static func portrait(canvas,center,span):
	var size=Vector2.ONE*span
	canvas.draw_texture_rect_region(ART,Rect2(center-size*.5,size),Rect2(167,46,303,303))

func image_in(i,box,focus,zoom=1.):
	var cell=ART.get_size()*.5
	var extent=box.size/maxf(box.size.x/(cell.x-8.),box.size.y/(cell.y-8.))/zoom
	var origin=cell*Vector2(i%2,floori(i/2.))+Vector2.ONE*4.+(cell-Vector2.ONE*8.-extent)*focus
	m.draw_texture_rect_region(ART,box,Rect2(origin,extent))

func journal():
	var x=m.w*.5
	var y=m.h*.5
	var width=minf(m.w-24.,490.)
	m.draw_rect(Rect2(Vector2.ZERO,m.size),Color("04111bef"))
	m.plate(Rect2(x-width/2,y-304,width,608),m.PANEL)
	m.text_at(x-width/2+20,y-269,"RADIO LOG",27,m.WHITE,m.HEAD)
	m.icon("close",x+width/2-32,y-269,21)
	m.target(Rect2(x+width/2-58,y-293,51,51),"close")
	for j in ORDER.size():
		var i=ORDER[j]
		var row=Rect2(x-width/2+14,y-233+j*66,width-28,59)
		var cy=row.get_center().y
		m.panel(row,m.INK,12,m.EDGE if j!=tab else m.SKY)
		if available(i):
			image_in(PANEL_ID[i],Rect2(row.position+Vector2(6,6),Vector2(47,47)),Vector2(.5,.23),1.3)
			m.icon("play",row.end.x-25,cy,20,m.MINT)
			m.target(row,"watch%d"%i)
		else:m.icon("lock",row.position.x+30,cy,19,m.STEEL)
		m.text_at(row.position.x+67,cy-10,TITLES[i],19,m.WHITE if available(i) else m.SUB,m.HEAD)
		m.text_at(row.position.x+67,cy+12,CAST[i] if available(i) else "Clear stage %d"%AFTER[i],12,m.SKY if available(i) else m.SUB)

func paint():
	if index<0:
		journal()
		return
	var w=m.w
	var h=m.h
	var wide=w>=880.
	var card=PANEL_ID[index]
	var t=elapsed*(12./8.4 if index>=4 else 1.)
	var line=mini(2,int(t/4.))
	var local=fmod(t,4.)
	var area=Rect2(w*.36,0,w*.64,h) if wide else Rect2(0,0,w,h*.73)
	var x=w*.23 if wide else w*.5
	var y=h*.52 if wide else h-147.
	var tint=[m.SKY,m.HONEY,m.MINT,m.HONEY][card]
	m.draw_rect(Rect2(Vector2.ZERO,m.size),m.INK)
	var focus=[Vector2(.54,.20),Vector2(.53,.14),Vector2(.52,.13),Vector2(.53,.3)][card]
	image_in(card,area,focus+Vector2(.04*sin(t*.37),.05*t/12.),1.01+(.16 if line==1 else .04)+local*.018)
	if wide:
		m.draw_texture_rect(m.fade_x,area,false)
		m.draw_rect(Rect2(0,0,area.position.x,h),m.INK)
	else:
		m.draw_texture_rect(m.fade_y,area,false)
		for j in 70:m.draw_rect(Rect2(0,area.end.y-140+j*2,w,2.1),Color(m.INK,j/69.),true)
	for j in 54:
		var a=fposmod(t*(.061+.013*(j%4))+j*.378,1.)
		var pos=area.position+area.size*Vector2(fposmod(j*.736+.031*sin(t+j),1.),a if index==2 else 1.-a)
		m.draw_circle(pos,1.+j%3*.51,Color(Color.WHITE if index==2 else tint,sin(PI*a)*.55))
	if index==7 and line>=1:
		var pos=Vector2(w*.78,h*.73) if wide else Vector2(w*.78,h*.54)
		m.aura(pos.x,pos.y,160.,160.,Color("e7543077"))
		m.artwork(m.game.ops.SHEET,m.game.ops.REGIONS[0],pos,125.)
	var header=x if wide or cinema else 84.
	m.text_at(header,41,"SIGNAL   /   0%d"%(ORDER.find(index)+1),14,m.WHITE,m.BOLD,true)
	if not cinema:
		m.panel(Rect2(w-92,20,73,40),Color("071526cf"),20)
		m.text_at(w-56,40,"SKIP",14,m.WHITE,m.BOLD,true)
		m.target(Rect2(w-97,14,86,54),"skip")
		m.panel(Rect2(w-144,20,40,40),Color("071526cf"),20)
		m.icon("muted" if m.game.sound.muted else "sound",w-124,40,19)
		m.target(Rect2(w-147,16,47,49),"sound")
	for i in range(-17,18):
		var height=2.+absf(sin(t*8.+i*.56)*sin(t*3.+i*.33))*14.
		m.draw_line(Vector2(x+i*4,y-95-height*.5),Vector2(x+i*4,y-95+height*.5),Color(tint,.92),2.)
	m.text_at(x,y-65,CAST[index],14,tint,m.BOLD,true)
	m.text_at(x,y-26,TITLES[index].to_upper(),33,m.WHITE,m.HEAD,true)
	var alpha=clampf(minf(local,4.-local)*4.,0.,1.)
	var words=LINES[index][line].split("\n")
	for j in words.size():m.text_at(x,y+23+j*27,words[j],20,Color(m.WHITE,alpha),m.BODY,true)
	if line==2:m.text_at(x,y+91,OBJECTIVE[index],14,tint,m.BOLD,true)
	for j in 3:
		var origin=Vector2(x-133+j*91,h-23)
		m.draw_rect(Rect2(origin,Vector2(85,3)),m.STEEL)
		m.draw_rect(Rect2(origin,Vector2(85*clampf(t/4.-j,0.,1.),3)),tint)
