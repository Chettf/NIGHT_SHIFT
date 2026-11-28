extends RefCounted
## 把 assetes/T_ui/ 里切好的素材和"原料 ↔ 文字"对应起来（对应关系见素材图 3）。
##
##   icons/{0..5}.png     原料图片
##   words/{列}_{行}.png   某个原料在某种语言里的整句文字（中间的空隙保留，不会只显示一段）
##   lang/{0..2}.png      三种语言的整行样例（语言种类显示用）
##   letters/{Z,X,C,V}.png QTE 按钮
##   book.png             翻译书本体
##
## 行号：0 = 蓝(GHOST)  1 = 黄(HALLOW)  2 = 红(DEMON)

const ROOT := "res://assetes/T_ui/"
## 语言下标（0 GHOST / 1 DEMON / 2 HALLOW）→ 素材行号
const ROW_OF_LANGUAGE := [0, 1, 2]
## 原料 id → 素材列号（按美术给的对应表）
##   0 = bottle   1 = bottle_2   2 = eyeball（candy / panz）
##   3 = fanqie   4 = fubu       5 = applec
const COLUMNS := {
	&"bottle": 0,
	&"bottle_2": 1,
	&"panz": 2,      # 眼球：icons/2.png 只对应 panz
	&"tomato": 3,
	&"vine": 4,
	&"vinegar": 5,
}
static var columns_override: Array[StringName] = []

const LETTERS := ["Z", "X", "C", "V"]

static var _cache: Dictionary = {}


static func _load(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var tex := load(path) as Texture2D
	if tex == null:
		# 还没被 Godot 导入时，直接用 Image 读原文件
		var img := Image.new()
		if img.load(ProjectSettings.globalize_path(path)) == OK:
			tex = ImageTexture.create_from_image(img)
	if tex == null:
		push_warning("缺少素材：" + path)
	_cache[path] = tex
	return tex


static func column_of(id: StringName) -> int:
	if not columns_override.is_empty():
		var idx := columns_override.find(id)
		if idx >= 0:
			return idx
	return int(COLUMNS.get(id, -1))


static func icon(id: StringName) -> Texture2D:
	var col := column_of(id)
	if col < 0:
		return null      # 这格原料没有素材图
	return _load(ROOT + "icons/" + str(col) + ".png")


static func icon_by_column(col: int) -> Texture2D:
	return _load(ROOT + "icons/" + str(col) + ".png")


## 某个原料在某种语言里的整句文字
static func word(id: StringName, language: int) -> Texture2D:
	var col := column_of(id)
	if col < 0:
		return null
	var row: int = ROW_OF_LANGUAGE[clampi(language, 0, 2)]
	return _load(ROOT + "words/" + str(col) + "_" + str(row) + ".png")


## 语言种类：用第 6 列（素材里那 3 张 6_0/6_1/6_2）的整句文字
static func language_sample(language: int) -> Texture2D:
	var row: int = ROW_OF_LANGUAGE[clampi(language, 0, 2)]
	return _load(ROOT + "words/6_" + str(row) + ".png")


## 某种语言的整行样例（备用）
static func language_row(language: int) -> Texture2D:
	var row: int = ROW_OF_LANGUAGE[clampi(language, 0, 2)]
	return _load(ROOT + "lang/" + str(row) + ".png")


## Z / X / C / V（0..3）
static func letter(index: int) -> Texture2D:
	if index < 0 or index >= LETTERS.size():
		return null
	return _load(ROOT + "letters/" + LETTERS[index] + ".png")


static func book() -> Texture2D:
	return _load(ROOT + "book.png")
