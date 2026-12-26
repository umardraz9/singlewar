extends Node

const FIELD="res://audio/field/"
const GAIN={
	"rifle":-16., "rotary":-17.5, "arc":-16., "nova":-15., "missile":-16.,
	"boss":-8., "boom":-17., "break":-19., "hit":-14., "cannon":-11., "lift":-16.,
	"join":-15., "upgrade":-10., "victory":-8., "defeat":-8., "alarm":-11.,
	"heartbeat":-15., "crossfire":-16., "step0":-26., "step1":-26.,
	"tap":-17., "metal":-22., "rumble":-18., "swoop":-22.
}
# Millisecond limits fold simultaneous casualties and multiple barrels into one transient.
const INTERVAL={"break":108,"boom":110,"hit":69,"rifle":40,"rotary":37,"missile":72,"arc":60,
	"cannon":89,"metal":136,"alarm":180,"join":112,"upgrade":200,"counter":135,
	"step0":300,"step1":300,"tap":50}
const CRITICAL=["alarm","guard","pulse","heartbeat","upgrade","boss","victory","defeat","counter"]
const DETAIL=["step0","step1","metal","rumble","swoop"]
var channels=[]
var sounds={}
var gun_takes={}
var last_take={}
var muted=false
var mute_path="user://muted"
var music=AudioStreamPlayer.new()
var ambience=AudioStreamPlayer.new()
var last_played={}
var random=RandomNumberGenerator.new()
var route=""
var duck=0.
var paused=false

func _ready():
	add_child(music)
	add_child(ambience)
	music.volume_db=-14.
	music.stream=preload("res://audio/sunscar_outpost.ogg")
	music.stream.loop=true
	for key in ["rifle","rotary","cannon","arc","nova"]:
		var takes=[]
		for i in 4:
			takes.append(load("res://audio/guns/%s%d.wav"%[key,i]))
		gun_takes[key]=takes
		sounds[key]=takes[0]
	for key in ["hit","join","upgrade","victory","defeat","alarm","lift","missile","drill","warden","titan","counter"]:
		sounds[key]=load("res://audio/"+key+".wav")
	for key in ["boom","break","boss","step0","step1","tap","metal","rumble","swoop"]:
		sounds[key]=load(FIELD+key+".wav")
	for key in ["guard","pulse","crossfire"]:
		sounds[key]=load("res://audio/defense_"+key+".wav")
	sounds.heartbeat=preload("res://audio/survival_heartbeat.wav")
	for j in (9 if OS.has_feature("web") else 14):
		var player=AudioStreamPlayer.new()
		add_child(player)
		channels.append({"player":player,"priority":0,"at":0})
	muted=FileAccess.file_exists(mute_path)

func set_route(id:String):
	if route==id: return
	route=id
	var loop=load(FIELD+id+".wav") as AudioStreamWAV
	loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
	loop.loop_end=roundi(loop.get_length()*loop.mix_rate)
	ambience.stream=loop

func toggle():
	muted=not muted
	if muted:
		stop_all()
		var file=FileAccess.open(mute_path,FileAccess.WRITE)
		if file: file.store_8(1)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(mute_path))
		play("join")

func stop_all():
	for voice in channels: voice.player.stop()
	for bed in [music,ambience]:
		bed.stop()
		bed.stream_paused=false
	music.pitch_scale=1.
	paused=false
	duck=0.
	last_played.clear()

func play(key,extra_db:float=0.):
	if muted or not sounds.has(key): return
	var now=Time.get_ticks_msec()
	if now-last_played.get(key,-10000)<INTERVAL.get(key,18): return
	var priority=3 if key in CRITICAL else (0 if key in DETAIL else (1 if key in ["rifle","rotary","arc","nova","boom","break"] else 2))
	var slot=null
	for voice in channels:
		if not voice.player.playing:
			slot=voice
			break
		if voice.priority>priority: continue
		if slot==null or voice.priority<slot.priority or (voice.priority==slot.priority and voice.at<slot.at):
			slot=voice
	if slot==null: return
	slot.at=now
	slot.priority=priority
	last_played[key]=now
	if priority==3: duck=maxf(duck,.42 if key=="boss" else .28)
	var node=slot.player
	var gun=gun_takes.has(key)
	if gun:
		var takes=gun_takes[key]
		var index=random.randi_range(0,takes.size()-1)
		if index==last_take.get(key,-1): index=(index+1)%takes.size()
		last_take[key]=index
		node.stream=takes[index]
	else:
		node.stream=sounds[key]
	node.volume_db=GAIN.get(key,-13.)+extra_db-(3. if duck>0. and priority<=1 else 0.)
	node.pitch_scale=1. if priority==3 or key in ["tap","join"] else random.randf_range(.938,1.063)
	if gun:
		node.pitch_scale=random.randf_range(.98,1.02)
		node.volume_db+=random.randf_range(-.7,.45)
	node.play()

func stage_music(active:bool,boss:bool,phase:int,dt:float,hold:=false,choosing:=false):
	if not active or muted:
		if music.playing: music.stop()
		if ambience.playing: ambience.stop()
		return
	if paused!=hold:
		paused=hold
		for bed in [music,ambience]: bed.stream_paused=hold
		if hold:
			for voice in channels: voice.player.stop()
	if hold: return
	duck=maxf(duck-dt,0.)
	var dip=8. if choosing else (5. if duck>0. else 0.)
	music.pitch_scale=move_toward(music.pitch_scale,1.+(.025+.021*phase if boss else 0.),dt*.082)
	var score=(-12. if boss else -15.)-dip
	var air=(-22. if boss else -18.)-dip
	for bed in [music,ambience]:
		if not bed.stream: continue
		if not bed.playing:
			bed.volume_db=-37.
			bed.play()
		var goal=score if bed==music else air
		bed.volume_db=move_toward(bed.volume_db,goal,dt*(62. if goal<bed.volume_db else 21.))
