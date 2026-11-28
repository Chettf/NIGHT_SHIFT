extends Node3D
## 固定视角切换器：A / D 循环，或点击 UI 按钮直接跳到某个视角。
##
## 每个视角 = Views 下的一个 Node3D（位置 = 相机位置），
## 它下面挂一个 Focus 子节点（位置 = 相机看向的点），可选 metadata "fov"。
## 视角按 Views 的子节点顺序编号（1/2/3/4 键也能直达）。

signal view_changed(index: int, view_name: String)

@export var input_enabled := true
@export var camera_path: NodePath
@export var views_path: NodePath
## 可选：放若干个 Button 的容器，按顺序对应各个视角（按钮文字会按视角名自动设置）
@export var ui_bar_path: NodePath
@export var ui_hint_path: NodePath
@export var start_index := 0
## true = 点一下直接到位；false = 用 blend_time 平滑过渡
@export var instant := true
@export var blend_time := 0.18
@export var default_fov := 68.0
## 视角固定顺序：与场景里节点顺序无关，编辑器重排也不会乱
@export var view_order: PackedStringArray = PackedStringArray(["Front", "Shelf", "Back", "Cauldron"])
## 是否显示左上角的视角按钮（默认隐藏，按 V 切换）
@export var show_view_buttons := false

var index := 0

var _camera: Camera3D
var _views: Array[Node3D] = []
var _buttons: Array[Button] = []
var _tween: Tween


func _ready() -> void:
	_register_actions()
	_camera = get_node_or_null(camera_path) as Camera3D
	if _camera == null:
		push_error("CameraRig：camera_path 无效 (%s)" % camera_path)

	var views_root := get_node_or_null(views_path)
	if views_root != null:
		for child in views_root.get_children():
			if child is Node3D:
				_views.append(child)
	_sort_views()

	_bind_buttons()
	set_view_ui_visible(show_view_buttons)

	if _views.is_empty():
		push_warning("CameraRig：Views 下没有任何视角节点")
		return
	go_to(start_index, true)


## 按 view_order 排序，场景里节点顺序变了也不影响编号
func _sort_views() -> void:
	if _views.is_empty():
		return
	var ordered: Array[Node3D] = []
	for name in view_order:
		for view in _views:
			if String(view.name) == name and not ordered.has(view):
				ordered.append(view)
	for view in _views:
		if not ordered.has(view):
			ordered.append(view)
	_views = ordered


## 左上角的视角按钮 / 提示是否显示（V 键切换）
func set_view_ui_visible(value: bool) -> void:
	show_view_buttons = value
	var bar := get_node_or_null(ui_bar_path)
	if bar != null:
		(bar as CanvasItem).visible = value
	var hint := get_node_or_null(ui_hint_path)
	if hint != null:
		(hint as CanvasItem).visible = value


## 切到第 i 个视角（自动首尾循环）
func go_to(i: int, force_instant := true) -> void:
	if _camera == null or _views.is_empty():
		return

	i = wrapi(i, 0, _views.size())
	index = i
	var view := _views[i]
	var focus := view.get_node_or_null("Focus") as Node3D

	var pos := view.global_position
	var target := focus.global_position if focus != null else pos - view.global_basis.z
	var dir := target - pos
	if dir.length_squared() < 0.000001:
		dir = -view.global_basis.z
	var xf := Transform3D(Basis.looking_at(dir, Vector3.UP), pos)
	var fov := float(view.get_meta("fov", default_fov))

	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null

	if instant or force_instant:
		_camera.global_transform = xf
		_camera.fov = fov
	else:
		_tween = create_tween().set_parallel(true)
		_tween.tween_property(_camera, "global_transform", xf, blend_time) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_tween.tween_property(_camera, "fov", fov, blend_time)

	_update_buttons()
	view_changed.emit(index, String(view.name))


func next_view() -> void:
	go_to(index + 1)


func prev_view() -> void:
	go_to(index - 1)


func view_count() -> int:
	return _views.size()


func current_view_name() -> String:
	if index < 0 or index >= _views.size():
		return ""
	return String(_views[index].name)


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or _views.is_empty():
		return

	if event.is_action_pressed("camera_next"):
		next_view()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("camera_prev"):
		prev_view()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"camera_ui_toggle"):
		set_view_ui_visible(not show_view_buttons)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var n := (event as InputEventKey).keycode - KEY_1
		if n >= 0 and n < mini(_views.size(), 9):
			go_to(n)
			get_viewport().set_input_as_handled()


func _bind_buttons() -> void:
	var bar := get_node_or_null(ui_bar_path)
	if bar == null:
		return
	for child in bar.get_children():
		if child is Button:
			_buttons.append(child)

	for i in _buttons.size():
		var btn := _buttons[i]
		btn.focus_mode = Control.FOCUS_NONE
		if i < _views.size():
			btn.text = String(_views[i].name).to_upper()
			btn.pressed.connect(go_to.bind(i))


func _update_buttons() -> void:
	for i in _buttons.size():
		var active := i == index
		_buttons[i].modulate = Color(1.0, 0.86, 0.55) if active else Color(0.78, 0.80, 0.85, 0.85)


## 没在项目设置里定义就临时注册，方便直接跑
func _register_actions() -> void:
	_ensure_key_action(&"camera_prev", KEY_A)
	_ensure_key_action(&"camera_next", KEY_D)
	_ensure_key_action(&"camera_ui_toggle", KEY_V)


func _ensure_key_action(action: StringName, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	if InputMap.action_get_events(action).is_empty():
		var ev := InputEventKey.new()
		ev.physical_keycode = keycode
		InputMap.action_add_event(action, ev)
