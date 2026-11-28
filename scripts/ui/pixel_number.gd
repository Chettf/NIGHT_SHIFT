extends Control
## 用素材里的像素数字（1..0，每个 3×5）显示整数。
## 用法：new() → add_child → set_value(123)

const UISkin := preload("res://scripts/ui/ui_skin.gd")

@export var digit_scale := 6
@export var spacing := 2
@export var align_right := true

var value := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rebuild()


func set_value(new_value: int) -> void:
	value = maxi(new_value, 0)
	_rebuild()


func digit_height() -> float:
	return 5.0 * digit_scale


func text_width(text: String) -> float:
	return UISkin.digits_width(text, digit_scale, spacing)


func _rebuild() -> void:
	for child in get_children():
		child.queue_free()

	var text := str(value)
	var total := text_width(text)
	var x := 0.0
	for i in text.length():
		var ch := text.substr(i, 1)
		var tex := UISkin.digit(ch, digit_scale)
		if tex == null:
			continue
		var rect := TextureRect.new()
		rect.texture = tex
		rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.size = tex.get_size()
		rect.position = Vector2(x, 0)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(rect)
		x += tex.get_size().x + spacing

	size = Vector2(total, digit_height())
