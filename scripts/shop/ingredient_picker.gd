extends Node3D
## 可点选道具：鼠标移上去高亮描边，左键点击。
##
## 两种用法（都挂在 container 下面，运行时自动生成碰撞盒，不用手摆碰撞体）：
##   1. 原料：metadata/ingredient_id = "tomato" → 点击丢进坩埚
##   2. 普通可选物：metadata/selectable = true → 点击只发 selected 信号（杯子、托盘、书等）

signal picked(id: StringName, node: Node3D)
signal selected(node: Node3D)

@export var container_path: NodePath           ## 扫描原料的父节点
@export var cauldron_path: NodePath            ## 接收原料的坩埚
@export var inventory_path: NodePath          ## 物品栏（优先放进这里，满了才直接进锅）
@export var outline_material: Material         ## 高光描边材质（会按每个道具的缩放复制一份）
@export var outline_width := 0.015             ## 描边宽度（世界单位，各道具看起来一样粗）
@export var hover_lift := 0.05                 ## 悬停时抬起多少
@export var hover_time := 0.12
@export var click_punch := 1.12                ## 点击时物体缩放一下
@export var pick_padding := 0.03               ## 碰撞盒外扩，方便鼠标命中
@export var enabled := true                    ## 打开书本/QTE 时设 false
## 这些名字的物件不参与点选（比如装饰用的机台）
@export var exclude_names: Array[String] = ["jitai", "gaosp"]

var _items: Array[Dictionary] = []
var _hovered: Dictionary = {}


func _ready() -> void:
	var root := _resolve(container_path)
	if root == null:
		push_error("IngredientPicker：container_path 无效 (%s)" % container_path)
		return
	if outline_material == null:
		push_warning("IngredientPicker：没有设置 outline_material，悬停不会有描边")

	_auto_tag(root)
	for prop in _collect(root):
		_register(prop)


## table_item 下的所有东西都当原料用：
## 没写 metadata 的，按节点名推一个 id（fanqie→tomato、fubu→vine、applec→vinegar…）
func _auto_tag(root: Node) -> void:
	for child in root.get_children():
		if not (child is Node3D):
			continue
		if exclude_names.has(String(child.name).to_lower()):
			# 明确排除的：不是原料，也不可点
			if child.has_meta("ingredient_id"):
				child.remove_meta("ingredient_id")
			if child.has_meta("selectable"):
				child.remove_meta("selectable")
			continue
		if child.has_meta("ingredient_id"):
			continue
		# table_item 下的东西一律当原料：原来标成 selectable 也改过来
		if child.has_meta("selectable"):
			child.remove_meta("selectable")
		child.set_meta("ingredient_id", _id_from_name(String(child.name)))


func _id_from_name(raw: String) -> StringName:
	var full := raw.to_lower()
	# 去掉结尾的数字/下划线编号：fanqie2 -> fanqie、applec_3 -> applec
	var base := full
	while base.length() > 0 and base[base.length() - 1] >= "0" and base[base.length() - 1] <= "9":
		base = base.substr(0, base.length() - 1)
	while base.ends_with("_"):
		base = base.substr(0, base.length() - 1)
	# 只有别名表里有的才归并（bottle_2 要保留自己的 id）
	var alias := {
		"fanqie": "tomato",
		"fubu": "vine",
		"applec": "vinegar",
	}
	if alias.has(base):
		return StringName(alias[base])
	return StringName(full)

## 按道具的缩放复制一份描边材质，保证不同大小的原料看起来一样粗
func _make_outline(prop: Node3D) -> Material:
	var base := outline_material
	if base == null or not (base is ShaderMaterial):
		return base
	var m := (base as ShaderMaterial).duplicate() as ShaderMaterial
	var s := prop.global_transform.basis.get_scale()
	var scale_max := maxf(maxf(absf(s.x), absf(s.y)), absf(s.z))
	m.set_shader_parameter("outline_width", outline_width / maxf(scale_max, 0.001))
	return m


func _is_pickable(node: Node) -> bool:
	if not (node is Node3D):
		return false
	return node.has_meta("ingredient_id") or bool(node.get_meta("selectable", false))


func _collect(node: Node) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for child in node.get_children():
		if _is_pickable(child):
			found.append(child)
		else:
			found.append_array(_collect(child))
	return found


## 路径可以从自己算，也可以从父节点算（写 "table_item" 或 "../table_item" 都行）
func _resolve(path: NodePath) -> Node:
	if path.is_empty():
		return null
	var n := get_node_or_null(path)
	if n == null and not path.is_absolute() and get_parent() != null:
		n = get_parent().get_node_or_null(path)
	return n


func _register(prop: Node3D) -> void:
	var has_id := prop.has_meta("ingredient_id")
	var id := StringName(prop.get_meta("ingredient_id", &""))

	# 用子网格的包围盒拼出碰撞盒（道具本身通常没有碰撞体）
	var meshes: Array[MeshInstance3D] = []
	var box := AABB()
	var has_box := false
	for m in prop.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		meshes.append(mi)
		var local := prop.global_transform.affine_inverse() * mi.global_transform
		var b: AABB = local * mi.mesh.get_aabb()
		box = b if not has_box else box.merge(b)
		has_box = true

	if meshes.is_empty():
		push_warning("原料 %s 下没有网格，跳过" % prop.name)
		return
	if not has_box:
		box = AABB(Vector3(-0.2, 0.0, -0.2), Vector3(0.4, 0.4, 0.4))

	var area := Area3D.new()
	area.name = "PickArea"
	area.input_ray_pickable = true
	area.monitoring = false
	area.collision_layer = 1 << 1
	area.collision_mask = 0

	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = box.size + Vector3.ONE * pick_padding * 2.0
	shape.shape = box_shape
	shape.position = box.get_center()
	area.add_child(shape)
	prop.add_child(area)

	var outline := _make_outline(prop)
	var item := {
		"node": prop,
		"outline": outline,
		"id": id,
		"is_ingredient": has_id,
		"meshes": meshes,
		"area": area,
		"base_y": prop.position.y,
		"tween": null,
	}
	_items.append(item)

	area.mouse_entered.connect(_on_enter.bind(item))
	area.mouse_exited.connect(_on_exit.bind(item))
	area.input_event.connect(_on_input.bind(item))


func _on_enter(item: Dictionary) -> void:
	if not enabled:
		return
	if not _hovered.is_empty() and _hovered != item:
		_on_exit(_hovered)
	_hovered = item

	var prop: Node3D = item["node"]
	for mi in item["meshes"] as Array:
		(mi as MeshInstance3D).material_overlay = item["outline"]
	_lift(prop, item, item["base_y"] + hover_lift)


func _on_exit(item: Dictionary) -> void:
	if _hovered == item:
		_hovered = {}

	var prop: Node3D = item["node"]
	for mi in item["meshes"] as Array:
		(mi as MeshInstance3D).material_overlay = null
	_lift(prop, item, item["base_y"])


func _lift(prop: Node3D, item: Dictionary, target_y: float) -> void:
	var old: Tween = item.get("tween")
	if old != null and old.is_valid():
		old.kill()
	var tw := create_tween()
	tw.tween_property(prop, "position:y", target_y, hover_time) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	item["tween"] = tw


func _on_input(_camera: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape: int, item: Dictionary) -> void:
	if not enabled:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			pick(item)


## 点一下某个可选物：原料进锅，普通道具只发信号
func pick(item: Dictionary) -> bool:
	var prop: Node3D = item["node"]
	var ok := true

	if item.get("is_ingredient", false):
		var inventory := _resolve(inventory_path)
		var cauldron := _resolve(cauldron_path)
		if inventory != null and inventory.has_method("add"):
			ok = inventory.add(item["id"])
			if not ok and cauldron != null and cauldron.has_method("add_ingredient"):
				ok = cauldron.add_ingredient(item["id"])   # 物品栏满了就直接进锅
		elif cauldron != null and cauldron.has_method("add_ingredient"):
			ok = cauldron.add_ingredient(item["id"])
		else:
			push_warning("IngredientPicker：没有可用的物品栏/坩埚")
		picked.emit(item["id"], prop)
	else:
		# 普通道具（杯子、托盘…）也能收进物品栏，id 用节点名
		var inventory := _resolve(inventory_path)
		if inventory != null and inventory.has_method("add"):
			ok = inventory.add(StringName(prop.name))
		selected.emit(prop)

	var base := prop.scale
	var tw := create_tween()
	tw.tween_property(prop, "scale", base * click_punch, 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(prop, "scale", base, 0.10)

	return ok


## 按 ingredient_id 找原料（测试/调试用）
func find_item(id: StringName) -> Dictionary:
	for item in _items:
		if item["id"] == id:
			return item
	return {}


## 按节点名找可选物（商品、杯子、托盘等）
func find_by_name(node_name: String) -> Dictionary:
	for item in _items:
		if String((item["node"] as Node).name) == node_name:
			return item
	return {}


func item_count() -> int:
	return _items.size()
