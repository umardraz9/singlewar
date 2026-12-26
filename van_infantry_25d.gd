extends Node3D
## Approved hand-painted RGBA atlas poses rendered over real enemy positions.
## No new hitboxes or enemies; the retired model is a file-missing fallback.
const MODEL_FALLBACK=preload("res://van_infantry_visual.gd")
const ART=preload("res://battle_art.gd")
const PATHS={
	"rifleman":"res://battle/van_infantry_25d/rifleman.png",
	"heavy":"res://battle/van_infantry_25d/heavy.png",
	"scout":"res://battle/van_infantry_25d/scout.png",
}
const FRAME=512
# Source pixel registration inside each 512x512 cell.
const FEET={"rifleman":[Vector2(252,486),Vector2(252,498),Vector2(252,496),Vector2(252,488),Vector2(252,496),Vector2(252,491)],"heavy":[Vector2(248,482),Vector2(248,490),Vector2(248,490),Vector2(248,486),Vector2(248,477),Vector2(248,469)],"scout":[Vector2(258,488),Vector2(258,490),Vector2(258,489),Vector2(258,485),Vector2(258,485),Vector2(258,484)]}
const GEAR={"rifleman":{"aim":Vector2(296,138),"fire":Vector2(306,135),"side":1.},"heavy":{"aim":Vector2(338,145),"fire":Vector2(362,138),"side":1.},"scout":{"aim":Vector2(263,137),"fire":Vector2(289,129),"side":1.}}
const AVERAGE_HEIGHT={"rifleman":475,"heavy":475,"scout":476}
const ROLE_HEIGHT={"rifleman":1.49,"heavy":1.58,"scout":1.44}
const CADENCE={"rifleman":5.75,"heavy":4.60,"scout":6.75}
var g
var fallback
var atlases:Dictionary={}
var entries:Dictionary={}
var people:Array=[]

func install(game):
	g=game
	name="VanInfantry25D"

func load_role(role:String)->Array:
	if atlases.has(role): return atlases[role]
	var frames:Array=[]
	var path:String=PATHS.get(role,"")
	if not path.is_empty() and ResourceLoader.exists(path,"Texture2D"):
		var sheet=load(path) as Texture2D
		if sheet!=null and sheet.get_size()==Vector2(1536,1024):
			for i in 6:
				var frame_atlas=AtlasTexture.new()
				frame_atlas.atlas=sheet
				frame_atlas.region=Rect2((i%3)*FRAME,(FRAME if i>=3 else 0),FRAME,FRAME)
				frame_atlas.filter_clip=true
				frames.append(frame_atlas)
	atlases[role]=frames
	return frames

func soldier_card()->Sprite3D:
	var card=Sprite3D.new()
	card.name="ApprovedSpriteAtlas"
	card.centered=true
	card.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	if not OS.has_feature("web"): card.alpha_cut=SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	card.alpha_scissor_threshold=.19
	card.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.shaded=false
	return card

func add_actor(e):
	if g.testing or g.terrain not in [3,4] or not e.has("van_role"): return
	var role:String=e.van_role
	var frames=load_role(role)
	if frames.size()!=6:
		if fallback==null:
			fallback=MODEL_FALLBACK.new()
			add_child(fallback)
			fallback.install(g)
		fallback.add_actor(e)
		return
	var id:int=e.n.get_instance_id()
	if entries.has(id): return
	var root=Node3D.new()
	root.name="PaintedInfantry_"+role
	add_child(root)
	var card=soldier_card()
	root.add_child(card)
	var shade=ART.shadow(root,g.sunscar.shadow_material,.88 if role=="heavy" else .76,.61)
	shade.position.y=.016
	var r={"e":e,"role":role,"id":id,"root":root,"card":card,"shade":shade,"pose":-1,"frames":frames,"left":false,"last":actor_foot(e),"lost":false,"drop_age":0.,"fire_frame":false,"aim":0.,"ever_seen":false}
	entries[id]=r
	people.append(r)
	root.global_position=r.last
	root.hide()
	display(r,0,false)
	e.n.tree_exiting.connect(actor_exit.bind(id),CONNECT_ONE_SHOT)

func actor_foot(e)->Vector3:
	var at:Vector3=e.actor.global_position
	at.y=maxf(0.,e.n.global_position.y)+.009
	return at

func scale_per_pixel(role:String)->float:
	return ROLE_HEIGHT[role]/AVERAGE_HEIGHT[role]*clampf(g.breadth,.91,1.05)

func display(r:Dictionary,pose:int,left:bool):
	var card: Sprite3D=r.card
	card.pixel_size=scale_per_pixel(r.role)
	if r.pose==pose and r.left==left: return
	var origin:Vector2=FEET[r.role][pose]
	card.texture=r.frames[pose]
	card.flip_h=left
	card.offset=Vector2(FRAME*.5-(FRAME-origin.x if left else origin.x),origin.y-FRAME*.5)
	r.pose=pose
	r.left=left

func actor_exit(id:int):
	if not entries.has(id):return
	var r:Dictionary=entries[id]
	if r.lost:return
	if r.e.hp<=0. and r.ever_seen and not r.e.get("retreat",false):
		set_down(r)
	else:
		discard(r)

func discard(r:Dictionary):
	entries.erase(r.id)
	people.erase(r)
	if is_instance_valid(r.root):r.root.queue_free()

func set_down(r:Dictionary):
	if r.lost:return
	r.lost=true
	r.drop_age=0.
	r.fire_frame=false
	r.root.show()
	r.card.modulate=Color.WHITE
	display(r,5,r.left)

func down(e):
	if not is_instance_valid(e.n):return
	var id:int=e.n.get_instance_id()
	if entries.has(id):
		if entries[id].ever_seen: set_down(entries[id])
	elif fallback!=null:
		fallback.down(e)

func clear():
	for r in people:
		if is_instance_valid(r.root): r.root.queue_free()
	entries.clear()
	people.clear()
	if fallback!=null: fallback.clear()

func tick(dt:float):
	if fallback!=null: fallback.tick(dt)
	for i in range(people.size()-1,-1,-1):
		var r:Dictionary=people[i]
		if r.lost:
			r.drop_age+=dt
			r.card.modulate.a=1.-smoothstep(.44,1.02,r.drop_age)
			r.shade.scale=Vector3(1.10,.9,.89)
			r.shade.visible=r.drop_age<.78
			if r.drop_age>=1.04: discard(r)
			continue
		var e=r.e
		if not is_instance_valid(e.n):continue
		if e.hp<=0. and r.ever_seen:
			set_down(r)
			continue
		var actor:Sprite3D=e.actor
		var position_=actor_foot(e)
		var v:Vector3=position_-r.last
		var aiming=float(e.get("rifle_aim_until",0.))>g.clock
		var shot=g.clock-float(e.get("rifle_released_at",-33.))
		var recoil=shot>=-.002 and shot<.185
		var motion=str(e.get("van_motion",""))
		var ground:Vector3=e.n.global_position
		var prev:Vector3=r.get("ground",ground)
		r.ground=ground
		var travel=Vector2((ground.x-prev.x)/g.breadth,ground.z-prev.z)
		var rushing=travel.length()>.06*dt
		var sign_z=-1. if travel.y<-.0001 else 1.
		r.stride=r.get("stride",0.)+sign_z*minf(travel.length(),dt*3.2)*CADENCE[r.role]/2.25
		v.x=travel.x
		var left=bool(r.left)
		if (motion=="unload" or g.terrain==4 and rushing) and absf(v.x)>.004:
			left=v.x*GEAR[r.role].side<0.
		if aiming or recoil:
			var toward=g.x*g.breadth-position_.x
			if absf(toward)>.20: left=toward*GEAR[r.role].side<0.
		var pose=0
		if recoil:pose=4
		elif aiming:pose=3
		elif rushing:
			pose=1+posmod(floori(r.stride),2)
		display(r,pose,left)
		r.aim=lerpf(r.aim,1. if aiming else 0.,1.-exp(-dt*12.))
		r.fire_frame=recoil
		var flash=minf(.26,float(e.flash)*2.5)
		var temp=Color(1.13,1.15,1.18) if g.terrain==4 else Color(1.15,1.12,1.08)
		r.card.modulate=temp.lerp(Color(1.38,.88,.78),flash)
		r.card.modulate.a=actor.modulate.a
		r.root.global_position=position_
		r.root.visible=actor.modulate.a>.22 and e.hp>0.
		r.ever_seen=r.ever_seen or r.root.visible
		r.shade.visible=r.root.visible
		actor.hide()
		e.shade.hide()
		r.last=position_

func origin(e)->Vector3:
	if is_instance_valid(e.n):
		var r=entries.get(e.n.get_instance_id())
		if r!=null and r.ever_seen and not r.lost:
			var point:Vector2=GEAR[r.role].aim
			var selected=3
			var firing=float(e.get("rifle_aim_until",0.))>0. and float(e.get("rifle_aim_until",0.))-g.clock<.051
			if r.pose==4 or firing:
				point=GEAR[r.role].fire
				selected=4
			var sole:Vector2=FEET[r.role][selected]
			var right=g.cam.global_basis.x
			right.y=0.
			right=right.normalized()
			var offset=(point.x-sole.x)*(-1. if r.left else 1.)
			return actor_foot(e)+(right*offset+Vector3.UP*(sole.y-point.y))*scale_per_pixel(r.role)
	if fallback!=null:return fallback.origin(e)
	var a=e.actor
	var h=a.pixel_size*a.region_rect.size.y*e.n.scale.y
	return a.global_position+g.cam.global_basis.y*h*.57+g.cam.global_basis.x*(.23*(-1. if a.flip_h else 1.)*h)