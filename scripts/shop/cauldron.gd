extends Node3D
## 坩埚：接收原料、在锅里摆出原料块、更新状态标签。

signal ingredients_changed(list: Array)

@export var capacity := 4
@export var liquid_center := Vector3(2.254, 1.15, -2.102)   ## 锅里液面中心（世界坐标）
@export var slot_radius := 0.17                             ## 原料块摆放半径
@export var drop_height := 0.7
@export var label_path: NodePath
@export var colors := {
	&"tomato": Color(0.86, 0.24, 0.18),
	&"vine": Color(0.36, 0.62, 0.28),
	&"vinegar": Color(0.87, 0.62, 0.22),
	&"mushroom": Color(0.56, 0.42, 0.32),
	&"dew": Color(0.52, 0.76, 0.95),
	&"candy": Color(0.90, 0.55, 0.75),
}

const ItemModels := preload("res://scripts/shop/item_models.gd")

var ingredients: Array[StringName] = []
var _chunks: Array[Node3D] = []


func _ready() -> void:
	_refresh_label()


## 锅里很暗，原料模型会变黑块：给它们换成 unshaded 材质（保留原贴图），保证一眼能认出
func _make_readable(root: Node) -> void:
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var src := mi.mesh.surface_get_material(0)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if src is StandardMaterial3D:
			mat.albedo_texture = (src as StandardMaterial3D).albedo_texture
			mat.transparency = (src as StandardMaterial3D).transparency
			mat.alpha_scissor_threshold = (src as StandardMaterial3D).alpha_scissor_threshold
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		else:
			mat.albedo_color = ItemModels.color_of(&"")
		mi.material_override = mat


func add_ingredient(id: StringName) -> bool:
	if ingredients.size() >= capacity:
		_refresh_label("FULL — serve first")
		return false

	ingredients.append(id)
	_drop_chunk(id, ingredients.size() - 1)
	_refresh_label()
	ingredients_changed.emit(ingredients.duplicate())
	return true


func clear() -> void:
	ingredients.clear()
	for c in _chunks:
		if is_instance_valid(c):
			c.queue_free()
	_chunks.clear()
	_refresh_label()
	ingredients_changed.emit(ingredients.duplicate())


func is_full() -> bool:
	return ingredients.size() >= capacity


func _drop_chunk(id: StringName, index: int) -> void:
	# 用真实模型（缩小到 ~12cm）浮在液面上，比彩色方块更容易认出丢了什么
	var chunk := Node3D.new()
	chunk.name = "chunk_%d" % index
	var model := ItemModels.make_model(id)
	var box := ItemModels.aabb_of(model)
	var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
	# 同样的坑：模型根节点自带 y 偏移，用「减去几何中心」把它归零
	model.position -= box.get_center()
	var pivot := Node3D.new()
	pivot.add_child(model)
	pivot.scale = Vector3.ONE * (0.20 / maxf(longest, 0.001))
	_make_readable(pivot)
	chunk.add_child(pivot)

	var angle := TAU * float(index) / float(maxi(capacity, 1)) + PI * 0.5
	var rest := liquid_center + Vector3(cos(angle), 0.0, sin(angle)) * slot_radius
	rest.y = liquid_center.y - 0.12   # 沉进锅里（不要浮在液面上）

	chunk.position = liquid_center + Vector3(0.0, drop_height, 0.0)
	chunk.scale = Vector3.ONE * 0.3
	add_child(chunk)
	_chunks.append(chunk)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(chunk, "position", rest, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(chunk, "scale", Vector3.ONE, 0.2)

	# 锅光闪一下
	var light := get_node_or_null("OmniLight3D") as OmniLight3D
	if light != null:
		var base := light.light_energy
		create_tween().tween_property(light, "light_energy", base + 0.8, 0.08)
		create_tween().tween_property(light, "light_energy", base, 0.35).set_delay(0.1)


func _refresh_label(override: String = "") -> void:
	var label := get_node_or_null(label_path) as Label
	if label == null:
		return
	if override != "":
		label.text = "CAULDRON  ·  %s" % override
		return
	if ingredients.is_empty():
		label.text = "CAULDRON  ·  empty  (0/%d)" % capacity
		return
	var names := PackedStringArray()
	for id in ingredients:
		names.append(String(id))
	label.text = "CAULDRON  ·  %s  (%d/%d)" % ["  +  ".join(names), ingredients.size(), capacity]
