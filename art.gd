extends RefCounted
var meshes={}
var paint=ShaderMaterial.new()
var st:SurfaceTool
var offset=0
var shapes=[]
const NAVY="101e33"
const TEAL="087888"
const GOLD="ff9916"
const WHITE="f8e5bc"
const TEAL_LIGHT="43a6aa"
const TEAL_DARK="123e4a"
const GRAPHITE="243145"
const STEEL="667d89"
const GLASS="132b49"
const ORANGE="ff550a"
const BEVEL=4

func _init():
	paint.shader=preload("res://enamel.gdshader")
	var ball=SphereMesh.new()
	ball.radial_segments=12 if OS.has_feature("web") else 20
	ball.rings=5 if OS.has_feature("web") else 9
	var cone=CylinderMesh.new()
	cone.top_radius=0
	cone.height=1
	cone.radial_segments=12
	drum_init(ball,cone)

func drum_init(ball,cone):
	var drum=CylinderMesh.new()
	drum.height=1
	drum.radial_segments=12
	shapes=[BoxMesh.new().get_mesh_arrays(),ball.get_mesh_arrays(),cone.get_mesh_arrays(),drum.get_mesh_arrays(),beveled_box()]

# One cached chamfered primitive for armor, helmets, and industrial props.
# Facet normals catch the light without expensive materials or extra nodes.
func beveled_box()->Array:
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline=[Vector2(-.5,-.37),Vector2(-.37,-.5),Vector2(.37,-.5),Vector2(.5,-.37),Vector2(.5,.37),Vector2(.37,.5),Vector2(-.37,.5),Vector2(-.5,.37)]
	var rings=[]
	for level in [-.5,-.33,.33,.5]:
		var reach=.81 if absf(level)>.4 else 1.0
		var ring=[]
		for p in outline: ring.append(Vector3(p.x*reach,level,p.y*reach))
		rings.append(ring)
	for i in 8:
		var j=(i+1)%8
		var side=(rings[1][i]+rings[1][j])*Vector3(1,0,1)
		for r in 3:
			var out=side+Vector3.UP*(r-1)*.45
			face(tool,rings[r][i],rings[r][j],rings[r+1][j],out)
			face(tool,rings[r][i],rings[r+1][j],rings[r+1][i],out)
		face(tool,Vector3.DOWN*.5,rings[0][i],rings[0][j],Vector3.DOWN)
		face(tool,Vector3.UP*.5,rings[3][i],rings[3][j],Vector3.UP)
	tool.index()
	return tool.commit_to_arrays()

func face(tool:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,out:Vector3):
	var normal=(b-a).cross(c-a).normalized()
	var flip=normal.dot(out)>0
	if not flip: normal=-normal
	for v in ([a,c,b] if flip else [a,b,c]):
		tool.set_normal(normal)
		tool.add_vertex(v)

func part(x,y,z,w,h,d,color,shape=0,rot=Vector3.ZERO):
	var a=shapes[shape]
	var dims=Vector3(h,w,d) if rot==SIDE and shape==3 else Vector3(w,h,d)
	var basis=Basis.from_euler(rot)*Basis.from_scale(dims)
	var normal=basis.inverse().transposed()
	var tint=Color(color).srgb_to_linear().lerp(Color(color),.62)
	var shine=.21 if color in [NAVY,GRAPHITE,"191923","382f34"] else (1.0 if color==GLASS else .69)
	var glow=.83 if color in ["ffea7c","6cffff","ff4421","ed9eff","c1ff53","fff6c4"] else 0.
	st.set_uv(Vector2(glow,shine))
	var indices=a[Mesh.ARRAY_INDEX]
	var normals=a[Mesh.ARRAY_NORMAL]
	var vertices=a[Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		var ao=.90+.1*vertices[i].y*2.
		st.set_color(Color(tint.r*ao,tint.g*ao,tint.b*ao))
		st.set_normal((normal*normals[i]).normalized())
		st.add_vertex(basis*vertices[i]+Vector3(x,y,z))
	for i in indices: st.add_index(offset+i)
	offset+=vertices.size()

const FRONT=Vector3(PI/2,0,0)
const SIDE=Vector3(0,0,PI/2)
const FX=["fire","flame","spark","smoke","ash","cloud"]

func make(kind):
	var node=MeshInstance3D.new()
	if not meshes.has(kind):
		offset=0
		st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		model(kind)
		if kind in FX:
			var m=StandardMaterial3D.new()
			m.vertex_color_use_as_albedo=true
			if kind in ["fire","flame","spark"]: m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			st.set_material(m)
		else: st.set_material(paint)

		meshes[kind]=st.commit()
	node.mesh=meshes[kind]
	return node

func wing(x,y,z,size):
	for s in [-1,1]:
		for j in 3:
			part(x+s*size*(.27-j*.05),y-j*size*.09,z,size*(.46-j*.10),size*.068,size*.032,WHITE,0,Vector3(0,0,s*.31))
	part(x,y-size*.08,z,size*.17,size*.17,size*.034,WHITE,0,Vector3(0,0,.78))

func model(k):
	match k:
		"unit": trooper()
		"rotary_pack","arc_pack","nova_pack":
			var c={"rotary_pack":"ff8324","arc_pack":"22eeff","nova_pack":"b689ff"}[k]
			for s in [-1,1]:
				part(s*.167,.221,.164,.079,.244,.096,NAVY,3)
				part(s*.167,.227,.164,.083,.159,.101,c,3)
				part(s*.167,.227,.21,.027,.109,.023,WHITE)
				if k!="rotary_pack":
					part(s*.279,.499,-.006,.053,.113,.14,c,1)
				if k=="nova_pack":
					part(s*.29,.625,-.02,.046,.264,.064,NAVY,0,Vector3(0,0,-.22*s))
					part(s*.317,.747,-.02,.061,.077,.077,c,1)
		"thigh":
			part(0,-.088,0,.164,.254,.181,NAVY,1)
			part(0,-.169,-.065,.145,.111,.106,TEAL_DARK,BEVEL)
			part(0,-.162,-.121,.098,.055,.022,STEEL,BEVEL)
		"boot":
			part(0,-.068,0,.14,.17,.143,"24314a",3)
			part(0,-.128,-.038,.16,.138,.26,"382f34",1)
			part(0,-.176,-.03,.153,.043,.205,"211f2a")
			part(0,-.062,.066,.123,.038,.023,STEEL,BEVEL)
			part(0,-.133,.063,.139,.056,.072,TEAL_DARK,BEVEL)
			part(0,-.166,.041,.143,.017,.108,"8b765d")
		"scarf":
			part(-.162,0,.127,.43,.053,.128,ORANGE,BEVEL,Vector3(.4,.58,-.04))
			part(-.370,.018,.242,.196,.049,.127,"ff7918",BEVEL,Vector3(.12,.37,-.26))
			part(-.148,-.06,.102,.327,.042,.11,"ec3708",BEVEL,Vector3(.1,.52,.31))
		"rifle","rotary","arc","nova":
			# Shoulder pivot at the stock. All four barrels end at local -Z.
			var trim={"rifle":"278386","rotary":"ed761e","arc":"4299bd","nova":"a452d8"}[k]
			var light={"rifle":"ffea7c","rotary":"ff4421","arc":"6cffff","nova":"ed9eff"}[k]
			part(0,0,-.16,.155,.174,.48,GRAPHITE,BEVEL)
			part(0,.058,-.21,.176,.124,.338,trim,BEVEL)
			part(0,.124,-.216,.129,.032,.308,STEEL)
			part(0,-.113,-.08,.086,.148,.119,"392d28",BEVEL)
			part(0,0,.074,.143,.164,.055,NAVY,BEVEL)
			part(0,.043,.105,.082,.028,.014,light)
			if k=="rifle":
				part(0,0,-.55,.086,.398,.086,STEEL,3,FRONT)
				part(0,0,-.721,.111,.128,.111,NAVY,3,FRONT)
				part(0,.176,-.172,.088,.222,.088,GRAPHITE,3,FRONT)
				part(0,.176,-.056,.062,.02,.062,GLASS,3,FRONT)
			elif k=="rotary":
				part(0,0,-.275,.286,.145,.286,"b85618",3,FRONT)
				part(.096,-.023,-.109,.23,.211,.214,NAVY,3,SIDE)
				for j in 4:
					part(.187,-.044,-.16+j*.061,.032,.19,.043,GOLD,3)
			else:
				part(0,0,-.596,.148,.469,.148,light,3,FRONT)
				for s in [-1,1]:
					part(s*.113,0,-.471,.087,.238,.525,trim,BEVEL)
					part(s*.115,.118,-.48,.066,.018,.327,light)
				for j in 3:
					part(0,0,-.308-.21*j,.28,.05,.28,GOLD if k=="nova" else STEEL,3,FRONT)
		"barrels":
			for j in 6:
				var angle=TAU*j/6
				part(.09*sin(angle),.09*cos(angle),-.55,.061,.558,.061,"596270",3,FRONT)
			for z in [-.38,-.66,-.77]:
				part(0,0,z,.281,.052,.281,"bd5915" if z!=-.66 else GRAPHITE,3,FRONT)
		"fire","flame","spark","smoke","ash","cloud":
			var colors={"fire":"ff5710","flame":"ffb71b","spark":"fff7ac","smoke":"554b59","ash":"938489","cloud":"fffaf4"}
			part(0,0,0,1,1,1,colors[k],1)
		"gate","power","road": bridge(k)
		"tracks","hull","turret1","turret2","turret3","chopper","rotor","fan","block","shell","rocket","shield": vehicle(k)
		_: machine(k)

func trooper():
	# Backpack with a rolled bedroll, brass webbing and a service badge.
	part(0,.19,0,.427,.45,.36,NAVY,BEVEL)
	part(0,.05,0,.428,.098,.336,"5e4432",BEVEL)
	part(0,.207,.178,.342,.299,.185,TEAL_DARK,BEVEL)
	part(0,.209,.271,.302,.212,.106,TEAL,BEVEL)
	part(0,.222,.334,.159,.158,.03,NAVY,BEVEL)
	wing(0,.232,.357,.14)
	part(0,.082,.257,.357,.116,.131,"b57843",3,SIDE)
	for s in [-1,1]:
		part(s*.114,.079,.256,.042,.128,.143,GRAPHITE,3,SIDE)
		part(s*.119,.215,.325,.042,.211,.028,"d29855",BEVEL)
		part(s*.119,.187,.344,.051,.052,.013,WHITE,BEVEL)
		part(s*.209,.235,-.031,.183,.242,.255,"2c4356",1)
		part(s*.244,.285,-.006,.179,.17,.271,TEAL,BEVEL,Vector3(0,.13*s,-.26*s))
		part(s*.247,.297,.128,.108,.045,.023,WHITE,BEVEL)
		part(s*.218,.177,-.146,.134,.151,.30,GRAPHITE,BEVEL)
		part(s*.21,.204,-.273,.142,.138,.162,"513b32",1)
	part(0,.50,-.033,.44,.315,.428,"cc7340",1)
	part(0,.414,.002,.528,.145,.502,"bd3109",1)
	part(0,.453,.014,.559,.111,.522,ORANGE,1)
	part(-.16,.435,.211,.141,.097,.118,"ff8812",BEVEL)
	part(0,.58,-.215,.496,.219,.152,GLASS,BEVEL)
	part(0,.597,-.281,.404,.126,.057,"294d6c",BEVEL)
	part(0,.584,-.009,.622,.134,.633,TEAL_DARK,3)
	part(0,.628,-.027,.647,.066,.664,TEAL,3)
	# Two co-centric ellipsoids form a continuous painted racing stripe.
	part(0,.641,0,.619,.562,.611,TEAL,1)
	part(0,.641,0,.257,.591,.64,WHITE,1)
	part(0,.641,.303,.104,.088,.02,WHITE,BEVEL)
	part(0,.582,.302,.331,.061,.042,GRAPHITE,BEVEL)
	part(0,.582,.329,.111,.038,.015,STEEL)
	for s in [-1,1]:
		part(.295*s,.558,-.004,.085,.228,.197,NAVY,3,SIDE)
		part(.319*s,.558,.003,.063,.176,.165,TEAL_LIGHT,3,SIDE)
		part(.329*s,.563,.083,.042,.112,.055,GOLD,BEVEL)
		part(.203*s,.657,.216,.061,.047,.058,"c99652",1)

func vehicle(k):
	match k:
		"tracks":
			for s in [-1,1]:
				for j in 5:
					part(s*.704,.075+j*.093,1.029,.371,.058,.079,"435164",BEVEL)
					part(s*.704,.075+j*.093,1.073,.083,.056,.016,STEEL,BEVEL)
		"hull":
			part(0,.393,0,1.31,.512,1.79,TEAL_DARK,BEVEL)
			part(0,.575,-.07,1.326,.35,1.98,TEAL,BEVEL)
			part(0,.732,-.07,.294,.044,1.89,WHITE,BEVEL)
			part(0,.424,.901,1.097,.313,.186,TEAL,BEVEL)
			part(0,.433,1.002,.737,.205,.049,NAVY,BEVEL)
			for j in 7: part((j-3)*.091,.44,1.032,.047,.147,.034,STEEL,BEVEL)
			part(0,.673,.823,1.053,.246,.279,"cb4915",3,SIDE)
			for s in [-1,1]:
				for dx in [.21,.475]: part(s*dx,.673,.823,.071,.27,.301,"473638",3,SIDE)
				part(s*.333,.683,.966,.128,.078,.022,"e29a43",BEVEL)
				part(s*.695,.289,0,.405,.566,2.09,"15192a",BEVEL)
				for j in 10:
					part(s*.689,.552,j*.188-.855,.406,.083,.124,GRAPHITE,BEVEL)
				for j in 5:
					part(s*.887,.282,.38*(j-2),.094,.36,.36,STEEL,3,SIDE)
					part(s*.941,.282,.38*(j-2),.061,.235,.235,TEAL_DARK,3,SIDE)
					part(s*.981,.282,.38*(j-2),.039,.095,.095,GOLD,3,SIDE)
				part(s*.721,.631,0,.396,.227,1.91,TEAL,BEVEL)
				for j in 3:
					part(s*.722,.742,(j-1)*.584,.337,.072,.526,WHITE if j==1 else TEAL_LIGHT,BEVEL)
				part(s*.704,.598,.95,.388,.254,.147,NAVY,BEVEL)
				part(s*.704,.633,1.028,.277,.105,.049,"ff4421",BEVEL)
				part(s*.704,.636,1.054,.208,.041,.021,"ffea7c",BEVEL)
		"turret1","turret2","turret3":
			var rank=int(k.right(1))
			var c=[TEAL,TEAL,TEAL_LIGHT,"156999"][rank]
			var light="6cffff" if rank==3 else "ffea7c"
			part(0,.089,0,1.19,.238,1.18,GRAPHITE,3)
			part(0,.317,-.02,1.265,.501,1.19,c,BEVEL)
			part(0,.547,-.035,1.078,.129,.992,c,BEVEL)
			part(0,.619,-.025,.221,.036,.95,WHITE,BEVEL)
			for j in 4: part(.299,.634,-.245+j*.093,.193,.044,.04,STEEL,BEVEL)
			part(0,.342,.581,.67,.339,.107,TEAL_DARK,BEVEL)
			wing(0,.38,.648,.468)
			part(-.29,.639,.052,.351,.112,.361,GRAPHITE,3)
			part(-.29,.696,.052,.294,.039,.309,c,3)
			part(-.29,.728,.052,.147,.045,.043,STEEL,BEVEL)
			part(.325,.653,.25,.136,.092,.136,GRAPHITE,3)
			part(.325,.768,.25,.028,.49,.028,STEEL,3)
			part(.325,1.02,.25,.057,.087,.057,light,1)
			for s in [-1,1]:
				part(s*.546,.34,.11,.31,.36,.96,WHITE,BEVEL)
				part(s*.566,.364,.132,.32,.347,.643,c,BEVEL)
				part(s*.53,.335,.596,.179,.105,.059,GOLD,BEVEL)
				if rank>1:
					part(s*.605,.57,-.166,.256,.218,.58,GRAPHITE,BEVEL)
					for j in rank: part(s*.614,.69,.006-.154*j,.168,.026,.069,light,BEVEL)
			for j in rank:
				var x=(j-(rank-1)*.5)*.309
				for segment in [[-.62,.39,.53,TEAL_DARK],[-1.15,.205,1.25,STEEL],[-1.00,.257,.201,NAVY],[-1.52,.292,.352,GOLD],[-1.722,.295,.085,GRAPHITE],[-1.772,.191,.024,light]]:
					part(x,.36,segment[0],segment[1],segment[2],segment[1],segment[3],3,FRONT)
		"chopper":
			part(0,-.067,-.056,1.055,.986,1.987,TEAL,1)
			part(0,.091,-.604,1.027,.888,1.344,GLASS,1)
			part(0,.185,-.628,.104,.789,1.275,TEAL_DARK,1)
			part(0,-.287,-.622,.864,.365,1.087,WHITE,BEVEL)
			part(0,-.36,-1.078,.39,.249,.336,GRAPHITE,BEVEL)
			part(0,-.34,-1.259,.228,.113,.052,"6cffff",BEVEL)
			part(0,.08,1.23,.266,.297,1.913,TEAL,BEVEL,Vector3(-.138,0,0))
			part(0,.176,1.817,.289,.304,.716,ORANGE,BEVEL,Vector3(-.138,0,0))
			part(0,.302,2.093,.173,.927,.405,ORANGE,BEVEL,Vector3(.33,0,0))
			part(0,.325,2.069,.233,.561,.561,TEAL_DARK,3,SIDE)
			part(0,.111,1.427,.286,.294,.122,WHITE,BEVEL,Vector3(-.138,0,0))
			part(0,.216,1.685,1.048,.083,.261,WHITE,BEVEL)
			part(0,.438,.053,.805,.305,.959,TEAL_DARK,BEVEL)
			part(0,.55,0,.136,.465,.136,STEEL,3)
			for s in [-1,1]:
				part(s*.526,.032,.057,.066,.261,.727,GRAPHITE,BEVEL)
				part(s*.456,.025,.133,.211,.588,.76,WHITE,BEVEL)
				part(s*.548,.123,.124,.067,.268,.484,GLASS,BEVEL)
				part(s*.585,.165,.124,.022,.097,.399,"317fa3",BEVEL)
				part(s*.591,.123,.132,.026,.254,.027,GRAPHITE)
				part(s*.461,.16,-.594,.062,.637,.097,TEAL,BEVEL,Vector3(.39,0,s*.21))
				part(s*.49,.186,-.68,.023,.079,.359,"549bbb",BEVEL,Vector3(.06,-s*.21,0))
				part(s*.355,.332,.375,.341,.862,.338,TEAL,3,FRONT)
				part(s*.355,.332,.808,.303,.112,.303,STEEL,3,FRONT)
				part(s*.355,.332,.875,.234,.046,.234,NAVY,3,FRONT)
				part(s*.355,.332,.904,.13,.022,.13,"ff4421",3,FRONT)
				part(s*.665,-.108,-.166,.721,.116,.521,TEAL,BEVEL)
				for j in 3:
					part(s*.592,.285,.071+j*.093,.024,.064,.051,TEAL_DARK,BEVEL)
					part(s*1.035,-.169,-.4+j*.101,.035,.136,.057,GOLD,BEVEL,Vector3(.32,0,0))
				part(s*.866,-.177,-.162,.327,1.023,.373,GRAPHITE,3,FRONT)
				for z in [-.585,.239]:
					part(s*.866,-.177,z,.35,.151,.394,ORANGE,3,FRONT)
				for j in 4:
					for z in [-.68,.364]: part(s*.866+.093*sin(PI*.5*j),-.177+.093*cos(PI*.5*j),z,.089,.085,.089,"ffea7c" if z<0 else NAVY,3,FRONT)
				for z in [-.43,.42]: part(s*.34,-.473,z,.068,.429,.082,GRAPHITE,0,Vector3(0,0,s*.25))
				part(s*.386,-.668,0,.076,.087,1.58,STEEL,BEVEL)
				part(s*.386,-.62,-.839,.076,.087,.27,STEEL,BEVEL,Vector3(.42,0,0))
		"rotor":
			for j in 4:
				var a=j*PI*.5
				part(.961*sin(a),0,.961*cos(a),.143,.042,1.92,GRAPHITE,BEVEL,Vector3(0,a,0))
				part(1.834*sin(a),0,1.834*cos(a),.149,.046,.183,GOLD,BEVEL,Vector3(0,a,0))
			part(0,.049,0,.354,.144,.354,STEEL,3)
			part(0,.129,0,.222,.047,.222,ORANGE,3)
		"fan":
			for j in 3: part(0,0,0,.292,.511,.061,STEEL,BEVEL,Vector3(j*PI/3,0,0))
			part(0,0,0,.336,.127,.127,GOLD,3,SIDE)
		"block":
			part(0,.542,0,1.866,1.043,.69,"3c3d50")
			part(0,.591,.353,1.833,.707,.061,"d96a19")
			for j in 6:
				part((j-2.5)*.294,.591,.397,.152,.722,.04,"382b36",0,Vector3(0,0,-.295))
			for s in [-1,1]:
				part(.878*s,.606,0,.181,1.199,.849,STEEL)
				part(.878*s,1.213,0,.165,.064,.207,"ff3c1f")
				for j in 3: part(.878*s,.265+.32*j,.423,.091,.092,.052,WHITE,1)
			part(0,.611,.451,.633,.622,.061,NAVY)
			for j in 2:
				for s in [-1,1]:
					part(s*.112,.557+.155*j,.49,.289,.085,.036,"ffe54e",0,Vector3(0,0,-.496*s))
		"shell","rocket":
			part(0,0,0,.24,.24,.57,"ff4618" if k=="shell" else "21ecff",1)
			part(0,0,0,.176,.171,.625,WHITE,1)
		"shield":
			for j in 6:
				var a=j*TAU/6
				part(sin(a)*1.81,cos(a)*1.81,0,2.019,.114,.19,"ac75ff",0,Vector3(0,0,-a))
			for j in 5:
				part((j-2)*.712,0,0,.053,3.29-abs(j-2)*.488,.09,"b182ff")


func machine(k):
	if k=="claw":
		part(.122,-.065,0,.353,.142,.156,GRAPHITE,BEVEL,Vector3(0,0,-.59))
		part(.208,-.158,0,.139,.21,.21,STEEL,3,SIDE)
		part(.203,-.281,.02,.137,.353,.174,NAVY,BEVEL,Vector3(-.08,0,.14))
		part(.219,-.424,.061,.179,.124,.283,GRAPHITE,BEVEL)
		part(.222,-.391,.169,.114,.068,.064,GOLD,BEVEL)
		return
	if k=="auger":
		for i in 5:
			var dia=.465-i*.076
			part(0,0,.121*i,dia,.147,dia,STEEL,3,FRONT)
			part(0,0,.121*i+.067,dia+.011,.042,dia+.011,GRAPHITE,3,FRONT)
			var a=i*1.57
			part(.46*dia*sin(a),.46*dia*cos(a),.121*i,.066,.069,.118,GOLD,BEVEL,Vector3(0,0,-a))
		part(0,0,.626,.191,.245,.191,WHITE,2,FRONT)
		return
	var c={"crawler":"e42f21","runner":"ff6517","tank":"903048","weaver":"9548df","splitter":"119764","ram":"f0a018","drill":"d93e19","warden":"7742c3","titan":"b61535"}[k]
	var eye={"weaver":"ed9eff","warden":"ed9eff","splitter":"c1ff53","titan":"ff4421"}.get(k,"ffea7c")
	var boss=k in ["warden","drill","titan"]
	var heavy=k in ["titan","tank"]
	part(0,.467,-.022,.92,.563,1.091,"231c2c",BEVEL)
	part(0,.692,-.097,1.036,.491,1.084,c,BEVEL)
	part(0,.516,.411,.869,.411,.348,GRAPHITE,BEVEL)
	part(0,.542,.58,.782,.282,.092,"140f22",BEVEL)
	part(0,.773,.307,.93,.195,.592,c,BEVEL,Vector3(.25,0,0))
	for s in [-1,1]:
		part(.181*s,.562,.637,.293,.099,.032,eye,BEVEL,Vector3(0,0,s*.26))
		part(.18*s,.555,.659,.175,.049,.018,"fff6c4",BEVEL,Vector3(0,0,s*.26))
		part(.215*s,.939,-.091,.102,.029,.532,GRAPHITE,BEVEL)
		part(.211*s,.96,.038,.074,.023,.14,eye)
		for z in [-.322,.279]:
			part(.481*s,.532,z,.316,.354,.421,c,BEVEL,Vector3(0,.19*s,-.39*s))
			part(.543*s,.535,z+.191,.132,.093,.056,STEEL,BEVEL)
		if heavy:
			part(.555*s,.244,0,.367,.453,1.15,GRAPHITE,BEVEL)
			for j in 4:
				part(.559*s,.098+j*.088,.579,.311,.055,.038,STEEL)
				part(.731*s,.254,.264*(j-1.5),.057,.201,.201,STEEL,3,SIDE)
		if k=="runner" or k=="weaver":
			part(.544*s,.741,-.33,.223,.279,1.119,c,BEVEL,Vector3(.46,-s*.37,.13*s))
			part(.632*s,.973,-.541,.078,.079,.593,eye,BEVEL,Vector3(.46,-s*.37,.13*s))
		if k=="weaver" or k=="warden":
			part(.698*s,.684,.068,.333,.468,.748,c,BEVEL,Vector3(.23,-s*.42,-.69*s))
			part(.592*s,.671,.457,.115,.323,.106,eye,BEVEL,Vector3(0,0,-.68*s))
			part(.718*s,1.021,-.205,.119,.73,.229,GRAPHITE,BEVEL,Vector3(.26,0,-s*.33))
			part(.832*s,1.294,-.126,.102,.223,.222,eye,BEVEL,Vector3(.26,0,-s*.33))
		if k=="splitter":
			part(s*.238,.919,-.14,.369,.487,.496,GRAPHITE,BEVEL)
			part(s*.238,1.109,-.14,.31,.367,.387,eye,1)
		if k in ["drill","ram"]:
			part(s*.491,.481,.653,.205,.328,.685,c,BEVEL,Vector3(-.12,s*.21,0))
			part(s*.534,.518,.941,.177,.215,.148,eye,BEVEL)
		if boss:
			part(.282*s,1.063,-.203,.211,.541,.258,GRAPHITE,BEVEL)
			part(.282*s,1.298,-.203,.236,.108,.28,c,BEVEL)
			part(.282*s,1.363,-.203,.113,.031,.135,eye)
			part(s*.21,.826,.572,.253,.067,.073,eye,BEVEL,Vector3(0,0,s*.21))
		if k=="titan":
			part(s*.62,.956,.09,.435,.631,.811,c,BEVEL,Vector3(0,0,-s*.15))
			part(s*.62,.949,.51,.395,.539,.091,NAVY,BEVEL)
			for j in 6:
				part(s*.62+(.5-j%2)*.162,.783+floori(j/2.)*.161,.565,.116,.067,.116,eye,3,FRONT)
	if k in ["tank","titan"]:
		part(0,.961,0,.739,.313,.687,GRAPHITE,BEVEL)
		for j in (2 if boss else 1):
			var x=.145*(j*2-1) if boss else 0.
			part(x,.977,.551,.236,.731,.236,STEEL,3,FRONT)
			part(x,.977,.86,.259,.141,.259,c,3,FRONT)
			part(x,.977,.94,.174,.039,.174,NAVY,3,FRONT)
			part(x,.977,.965,.094,.017,.094,eye,3,FRONT)
	if k=="drill" or k=="ram":
		part(0,.317,.503,.501,.434,.501,GRAPHITE,3,FRONT)
	if k=="crawler":
		for j in 3: part(0,.959,.116-j*.15,.234,.036,.057,"50303a",BEVEL)

func bridge(k):
	if k=="road":
		var trim=0 if OS.has_feature("web") else BEVEL
		part(0,-.415,0,8,.819,6,"939299")
		for s in [-1,1]:
			part(s*3.936,.069,0,.299,.351,6.,GRAPHITE)
			part(s*3.938,.252,0,.289,.097,6.,STEEL)
			part(s*3.924,.417,0,.12,.121,6.,TEAL_DARK)
			for i in 3:
				var z=i*2-2
				part(s*3.926,.332,z,.314,.626,.348,TEAL_DARK,BEVEL)
				part(s*3.923,.598,z,.337,.191,.38,STEEL,BEVEL)
				part(s*3.775,.573,z,.054,.113,.212,"ffea7c",trim)
				part(s*3.768,.278,z,.057,.137,.248,GOLD,trim)
				part(s*3.769,.156,z+.93,.034,.096,1.25,ORANGE)
				part(s*3.628,.009,z,.211,.043,.56,GRAPHITE,trim)
				for j in 5: part(s*3.628,.033,z-.184+.092*j,.163,.015,.034,STEEL)
		return
	var blue=k=="gate"
	var c="6cffff" if blue else "ffea7c"
	var paint_color=TEAL if blue else ORANGE
	for s in [-1,1]:
		for row in [[1.124,.651,1.159,0],[.932,1.341,.593,.78],[.407,1.534,.702,PI*.5]]:
			var rot=Vector3(0,0,row[3]*s)
			part(s*row[0],row[1],0,.246,row[2]+.068,.277,NAVY,BEVEL,rot)
			part(s*row[0],row[1],.121,.182,row[2]+.072,.115,paint_color,BEVEL,rot)
			part(s*row[0],row[1],.188,.067,row[2]+.027,.034,c,0,rot)
		part(s*1.125,.202,0,.462,.44,.578,GRAPHITE,BEVEL)
		part(s*1.125,.241,.272,.305,.19,.097,paint_color,BEVEL)
		part(s*1.125,.245,.326,.201,.074,.029,c)
	part(0,1.547,0,.318,.276,.38,c,BEVEL)
	part(0,.044,.01,2.156,.062,.788,paint_color,BEVEL)
	for j in [-1,1]: part(0,.081,.315*j,2.109,.032,.057,c)
	if blue:
		for j in 3:
			var x=(j-1)*.489
			part(x,.343,0,.38,.45,.31,NAVY,BEVEL)
			part(x,.504,0,.405,.095,.38,ORANGE,3)
			part(x,.623,0,.421,.286,.421,"d88952",1)
			part(x,.733,0,.473,.37,.478,TEAL,1)
			part(x,.755,0,.104,.346,.492,WHITE,1)
			part(x,.645,.161,.423,.141,.171,GLASS,BEVEL)
			part(x-.07,.669,.243,.105,.034,.026,"6cffff",BEVEL)
	else:
		part(0,.508,0,1.092,.808,.818,TEAL_DARK,BEVEL)
		part(0,.801,0,1.154,.238,.868,TEAL,BEVEL)
		for s in [-1,1]:
			part(s*.398,.515,0,.11,.853,.883,GOLD,BEVEL)
			part(s*.399,.603,.464,.137,.157,.061,GRAPHITE,BEVEL)
			part(s*.414,.875,0,.114,.094,.687,WHITE,BEVEL)
		wing(0,.505,.433,.528)
		part(0,1.025,0,.405,.878,.417,GRAPHITE,3,Vector3(0,0,1.289))
		part(.359,1.146,0,.457,.127,.459,GOLD,3,Vector3(0,0,1.289))
