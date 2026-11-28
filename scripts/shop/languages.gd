extends RefCounted
## 三种语言 + 程序生成的像素符文。
##
## 不用字体：每个"字"是根据 (语言, 序号) 用固定随机种子画出来的 5×5 像素符文，
## 所以三种语言的字形完全不同，而且不依赖任何外部字体/素材。
##
## 用法：
##   Languages.rune_texture(0, 3)             # 第 0 种语言第 3 个符文贴图
##   Languages.word(0, &"tomato")             # 番茄在第 0 种语言里的写法（符文序号数组）
##   Languages.name_of(0)                     # 语言名

const GRID := 5
## 顺序必须和素材 T_ui 的文字行一致：0 = 蓝(row0)，1 = 黄(row1)，2 = 红(row2)
const LANGS := [
	{"name": "GHOST TONGUE", "color": Color(0.74, 0.88, 1.0), "seed": 101},
	{"name": "HALLOW TONGUE", "color": Color(1.0, 0.87, 0.5), "seed": 877},
	{"name": "DEMON TONGUE", "color": Color(1.0, 0.48, 0.38), "seed": 421},
]
## 每种语言有多少个不同的符文
const RUNE_COUNT := 12

static var _cache: Dictionary = {}


static func lang_count() -> int:
	return LANGS.size()


static func name_of(lang: int) -> String:
	return String(LANGS[clampi(lang, 0, LANGS.size() - 1)]["name"])


static func color_of(lang: int) -> Color:
	return LANGS[clampi(lang, 0, LANGS.size() - 1)]["color"]


## 某个语言的某个符文是哪些像素亮着（GRID×GRID 的 bool 数组）
static func rune_mask(lang: int, index: int) -> Array[bool]:
	var key := "m%d_%d" % [lang, index]
	if _cache.has(key):
		return _cache[key]

	var rng := RandomNumberGenerator.new()
	rng.seed = int(LANGS[lang]["seed"]) * 1000 + index * 17
	var mask: Array[bool] = []
	mask.resize(GRID * GRID)
	for i in GRID * GRID:
		mask[i] = false

	# 用 3~5 个随机笔画拼字形：横 / 竖 / 点，不同语言笔画风格不同
	var strokes := rng.randi_range(3, 5)
	for s in strokes:
		match rng.randi() % 3:
			0:  # 横
				var row := rng.randi_range(0, GRID - 1)
				var x0 := rng.randi_range(0, GRID - 2)
				var len_x := rng.randi_range(2, GRID - x0)
				for x in range(x0, mini(x0 + len_x, GRID)):
					mask[row * GRID + x] = true
			1:  # 竖
				var col := rng.randi_range(0, GRID - 1)
				var y0 := rng.randi_range(0, GRID - 2)
				var len_y := rng.randi_range(2, GRID - y0)
				for y in range(y0, mini(y0 + len_y, GRID)):
					mask[y * GRID + col] = true
			_:  # 点
				for d in rng.randi_range(1, 3):
					var px := rng.randi_range(0, GRID - 1)
					var py := rng.randi_range(0, GRID - 1)
					mask[py * GRID + px] = true
	_cache[key] = mask
	return mask


## 符文贴图（scale 倍最近邻放大）
static func rune_texture(lang: int, index: int, scale: int = 4) -> ImageTexture:
	var key := "t%d_%d_%d" % [lang, index, scale]
	if _cache.has(key):
		return _cache[key]

	var mask := rune_mask(lang, index)
	var img := Image.create(GRID, GRID, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in GRID:
		for x in GRID:
			if mask[y * GRID + x]:
				img.set_pixel(x, y, Color.WHITE)
	img.resize(GRID * scale, GRID * scale, Image.INTERPOLATE_NEAREST)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## 一种原料在某种语言里的写法：稳定不变的符文序列（2~3 个符文）
static func word(lang: int, id: StringName) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(id)) ^ (int(LANGS[lang]["seed"]) * 7919)
	var length := 2 + (rng.randi() % 2)
	var out: Array[int] = []
	for i in length:
		out.append(rng.randi() % RUNE_COUNT)
	return out


## 一句"看不懂"的话：给还没翻译的订单用
static func gibberish(lang: int, count: int) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(LANGS[lang]["seed"]) * 33 + count
	var out: Array[int] = []
	for i in count:
		out.append(rng.randi() % RUNE_COUNT)
	return out


## 把一段符文拼成字符串（调试/日志用）
static func to_string_debug(runes: Array[int]) -> String:
	var parts := PackedStringArray()
	for r in runes:
		parts.append("#%d" % r)
	return " ".join(parts)
