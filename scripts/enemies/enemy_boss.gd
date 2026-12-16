extends Area2D
## 一阶段 Boss：入场 → 三阶段弹幕 → 死亡。
## 血量分三段，跨段时清屏 + 短暂无敌；所有弹幕都从 enemy_bullet_pool 取。

@export var max_hp: int = 900
@export var entry_y: float = 110.0
@export var sway_px: float = 70.0
@export var score_value: int = 1200

var hp: int = 0
var phase: int = 1
var _t := 0.0
var _entering := true
var _invuln := 0.0
var _ring_cd := 2.4
var _fan_cd := 1.4
var _spiral_cd := 0.12
var _spiral_angle := 0.0
var _dead := false
var _center_x := 180.0

@onready var _visual: Polygon2D = $Visual

func _ready() -> void:
	hp = max_hp
	_center_x = position.x
	add_to_group("enemy")
	add_to_group("boss")
	EventBus.boss_spawned.emit(max_hp)
	EventBus.boss_hp_changed.emit(hp, max_hp)
	Audio.play("warn")

func setup(hp_value: int, score: int = 1200) -> void:
	max_hp = hp_value
	score_value = score

func _physics_process(delta: float) -> void:
	if _dead:
		return
	_t += delta
	_invuln = maxf(_invuln - delta, 0.0)

	if _entering:
		position.y = move_toward(position.y, entry_y, 90.0 * delta)
		if position.y >= entry_y - 0.5:
			_entering = false
		return

	position.x = round(_center_x + sin(_t * 0.8) * sway_px)
	position.y = round(entry_y + sin(_t * 1.7) * 8.0)

	_ring_cd -= delta
	_fan_cd -= delta
	_spiral_cd -= delta

	if _fan_cd <= 0.0:
		_fan_cd = _fan_interval()
		_fan()
	if _ring_cd <= 0.0:
		_ring_cd = _ring_interval()
		_ring()
	if phase >= 3 and _spiral_cd <= 0.0:
		_spiral_cd = 0.14
		_spiral()

func _fan_interval() -> float:
	match phase:
		1: return 1.5
		2: return 1.2
		_: return 0.85

func _ring_interval() -> float:
	match phase:
		1: return 3.0
		2: return 2.4
		_: return 1.9

func _fan() -> void:
	var count := 3 + phase
	var spread := 34.0
	var dir := Vector2(0, 1)
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p != null:
		dir = (p.global_position - global_position).normalized()
	var step := deg_to_rad(spread) / float(maxi(1, count - 1))
	var start := -deg_to_rad(spread) * 0.5
	for i in count:
		_spawn(dir.rotated(start + step * float(i)), 120.0 + phase * 8.0)

func _ring() -> void:
	var count := 10 + phase * 4
	var offset := _t * 0.7
	for i in count:
		var a := TAU * float(i) / float(count) + offset
		_spawn(Vector2(cos(a), sin(a)), 95.0)

func _spiral() -> void:
	_spiral_angle += 0.55
	for s in [-1.0, 1.0]:
		var a := _spiral_angle * s
		_spawn(Vector2(cos(a), sin(a)), 110.0)

func _spawn(dir: Vector2, spd: float) -> void:
	var pool := get_tree().get_first_node_in_group("enemy_bullet_pool")
	if pool == null:
		return
	var b := pool.call("acquire") as Node2D
	if b == null:
		return
	b.global_position = (global_position + dir * 26.0).round()
	b.call("setup", dir, 1, spd, "enemy")

func take_damage(amount: int) -> void:
	if _dead or _invuln > 0.0:
		return
	hp = maxi(0, hp - amount)
	EventBus.boss_hp_changed.emit(hp, max_hp)
	_visual.modulate = Color(1.6, 1.6, 1.6)
	var t := create_tween()
	t.tween_property(_visual, "modulate", Color(1, 1, 1), 0.08)
	_check_phase()
	if hp <= 0:
		_die()

func _check_phase() -> void:
	var ratio := float(hp) / float(max_hp)
	var want := 1
	if ratio <= 0.34:
		want = 3
	elif ratio <= 0.67:
		want = 2
	if want == phase:
		return
	phase = want
	_invuln = 0.8
	EventBus.boss_phase.emit(phase)
	Audio.play("warn")
	# 换阶段清掉场上敌弹，避免玩家在无敌帧里被上一波弹幕埋掉
	for b in get_tree().get_nodes_in_group("enemy_bullet"):
		if b.has_method("consume"):
			b.call("consume")

func _die() -> void:
	_dead = true
	set_physics_process(false)
	for b in get_tree().get_nodes_in_group("enemy_bullet"):
		if b.has_method("consume"):
			b.call("consume")
	Game.add_score(score_value)
	Audio.play("explode")
	var t := create_tween()
	t.tween_property(_visual, "scale", Vector2(1.8, 1.8), 0.35)
	t.parallel().tween_property(_visual, "modulate:a", 0.0, 0.35)
	await t.finished
	EventBus.boss_died.emit()
	queue_free()
