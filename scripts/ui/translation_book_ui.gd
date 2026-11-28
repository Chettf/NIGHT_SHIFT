@tool
extends Control
## 翻译书 UI：
##   TranslationBookUI
##   ├─ Book          翻译书底图
##   ├─ WordSlot      左上：当前还没翻译的原料文字（客人的语言）
##   ├─ LanguageSlot  左下：语言种类（整行样例，Shift 切换）
##   ├─ QteSlot ~ QteSlot4  右上：4 个按钮位，每个只放 1 个按键图
##   └─ ResultSlot    右下：已经翻译出来的原料图片
##
## 流程：E 打开（同时禁用 A/D）→ 左上显示第 1 个原料的字 → Shift 切语言 →
##       右上随机 1~4 个按键，按顺序按完 → 右下出这个原料的图、左上换下一个原料。

signal opened()
signal closed()
signal all_translated()

const Data := preload("res://scripts/ui/t_ui_data.gd")
const Languages := preload("res://scripts/shop/languages.gd")

## 整体缩放（素材像素 → 屏幕像素）
@export var ui_scale := 7
@export var camera_rig_path: NodePath
## 只有这个视角才能打开翻译书（默认前台）
@export var front_view_name := "Front"
## 客人队列（按 E 时从这里取当前客人）
@export var customers_path: NodePath
## 这一轮 QTE 随机 1~4 个按钮
## 各格子的额外偏移（sheet 像素，正数往右下），用来微调位置
@export var word_offset := Vector2.ZERO
@export var language_offset := Vector2.ZERO
@export var result_offset := Vector2.ZERO
## 是否把书居中对齐屏幕（默认 false：完全按场景里摆的位置）
@export var center_book := false
## 原料 ↔ 素材列号（按顺序对应 icons/0..5.png）；留空用 t_ui_data 里的默认表
@export var icon_order: Array[StringName] = []
## WordSlot / LanguageSlot 里的图片整体往右挪多少像素
@export var slot_image_pad_x := 2.0
@export var qte_min_buttons := 1
@export var qte_max_buttons := 4

var is_open := false
var translated := false
var current_index := 0
var player_language := 0

var _customer: Node3D
var _rig: Node
## 编辑器里摆好的书位置（用来算整体平移量）
var _authored_book_pos := Vector2.ZERO
var _authored_slot_pos: Array = []
var _authored_ready := false
var _sequence: Array[int] = []
var _progress := 0
var _wrong_until := 0
var _wrong_slot := -1
var _next_icon_x := 0.0

@onready var _book: TextureRect = $Book
@onready var _word_slot: Control = $WordSlot
@onready var _language_slot: Control = $LanguageSlot
@onready var _qte_slots: Array[Control] = [$QteSlot, $QteSlot2, $QteSlot3, $QteSlot4]
@onready var _result_slot: Control = $ResultSlot


func _ready() -> void:
	visible = Engine.is_editor_hint()
	Data.columns_override = icon_order
	_register_actions()
	_layout()
	_rig = _resolve(camera_rig_path)


func _unhandled_input(event: InputEvent) -> void:
	if is_open:
		if handle_key(event):
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"translate"):
		var customer := _current_customer()
		if customer != null:
			open_for(customer, player_language)
			get_viewport().set_input_as_handled()


var _was_front := true


func _process(_delta: float) -> void:
	if not is_open:
		return
	# 非前台视角：书还在，但不显示原料文字和 QTE 按钮
	var front := in_front_view()
	if front != _was_front:
		_was_front = front
		_apply_view_visibility()
		if front:
			_refresh_word()
			_refresh_qte_state()


## 前台才显示 WordSlot 和 4 个 QTE 按钮
func _apply_view_visibility() -> void:
	var front := in_front_view()
	if _word_slot != null:
		_word_slot.visible = front
	for slot in _qte_slots:
		slot.visible = front
	if not front:
		_sequence.clear()
		_progress = 0
		_clear_qte()


## 当前是不是前台视角
func in_front_view() -> bool:
	var rig := _resolve(camera_rig_path)
	if rig == null:
		return true
	if not rig.has_method("current_view_name"):
		return true
	return String(rig.current_view_name()) == front_view_name


# ---------------------------------------------------------------- 开关

func open_for(customer: Node3D, language: int) -> void:
	# 同一位客人再打开：保留已经翻译好的状态，不用再打一遍 QTE
	var same_customer := _customer == customer
	if not same_customer:
		translated = false
		current_index = 0
		_clear(_result_slot)
		_clear_qte()
		_next_icon_x = 0.0

	_customer = customer
	player_language = language
	is_open = true
	visible = true
	if _rig != null:
		_rig.input_enabled = false

	_refresh_word()
	_refresh_language()
	_was_front = in_front_view()
	_apply_view_visibility()

	if same_customer and translated:
		_clear_qte()          # 已经翻完了：不再给 QTE
	else:
		_refresh_qte_state()
	opened.emit()


func close_book() -> void:
	is_open = false
	visible = false
	_sequence.clear()
	_clear_qte()
	if _rig != null:
		_rig.input_enabled = true
	closed.emit()


func cycle_language() -> void:
	player_language = (player_language + 1) % Languages.lang_count()
	_refresh_language()
	_refresh_qte_state()


func handle_key(event: InputEvent) -> bool:
	if not is_open:
		return false
	if event.is_action_pressed(&"translate"):
		close_book()
		return true
	if event.is_action_pressed(&"language_next"):
		cycle_language()
		return true
	if not (event is InputEventKey):
		return false
	# 只认"按下"，不认松开和长按重复（否则会要求一直按着）
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return false
	var index := -1
	match key_event.physical_keycode:
		KEY_Z: index = 0
		KEY_X: index = 1
		KEY_C: index = 2
		KEY_V: index = 3
	if index < 0:
		return false
	_press_button(index)
	return true


# ---------------------------------------------------------------- QTE

func _start_qte() -> void:
	_sequence.clear()
	_progress = 0
	if _customer == null or current_index >= _customer.order.size():
		_clear_qte()
		return
	var count := randi_range(qte_min_buttons, mini(qte_max_buttons, _qte_slots.size()))
	var pool := [0, 1, 2, 3]
	pool.shuffle()
	for i in count:
		_sequence.append(pool[i])
	_refresh_qte()


func _press_button(index: int) -> void:
	if _sequence.is_empty() or translated:
		return
	if index != _sequence[_progress]:
		# 按错：按钮红闪，整段 QTE 从头再来
		_wrong_slot = index
		_wrong_until = Time.get_ticks_msec() + 350
		var audio := get_tree().get_first_node_in_group("audio")
		if audio != null and audio.has_method("play_error"):
			audio.play_error()
		_progress = 0
		_refresh_qte(true)
		return
	_progress += 1
	if _progress >= _sequence.size():
		_advance_ingredient()
	else:
		_refresh_qte()


## 一次 QTE 只翻一个原料：显示它的图，然后换下一个原料继续 QTE
func _advance_ingredient() -> void:
	if _customer == null:
		return
	_add_result_icon(_customer.order[current_index])
	current_index += 1
	_sequence.clear()
	_progress = 0
	_clear_qte()

	if current_index >= _customer.order.size():
		translated = true
		_clear(_word_slot)
		all_translated.emit()
		return

	_refresh_word()
	_refresh_qte_state()

## 语言对上才开 QTE；对不上清空按钮
func _refresh_qte_state() -> void:
	if not in_front_view():
		_sequence.clear()
		_progress = 0
		_clear_qte()
		return
	if _customer != null and player_language == int(_customer.language):
		_start_qte()
	else:
		_sequence.clear()
		_progress = 0
		_clear_qte()


func _matched() -> bool:
	return _customer != null and player_language == int(_customer.language)


# ---------------------------------------------------------------- 四个格子

func _refresh_word() -> void:
	_clear(_word_slot)
	if _customer == null or current_index >= _customer.order.size():
		return
	var tex := Data.word(_customer.order[current_index], int(_customer.language))
	_align_left_mid(_word_slot, tex)


func _refresh_language() -> void:
	_clear(_language_slot)
	_align_left_mid(_language_slot, Data.language_sample(player_language))


## 右上：每个 QteSlot 只放一个按键，没用到的那几个清空
func _refresh_qte(wrong := false) -> void:
	_clear_qte()
	for i in _qte_slots.size():
		if i >= _sequence.size():
			continue
		var slot: Control = _qte_slots[i]
		var tex := Data.letter(_sequence[i])
		if tex == null:
			continue
		var rect := TextureRect.new()
		rect.texture = tex
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.size = tex.get_size() * _letter_scale()
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rect.position = (slot.size - rect.size) * 0.5
		if i < _progress:
			rect.modulate = Color(1, 1, 1, 0.25)
		elif i == _progress and not wrong:
			rect.modulate = Color(1, 1, 1)
		else:
			rect.modulate = Color(1, 1, 1, 0.7)
		slot.add_child(rect)

		# 字母本身是深色的，光调 modulate 不会变红，所以叠一层红色半透明块
		if wrong and i == _wrong_slot:
			var flash := ColorRect.new()
			flash.color = Color(1.0, 0.15, 0.15, 0.7)
			flash.size = slot.size
			flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(flash)


func _letter_scale() -> float:
	return maxf(1.0, round(ui_scale * 0.9))


func _clear_qte() -> void:
	for slot in _qte_slots:
		_clear(slot)


func _add_result_icon(id: StringName) -> void:
	var tex := Data.icon(id)
	if tex == null:
		return
	var count := _result_slot.get_child_count()
	var total := maxf(float(_customer.order.size()), 1.0)
	# 让图按格子大小缩放到合适
	var cell_w := _result_slot.size.x / total - 8.0
	var cell_h := _result_slot.size.y - 8.0
	var scale := maxf(1.0, floor(minf(cell_w / maxf(float(tex.get_width()), 1.0),
		cell_h / maxf(float(tex.get_height()), 1.0))))
	var rect := TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.size = tex.get_size() * scale
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var gap := 8.0
	rect.position = Vector2(_next_icon_x + gap * 0.5, (_result_slot.size.y - rect.size.y) * 0.5)
	_next_icon_x += rect.size.x + gap
	_result_slot.add_child(rect)


# ---------------------------------------------------------------- 布局 / 工具

func _layout() -> void:
	if _book == null:
		return
	anchor_right = 1.0
	anchor_bottom = 1.0
	set_offsets_preset(Control.PRESET_FULL_RECT)

	var book_tex := Data.book()
	if book_tex == null:
		return
	var book_size := Vector2(book_tex.get_size()) * ui_scale
	_book.texture = book_tex
	_book.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_book.size = book_size

	if center_book:
		# 把整个 TranslationBookUI 平移，让书落在屏幕中央；
		# 子节点保持你在场景里摆的相对位置，平移一次后 delta 变 0，不会累积
		var want := (get_viewport_rect().size - book_size) * 0.5
		var delta := want - _book.global_position + global_position
		position += delta


## 把图放进格子：图片的**左边界中点**对准格子的左边界中点
func _align_left_mid(slot: Control, tex: Texture2D, scale: float = 0.0) -> void:
	if tex == null:
		return
	var s := scale
	if s <= 0.0:
		s = ui_scale
	var rect := TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.size = tex.get_size() * s
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# 格子左边界中点 = (0, h/2)；图片左边界中点 = (0, img.h/2)
	rect.position = Vector2(slot_image_pad_x, (slot.size.y - rect.size.y) * 0.5)
	slot.add_child(rect)

func _center_scaled(slot: Control, tex: Texture2D, scale: float) -> void:
	if tex == null:
		return
	var rect := TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.size = tex.get_size() * scale
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.position = ((slot.size - rect.size) * 0.5).max(Vector2.ZERO)
	slot.add_child(rect)




func _clear(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()


func _current_customer() -> Node3D:
	var queue := _resolve(customers_path)
	if queue == null or not queue.has_method("has_customer") or not queue.has_customer():
		return null
	return queue.current as Node3D


func _resolve(path: NodePath) -> Node:
	if path.is_empty():
		return null
	var node := get_node_or_null(path)
	if node == null and not path.is_absolute() and get_parent() != null:
		node = get_parent().get_node_or_null(path)
	return node


func _register_actions() -> void:
	_ensure_action(&"translate", KEY_E)
	_ensure_action(&"language_next", KEY_SHIFT)


func _ensure_action(action: StringName, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	if InputMap.action_get_events(action).is_empty():
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)
