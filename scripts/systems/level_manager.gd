extends Node
## 关卡（天数）系统
##
##   第 1 关 = 第 1 天：教学关，1 位客人 + 英文操作提示
##   第 2 关 = 第 2 天：2 位客人
##   第 3 关 = 第 3 天：4 位客人
##   第 4 关 = 第 4 天：5 位客人
##
## 每关金币从 0 开始；服务够这一关的客人数量就进入下一关。

signal day_started(day: int, quota: int)
signal game_cleared()

@export var customers_path: NodePath
@export var hud_path: NodePath
## 每一关要服务的客人数量
@export var quotas: Array[int] = [2, 3, 4, 6]
## 最后一个客人走掉后，等多久开始变暗
@export var fade_delay := 0.5
## 变暗/变亮各用多久
@export var fade_time := 1.8
## 开场黑幕：每行提示出现间隔
@export var intro_char_delay := 0.022
@export var intro_line_delay := 0.32
## 开场黑幕：全部显示完后停留多久
@export var intro_hold := 5.0
## 教学关的英文提示（只在第 1 关显示）
@export_multiline var tutorial_text := ""

var day := 1
var served := 0


func _ready() -> void:
	var queue := _resolve(customers_path)
	if queue != null and queue.has_signal("customer_served"):
		queue.customer_served.connect(_on_customer_served)
	_build_fade()
	_build_tutorial()
	_build_intro()
	_build_end_screen()
	_play_intro()
	pass


## 开场黑幕：一个字一个字流式打出来，打完后再停留 intro_hold 秒才淡出
func _play_intro() -> void:
	# 点过"重新游玩"：跳过教程，直接开始第一天
	if bool(Engine.get_meta("skip_intro", false)):
		Engine.set_meta("skip_intro", false)
		_fade.color.a = 0.0
		_intro.visible = false
		_start_day(1)
		var audio0 := get_tree().get_first_node_in_group("audio")
		if audio0 != null and audio0.has_method("start_bgm"):
			audio0.start_bgm(0.6)
		return

	_fade.color.a = 1.0
	_intro.visible = true
	_intro.text = ""

	for line in INTRO_LINES:
		# 逐字输出
		for i in line.length():
			_intro.text += line[i]
			if intro_char_delay > 0.0:
				await get_tree().create_timer(intro_char_delay).timeout
		_intro.text += "\n"
		await get_tree().create_timer(intro_line_delay).timeout

	await get_tree().create_timer(intro_hold).timeout
	_intro.visible = false
	# 黑幕结束前把 BGM 从 0 淡入，正好在亮起来时到达设定音量
	var audio := get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("start_bgm"):
		audio.start_bgm(fade_time)
	await _fade_to(0.0)
	_start_day(1)


const INTRO_LINES: Array[String] = [
	"A NIGHT SHIFT",
	"",
	"1.  Click the ingredients on the counter to pick them up.",
	"2.  Press  E  to open the TRANSLATION BOOK.",
	"3.  Press  SHIFT  to change language until it matches the ghost.",
	"4.  Press  Z / X / C / V  in the given order to translate the order.",
	"5.  Press  A / D  to move between views. Brew at the CAULDRON.",
	"6.  When the drink is ready, CLICK THE GHOST to serve it.",
	"",
	"GOAL:  brew mysterious drinks for the ghosts.",
]


func quota() -> int:
	return int(quotas[clampi(day - 1, 0, quotas.size() - 1)])


func _on_customer_served(_ok: bool, _coins: int, _message: String) -> void:
	served += 1
	if served < quota():
		return
	# 这一关的最后一位客人：不再刷客，等 0.5 秒变暗 → 换关 → 变亮 → 刷客
	var queue := _resolve(customers_path)
	if queue != null:
		queue.spawn_paused = true

	await get_tree().create_timer(fade_delay).timeout
	await _fade_to(1.0)

	if day >= quotas.size():
		_show_tutorial(false)
		_show_end_screen()
		game_cleared.emit()
		return

	_start_day(day + 1)
	_fade_to(0.0)
	await get_tree().create_timer(fade_time * 0.5).timeout
	if queue != null:
		queue.spawn_paused = false
		if queue.has_method("has_customer") and not queue.has_customer():
			queue.spawn_next()


func _fade_to(target_alpha: float) -> void:
	if _fade == null:
		return
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", target_alpha, fade_time)
	await tween.finished

func _start_day(new_day: int) -> void:
	day = new_day
	served = 0
	# 每天金币从 0 开始
	var hud := _resolve(hud_path)
	if hud != null:
		if hud.has_method("set_day"):
			hud.set_day(day)
		if hud.has_method("set_coins"):
			hud.set_coins(0)
	# 第 4 天起：三种客人按顺序出场（无装饰 → 光环 → 恶魔角 循环）
	var queue := _resolve(customers_path)
	if queue != null and queue.has_method("use_decoration_sequence"):
		queue.use_decoration_sequence([0, 1, 2] if day >= 4 else [])
	_show_tutorial(day == 1)
	day_started.emit(day, quota())


func _show_tutorial(on: bool) -> void:
	if _tutorial == null:
		return
	_tutorial.visible = on
	if on:
		_tutorial.text = tutorial_text if tutorial_text != "" else DEFAULT_TUTORIAL


const DEFAULT_TUTORIAL := """DAY 1  ·  TUTORIAL

1.  Click the ingredients on the counter to pick them up.
2.  Press  E  to open the TRANSLATION BOOK.
3.  A customer speaks ONE language. Press  SHIFT  to switch your language
    until the colour matches theirs — then the QTE buttons appear.
4.  Press  Z / X / C / V  in the shown order.  Wrong key = restart.
5.  A / D  to walk between views.  Go to the CAULDRON and brew the drink.
6.  When the drink is ready, CLICK THE CUSTOMER to serve it.
    Right ingredient = golden stars + coins.  Wrong = red anger marks."""


var _tutorial: Label
var _fade: ColorRect
var _intro: Label
var _end_label: Label
var _end_button: Button


func _build_tutorial() -> void:
	_tutorial = Label.new()
	_tutorial.name = "Tutorial"
	_tutorial.visible = false
	_tutorial.anchor_top = 1.0
	_tutorial.anchor_bottom = 1.0
	_tutorial.offset_left = 40.0
	_tutorial.offset_right = 1240.0
	_tutorial.offset_top = -240.0
	_tutorial.offset_bottom = -20.0
	_tutorial.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_tutorial.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_tutorial.add_theme_font_size_override("font_size", 19)
	_tutorial.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	_tutorial.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.07))
	_tutorial.add_theme_constant_override("outline_size", 6)
	add_child(_tutorial)


## 全屏黑幕（屏幕变暗/亮起）
## 注意：Levels 是普通 Node，不是 Control，子节点的 anchor 不会生效，
## 必须手动给 size，否则 ColorRect 是 0×0，根本看不见。
func _build_fade() -> void:
	_fade = ColorRect.new()
	_fade.name = "Fade"
	_fade.color = Color(0, 0, 0, 0)
	_fade.position = Vector2.ZERO
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_fit_fade()
	get_viewport().size_changed.connect(_fit_fade)


## 开场黑幕上的文字
func _build_intro() -> void:
	_intro = Label.new()
	_intro.name = "Intro"
	_intro.visible = false
	_intro.position = Vector2(140, 120)
	_intro.size = Vector2(1000, 480)
	_intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_intro.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_intro.add_theme_font_size_override("font_size", 24)
	_intro.add_theme_color_override("font_color", Color(1.0, 0.93, 0.75))
	_intro.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.06))
	_intro.add_theme_constant_override("outline_size", 6)
	add_child(_intro)


## 通关界面：黑屏 + 居中「感谢游玩」+ 重新游玩按钮
func _build_end_screen() -> void:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Noto Sans CJK SC", "sans-serif"])

	_end_label = Label.new()
	_end_label.name = "EndTitle"
	_end_label.text = "感谢游玩"
	_end_label.visible = false
	_end_label.position = Vector2.ZERO
	_end_label.size = Vector2.ZERO
	_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_end_label.add_theme_font_override("font", font)
	_end_label.add_theme_font_size_override("font_size", 84)
	_end_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))
	_end_label.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05))
	_end_label.add_theme_constant_override("outline_size", 10)
	add_child(_end_label)

	_end_button = Button.new()
	_end_button.name = "RestartButton"
	_end_button.text = "重新游玩"
	_end_button.visible = false
	_end_button.position = Vector2.ZERO
	_end_button.size = Vector2(220, 64)
	_end_button.add_theme_font_override("font", font)
	_end_button.add_theme_font_size_override("font_size", 28)
	_end_button.add_theme_color_override("font_color", Color(1.0, 0.9, 0.7))
	_end_button.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	_end_button.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05))
	_end_button.add_theme_constant_override("outline_size", 6)
	_end_button.pressed.connect(_restart_game)
	add_child(_end_button)
	_fit_end_screen()
	get_viewport().size_changed.connect(_fit_end_screen)


## 按实际窗口尺寸把标题/按钮摆到屏幕中心
func _fit_end_screen() -> void:
	var vs := get_viewport().get_visible_rect().size
	if _end_label != null:
		_end_label.position = Vector2(0.0, vs.y * 0.34)
		_end_label.size = Vector2(vs.x, 150.0)
	if _end_button != null:
		_end_button.size = Vector2(220.0, 64.0)
		_end_button.position = Vector2((vs.x - 220.0) * 0.5, vs.y * 0.34 + 190.0)


func _show_end_screen() -> void:
	if _intro != null:
		_intro.visible = false
	if _tutorial != null:
		_tutorial.visible = false
	await _fade_to(1.0)
	if _end_label != null:
		_end_label.visible = true
	if _end_button != null:
		_end_button.visible = true


func _restart_game() -> void:
	Engine.set_meta("skip_intro", true)
	get_tree().reload_current_scene()


func _fit_fade() -> void:
	if _fade != null:
		_fade.size = get_viewport().get_visible_rect().size


func _resolve(path: NodePath) -> Node:
	if path.is_empty():
		return null
	var node := get_node_or_null(path)
	if node == null and not path.is_absolute() and get_parent() != null:
		node = get_parent().get_node_or_null(path)
	return node
