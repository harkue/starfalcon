extends Node
## 关卡调度：读 JSON，按 type 生成对应敌机、掉落物，波次支持 all_dead 清场判定，最后拉 Boss。

const ENEMY_SCENES := {
	"scout": preload("res://scenes/enemies/enemy_scout.tscn"),
	"wanderer": preload("res://scenes/enemies/enemy_wanderer.tscn"),
	"turret": preload("res://scenes/enemies/enemy_turret.tscn"),
	"elite": preload("res://scenes/enemies/enemy_elite.tscn"),
}
const BOSS_SCENE := preload("res://scenes/enemies/enemy_boss.tscn")
const PICKUP_SCENE := preload("res://scenes/items/pickup.tscn")

const WAVE_TIMEOUT := 60.0

@export var level_path: String = "res://data/levels/L01.json"
@export var enemy_root_path: NodePath = ^"../EnemyRoot"
@export var pickup_root_path: NodePath = ^"../PickupRoot"
@export var drop_chance: float = 0.12

var _data: Dictionary = {}
var _enemy_root: Node2D
var _pickup_root: Node2D
var _running := false

func _ready() -> void:
	_enemy_root = get_node_or_null(enemy_root_path)
	_pickup_root = get_node_or_null(pickup_root_path)
	EventBus.enemy_killed.connect(_on_enemy_killed)

func start(path: String = "") -> void:
	if path != "":
		level_path = path
	if _running:
		return
	_data = _load_level()
	if _data.is_empty():
		return
	_running = true
	_run()

func _load_level() -> Dictionary:
	if not FileAccess.file_exists(level_path):
		push_error("关卡文件不存在: %s" % level_path)
		return {}
	var text := FileAccess.get_file_as_string(level_path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("关卡 JSON 解析失败: %s" % level_path)
		return {}
	var dict: Dictionary = parsed
	if not _validate(dict):
		return {}
	return dict

func _validate(data: Dictionary) -> bool:
	var waves: Variant = data.get("waves")
	if typeof(waves) != TYPE_ARRAY or (waves as Array).is_empty():
		push_error("关卡缺少 waves 数组")
		return false
	var ids := {}
	for w in waves:
		if typeof(w) != TYPE_DICTIONARY:
			push_error("波次必须是对象")
			return false
		for key in ["id", "spawns"]:
			if not w.has(key):
				push_error("波次缺少字段 %s" % key)
				return false
		if ids.has(w["id"]):
			push_error("波次 id 重复: %s" % w["id"])
			return false
		ids[w["id"]] = true
	for group in data.get("waves", []):
		for spawn in group.get("spawns", []):
			var t := str(spawn.get("type", "scout"))
			if not ENEMY_SCENES.has(t):
				push_error("未知敌机类型: %s" % t)
				return false
	return true

func _run() -> void:
	var waves: Array = _data.get("waves", [])
	var total := waves.size()
	for i in total:
		if not is_inside_tree():
			return
		var wave: Dictionary = waves[i]
		EventBus.wave_changed.emit(i + 1, total)
		await _run_wave(wave)
		await get_tree().create_timer(1.0).timeout
	_spawn_boss()

func _run_wave(wave: Dictionary) -> void:
	var spawns: Array = wave.get("spawns", [])
	var longest := 0.0
	for group in spawns:
		if typeof(group) != TYPE_DICTIONARY:
			continue
		var count: int = int(group.get("count", 1))
		var interval: float = float(group.get("interval", 1.0))
		longest = maxf(longest, count * interval)
		_spawn_group(group, count, interval)
	var pickups: Array = wave.get("pickups", [])
	for p in pickups:
		if typeof(p) == TYPE_DICTIONARY:
			_spawn_pickups(p)

	if str(wave.get("clear_condition", "")) == "all_dead":
		var waited := 0.0
		while waited < WAVE_TIMEOUT and _alive_count() > 0:
			await get_tree().create_timer(0.25).timeout
			waited += 0.25
		return
	var duration: float = float(wave.get("duration", longest))
	await get_tree().create_timer(duration).timeout

func _alive_count() -> int:
	if _enemy_root == null:
		return 0
	var n := 0
	for c in _enemy_root.get_children():
		if not c.is_queued_for_deletion():
			n += 1
	return n

func _spawn_group(group: Dictionary, count: int, interval: float) -> void:
	var y0: float = float(group.get("y", -40.0))
	var scene: PackedScene = ENEMY_SCENES.get(str(group.get("type", "scout")), ENEMY_SCENES["scout"])
	for i in count:
		if not is_inside_tree():
			return
		var size := get_viewport().get_visible_rect().size
		var x := randf_range(40.0, size.x - 40.0)
		var raw: Variant = group.get("x")
		if typeof(raw) == TYPE_ARRAY:
			var xs: Array = raw
			if not xs.is_empty():
				x = float(xs[i % xs.size()])
		elif typeof(raw) == TYPE_FLOAT or typeof(raw) == TYPE_INT:
			x = float(raw)
		var e := scene.instantiate() as Node2D
		e.position = Vector2(round(x), round(y0 - i * 6.0))
		_enemy_root.add_child(e)
		if e.has_method("configure"):
			e.call("configure", int(group.get("hp", 30)), float(group.get("speed", 70.0)))
		await get_tree().create_timer(interval).timeout

func _spawn_pickups(p: Dictionary) -> void:
	var kind := str(p.get("type", "crystal"))
	var count: int = int(p.get("count", 1))
	var size := get_viewport().get_visible_rect().size
	for i in count:
		var x := float(p.get("x", randf_range(50.0, size.x - 50.0)))
		_spawn_pickup(kind, Vector2(round(x), float(p.get("y", -12.0))))

func _spawn_pickup(kind: String, pos: Vector2) -> void:
	if _pickup_root == null:
		return
	var it := PICKUP_SCENE.instantiate() as Node2D
	it.position = pos
	if "kind" in it:
		it.set("kind", kind)
	_pickup_root.add_child(it)

func _spawn_boss() -> void:
	var boss_data: Variant = _data.get("boss")
	if typeof(boss_data) != TYPE_DICTIONARY:
		EventBus.level_cleared.emit()
		return
	var b := BOSS_SCENE.instantiate() as Node2D
	b.position = Vector2(180, -40)
	if b.has_method("setup"):
		b.call("setup", int(boss_data.get("hp", 900)), int(boss_data.get("score", 1200)))
	_enemy_root.add_child(b)

func _on_enemy_killed(score_value: int, pos: Vector2) -> void:
	Game.add_score(score_value)
	if randf() > drop_chance:
		return
	var kind := "crystal"
	if randf() < 0.3:
		kind = "energy"
	_spawn_pickup(kind, pos)
