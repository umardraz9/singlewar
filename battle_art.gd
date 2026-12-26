extends RefCounted
# Source rectangles are in atlas pixels. The sprite origin is the point of
# contact with the bridge. Gameplay and depth sorting stay in world space.
const BURST=preload("res://battle/burst.png")
const HERO=preload("res://battle/heroes.png")
const ENEMIES=preload("res://battle/foes.png")
const ARMOR=preload("res://battle/armor.png")
const KIT=preload("res://battle/armory.png")
const LEGION=preload("res://battle/legion.png")
const REWARDS=preload("res://battle/rewards.png")
const BLUE=Rect2(59,149,668,684)
const GOLD=Rect2(741,99,995,700)
const HOSTILES={
	"rifleman":Rect2(133,20,317,428),"guard":Rect2(603,14,331,430),
	"hound":Rect2(1130,44,286,372),"atlas":Rect2(3,539,513,398),
	"crawler":Rect2(4,0,426,367), "runner":Rect2(467,0,372,371),
	"tank":Rect2(857,0,435,367), "weaver":Rect2(0,382,448,326),
	"splitter":Rect2(450,375,402,359), "ram":Rect2(869,369,408,363),
	"drill":Rect2(0,740,430,432), "warden":Rect2(431,738,425,440),
	"titan":Rect2(856,737,436,445)
}
const WIDTHS={"rifleman":1.24,"guard":1.38,"hound":1.28,"atlas":1.65,"crawler":1.93,"runner":2.12,"tank":1.51,"weaver":1.9,"splitter":1.54,"ram":1.43,"drill":1.35,"warden":1.52,"titan":1.34}
const GUNS=[Rect2(0,479,419,287),Rect2(1,65,422,298),Rect2(425,53,417,306),Rect2(844,50,419,311)]
const COMMANDER=Rect2(420,393,425,424)
const WALL=[Rect2(849,437,414,347),Rect2(0,850,401,385)]
const TANKS=[Rect2(99,3,431,613),Rect2(636,0,611,619),Rect2(4,621,615,633)]
const HELI=Rect2(625,682,629,504)
const BADGE=Rect2(877,832,363,414)
const BASE=[Rect2(0,209,885,494),Rect2(889,209,873,494)]

static func card(parent,sheet,region,width,foot=true):
	var sprite=Sprite3D.new()
	sprite.texture=sheet
	sprite.region_enabled=true
	sprite.region_rect=region
	sprite.pixel_size=width/region.size.x
	sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not OS.has_feature("web"):
		sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.alpha_scissor_threshold=.27
	sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.shaded=false
	sprite.modulate=Color(1.055,1.055,1.055)
	if foot: sprite.offset.y=region.size.y*.5
	parent.add_child(sprite)
	return sprite

static func shadow(parent,material,width,depth):
	var s=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(width,depth)
	s.mesh=plane
	s.material_override=material
	s.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(s)
	s.position.y=.023
	return s

static func sheet(kind):
	return LEGION if kind in ["rifleman","guard","hound","atlas"] else ENEMIES

static func icon(canvas,texture,region,center,width):
	var size=region.size*width/region.size.x
	canvas.draw_texture_rect_region(texture,Rect2(center-size*.5,size),region)


# Merge opaque rigid parts in local coordinates. Each moving axle or chassis
# keeps its own transform. Web uses the existing vertex-color material variant.
static func merge_rigid(parent:Node3D):
	var finish=StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo=true
	finish.vertex_color_is_srgb=true
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	finish.roughness=.76
	finish.metallic=.14
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in parent.get_children():
		var mat:StandardMaterial3D=part.material_override
		var tint=mat.albedo_color
		if mat.emission_enabled: tint=tint.lightened(.27)
		tool.set_color(tint)
		var arrays=part.mesh.get_mesh_arrays()
		var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		for i in arrays[Mesh.ARRAY_INDEX]:
			tool.set_normal(part.basis*normals[i])
			tool.add_vertex(part.transform*verts[i])
		parent.remove_child(part)
		part.queue_free()
	tool.index()
	var combined=MeshInstance3D.new()
	combined.mesh=tool.commit()
	combined.material_override=finish
	combined.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(combined)
