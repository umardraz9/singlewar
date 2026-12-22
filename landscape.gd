extends RefCounted
# Visual routes change independently of the five combat schedules.
const ROUTES=[
	0,1,2,3,4,  5,6,8,7,4,
	1,5,2,3,6,  0,8,5,7,4,
	8,6,2,3,5,  1,0,8,7,6,
	5,1,8,3,0,  6,4,2,7,5,
	6,8,5,3,1,  0,2,6,7,4]
static func route(stage:int)->int:
	return ROUTES[clampi(stage,1,ROUTES.size())-1]

const IDS=["canyon","snow","jungle","port","lava","metro","dunes","drydock","terraces"]
const LABELS=["SUN CANYON","FROST PINES","JADE VALLEY","CARGO BAY","MAGMA RIDGE","NEON QUAY","FALCON DUNES","BLUE DOCKS","MAPLE KEEP"]
const LIGHT=["ffdfb0","fff5eb","fff2b5","ffca8a","ffa468","ffbbb1","ffe6bc","fff7e2","ffcc97"]
const FILL=["c2d8f9","bbdfff","b6e7dc","b6c3ff","c1a7fc","84beff","ffe1b8","afe5ff","c3caff"]
const HAZE=["ffbd85","c3e6ff","9cddca","ffaf84","d76873","9798cf","ffc983","98dbea","f9b095"]
var active=-1
var light
var deck=ShaderMaterial.new()

func build(game):
	var cam=game.cam
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("7b9fae")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy=.68
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled=true
	env.fog_density=.00125
	env.fog_sky_affect=0.
	cam.environment=env
	game.add_child(cam)
	cam.near=.24
	cam.far=206
	light=DirectionalLight3D.new()
	game.add_child(light)
	light.rotation_degrees=Vector3(-39,56,0)
	light.shadow_enabled=not OS.has_feature("web")
	light.directional_shadow_max_distance=35
	light.shadow_blur=1.45
	light.shadow_normal_bias=1.25
	light.light_energy=.94
	deck.shader=preload("res://deck.gdshader")
	deck.set_shader_parameter("road_art",preload("res://battle/deck.png"))
	for j in 13:
		var n=game.spawn("road",Vector3(0,0,9-j*6))
		n.material_override=deck
		game.road.append(n)

func choose(game,index):
	if active==index: return
	active=index
	var env=game.cam.environment
	env.fog_light_color=Color(HAZE[index])
	env.ambient_light_color=Color(FILL[index])
	light.light_color=Color(LIGHT[index])
	light.rotation_degrees.x=[-42,-39,-48,-31,-38,-32,-54,-51,-37][index]
	deck.set_shader_parameter("base",Color(["9a8270","8098af","748879","676880","63516a","43587c","c3976c","738996","897067"][index]))
	deck.set_shader_parameter("bank",Color(["d6944d","effbff","85ae48","c6876c","fb4a19","47d7ff","ddac63","f89332","cf4430"][index]))
	deck.set_shader_parameter("region",index)
