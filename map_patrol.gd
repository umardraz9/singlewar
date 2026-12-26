extends RefCounted
# Patrol paths are registered to the painted map, in 510 x 287 reference pixels.
# They stay on the terrain when the menu crops the photo in portrait mode.
const SIZE=Vector2(510,287)
const Soldier=preload("res://squad.gd")
const Art=preload("res://battle_art.gd")
const Infantry=preload("res://van_infantry_25d.gd")
const PATHS=[
	[
		[Vector2(10,232),Vector2(36,214),Vector2(78,200),Vector2(90,189),Vector2(80,178),Vector2(48,161),Vector2(39,151),Vector2(55,136),Vector2(35,118),Vector2(61,104),Vector2(81,94)],
		[Vector2(146,182),Vector2(186,165),Vector2(218,163),Vector2(242,154),Vector2(276,148)],
		[Vector2(295,98),Vector2(264,105),Vector2(207,102),Vector2(169,111)],
		[Vector2(435,75),Vector2(415,83),Vector2(395,79),Vector2(376,80)]
	],[
		[Vector2(71,168),Vector2(108,158),Vector2(137,158),Vector2(183,127)],
		[Vector2(167,197),Vector2(210,186),Vector2(267,178),Vector2(322,165)],
		[Vector2(388,103),Vector2(347,124),Vector2(319,119),Vector2(270,125)],
		[Vector2(304,150),Vector2(273,151),Vector2(232,159)]
	],[
		[Vector2(92,149),Vector2(124,139),Vector2(163,117),Vector2(192,112)],
		[Vector2(164,209),Vector2(225,192),Vector2(266,178),Vector2(320,174)],
		[Vector2(385,104),Vector2(346,114),Vector2(297,115),Vector2(240,123)],
		[Vector2(396,156),Vector2(368,168),Vector2(342,177)]
	],[
		[Vector2(109,243),Vector2(131,213),Vector2(153,182),Vector2(191,159)],
		[Vector2(209,212),Vector2(232,182),Vector2(286,150),Vector2(316,143)],
		[Vector2(347,97),Vector2(288,110),Vector2(238,109),Vector2(200,117)],
		[Vector2(155,95),Vector2(115,115),Vector2(85,132)]
	],[
		[Vector2(62,183),Vector2(109,154),Vector2(151,144),Vector2(190,119)],
		[Vector2(129,228),Vector2(170,193),Vector2(217,180),Vector2(261,161)],
		[Vector2(395,106),Vector2(349,115),Vector2(314,103),Vector2(254,110)],
		[Vector2(380,177),Vector2(342,185),Vector2(295,207)]
	]
]
const WALK=[0,1,0,2]
const DUST=[Color("ffdf99"),Color("c5dc7c"),Color("ffffff"),Color("fdd4a3"),Color("d89783")]
var routes:Array[Curve2D]=[]
var rifle:Texture2D
var chapter=-1
var started=0.

func select(page:int,now:float):
	chapter=page
	started=now
	routes.clear()
	if not rifle: rifle=load(Infantry.PATHS.rifleman)
	for points in PATHS[page]:
		var route=Curve2D.new()
		route.bake_interval=1.
		for i in points.size():
			var tangent=(points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)])*.13
			route.add_point(points[i],-tangent,tangent)
		routes.append(route)

func paint(m,photo_rect:Rect2):
	if chapter!=m.page: select(m.page,m.time)
	var t=m.time-started
	var scale=photo_rect.size/SIZE
	var height=clampf(scale.y*10.5,21.,36.)
	for i in routes.size():
		var curve=routes[i]
		var length=curve.get_baked_length()
		var pace=[9.7,10.8,8.3,7.2][i]
		var gap=height*.59/scale.y
		var count=3 if i<2 else 2
		var period=length+count*gap
		var lead=t*pace+length*[.64,.54,.35,.54][i]
		for j in count:
			var d=fposmod(lead-j*gap,period)
			if d>length: continue
			var p=curve.sample_baked(d)
			var feet=photo_rect.position+p*scale
			if feet.x< -height or feet.x>m.w+height or feet.y<42. or feet.y>m.h-56.: continue
			var alpha=smoothstep(0.,8.,minf(d,length-d))
			var h=height*lerpf(.80,1.06,clampf((p.y-75.)/130.,0.,1.))
			if i!=0 or chapter!=0: feet.y+=h*(.12 if j%2 else -.12)
			var left=curve.sample_baked(minf(length,d+1.)).x<p.x
			draw_soldier(m,feet,h,left,i>=2,t*(1.31 if i<2 else 1.04)+j*.32+i*.53,alpha)

func draw_soldier(m,feet:Vector2,h:float,left:bool,hostile:bool,phase:float,alpha:float):
	var step=floori(phase*6.)%6
	var src:Rect2=Soldier.FRAMES[step]
	var foot=Vector2(Soldier.CENTER[step]-src.position.x,src.size.y)
	var sheet=Art.HERO
	if hostile:
		step=WALK[floori(phase*4.)%4]
		src=Rect2(step*512,0,512,512)
		foot=Infantry.FEET.rifleman[step]
		sheet=rifle
	var zoom=h/512.
	var puff=fposmod(phase*2.,1.)
	var drift=h*(1. if left else -1.)
	m.aura(feet.x,feet.y-h*.02,h*.92,h*.29,Color(.035,.044,.067,alpha*.78))
	m.aura(feet.x+drift*(.14+.37*puff),feet.y-h*.12*puff,h*(.16+.30*puff),h*.24,Color(DUST[chapter],.57*alpha*(1.-puff)))
	m.draw_set_transform(feet,0.,Vector2(-1. if left else 1.,1.))
	var tint=Color(1.48,1.27,1.2,alpha) if hostile else Color(1.14,1.14,1.14,alpha)
	m.draw_texture_rect_region(sheet,Rect2(-foot*zoom,src.size*zoom),src,tint)
	m.draw_set_transform(Vector2.ZERO)
