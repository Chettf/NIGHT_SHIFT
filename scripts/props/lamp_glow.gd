@tool
extends Node3D
## 让路灯的灯头（黄色部分）自发光，并在灯头位置放一盏真正的灯照亮周围。
## 场景固定是夜晚，所以灯**默认一直亮着**。
##
## 原理：
##   · 材质开 emission（发光），并且把 emission_texture 设成原本的贴图
##     → 贴图里亮/黄的部分自己发光，暗的部分不亮，不用重画 UV
##   · 再补一盏 OmniLight3D，让地面和墙真的被照亮
##   · 想要"光晕/泛光"（bloom）还需要世界环境里打开 Glow，见 scenes/props/env_night_glow.tres

@export var glow_mesh_names: PackedStringArray = ["cube15", "cube16"]:
	set(value):
		glow_mesh_names = value
		_refresh()

@export var glow_color := Color(1.0, 0.86, 0.42):
	set(value):
		glow_color = value
		_refresh()

## 灯身（灯罩/玻璃）也淡淡发光，单独给一个强度，避免和灯头一样爆
@export var soft_glow_mesh_names: PackedStringArray = ["cube5"]:
	set(value):
		soft_glow_mesh_names = value
		_refresh()

@export var soft_glow_energy := 2.0:
	set(value):
		soft_glow_energy = value
		_refresh()

## 自发光强度（>1 才会在开了 Glow 时明显泛光）
@export var glow_energy := 5.0:
	set(value):
		glow_energy = value
		_refresh()

@export var add_light := true:
	set(value):
		add_light = value
		_refresh()

@export var light_color := Color(1.0, 0.78, 0.42)
@export var light_energy := 5.0
@export var light_range := 8.0
## 灯头灯的位置（相对这个节点）。路灯高 3.56，灯头约 3.4
@export var light_height := 3.42

## 补光：灯头那盏灯照不到自己下面的灯罩和灯杆，会变成一片死黑，所以再加一盏小灯
@export var cast_shadow := false
@export var fill_light := true:
	set(value):
		fill_light = value
		_refresh()

@export var fill_energy := 2.4
@export var fill_range := 2.8
## 补光比灯头低多少（照亮灯罩 / 灯杆上段）
@export var fill_drop := 0.75

# ---------------------------------------------------------------- 光晕（不依赖后处理）

## 灯头外面那层"雾状光晕"（加色混合的面片，永远朝着相机）
@export var add_halo := true:
	set(value):
		add_halo = value
		_refresh()

## 光晕直径（米）
@export var halo_size := 1.45:
	set(value):
		halo_size = maxf(value, 0.05)
		_refresh()

## 光晕不透明度
@export_range(0.0, 1.0, 0.05) var halo_alpha := 0.8:
	set(value):
		halo_alpha = value
		_refresh()

## 场景环境没开 Glow 时，自动帮它打开（只在运行时生效）
@export var ensure_glow := true

var _light: OmniLight3D
var _fill: OmniLight3D
var _halo: MeshInstance3D
var _mat_entries: Array[Dictionary] = []


func _ready() -> void:
	_refresh()
	if ensure_glow and not Engine.is_editor_hint():
		_ensure_glow()


## 想临时关掉某盏灯：set_lit(false)。默认一直亮。
func set_lit(value: bool) -> void:
	var factor := 1.0 if value else 0.0
	for entry in _mat_entries:
		var mat := entry["mat"] as StandardMaterial3D
		if mat == null:
			continue
		mat.emission_enabled = value
		mat.emission_energy_multiplier = float(entry["base"]) * factor
	if _light != null:
		_light.light_energy = light_energy * factor
		_light.visible = value
	if _fill != null:
		_fill.visible = value
	if _halo != null:
		_halo.visible = value


func _refresh() -> void:
	if not is_inside_tree():
		return
	_apply_emission()
	_apply_light()
	_apply_halo()


# ---------------------------------------------------------------- 材质 / 灯

func _apply_emission() -> void:
	_mat_entries.clear()

	for mi in _glow_meshes():
		_add_emissive(mi, glow_energy)
	for mi in _meshes_named(soft_glow_mesh_names):
		_add_emissive(mi, soft_glow_energy)


func _add_emissive(mi: MeshInstance3D, energy: float) -> void:
	var source := mi.get_active_material(0)
	if not (source is StandardMaterial3D):
		return
	var mat := source.duplicate() as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = glow_color
	mat.emission_energy_multiplier = energy
	# 用原贴图当发光贴图：只有贴图里亮的像素发光
	if mat.albedo_texture != null:
		mat.emission_texture = mat.albedo_texture
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	_mat_entries.append({"mat": mat, "base": energy})


## 灯头外面那层加色光晕：不依赖环境的 Glow，任何场景都能看到"光"
func _apply_halo() -> void:
	if not add_halo:
		if _halo != null:
			_halo.queue_free()
			_halo = null
		return

	if _halo == null:
		var quad := QuadMesh.new()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD     # 加色：叠在背景上变亮
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.disable_receive_shadows = true
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		mat.albedo_texture = _make_halo_texture()
		mat.albedo_color = glow_color

		_halo = MeshInstance3D.new()
		_halo.name = "LampHalo"
		_halo.mesh = quad
		_halo.material_override = mat
		_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_halo.position = Vector3(0.0, light_height, 0.0)
		add_child(_halo)
		_halo.set_meta("halo_mat", mat)
		_halo.set_meta("halo_quad", quad)

	var mat := _halo.get_meta("halo_mat") as StandardMaterial3D
	if mat != null:
		mat.albedo_color = Color(glow_color.r, glow_color.g, glow_color.b, halo_alpha)
	var quad := _halo.get_meta("halo_quad") as QuadMesh
	if quad != null:
		quad.size = Vector2(halo_size, halo_size)
	_halo.position = Vector3(0.0, light_height, 0.0)


## 生成一张"中心最亮、向外渐隐"的圆形贴图（不用外部素材）
func _make_halo_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.18, 0.45, 0.72, 1.0])
	gradient.colors = PackedColorArray([
		Color(1, 1, 1, 1.0),
		Color(1, 1, 1, 0.85),
		Color(1, 1, 1, 0.42),
		Color(1, 1, 1, 0.14),
		Color(1, 1, 1, 0.0),
	])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	return texture


## 环境没开 Glow 的话，运行时帮它打开（否则自发光只是"亮"，没有光晕）
func _ensure_glow() -> void:
	var env := _find_environment()
	if env == null:
		return
	if env.glow_enabled:
		return
	env.glow_enabled = true
	env.glow_intensity = maxf(env.glow_intensity, 1.1)
	env.glow_strength = maxf(env.glow_strength, 1.0)
	env.glow_bloom = maxf(env.glow_bloom, 0.05)
	env.glow_hdr_threshold = minf(env.glow_hdr_threshold, 0.85)
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE


func _find_environment() -> Environment:
	var tree := get_tree()
	if tree == null:
		return null
	for node in tree.get_nodes_in_group("world_env"):
		if node is WorldEnvironment and (node as WorldEnvironment).environment != null:
			return (node as WorldEnvironment).environment
	for node in tree.get_nodes_in_group("world_environment"):
		if node is WorldEnvironment and (node as WorldEnvironment).environment != null:
			return (node as WorldEnvironment).environment
	if tree.current_scene != null:
		for node in tree.current_scene.find_children("*", "WorldEnvironment", true, false):
			var we := node as WorldEnvironment
			if we.environment != null:
				return we.environment
	return null

func _meshes_named(names: PackedStringArray) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for m in find_children("*", "MeshInstance3D", true, false):
		if names.has(String(m.name)):
			out.append(m as MeshInstance3D)
	return out


func _apply_light() -> void:
	if not add_light:
		if _light != null:
			_light.queue_free()
			_light = null
		return

	if _light == null:
		_light = OmniLight3D.new()
		_light.name = "LampLight"
		_light.position = Vector3(0.0, light_height, 0.0)
		_light.shadow_enabled = cast_shadow
		add_child(_light)

	_light.position = Vector3(0.0, light_height, 0.0)
	_light.light_color = light_color
	_light.light_energy = light_energy
	_light.omni_range = light_range
	_light.visible = true

	# 补光：照亮灯罩和灯杆上段（灯头那盏灯照不到自己下面）
	if not fill_light:
		if _fill != null:
			_fill.queue_free()
			_fill = null
		return
	if _fill == null:
		_fill = OmniLight3D.new()
		_fill.name = "LampFill"
		_fill.shadow_enabled = false      # 补光不投影，省性能
		add_child(_fill)
	_fill.position = Vector3(0.0, light_height - fill_drop, 0.0)
	_fill.light_color = light_color
	_fill.light_energy = fill_energy
	_fill.omni_range = fill_range
	_fill.visible = true


## 要发光的网格：优先按名字找；找不到就退化成「模型最上面 0.4 米内的网格」
func _glow_meshes() -> Array[MeshInstance3D]:
	var all: Array[MeshInstance3D] = []
	for m in find_children("*", "MeshInstance3D", true, false):
		all.append(m as MeshInstance3D)

	var named: Array[MeshInstance3D] = []
	for mi in all:
		if glow_mesh_names.has(String(mi.name)):
			named.append(mi)
	if not named.is_empty():
		return named

	var top := -INF
	for mi in all:
		top = maxf(top, (mi.global_transform * mi.get_aabb()).end.y)
	var fallback: Array[MeshInstance3D] = []
	for mi in all:
		if (mi.global_transform * mi.get_aabb()).end.y > top - 0.4:
			fallback.append(mi)
	return fallback
