extends Node3D
## 客人队列：一次只接待一位幽灵客人，客人站在吧台前。
## 接待完（交付成功/失败）后客人飘走，隔一会儿来下一位。

signal customer_arrived(customer: Node3D)
signal customer_served(ok: bool, coins: int, message: String)
signal customer_left()

const CustomerScene := preload("res://scripts/shop/customer.gd")

## 可以点的原料（客人只会点这些）
@export var ingredient_pool: Array[StringName] = [&"tomato", &"vine", &"vinegar", &"panz", &"bottle", &"bottle_2"]
## 每单原料数量范围（含两端）
@export var order_min := 1
@export var order_max := 3
## 交付正确给多少金币（会按原料数往上加）
@export var base_coins := 14
## 上一位走后隔多久来下一位
@export var respawn_delay := 1.2
## 交付后先播表情，停多久再飘走
@export var emotion_hold := 1.1
## 客人站在吧台什么位置（相对这个节点）
@export var spawn_offset := Vector3.ZERO
## 暂停刷客（关卡切换时用）
@export var spawn_paused := false
## 三种装饰的权重：0=无装饰(蓝) 1=光环(黄) 2=恶魔角(红)；相等就是各 1/3
@export var decoration_weights: Array[float] = [1.0, 1.0, 1.0]
## 非空时按顺序出装饰（例如 [0,1,2] 循环）；空 = 按权重随机
var decoration_sequence: Array[int] = []
var _spawn_index := 0

var current: Node3D
var _waiting := false


func _ready() -> void:
	spawn_next()


func has_customer() -> bool:
	return current != null and is_instance_valid(current)


## 生成下一位客人
func spawn_next() -> void:
	if spawn_paused:
		return
	if has_customer():
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var customer := CustomerScene.new()
	customer.name = "Customer"
	# 设定过顺序就按顺序出（第 4 天 无→光环→恶魔角 循环），否则按权重抽
	if not decoration_sequence.is_empty():
		customer.decoration = decoration_sequence[_spawn_index % decoration_sequence.size()]
		_spawn_index += 1
	else:
		customer.decoration = _pick_decoration(rng)     # 无 / 光环 / 恶魔角
	customer.language = _language_for(customer.decoration)
	customer.order = _roll_order(rng)
	customer.position = spawn_offset
	add_child(customer)

	current = customer
	_waiting = false
	customer_arrived.emit(customer)


## 装饰决定语言：无装饰 = 蓝（GHOST），光环 = 黄（HALLOW），恶魔角 = 红（DEMON）
## 按权重抽装饰（权重相等 = 各 1/3）
## 指定装饰出场顺序（空数组 = 回到按权重随机）
func use_decoration_sequence(seq: Array) -> void:
	decoration_sequence.clear()
	for v in seq:
		decoration_sequence.append(int(v))
	_spawn_index = 0


func _pick_decoration(rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for w in decoration_weights:
		total += maxf(w, 0.0)
	if total <= 0.0:
		return rng.randi_range(0, 2)
	var roll := rng.randf() * total
	var acc := 0.0
	for i in decoration_weights.size():
		acc += maxf(decoration_weights[i], 0.0)
		if roll <= acc:
			return mini(i, 2)
	return mini(decoration_weights.size() - 1, 2)


func _language_for(decoration: int) -> int:
	match decoration:
		1:  # HALO（黄）
			return 1
		2:  # HORNS（红）
			return 2
		_:
			return 0


func _roll_order(rng: RandomNumberGenerator) -> Array[StringName]:
	var pool := ingredient_pool.duplicate()
	var out: Array[StringName] = []
	var count := clampi(rng.randi_range(order_min, maxi(order_min, order_max)), 1, pool.size())
	for i in count:
		var pick := rng.randi_range(0, pool.size() - 1)
		out.append(pool[pick])
		pool.remove_at(pick)
	return out


## 交付一杯饮品：ingredients 是做这杯用到的原料
func serve(ingredients: Array) -> Dictionary:
	if not has_customer() or _waiting:
		return {"ok": false, "coins": 0, "message": "NO CUSTOMER"}

	var want := _sorted(current.order)
	var got := _sorted(ingredients)
	var ok := want == got

	var coins := 0
	var message := ""
	if ok:
		coins = base_coins + (want.size() - 2) * 6
		message = "SERVED · +%d COINS" % coins
	else:
		message = "WRONG DRINK · they wanted %s" % _describe(want)

	_waiting = true
	customer_served.emit(ok, coins, message)
	var leaver := current
	current = null
	# 先播表情（高兴的星星 / 生气的怒气），过一会儿再飘走
	if leaver.has_method("show_emotion"):
		leaver.show_emotion(ok)
	leaver.tree_exited.connect(_on_customer_gone)
	await get_tree().create_timer(emotion_hold).timeout
	if is_instance_valid(leaver):
		leaver.leave()
	return {"ok": ok, "coins": coins, "message": message}


func _on_customer_gone() -> void:
	customer_left.emit()
	await get_tree().create_timer(respawn_delay).timeout
	if is_inside_tree() and not spawn_paused:
		spawn_next()


func _sorted(list: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in list:
		out.append(StringName(id))
	out.sort()
	return out


func _describe(ids: Array) -> String:
	var parts := PackedStringArray()
	for id in ids:
		parts.append(String(id))
	return " + ".join(parts)
