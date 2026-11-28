extends Control
## 左上角 HUD：DAY 面板 + 金币面板，数字用素材里的像素数字（放大约 6 倍）。
##
## DAY 面板的 "DAY" 是画死在素材里的，所以面板用「左段(含文字) + 中段拉伸 + 右段」
## 拼出来，右侧留出空间把数字放在**面板内部**，不会溢到面板外。

signal coins_changed(value: int)

const UISkin := preload("res://scripts/ui/ui_skin.gd")
const PixelNumberScript := preload("res://scripts/ui/pixel_number.gd")

@export var start_day := 1
@export var start_coins := 0
@export var hud_scale := 6           ## 面板与数字统一放大倍数
@export var day_panel_extra := 8    ## DAY 面板额外加宽多少（素材像素）

var day := 1
var coins := 0

var _day_number: Control
var _coin_number: Control
var _day_panel_width := 0.0
var _coin_panel_width := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	day = start_day
	coins = start_coins
	_build()


func set_day(value: int) -> void:
	day = maxi(value, 0)
	_layout_numbers()


func add_coins(value: int) -> void:
	coins += value
	_layout_numbers()
	coins_changed.emit(coins)


func set_coins(value: int) -> void:
	coins = value
	_layout_numbers()
	coins_changed.emit(coins)


# ---------------------------------------------------------------- 搭建

func _build() -> void:
	var s := hud_scale

	# —— DAY 面板（左右 20/4，中间可拉伸）——
	var day_art := _make_stretched_panel(UISkin.R_DAY, 21, 3, day_panel_extra, s)
	day_art.position = Vector2(18, 14)
	add_child(day_art)
	_day_panel_width = day_art.size.x

	_day_number = PixelNumberScript.new()
	_day_number.digit_scale = s
	day_art.add_child(_day_number)

	# —— 金币面板（素材自带金币图标，数字放它右边）——
	var coin_art := UISkin.make_rect(UISkin.R_COIN, s)
	coin_art.position = Vector2(18, 14 + UISkin.R_DAY.size.y * s + 10)
	add_child(coin_art)
	_coin_panel_width = coin_art.size.x

	_coin_number = PixelNumberScript.new()
	_coin_number.digit_scale = s
	coin_art.add_child(_coin_number)

	_layout_numbers()


func _layout_numbers() -> void:
	if _day_number == null or _coin_number == null:
		return
	var s := hud_scale

	_day_number.set_value(day)
	var day_w: float = _day_number.text_width(str(day))
	_day_number.position = Vector2(
		_day_panel_width - day_w - 5.0 * s,
		(UISkin.R_DAY.size.y * s - 5.0 * s) * 0.5)

	_coin_number.set_value(coins)
	var coin_w: float = _coin_number.text_width(str(coins))
	_coin_number.position = Vector2(
		_coin_panel_width - coin_w - 4.0 * s,
		(UISkin.R_COIN.size.y * s - 5.0 * s) * 0.5)


## 面板横向加宽：左段(含画死的文字) + 中段拉伸 + 右段
func _make_stretched_panel(src: Rect2i, left_w: int, right_w: int, extra_w: int, scale: int) -> Control:
	var panel := Control.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var height := src.size.y * scale

	var left := UISkin.make_rect(Rect2i(src.position, Vector2i(left_w, src.size.y)), scale)
	panel.add_child(left)

	# 面板是"空心边框"：取右边 1px 竖条（只有上下边框、中间透明）横向拉长
	var mid_src := Rect2i(src.position.x + left_w - 1, src.position.y, 1, src.size.y)
	var middle := UISkin.make_rect(mid_src, scale)
	middle.position = Vector2(left.size.x, 0)
	middle.size = Vector2(extra_w * scale, src.size.y * scale)
	panel.add_child(middle)

	var right := UISkin.make_rect(Rect2i(src.position.x + src.size.x - right_w, src.position.y, right_w, src.size.y), scale)
	right.position = Vector2(left.size.x + middle.size.x, 0)
	panel.add_child(right)

	panel.size = Vector2(left.size.x + middle.size.x + right.size.x, height)
	return panel
