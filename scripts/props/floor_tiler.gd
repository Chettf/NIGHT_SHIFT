@tool
extends Node3D
## 用一块地砖铺一整片地板：内部用 MultiMesh 实例化，整片地板只占 1 个节点、1 次 draw call。
##
## 用法：
##   1. 直接把这个节点拖进场景（或打开 scenes/props/floor_tiler.tscn 复制）
##   2. 检查器里改 grid（多少格）、cell_size（每格多大）、y_offset（整体高度）、tile_scene（用哪块砖）
##   3. 改完立刻在编辑器里看到结果（@tool），不用运行
##
## 想换一块砖：把 tile_scene 换成别的 .tscn 即可，多网格的砖也支持（会为每个网格各建一个 MultiMesh）。

@export var tile_scene: PackedScene:
	set(value):
		tile_scene = value
		_rebuild_if_ready()

## 横向 / 纵向铺多少块
@export var grid := Vector2i(8, 8):
	set(value):
		grid = Vector2i(maxi(value.x, 1), maxi(value.y, 1))
		_rebuild_if_ready()

## 每块砖在世界里占多大（地砖本身 1x1，铺满就填 1）
@export var cell_size := Vector2(1.0, 1.0):
	set(value):
		cell_size = value
		_rebuild_if_ready()

## 整体高度偏移。地砖是 0~0.5 高，填 -0.5 就能让地板顶面正好在 y=0
@export var y_offset := -0.5:
	set(value):
		y_offset = value
		_rebuild_if_ready()

## 随机转向，看起来更自然（地砖是 2x2 方格，转 90° 可以避免完全重复）
@export var rotate_randomly := false:
	set(value):
		rotate_randomly = value
		_rebuild_if_ready()

## 随机转向的档数（4 = 只转 0/90/180/270，不会歪）
@export var yaw_steps := 4

## 随机位移（米），让砖缝不那么齐；0 = 严丝合缝
@export var jitter := 0.0:
	set(value):
		jitter = value
		_rebuild_if_ready()

@export var rng_seed := 1

## 是否在整片地板下面加一个碰撞体（以后要做角色移动时打开）
@export var add_collision := false:
	set(value):
		add_collision = value
		_rebuild_if_ready()

@export var collision_height := 0.5


func _ready() -> void:
	rebuild()


func _rebuild_if_ready() -> void:
	if is_inside_tree():
		rebuild()


## 重新生成整片地板（改了参数会自动调用，也可以手动调）
func rebuild() -> void:
	for child in get_children():
		if child is MultiMeshInstance3D or child is StaticBody3D:
			remove_child(child)
			child.queue_free()

	if tile_scene == null:
		return

	var tile := tile_scene.instantiate()
	var meshes: Array[MeshInstance3D] = []
	for m in tile.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh != null:
			meshes.append(mi)

	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed

	for mi in meshes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mi.mesh
		mm.instance_count = grid.x * grid.y

		var local := mi.transform
		var index := 0
		for z in grid.y:
			for x in grid.x:
				var yaw := 0.0
				if rotate_randomly and yaw_steps > 1:
					yaw = rng.randi_range(0, yaw_steps - 1) * TAU / float(yaw_steps)
				var pos := Vector3(x * cell_size.x, y_offset, z * cell_size.y)
				if jitter > 0.0:
					pos += Vector3(rng.randf_range(-jitter, jitter), 0.0, rng.randf_range(-jitter, jitter))
				mm.set_instance_transform(index, Transform3D(Basis(Vector3.UP, yaw), pos) * local)
				index += 1

		var instancer := MultiMeshInstance3D.new()
		instancer.name = "Tiles_%s" % mi.name
		instancer.multimesh = mm
		add_child(instancer)

	tile.free()

	if add_collision:
		var body := StaticBody3D.new()
		body.name = "FloorCollision"
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(grid.x * cell_size.x, collision_height, grid.y * cell_size.y)
		shape.shape = box
		shape.position = Vector3(
			grid.x * cell_size.x * 0.5,
			y_offset + collision_height * 0.5,
			grid.y * cell_size.y * 0.5)
		body.add_child(shape)
		add_child(body)
