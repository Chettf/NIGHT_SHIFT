extends RefCounted
## 从 res://assetes/ui_.png 这张 128×128 的像素 UI 表里切图。
##
## 所有区域都按素材原始像素坐标记录；SCALE 是放大倍数（最近邻，保证像素清晰）。
## 改素材后只要改这里的矩形即可。

const SHEET := "res://assetes/ui_.png"
const SCALE := 4

# —— 原始像素区域（已按素材实测）——
const R_SLOT := Rect2i(2, 6, 19, 19)      ## 物品栏普通格子
const R_GOLD := Rect2i(104, 5, 20, 21)    ## 金框格子（成品饮品）
const R_DAY := Rect2i(1, 42, 24, 9)       ## "DAY" 面板
const R_COIN := Rect2i(1, 51, 29, 11)     ## 金币面板（左侧带金币图标）
const R_BAR := Rect2i(1, 82, 125, 8)      ## 烹饪进度槽
const R_CURSOR_Y := Rect2i(13, 95, 15, 6) ## 玩家控制的黄色游标
const R_CURSOR_G := Rect2i(30, 95, 11, 6) ## 目标区域绿色游标

## 数字字体：素材里 y=45 这一排是 1..0（每个 3×5）
const DIGITS := {
	"1": Rect2i(38, 45, 3, 5),
	"2": Rect2i(44, 45, 3, 5),
	"3": Rect2i(51, 45, 3, 5),
	"4": Rect2i(57, 45, 3, 5),
	"5": Rect2i(63, 45, 3, 5),
	"6": Rect2i(69, 45, 3, 5),
	"7": Rect2i(76, 45, 3, 5),
	"8": Rect2i(82, 45, 3, 5),
	"9": Rect2i(87, 45, 3, 5),
	"0": Rect2i(92, 45, 3, 5),
}

static var _cache: Dictionary = {}


## 取某个数字字符的贴图（scale 倍最近邻放大）
static func digit(character: String, scale: int = 6) -> Texture2D:
	if not DIGITS.has(character):
		return null
	return piece(DIGITS[character], scale)


## 数字字符串的总宽度（像素）
static func digits_width(text: String, scale: int = 6, spacing: int = 2) -> float:
	var n := text.length()
	if n == 0:
		return 0.0
	return n * (3 * scale) + (n - 1) * spacing


static func piece(rect: Rect2i, scale: int = SCALE) -> Texture2D:
	var key := "%d,%d,%d,%d@%d" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y, scale]
	if _cache.has(key):
		return _cache[key]

	var sheet := load(SHEET) as Texture2D
	if sheet == null:
		push_error("找不到 UI 素材：%s" % SHEET)
		return null
	var img := sheet.get_image()
	img = img.get_region(rect)
	if scale != 1:
		img.resize(rect.size.x * scale, rect.size.y * scale, Image.INTERPOLATE_NEAREST)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 生成一个按像素图缩放的静态图片控件（不吃鼠标）
static func make_rect(rect: Rect2i, scale: int = SCALE) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = piece(rect, scale)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.size = Vector2(rect.size.x * scale, rect.size.y * scale)
	return tr


static func slot_size(scale: int = SCALE) -> Vector2:
	return Vector2(R_SLOT.size.x * scale, R_SLOT.size.y * scale)


## 像素风的数字/文字标签
static func make_label(text: String, font_size: int = 22) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.80))
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.08, 0.10))
	label.add_theme_constant_override("outline_size", 5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
