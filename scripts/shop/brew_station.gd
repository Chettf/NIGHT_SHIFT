extends Control
## 坩埚火候小游戏（只在大锅视角显示），玩法参考星露谷钓鱼：
##   · 黄色游标 = 玩家控制（按住空格往右冲，松开往左拉）
##   · 绿色游标 = 目标区域，会自己在槽里来回游走
##   · 黄色压在绿色区域里 → 进度上涨；离开 → 进度慢慢回落
## 进度满 → 出餐；长时间完全没进展 → 糊锅。

signal brewed(drink: Node3D, quality: float)
signal burnt()

const UISkin := preload("res://scripts/ui/ui_skin.gd")
const DrinkScript := preload("res://scripts/shop/drink.gd")

@export var camera_rig_path: NodePath
@export var inventory_path: NodePath
@export var cauldron_path: NodePath
@export var serve_pad_path: NodePath
@export var drink_parent_path: NodePath
@export var hud_path: NodePath

@export var accelerate := 4.6          ## 游标加速度（槽长/秒²）
@export var max_speed := 1.25           ## 游标最大速度（槽长/秒）
@export var drag := 7.5                ## 阻尼：越大越跟手，越不会冲过头
@export var zone_half := 0.10         ## 目标区半宽（占槽长的比例）
@export var inside_rate := 0.45        ## 在区域内每秒涨多少进度
@export var decay_rate := 0.16         ## 离开区域每秒掉多少
## 绿色目标区：窜一下、停一下（数值都缩小 = 更慢）
@export var green_min_speed := 0.22    ## 一次移动的最慢速度（槽长/秒）
@export var green_max_speed := 0.55    ## 一次移动的最快速度
@export var green_pause_min := 0.10    ## 停下来停多久
@export var green_pause_max := 0.35
@export var timeout := 24.0            ## 一直没进展多久算糊锅

var brewing := false
var active := false
var progress := 0.0
var quality := 0.0
var elapsed := 0.0
var inside_time := 0.0
var yellow := 0.5
var yellow_speed := 0.0
var green := 0.5

var _green_target := 0.5
var _green_speed := 0.1
var _green_state := 1                  ## 0=移动中 1=停顿
var _green_timer := 0.6
var _used: Array = []

var _bar: Control
var _track: Control
var _fill: ColorRect
var _cursor_g: TextureRect
var _cursor_y: TextureRect
var _hint: Label

var _rig: Node
var _inventory: Node
var _cauldron: Node
var _serve_pad: Node
var _hud: Node
var _current_drink: Node3D

const BAR_SCALE := 6
const BAR_SIZE := Vector2(125 * BAR_SCALE, 8 * BAR_SCALE)   # 750 x 48
const INNER_PAD := 6.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_register_actions()
	_rig = _resolve(camera_rig_path)
	_inventory = _resolve(inventory_path)
	_cauldron = _resolve(cauldron_path)
	_serve_pad = _resolve(serve_pad_path)
	_hud = _resolve(hud_path)
	if _rig != null and _rig.has_signal("view_changed"):
		_rig.view_changed.connect(_on_view_changed)
	_build_ui()
	_update_visibility()


## 随机挑一个新目标点（避免离当前位置太近，不然看起来"没动"）
func _pick_green_target() -> float:
	var target := randf_range(0.12, 0.88)
	var guard := 0
	while absf(target - green) < 0.18 and guard < 8:
		target = randf_range(0.12, 0.88)
		guard += 1
	return target


## 外部/测试驱动：推进一帧火候逻辑
func step(delta: float, heating: bool) -> void:
	if not brewing:
		return
	elapsed += delta

	# 黄色游标：按住往右加速，松开往左
	yellow_speed += (1.0 if heating else -1.0) * accelerate * delta
	yellow_speed *= exp(-drag * delta)   # 阻尼：松手自然减速
	yellow_speed = clampf(yellow_speed, -max_speed, max_speed)
	yellow += yellow_speed * delta
	if yellow <= 0.0 or yellow >= 1.0:
		yellow = clampf(yellow, 0.0, 1.0)
		yellow_speed = -yellow_speed * 0.35

	# 绿色目标区：像鱼一样「窜一下、停一下」，速度和停顿都随机
	_green_timer -= delta
	if _green_state == 0:
		var diff := _green_target - green
		if absf(diff) <= 0.012:
			_green_state = 1
			_green_timer = randf_range(green_pause_min, green_pause_max)
		else:
			green += signf(diff) * _green_speed * delta
	else:
		if _green_timer <= 0.0:
			_green_target = _pick_green_target()
			_green_speed = randf_range(green_min_speed, green_max_speed)
			_green_state = 0
	green = clampf(green, 0.06, 0.94)

	if absf(yellow - green) <= zone_half:
		progress = minf(progress + inside_rate * delta, 1.0)
		inside_time += delta
	else:
		progress = maxf(progress - decay_rate * delta, 0.0)

	if progress >= 1.0:
		_finish()
	elif elapsed >= timeout and progress <= 0.02:
		_fail()


func _process(delta: float) -> void:
	if not active:
		return
	if brewing:
		step(delta, Input.is_action_pressed(&"brew_heat"))
	_draw_state()


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event.is_action_pressed(&"brew_heat") and not brewing:
		_start_brew()


func _on_view_changed(_index: int, view_name: String) -> void:
	active = view_name == "Cauldron"
	_update_visibility()


# ---------------------------------------------------------------- 流程

func _start_brew() -> void:
	if _inventory == null or _cauldron == null:
		return
	if _inventory.count() == 0:
		_hint.text = "Put ingredients on the tray first"
		return

	_used = _inventory.take_all()
	for id in _used:
		_cauldron.add_ingredient(id)

	brewing = true
	progress = 0.0
	elapsed = 0.0
	inside_time = 0.0
	yellow = 0.5
	yellow_speed = 0.0
	green = 0.35
	_green_target = 0.62
	_green_speed = 0.10
	_green_state = 1
	_green_timer = 0.7
	_hint.text = "Hold SPACE · keep the yellow on the green"
	if _rig != null:
		_rig.input_enabled = false   # 烹饪中不能切视角
	_set_gauge_visible(true)


func _finish() -> void:
	brewing = false
	quality = clampf(inside_time / maxf(elapsed, 0.01), 0.15, 1.0)
	var used: Array = _used.duplicate()
	_used = []
	if _cauldron != null:
		_cauldron.clear()
	_serve(used, quality)
	if _rig != null:
		_rig.input_enabled = true
	_set_gauge_visible(false)
	progress = 0.0
	_draw_state()


func _fail() -> void:
	brewing = false
	quality = 0.0
	_used = []
	if _cauldron != null:
		_cauldron.clear()
	progress = 0.0
	_hint.text = "BURNT — ingredients lost. Try again."
	if _rig != null:
		_rig.input_enabled = true
	_set_gauge_visible(false)
	burnt.emit()
	_draw_state()


func _serve(used: Array, brew_quality: float) -> void:
	# 不在桌上摆 3D 饮品了，只放进右下角的金框格子
	var preview: Node3D = DrinkScript.create(used, brew_quality)
	var summary: String = preview.summary()
	preview.free()

	if _inventory != null and _inventory.has_method("set_drink"):
		_inventory.set_drink(used, brew_quality)
	_hint.text = "SERVED · %s" % summary
	brewed.emit(null, brew_quality)


func _clear_drink() -> void:
	if _current_drink != null and is_instance_valid(_current_drink):
		_current_drink.queue_free()
	_current_drink = null


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	_bar = Control.new()
	_bar.name = "Bar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 底部居中（竖直位置在物品栏上方一点，避免重叠）
	_bar.anchor_left = 0.5
	_bar.anchor_top = 1.0
	_bar.anchor_right = 0.5
	_bar.anchor_bottom = 1.0
	_bar.offset_left = -BAR_SIZE.x * 0.5
	_bar.offset_right = BAR_SIZE.x * 0.5
	_bar.offset_top = -(BAR_SIZE.y + 118.0)
	_bar.offset_bottom = -118.0
	add_child(_bar)

	_track = UISkin.make_rect(UISkin.R_BAR, BAR_SCALE)
	(_track as Control).size = BAR_SIZE
	_bar.add_child(_track)

	_fill = ColorRect.new()
	_fill.color = Color(1.0, 0.95, 0.75, 0.28)
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.position = Vector2(INNER_PAD, INNER_PAD)
	_fill.size = Vector2(0, BAR_SIZE.y - INNER_PAD * 2.0)
	_bar.add_child(_fill)

	# 绿色目标区（横向拉宽成"区域"）
	_cursor_g = UISkin.make_rect(UISkin.R_CURSOR_G, BAR_SCALE)
	_cursor_g.size = Vector2(UISkin.R_CURSOR_G.size.x * BAR_SCALE,
		UISkin.R_CURSOR_G.size.y * BAR_SCALE)
	_cursor_g.position = Vector2(0, (BAR_SIZE.y - _cursor_g.size.y) * 0.5)
	_bar.add_child(_cursor_g)

	# 黄色游标
	_cursor_y = UISkin.make_rect(UISkin.R_CURSOR_Y, BAR_SCALE)
	_cursor_y.size = Vector2(UISkin.R_CURSOR_Y.size.x * BAR_SCALE,
		UISkin.R_CURSOR_Y.size.y * BAR_SCALE)
	_cursor_y.position = Vector2(0, (BAR_SIZE.y - _cursor_y.size.y) * 0.5)
	_bar.add_child(_cursor_y)

	_hint = UISkin.make_label("Add ingredients, then hold SPACE", 18)
	_hint.position = Vector2(0, -34)
	_hint.size = Vector2(BAR_SIZE.x, 30)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar.add_child(_hint)

	_set_gauge_visible(false)
	_draw_state()


func _update_visibility() -> void:
	if _bar != null:
		_bar.visible = active
	_set_gauge_visible(brewing)


## 进度槽 / 填充 / 游标：只在烹饪中出现
func _set_gauge_visible(value: bool) -> void:
	for node in [_track, _fill, _cursor_g, _cursor_y]:
		if node != null:
			(node as CanvasItem).visible = value


func _draw_state() -> void:
	if _bar == null:
		return
	var inner := BAR_SIZE.x - INNER_PAD * 2.0
	_fill.size = Vector2(inner * clampf(progress, 0.0, 1.0), BAR_SIZE.y - INNER_PAD * 2.0)

	var zone_w := inner * zone_half * 2.0
	_cursor_g.size.x = zone_w
	_cursor_g.position.x = clampf(INNER_PAD + inner * green - zone_w * 0.5,
		INNER_PAD * 0.5, BAR_SIZE.x - INNER_PAD * 0.5 - zone_w)

	var cx := INNER_PAD + inner * yellow - _cursor_y.size.x * 0.5
	_cursor_y.position.x = clampf(cx,
		INNER_PAD * 0.5, BAR_SIZE.x - INNER_PAD * 0.5 - _cursor_y.size.x)

	if brewing:
		var pct := int(round(progress * 100.0))
		var inside := absf(yellow - green) <= zone_half
		_hint.text = "Keep the yellow on the green  ·  %d%%%s" % [pct, "" if inside else "  (off)"]


# ---------------------------------------------------------------- 杂项

func _resolve(path: NodePath) -> Node:
	if path.is_empty():
		return null
	var node := get_node_or_null(path)
	if node == null and not path.is_absolute() and get_parent() != null:
		node = get_parent().get_node_or_null(path)
	return node


func _register_actions() -> void:
	if not InputMap.has_action(&"brew_heat"):
		InputMap.add_action(&"brew_heat")
	if InputMap.action_get_events(&"brew_heat").is_empty():
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_SPACE
		InputMap.action_add_event(&"brew_heat", ev)
