extends Control
## 物品栏：4 个普通格子（放原料 / 杯子 / 托盘）+ 1 个金框格子（放做好的饮品）。
## 每格用一个独立的 SubViewport 渲染真 3D 模型并缓慢自转。
## 格子边框用 res://assetes/ui_.png 里的像素图。

signal changed(items: Array)
signal slot_clicked(index: int)
signal drink_clicked()
signal drink_changed()

const UISkin := preload("res://scripts/ui/ui_skin.gd")
const ItemModels := preload("res://scripts/shop/item_models.gd")
const DrinkScript := preload("res://scripts/shop/drink.gd")

@export var slot_count := 4
@export var pixel_scale := 5         ## 格子像素图放大倍数（5 → 95px/格）
@export var slot_size := 95
@export var gap := 8
@export var gold_gap := 16
@export var spin_speed := 35.0
@export var icon_margin := 1.15

var items: Array[StringName] = []
## 金框格子里那杯饮品是用什么做的（交付给客人时用来判定）
var drink_items: Array[StringName] = []
var drink_quality := 0.0

var _slots: Array[Dictionary] = []
var _drink_slot: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_size = UISkin.R_SLOT.size.x * pixel_scale
	for i in slot_count:
		_slots.append(_make_slot(i))
	_drink_slot = _make_drink_slot()
	_refresh()


func _process(delta: float) -> void:
	var step := deg_to_rad(spin_speed) * delta
	for slot in _all_slots():
		if slot.is_empty() or not slot.has("spin"):
			continue
		var spin: Node3D = slot["spin"]
		if spin.get_child_count() > 0:
			spin.rotate_y(step)


# ---------------------------------------------------------------- 数据接口

func add(id: StringName) -> bool:
	if items.size() >= slot_count:
		return false
	items.append(id)
	_play_sfx("play_pick")
	_refresh()
	changed.emit(items.duplicate())
	return true


func remove_at(index: int) -> void:
	if index < 0 or index >= items.size():
		return
	items.remove_at(index)
	_refresh()
	changed.emit(items.duplicate())


func clear() -> void:
	if items.is_empty():
		return
	items.clear()
	_refresh()
	changed.emit(items.duplicate())


func take_all() -> Array:
	var out: Array = items.duplicate()
	items.clear()
	_refresh()
	changed.emit(items.duplicate())
	return out


## 播放名字叫 method 的音效（找不到音频节点就静默）
func _play_sfx(method: String) -> void:
	var audio := get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method(method):
		audio.call(method)


func count() -> int:
	return items.size()


func is_full() -> bool:
	return items.size() >= slot_count


func contains(id: StringName) -> bool:
	return items.has(id)


## 把做好的饮品放进金框格子
func set_drink(ingredients: Array, quality: float) -> void:
	_clear_slot_models(_drink_slot)
	drink_items.clear()
	for id in ingredients:
		drink_items.append(StringName(id))
	drink_quality = quality
	if ingredients.is_empty():
		return
	var drink = DrinkScript.create(ingredients, quality)
	var holder := _make_holder()
	holder.add_child(drink)
	_place_into(_drink_slot, holder)


func clear_drink() -> void:
	_clear_slot_models(_drink_slot)
	drink_items.clear()
	drink_quality = 0.0


## 金框里有没有做好的饮品
func has_drink() -> bool:
	return not drink_items.is_empty()


## 把饮品交出去（清空金框并返回用到的原料）
func take_drink() -> Array:
	var out: Array = drink_items.duplicate()
	clear_drink()
	drink_changed.emit()
	return out


# ---------------------------------------------------------------- 建格子

func _all_slots() -> Array[Dictionary]:
	var out: Array[Dictionary] = _slots.duplicate()
	if not _drink_slot.is_empty():
		out.append(_drink_slot)
	return out


func _make_slot(index: int) -> Dictionary:
	var size := float(slot_size)
	var button := Button.new()
	button.name = "Slot%d" % index
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = "Click to put it back"
	button.anchor_left = 1.0
	button.anchor_top = 1.0
	button.anchor_right = 1.0
	button.anchor_bottom = 1.0

	var gold_w := float(UISkin.R_GOLD.size.x * pixel_scale)
	var right_gap := 18.0 + gold_w + gold_gap
	var x := -right_gap - float((slot_count - index) * (size + gap))
	button.offset_left = x
	button.offset_right = x + size
	button.offset_top = -(size + 18.0)
	button.offset_bottom = -18.0
	button.pressed.connect(_on_slot_pressed.bind(index))
	button.gui_input.connect(_on_slot_gui_input.bind(index))
	_set_flat(button)
	add_child(button)

	var frame := UISkin.make_rect(UISkin.R_SLOT, pixel_scale)
	frame.size = Vector2(size, size)
	button.add_child(frame)

	return _make_view(button, Vector2(2, 2) * pixel_scale)   # 让模型待在边框内


func _make_drink_slot() -> Dictionary:
	var frame_size := Vector2(UISkin.R_GOLD.size.x * pixel_scale, UISkin.R_GOLD.size.y * pixel_scale)
	var button := Button.new()
	button.name = "DrinkSlot"
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = "Finished drink"
	button.anchor_left = 1.0
	button.anchor_top = 1.0
	button.anchor_right = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = -18.0 - frame_size.x
	button.offset_right = -18.0
	button.offset_top = -18.0 - frame_size.y
	button.offset_bottom = -18.0
	button.pressed.connect(func() -> void: drink_clicked.emit())
	_set_flat(button)
	add_child(button)

	var frame := UISkin.make_rect(UISkin.R_GOLD, pixel_scale)
	frame.size = frame_size
	button.add_child(frame)

	return _make_view(button, Vector2(2.6, 2.6) * pixel_scale)


func _set_flat(button: Button) -> void:
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _make_view(button: Button, inset: Vector2) -> Dictionary:
	var container := SubViewportContainer.new()
	container.name = "View"
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.anchor_left = 0.0
	container.anchor_top = 0.0
	container.anchor_right = 1.0
	container.anchor_bottom = 1.0
	container.offset_left = inset.x
	container.offset_top = inset.y
	container.offset_right = -inset.x
	container.offset_bottom = -inset.y
	button.add_child(container)

	var viewport := SubViewport.new()
	viewport.size = Vector2i(96, 96)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 1.15
	var world := World3D.new()
	world.environment = env
	viewport.world_3d = world

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	# 略俯视：扁平模型（布、托盘）正对着看只会看到薄边
	camera.position = Vector3(0.0, 0.95, 2.05)
	camera.rotation_degrees = Vector3(-25.0, 0.0, 0.0)
	camera.size = 1.0
	viewport.add_child(camera)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-38, -42, 0)
	light.light_energy = 1.35
	viewport.add_child(light)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15, 150, 0)
	fill.light_energy = 0.8
	viewport.add_child(fill)

	var spin := Node3D.new()
	viewport.add_child(spin)

	return {"button": button, "viewport": viewport, "camera": camera, "spin": spin}


# ---------------------------------------------------------------- 填模型

func _refresh() -> void:
	for index in _slots.size():
		var slot: Dictionary = _slots[index]
		_clear_slot_models(slot)
		var empty := index >= items.size()
		slot["button"].modulate = Color(1, 1, 1, 0.55) if empty else Color(1, 1, 1, 1)
		if empty:
			continue
		var holder := _make_holder()
		holder.add_child(ItemModels.make_model(items[index]))
		_place_into(slot, holder)


func _make_holder() -> Node3D:
	var holder := Node3D.new()
	holder.rotation.y = deg_to_rad(-28.0)
	return holder


func _place_into(slot: Dictionary, holder: Node3D) -> void:
	var spin: Node3D = slot["spin"]
	spin.add_child(holder)
	var box := ItemModels.aabb_of(holder)
	# 模型根节点可能自带 y 偏移，这里整体平移（不是直接赋 -center）
	holder.position -= box.get_center()
	var camera: Camera3D = slot["camera"]
	camera.size = maxf(box.size.length(), 0.06) * icon_margin


func _clear_slot_models(slot: Dictionary) -> void:
	if slot.is_empty() or not slot.has("spin"):
		return
	var spin: Node3D = slot["spin"]
	for child in spin.get_children():
		child.queue_free()


## 右键：直接丢掉这一格的东西（不触发左键的"放回去"逻辑）
func _on_slot_gui_input(event: InputEvent, index: int) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index != MOUSE_BUTTON_RIGHT or not mb.pressed:
		return
	if index < items.size():
		remove_at(index)
	if index < _slots.size():
		(_slots[index]["button"] as Control).accept_event()


func _on_slot_pressed(index: int) -> void:
	if index >= items.size():
		return
	slot_clicked.emit(index)
	remove_at(index)
