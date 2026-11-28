@tool
extends Node3D
## 翻译书动画控制：平时播「待机」，切语言 / 开始 QTE / 每翻一个词时播「翻页」，播完自动回待机。
##
## 动画来自 res://assetes/model/翻译书.gltf 里的 AnimationPlayer（待机 / 翻页）。

## 书本实例（留空则用自己或子节点里找到的第一个 AnimationPlayer）
@export var book_path: NodePath
@export var idle_animation := "待机"
@export var flip_animation := "翻页"

var _player: AnimationPlayer
var _idle := ""
var _flip := ""
var _flipping := false


func _ready() -> void:
	_setup()
	play_idle()


func _setup() -> void:
	if _player != null and is_instance_valid(_player):
		return

	var root: Node = self
	if not book_path.is_empty():
		var target := get_node_or_null(book_path)
		if target != null:
			root = target

	for node in root.find_children("*", "AnimationPlayer", true, false):
		_player = node as AnimationPlayer
		break
	if _player == null and root is AnimationPlayer:
		_player = root as AnimationPlayer
	if _player == null:
		return

	var names := _player.get_animation_list()
	_idle = _pick(names, idle_animation)
	_flip = _pick(names, flip_animation)
	if _flip.is_empty() and names.size() > 0:
		_flip = names[names.size() - 1]
	if _idle.is_empty() and names.size() > 0:
		_idle = names[0]

	if not _player.animation_finished.is_connected(_on_finished):
		_player.animation_finished.connect(_on_finished)


## 名字可能是中文/乱码，做一次宽松匹配；匹配不到就返回空
func _pick(names: PackedStringArray, wanted: String) -> String:
	if names.has(wanted):
		return wanted
	for anim in names:
		if anim.contains(wanted) or wanted.contains(anim):
			return anim
	return ""


static func _is_idle_name(name: String) -> bool:
	return name.contains("待机") or name.to_lower().contains("idle")


func play_idle() -> void:
	_setup()
	if _player == null:
		return
	_flipping = false
	var anim := _idle
	if anim.is_empty():
		for a in _player.get_animation_list():
			if _is_idle_name(a):
				anim = a
				break
	if anim.is_empty():
		return
	_player.play(anim)
	# 待机动画可能是单帧的，用循环保证它一直在"待机状态"
	_player.get_animation(anim).loop_mode = Animation.LOOP_LINEAR


## 翻一页；正在翻的时候再调用会重头播
func play_flip() -> void:
	_setup()
	if _player == null or _flip.is_empty():
		return
	_flipping = true
	_player.play(_flip)
	_player.seek(0.0, true)


func _on_finished(anim: String) -> void:
	if anim == _flip:
		_flipping = false
		play_idle()


func is_flipping() -> bool:
	return _flipping
