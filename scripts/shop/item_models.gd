extends RefCounted
## 物品 id → 模型 / 颜色 的共用表。物品栏和坩埚都用这里，避免两份映射走偏。
##
## 新增一种物品：在这里加一行 SCENES + COLORS 即可（模型可以留空，会显示彩色方块占位）。

const SCENES := {
	# 原料
	&"tomato": "res://assetes/model/植物/fanqie.tscn",
	&"vine": "res://assetes/model/植物/fubu.tscn",
	&"vinegar": "res://assetes/model/苹果醋.gltf",
	&"candy": "res://assetes/model/小物件/eyeball.tscn",
	&"mushroom": "",
	&"dew": "",
	# 桌面上的可拿取道具（杯子 / 托盘）
	&"bottle": "res://assetes/model/小物件/bottle.tscn",
	&"bottle_2": "res://assetes/model/小物件/bottle_2.tscn",
	&"panz": "res://assetes/model/小物件/eyeball.tscn",
}

const COLORS := {
	&"tomato": Color(0.86, 0.24, 0.18),
	&"vine": Color(0.36, 0.62, 0.28),
	&"vinegar": Color(0.87, 0.62, 0.22),
	&"mushroom": Color(0.56, 0.42, 0.32),
	&"dew": Color(0.52, 0.76, 0.95),
	&"candy": Color(0.90, 0.55, 0.75),
	&"bottle": Color(0.82, 0.88, 0.98),
	&"bottle_2": Color(0.78, 0.84, 0.95),
	&"panz": Color(0.45, 0.42, 0.40),
}


static func scene_path(id: StringName) -> String:
	return String(SCENES.get(id, ""))


static func color_of(id: StringName) -> Color:
	return COLORS.get(id, Color(0.8, 0.8, 0.8))


## 取模型实例；没有模型就退回一个彩色方块占位
static func make_model(id: StringName) -> Node3D:
	var path := scene_path(id)
	var inst: Node3D = null
	if path != "" and ResourceLoader.exists(path):
		inst = (load(path) as PackedScene).instantiate() as Node3D
	if inst == null:
		inst = _placeholder(color_of(id))
	return inst


static func _placeholder(color: Color) -> Node3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.22, 0.22, 0.22)
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	return mi


## 合并子网格包围盒（在 root 的父空间里）
static func aabb_of(root: Node) -> AABB:
	var boxes: Array[AABB] = []
	_collect(root, Transform3D.IDENTITY, boxes)
	if boxes.is_empty():
		return AABB(Vector3(-0.1, -0.1, -0.1), Vector3(0.2, 0.2, 0.2))
	var acc := boxes[0]
	for i in range(1, boxes.size()):
		acc = acc.merge(boxes[i])
	return acc


static func _collect(node: Node, xform: Transform3D, boxes: Array[AABB]) -> void:
	var t := xform
	if node is Node3D:
		t = xform * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		boxes.append(t * (node as MeshInstance3D).mesh.get_aabb())
	for child in node.get_children():
		_collect(child, t, boxes)
