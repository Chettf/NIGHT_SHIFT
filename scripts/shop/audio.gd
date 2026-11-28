extends Node
## 声音：背景音乐（循环）+ 三个音效（选择物品 / 金币 / QTE 按错）。
##
## 别的脚本不用认识它，靠组名 "audio" 找：
##     var a := get_tree().get_first_node_in_group("audio")
##     if a: a.play_pick()

@export var bgm_path := "res://56f8b-hffqm.wav"
@export var pick_path := "res://选择物品.wav"
@export var coin_path := "res://金币.wav"
@export var error_path := "res://错误.wav"

@export var bgm_volume_db := -12.0
## 是否进游戏就自动播 BGM（默认关：等关卡系统叫 start_bgm）
@export var bgm_autoplay := false
## 淡入默认时长
@export var bgm_fade_in := 1.0
@export var pick_volume_db := -6.0
@export var coin_volume_db := -4.0
@export var error_volume_db := -4.0

var _bgm: AudioStreamPlayer
var _pick: AudioStreamPlayer
var _coin: AudioStreamPlayer
var _error: AudioStreamPlayer


func _ready() -> void:
	add_to_group("audio")

	_bgm = _make(bgm_path, bgm_volume_db)
	if _bgm != null:
		# 播完自动重来，简单可靠，不依赖 wav 的 loop 设置
		_bgm.finished.connect(_bgm.play)
		if bgm_autoplay:
			_bgm.play()

	_pick = _make(pick_path, pick_volume_db)
	_coin = _make(coin_path, coin_volume_db)
	_error = _make(error_path, error_volume_db)


## 开始放 BGM，并从 0 淡入到设定音量
func start_bgm(fade_in := -1.0) -> void:
	if _bgm == null or _bgm.stream == null:
		return
	var time := fade_in if fade_in > 0.0 else bgm_fade_in
	if _bgm.playing:
		return
	_bgm.volume_db = -60.0
	_bgm.play()
	var tween := create_tween()
	tween.tween_property(_bgm, "volume_db", bgm_volume_db, time)


func is_bgm_playing() -> bool:
	return _bgm != null and _bgm.playing


func play_pick() -> void:
	_fire(_pick)


func play_coin() -> void:
	_fire(_coin)


func play_error() -> void:
	_fire(_error)


func _make(path: String, volume_db: float) -> AudioStreamPlayer:
	if not ResourceLoader.exists(path):
		push_warning("找不到音频：" + path)
		return null
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.volume_db = volume_db
	add_child(player)
	return player


func _fire(player: AudioStreamPlayer) -> void:
	if player != null and player.stream != null:
		player.play()
