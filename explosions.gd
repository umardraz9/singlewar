extends Node3D
var active=[]
var pool={}
var art
var rng=RandomNumberGenerator.new()

func emit_part(k,p,v,size,life,gravity):
	if not pool.has(k): pool[k]=[]
	var n:MeshInstance3D
	if pool[k].is_empty():
		n=art.make(k)
		add_child(n)
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else: n=pool[k].pop_back()
	n.position=p
	n.visible=true
	n.scale=Vector3.ONE*.001
	active.append({"n":n,"k":k,"p":p,"v":v,"s":size,"life":life,"t":0.0,"g":gravity})

func blast(p,size):
	var w=minf(size,2.45)
	var web=OS.has_feature("web")
	if web and (w<.55 or active.size()>=16): return
	var start=rng.randf_range(0.,TAU)
	var sparks=7 if w>=.67 else 4
	var flame=10 if w>=.67 else 5
	# Cap geometry in chain kills. The screen flash and smoke always play.
	if web:
		sparks=2
		flame=2
	if active.size()+sparks+flame>144: return
	for i in sparks:
		var a=start+i*TAU/sparks+rng.randf_range(-.18,.18)
		var v=Vector3(cos(a),rng.randf_range(.35,1.48),sin(a))*w
		emit_part("spark",p,v*rng.randf_range(3.6,5.3),.112*w,rng.randf_range(.37,.65),11.)
	for i in flame:
		var a=start+i*TAU/flame
		var v=Vector3(cos(a),sin(a)+.61,rng.randf_range(-.3,.68))
		emit_part("flame",p,v*w*rng.randf_range(3.4,5.8),.084*w,rng.randf_range(.24,.44),5.5)

func update(dt):
	for i in range(active.size()-1,-1,-1):
		var f=active[i]
		f.t+=dt
		var u=f.t/f.life
		if u>=1:
			f.n.visible=false
			pool[f.k].append(f.n)
			active.remove_at(i)
			continue
		f.n.position=f.p+f.v*f.t-Vector3.UP*f.g*f.t*f.t*.5
		var size=f.s*maxf(.001,minf(1.,u*7.)*(1.-u*u))
		if f.s<.36:
			var velocity=f.v-Vector3.UP*(f.t*f.g)
			f.n.quaternion=Quaternion(Vector3.UP,velocity.normalized())
			f.n.scale=Vector3(.58,3.4,.58)*size
		else: f.n.scale=Vector3.ONE*size

