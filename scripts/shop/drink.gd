extends Node3D
class_name Drink
## 饮品（占位模型）：透明杯 + 彩色液体 + 悬浮名字。
## 真正的饮品模型做好后，只要改 create() 里换掉网格即可，外部接口不变。

const COLORS := {
	&"tomato": Color(0.86, 0.24, 0.18),
	&"vine": Color(0.36, 0.62, 0.28),
	&"vinegar": Color(0.87, 0.62, 0.22),
	&"mushroom": Color(0.56, 0.42, 0.32),
	&"dew": Color(0.52, 0.76, 0.95),
	&"candy": Color(0.90, 0.55, 0.75),
}

## 原料组合（排序后以 | 连接）→ 饮品名
const RECIPES := {
	"tomato|vinegar": "Tomato Sour",
	"mushroom|vinegar": "Double Shroom",
	"candy|tomato": "Iced Eye",
	"dew|vine": "Bitter Dew",
	"mushroom|tomato": "Red Earth",
	"vinegar": "Plain Sour",
	"vinegar|vine": "Bitter Return",
	"dew|mushroom|tomato|vine": "Four-Way Stew",
}

var recipe_id: StringName = &""
var display_name := ""
const show_name_label := false   ## 饮品头上的悬浮名字（会和左上角 HUD 打架，默认关掉）
var quality := 1.0
var ingredients: Array = []


## 工厂：不依赖全局类名缓存（命令行/导出都能用）
static func create(used: Array, brew_quality: float) -> Node3D:
	var script := load("res://scripts/shop/drink.gd") as Script
	var drink = script.new()
	drink.setup(used, brew_quality)
	return drink


func setup(used: Array, brew_quality: float) -> void:
	name = "Drink"
	scale = Vector3.ONE * 1.6     # 占位模型偏小，放大到一眼能看见
	ingredients = used.duplicate()
	quality = brew_quality

	var key := _key(used)
	recipe_id = StringName(key)
	display_name = RECIPES.get(key, "Mystery Brew")
	_build_meshes(_mix_color(used))
	if show_name_label:
		_build_label(display_name)


static func _key(used: Array) -> String:
	var ids := PackedStringArray()
	for id in used:
		ids.append(String(id))
	var sorted := Array(ids)
	sorted.sort()
	return "|".join(PackedStringArray(sorted))


static func _mix_color(used: Array) -> Color:
	if used.is_empty():
		return Color(0.7, 0.7, 0.7)
	var acc := Color(0, 0, 0)
	for id in used:
		acc += COLORS.get(id, Color(0.7, 0.7, 0.7))
	acc /= float(used.size())
	acc.a = 1.0
	return acc


func _build_meshes(liquid_color: Color) -> void:
	# 杯壁（半透明）
	var glass_mesh := CylinderMesh.new()
	glass_mesh.top_radius = 0.072
	glass_mesh.bottom_radius = 0.062
	glass_mesh.height = 0.16
	glass_mesh.radial_segments = 10
	glass_mesh.rings = 1
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.85, 0.92, 1.0, 0.30)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glass := MeshInstance3D.new()
	glass.name = "Glass"
	glass.mesh = glass_mesh
	glass.material_override = glass_mat
	glass.position.y = 0.08
	add_child(glass)

	# 液体
	var liquid_mesh := CylinderMesh.new()
	liquid_mesh.top_radius = 0.058
	liquid_mesh.bottom_radius = 0.052
	liquid_mesh.height = 0.115
	liquid_mesh.radial_segments = 10
	var liquid_mat := StandardMaterial3D.new()
	liquid_mat.albedo_color = liquid_color
	liquid_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var liquid := MeshInstance3D.new()
	liquid.name = "Liquid"
	liquid.mesh = liquid_mesh
	liquid.material_override = liquid_mat
	liquid.position.y = 0.062
	add_child(liquid)

	# 杯垫/底座，让它在暗场景里更"站得住"
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.085
	base_mesh.bottom_radius = 0.085
	base_mesh.height = 0.012
	base_mesh.radial_segments = 10
	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.25, 0.2, 0.18)
	base_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var base := MeshInstance3D.new()
	base.name = "Base"
	base.mesh = base_mesh
	base.material_override = base_mat
	base.position.y = 0.006
	add_child(base)


func _build_label(text: String) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = false
	label.font_size = 40
	label.pixel_size = 0.0009
	label.modulate = Color(1.0, 0.92, 0.7)
	label.outline_size = 8
	label.position.y = 0.30
	label.name = "NameLabel"
	add_child(label)


## 出餐时给玩家看的一行文案
func summary() -> String:
	return "%s  ·  quality %d%%" % [display_name, int(round(quality * 100.0))]
