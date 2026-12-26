extends RefCounted
# Live version of the eight-view Harbor utility helicopter.
var airframe:Node3D
func ink(c:String,r:float=.62,m:float=.06)->StandardMaterial3D:
	var a=StandardMaterial3D.new()
	a.albedo_color=Color(c)
	a.roughness=r
	a.metallic=m
	return a

func part(p:Node3D,mesh:Mesh,at:Vector3,m:Material)->MeshInstance3D:
	var n=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=m
	n.position=at
	p.add_child(n)
	return n

func box(p:Node3D,at:Vector3,dim:Vector3,m:Material)->MeshInstance3D:
	var b=BoxMesh.new()
	b.size=dim
	return part(p,b,at,m)

func bar(p:Node3D,a:Vector3,b:Vector3,w:float,m:Material):
	var n=box(p,(a+b)*.5,Vector3(w,w,a.distance_to(b)),m)
	n.look_at(p.to_global(b),Vector3.UP if absf((b-a).normalized().y)<.9 else Vector3.RIGHT)

func skin(p:Node3D,rings:Array,m:Material):
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(rings.size()-1):
		var r:Vector4=rings[i]
		var s:Vector4=rings[i+1]
		for j in 18:
			var a=TAU*j/18.
			var b=TAU*(j+1)/18.
			var x=Vector3(cos(a)*r.y,r.w+sin(a)*r.z,r.x)
			var y=Vector3(cos(b)*r.y,r.w+sin(b)*r.z,r.x)
			var z=Vector3(cos(b)*s.y,s.w+sin(b)*s.z,s.x)
			var w=Vector3(cos(a)*s.y,s.w+sin(a)*s.z,s.x)
			for v in [x,z,y,x,w,z]: mesh.add_vertex(v)
	mesh.index()
	mesh.generate_normals()
	part(p,mesh.commit(),Vector3.ZERO,m)

func tube(p,at:Vector3,r:float,length_z:float,mat):
	var mesh=CylinderMesh.new()
	mesh.radial_segments=14
	mesh.rings=1
	mesh.height=length_z
	mesh.top_radius=r
	mesh.bottom_radius=r
	var node=part(p,mesh,at,mat)
	node.rotation.x=PI*.5
	return node

func build(c):
	airframe=c.harbor_airframe
	var paint=ink("515a53",.71,.19)
	c.harbor_air_skin=paint
	var panel=ink("7a8272",.65,.13)
	var rubber=ink("222c2e",.82)
	var rail=ink("3c4748",.59,.20)
	var glass=ShaderMaterial.new()
	glass.shader=preload("res://harbor_canopy.gdshader")
	var band=ink("d6ab59",.53)
	var stripe=ink("bcc6b5",.65)
	var dark=ink("192323",.72)
	var alloy=ink("84908a",.44,.45)
	paint.emission_enabled=true
	paint.emission=Color("30362f")
	paint.emission_energy_multiplier=.45
	var seam=ink("363e3d",.75)
	var detail=ink("74938e",.64)
	skin(airframe,[Vector4(-1.72,.045,.04,-.055),Vector4(-1.57,.25,.135,-.025),Vector4(-1.27,.41,.285,.005),Vector4(-.79,.49,.39,.02),Vector4(.20,.50,.40,.03),Vector4(.67,.43,.30,.055),Vector4(1.13,.25,.20,.11),Vector4(1.35,.15,.13,.14)],paint)
	skin(airframe,[Vector4(-1.60,.07,.037,.048),Vector4(-1.44,.32,.11,.14),Vector4(-1.12,.42,.18,.22),Vector4(-.74,.462,.218,.193),Vector4(-.45,.475,.16,.18),Vector4(-.38,.42,.12,.17)],glass)
	skin(airframe,[Vector4(.81,.24,.18,.147),Vector4(1.28,.154,.118,.165),Vector4(1.85,.115,.104,.205),Vector4(2.42,.073,.065,.285),Vector4(2.74,.042,.043,.33)],paint)
	skin(airframe,[Vector4(-.33,.17,.034,.39),Vector4(-.08,.32,.12,.405),Vector4(.48,.30,.11,.407),Vector4(.72,.15,.055,.372)],panel)
	var fin=box(airframe,Vector3(0,.61,2.52),Vector3(.095,.64,.27),paint)
	fin.rotation.x=.29
	box(airframe,Vector3(0,.29,2.37),Vector3(.74,.045,.27),panel)
	box(airframe,Vector3(0,.60,.02),Vector3(.20,.28,.20),rail)
	c.harbor_rotor=Node3D.new()
	airframe.add_child(c.harbor_rotor)
	c.harbor_rotor.position=Vector3(0,.765,.02)
	for i in 4:
		var blade=Node3D.new()
		c.harbor_rotor.add_child(blade)
		blade.rotation.y=i*PI*.5+.32
		box(blade,Vector3(.93,0.,0.),Vector3(1.84,.024,.113),rail)
		box(blade,Vector3(1.80,0.,0.),Vector3(.10,.024,.113),panel)
	var blur=ShaderMaterial.new()
	blur.shader=preload("res://harbor_rotor.gdshader")
	var sweep=PlaneMesh.new()
	sweep.size=Vector2(3.78,3.78)
	part(c.harbor_rotor.get_child(0),sweep,Vector3.ZERO,blur)
	var hub=CylinderMesh.new()
	hub.top_radius=.113
	hub.bottom_radius=.148
	hub.height=.108
	part(airframe,hub,Vector3(0,.77,.02),alloy)
	c.harbor_tail=Node3D.new()
	airframe.add_child(c.harbor_tail)
	c.harbor_tail.position=Vector3(.08,.70,2.52)
	box(c.harbor_tail,Vector3.ZERO,Vector3(.045,.52,.064),rail).rotation.x=.36
	box(c.harbor_tail,Vector3.ZERO,Vector3(.045,.064,.52),rail).rotation.x=.36
	# Tail markings, under-nose sensor turret and engine nacelles.
	for z in [1.94,2.06]:
		skin(airframe,[Vector4(z,.119,.106,.22),Vector4(z+.062,.115,.101,.23)],band)
	c.air_oval(airframe,Vector3(0,-.244,-1.31),Vector3(.32,.31,.33),rail)
	c.air_oval(airframe,Vector3(0,-.245,-1.46),Vector3(.15,.135,.06),glass)
	box(airframe,Vector3(0,.85,2.595),Vector3(.105,.054,.19),band)
	bar(airframe,Vector3(0,.338,-.74),Vector3(0,.184,-1.47),.030,rubber)
	for side in [-1.,1.]:
		var x:float=side
		var nacelle=Vector3(x*.33,.356,.23)
		tube(airframe,nacelle,.148,.86,panel)
		tube(airframe,nacelle+Vector3.FORWARD*.434,.125,.026,dark)
		tube(airframe,nacelle+Vector3.BACK*.48,.116,.19,alloy)
		tube(airframe,nacelle+Vector3.BACK*.58,.095,.022,dark)
		bar(airframe,Vector3(x*.464,.31,-.64),Vector3(x*.483,-.07,-.59),.039,paint)
		bar(airframe,Vector3(x*.482,.32,-.38),Vector3(x*.49,-.24,-.38),.024,seam)
		bar(airframe,Vector3(x*.478,.25,.39),Vector3(x*.478,-.21,.39),.021,seam)
		for z in [.56,.635,.71]:
			box(airframe,Vector3(x*(.456-(z-.56)*.29),.13,z),Vector3(.023,.145,.022),dark).rotation.x=.24
		for z in [-.16,.07,.28]:
			box(airframe,Vector3(x*.518,.22,z),Vector3(.02,.06,.014),rail)
		box(airframe,Vector3(x*.42,-.446,.55),Vector3(.074,.076,.135),band)
		box(airframe,Vector3(x*.054,.597,2.52),Vector3(.013,.081,.21),stripe)
		bar(airframe,Vector3(x*.447,.295,-.75),Vector3(x*.371,.196,-1.27),.027,rail)
		bar(airframe,Vector3(x*.454,.04,-.72),Vector3(x*.407,.04,-1.25),.025,seam)
		var rear=box(airframe,Vector3(x*.491,.124,.01),Vector3(.025,.230,.63),seam)
		rear.rotation.x=.03
		box(airframe,Vector3(x*.506,.133,.003),Vector3(.017,.180,.553),glass)
		box(airframe,Vector3(x*.516,.090,.343),Vector3(.028,.046,.09),detail)
		box(airframe,Vector3(x*.502,-.17,.09),Vector3(.022,.055,.93),panel)
		box(airframe,Vector3(x*.334,.41,.38),Vector3(.126,.090,.38),rail)
		for j in 4:
			box(airframe,Vector3(x*.401,.409,.22+.074*j),Vector3(.019,.083,.027),rubber)
		bar(airframe,Vector3(x*.279,-.19,-.61),Vector3(x*.42,-.45,-.49),.058,rail)
		bar(airframe,Vector3(x*.263,-.17,.53),Vector3(x*.42,-.45,.48),.058,rail)
		bar(airframe,Vector3(x*.42,-.45,-1.09),Vector3(x*.42,-.45,1.0),.062,rail)
		bar(airframe,Vector3(x*.42,-.45,-1.09),Vector3(x*.42,-.36,-1.30),.061,rail)
		box(airframe,Vector3(x*.514,-.068,.43),Vector3(.05,.05,.083),detail)


		# Short pylons and articulated weapon pods on the utility fuselage.
		box(airframe,Vector3(x*.59,-.04,-.21),Vector3(.40,.07,.30),paint)
		var pivot=Node3D.new()
		airframe.add_child(pivot)
		pivot.position=Vector3(x*.72,-.15,-.22)
		tube(pivot,Vector3.ZERO,.124,.55,rail)
		tube(pivot,Vector3(0,0,-.231),.128,.046,band)
		tube(pivot,Vector3(0,0,-.277),.107,.015,dark)
		for j in 3:
			tube(pivot,Vector3(.035*cos(j*TAU/3.),.035*sin(j*TAU/3.),-.36),.022,.19,alloy)
		box(pivot,Vector3(0,0,-.32),Vector3(.085,.085,.2),rubber)
		var tip=Node3D.new()
		pivot.add_child(tip)
		tip.position=Vector3(0,0,-.46)
		c.harbor_ports.append(tip)
		box(airframe,Vector3(x*.49,-.07,.1),Vector3(.045,.032,.59),stripe)
		box(airframe,Vector3(x*.35,.31,2.37),Vector3(.061,.061,.115),c.air_material("ff6334" if x<0 else "51f3b3",.4,.8))
	# Leave rotors and articulated pods independent. Share the rigid surfaces
	# between the allied helicopter and the enemy copy.
	merge_panels(airframe)

func merge_panels(parent:Node3D):
	var groups={}
	for n in parent.get_children():
		if n is MeshInstance3D and n.material_override is StandardMaterial3D:
			var mat=n.material_override
			if not groups.has(mat): groups[mat]=[]
			groups[mat].append(n)
	for mat in groups:
		var pieces=groups[mat]
		if pieces.size()<2: continue
		var builder=SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		for piece in pieces:
			builder.append_from(piece.mesh,0,piece.transform)
			parent.remove_child(piece)
			piece.free()
		part(parent,builder.commit(),Vector3.ZERO,mat)
