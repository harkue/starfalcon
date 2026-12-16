extends Node
## 子弹对象池。池化是弹幕游戏的性能底线：一秒上百次 instantiate 必然掉帧。

@export var scene: PackedScene
@export var prewarm: int = 128
@export var max_size: int = 800
@export var pool_group: String = ""

var _free: Array[Node2D] = []

func _enter_tree() -> void:
	# 在 _enter_tree 注册分组，保证同帧内其它节点的 _ready 查得到这个池
	if pool_group != "":
		add_to_group(pool_group)

func _ready() -> void:
	for i in prewarm:
		_free.append(_create())

func _create() -> Node2D:
	var n := scene.instantiate() as Node2D
	n.visible = false
	n.set_process(false)
	n.set_physics_process(false)
	if n is Area2D:
		n.set_deferred("monitoring", false)
	add_child(n)
	return n

func acquire() -> Node2D:
	if get_child_count() >= max_size:
		return null
	var n: Node2D
	if _free.is_empty():
		n = _create()
	else:
		n = _free.pop_back()
	n.visible = true
	n.set_process(true)
	n.set_physics_process(true)
	if n is Area2D:
		n.set_deferred("monitoring", true)
	return n

func release(n: Node2D) -> void:
	n.visible = false
	n.set_process(false)
	n.set_physics_process(false)
	if n is Area2D:
		n.set_deferred("monitoring", false)
	if not _free.has(n):
		_free.append(n)
