extends Node
## 交付：**点击 NPC** 把金框里做好的饮品交给他；鼠标移到 NPC 身上会高亮。
##
## 命中判定用**屏幕投影**而不是物理射线：把 NPC 的胸口点投影到屏幕，
## 鼠标到它的距离小于 hover_radius 就算选中（视线固定，这样最稳）。

signal served(ok: bool, coins: int, message: String)

@export var inventory_path: NodePath
@export var customers_path: NodePath
@export var hud_path: NodePath
## 鼠标离 NPC 胸口多少像素内算悬停/点击
@export var hover_radius := 150.0

var _inventory: Node
var _customers: Node
var _hud: Node
var _hovered: Node3D


func _ready() -> void:
	_inventory = _resolve(inventory_path)
	_customers = _resolve(customers_path)
	_hud = _resolve(hud_path)


func _process(_delta: float) -> void:
	var customer := _current_customer()
	if customer == null:
		_clear_hover()
		return
	if _mouse_on(customer):
		if _hovered != customer:
			_clear_hover()
			_hovered = customer
			if customer.has_method("set_highlight"):
				customer.set_highlight(true)
	else:
		_clear_hover()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index != MOUSE_BUTTON_LEFT or not mb.pressed:
		return
	var customer := _current_customer()
	if customer == null or not _mouse_on(customer):
		return
	_serve(customer)
	get_viewport().set_input_as_handled()


## 鼠标是否落在 NPC 身上（屏幕投影 + 半径）
func _mouse_on(customer: Node3D) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(customer):
		return false
	var h: float = float(customer.get("height")) if customer.get("height") != null else 1.5
	var world := customer.global_position + Vector3(0.0, h * 0.55, 0.0)
	if camera.is_position_behind(world):
		return false
	var screen := camera.unproject_position(world)
	var mouse := get_viewport().get_mouse_position()
	return mouse.distance_to(screen) <= hover_radius


func _serve(customer: Node3D) -> void:
	if _inventory == null:
		return
	if not _inventory.has_drink():
		return

	var ingredients: Array = _inventory.take_drink()
	var result: Dictionary = await _customers.serve(ingredients)
	var ok: bool = bool(result.get("ok", false))
	var coins: int = int(result.get("coins", 0))
	if ok and _hud != null and _hud.has_method("add_coins"):
		_hud.add_coins(coins)
	if ok:
		_play_sfx("play_coin")

	served.emit(ok, coins, String(result.get("message", "")))


func _play_sfx(method: String) -> void:
	var audio := get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method(method):
		audio.call(method)


func _clear_hover() -> void:
	if _hovered != null and is_instance_valid(_hovered) and _hovered.has_method("set_highlight"):
		_hovered.set_highlight(false)
	_hovered = null


func _current_customer() -> Node3D:
	if _customers == null or not _customers.has_method("has_customer") or not _customers.has_customer():
		return null
	return _customers.current as Node3D


func _resolve(path: NodePath) -> Node:
	if path.is_empty():
		return null
	var node := get_node_or_null(path)
	if node == null and not path.is_absolute() and get_parent() != null:
		node = get_parent().get_node_or_null(path)
	return node
