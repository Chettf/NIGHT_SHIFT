extends Node3D
## 幽灵客人：3 帧立绘待机动画 + 头部装饰（光环 / 恶魔角 / 无）+ 语言 + 订单。
##
## 素材：res://assetes/Npc.png（256×256）
##   · 立绘：3 帧，每帧 64×182
##   · 光环：(28,168,46,18)
##   · 恶魔角：(88,150,54,42)

signal left()

const SHEET := "res://assetes/Npc.png"
const FRAME_CELLS := [
	Rect2i(20, 18, 64, 182),
	Rect2i(86, 18, 64, 182),
	Rect2i(154, 18, 64, 182),
]
const HALO_RECT := Rect2i(28, 168, 46, 18)
const HORNS_RECT := Rect2i(88, 150, 54, 42)

enum Decor { NONE, HALO, HORNS }

## 0 = 没装饰, 1 = 光环, 2 = 恶魔角
@export var decoration := Decor.HALO
## 说的语言下标（0/1/2）
@export var language := 0
## 点的原料（StringName 数组）
@export var order: Array[StringName] = []
## 整只幽灵在世界里的高度（米）
@export var height := 1.45
## 待机时上下飘的幅度
@export var bob_height := 0.035
## 每帧切换间隔
@export var frame_time := 0.5
## 鼠标离胸口多少像素内算悬停
@export var hover_radius := 150.0
## 装饰相对当前帧头顶的偏移（米）：光环往上，角稍微压下去
@export var halo_offset := 0.05
@export var horns_offset := -0.03

var _body: Sprite3D
var _deco: Sprite3D
var _frame := 0
var _timer := 0.0
var _bob_phase := 0.0
var _base_y := 0.0
var _leaving := false

var _frames: Array[Texture2D] = []
var _frame_sizes: Array[Vector2i] = []
var _emotion: Sprite3D
var _hover := false
var _emotion_frames: Array[Texture2D] = []
var _pixel_size := 0.01
var _halo_tex: AtlasTexture
var _horns_tex: AtlasTexture


func _ready() -> void:
	_base_y = position.y
	_bob_phase = randf() * TAU
	_build_textures()
	_build_sprites()
	_apply_decoration()


func set_language(value: int) -> void:
	language = clampi(value, 0, 2)


func _process(delta: float) -> void:
	# 待机动画
	_timer += delta
	if _timer >= frame_time:
		_timer = 0.0
		_frame = (_frame + 1) % _frames.size()
		if _body != null:
			_apply_frame(_frame)

	# 表情两帧交替
	if _emotion != null and is_instance_valid(_emotion) and _emotion_frames.size() > 1:
		var idx := int(Time.get_ticks_msec() / 130) % _emotion_frames.size()
		_emotion.texture = _emotion_frames[idx]

	# 上下飘
	_bob_phase += delta
	if _body != null and not _leaving:
		position.y = _base_y + sin(_bob_phase * 1.8) * bob_height

	_update_hover()


## 鼠标悬停高亮（客人自己判定，不依赖外部节点）
func _update_hover() -> void:
	if _body == null or _leaving:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var world := global_position + Vector3(0.0, height * 0.55, 0.0)
	var on := false
	if not cam.is_position_behind(world):
		var screen := cam.unproject_position(world)
		on = get_viewport().get_mouse_position().distance_to(screen) <= hover_radius
	if on == _hover:
		return
	_hover = on
	# 悬停高亮：略染色 + 轻微放大（不做描边了）
	if _hover:
		_body.modulate = Color(1.0, 0.95, 0.8)
		_body.scale = Vector3.ONE * 1.02
	else:
		_body.modulate = Color(1, 1, 1)
		_body.scale = Vector3.ONE

## 交付结果的表情：happy=true 黄色星星，false 红色怒气
func show_emotion(happy: bool) -> void:
	if _emotion != null and is_instance_valid(_emotion):
		_emotion.queue_free()
	_emotion_frames.clear()

	var prefix := "res://assetes/表情/" + ("happy_" if happy else "angry_")
	for i in 2:
		var img := Image.new()
		if img.load(ProjectSettings.globalize_path(prefix + str(i) + ".png")) == OK:
			_emotion_frames.append(ImageTexture.create_from_image(img))
	if _emotion_frames.is_empty():
		return

	_emotion = Sprite3D.new()
	_emotion.name = "Emotion"
	_emotion.texture = _emotion_frames[0]
	_emotion.pixel_size = height / 150.0
	_emotion.shaded = false
	_emotion.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	# 表情放在立绘的右上角
	_emotion.position = Vector3(body_width() * 0.42, height * 0.92, 0.06)
	_emotion.rotation_degrees = Vector3(0, 180, 0)
	_emotion.render_priority = 3
	add_child(_emotion)

	var tween := create_tween()
	tween.tween_property(_emotion, "position:y", _emotion.position.y + 0.16, 0.18) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 立绘宽度（米）
func body_width() -> float:
	if _frame_sizes.is_empty():
		return height * 0.5
	return float(_frame_sizes[0].x) * _pixel_size


## 鼠标悬停高亮
func set_highlight(on: bool) -> void:
	if _body != null:
		_body.modulate = Color(1.4, 1.32, 1.1) if on else Color(1, 1, 1)


## 客人离开：向上飘走 + 淡出
func leave() -> void:
	if _leaving:
		return
	_leaving = true
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "position:y", _base_y + 0.9, 0.7).set_trans(Tween.TRANS_SINE)
	tween.tween_method(_set_alpha, 1.0, 0.0, 0.7)
	tween.chain().tween_callback(func() -> void:
		left.emit()
		queue_free())


func _set_alpha(value: float) -> void:
	if _body != null:
		_body.modulate.a = value
	if _deco != null:
		_deco.modulate.a = value


# ---------------------------------------------------------------- 建节点

func _build_textures() -> void:
	var sheet := load(SHEET) as Texture2D
	if sheet == null:
		push_error("找不到客人素材：%s" % SHEET)
		return
	# 光环/角的像素正好压在立绘格子的下半部分，先按像素抹掉，再裁掉多余空白
	var full := sheet.get_image()
	for cell in FRAME_CELLS:
		var img := full.get_region(cell)
		_erase_decoration(img, cell)
		img = _trim_image(img)
		_frame_sizes.append(img.get_size())
		_frames.append(ImageTexture.create_from_image(img))

	_halo_tex = AtlasTexture.new()
	_halo_tex.atlas = sheet
	_halo_tex.region = HALO_RECT

	_horns_tex = AtlasTexture.new()
	_horns_tex.atlas = sheet
	_horns_tex.region = HORNS_RECT


func _build_sprites() -> void:
	if _frames.is_empty():
		return
	var tallest := 1
	for s in _frame_sizes:
		tallest = maxi(tallest, s.y)
	_pixel_size = height / float(tallest)
	var pixel_size := _pixel_size

	_body = Sprite3D.new()
	_body.name = "Body"
	_body.pixel_size = pixel_size
	_body.shaded = false
	_body.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_body.centered = false
	_body.render_priority = 1
	_body.rotation_degrees = Vector3(0, 180, 0)   # 面向店里
	add_child(_body)
	_apply_frame(0)

	_deco = Sprite3D.new()
	_deco.name = "Decoration"
	_deco.pixel_size = pixel_size
	_deco.shaded = false
	_deco.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_deco.centered = true
	_deco.render_priority = 2
	_deco.rotation_degrees = Vector3(0, 180, 0)
	add_child(_deco)


## 换帧：贴图 + 底边对齐（每帧裁过边，宽度可能不同）
func _apply_frame(index: int) -> void:
	if _body == null or _frames.is_empty():
		return
	var i := clampi(index, 0, _frames.size() - 1)
	_body.texture = _frames[i]
	var s: Vector2i = _frame_sizes[i]
	# centered=false 时矩形从 offset 往 +x/+y 延伸；+y 朝上，所以 y 取 0 让脚底落在原点
	_body.offset = Vector2(-s.x * 0.5, 0.0)
	# 每帧头顶高度不一样，装饰要跟着这一帧重算位置
	_place_decoration()


## 把光环 / 恶魔角那块像素从立绘里抹成透明
func _erase_decoration(img: Image, cell: Rect2i) -> void:
	for rect in [HALO_RECT, HORNS_RECT]:
		var overlap := cell.intersection(rect)
		if overlap.size.x <= 0 or overlap.size.y <= 0:
			continue
		var local := Rect2i(overlap.position - cell.position, overlap.size)
		img.fill_rect(local, Color(0, 0, 0, 0))


## 裁掉四周全透明的边，让立绘贴紧内容
func _trim_image(img: Image) -> Image:
	var used := img.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return img
	return img.get_region(used)


func _apply_decoration() -> void:
	if _deco == null:
		return
	match decoration:
		Decor.HALO:
			_deco.texture = _halo_tex
		Decor.HORNS:
			_deco.texture = _horns_tex
		_:
			_deco.visible = false
			return
	_deco.visible = true
	_place_decoration()


## 把装饰贴在「当前这一帧」的头顶：三帧高度不同，所以每帧都要重算
## 对象本身还有 sin 上下飘，装饰是它的子节点，所以飘动也会一起跟随
func _place_decoration() -> void:
	if _deco == null or not _deco.visible or _frame_sizes.is_empty():
		return
	var index := clampi(_frame, 0, _frame_sizes.size() - 1)
	var frame_top := float(_frame_sizes[index].y) * _pixel_size
	match decoration:
		Decor.HALO:
			_deco.position = Vector3(0.0, frame_top + halo_offset, 0.01)
		Decor.HORNS:
			_deco.position = Vector3(0.0, frame_top + horns_offset, 0.01)
