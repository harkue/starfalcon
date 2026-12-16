extends Area2D
## 敌机基类：血量、受击闪白、死亡结算与掉落。子类只管移动与开火。

@export var max_hp: int = 30
@export var speed: float = 70.0
@export var score_value: int = 10

var hp: int = 0
var _dead := false

@onready var _visual: Polygon2D = $Visual

func _ready() -> void:
	hp = max_hp
	add_to_group("enemy")

func configure(hp_value: int, fall_speed: float) -> void:
	max_hp = hp_value
	speed = fall_speed
	hp = hp_value

func take_damage(amount: int) -> void:
	if _dead:
		return
	hp -= amount
	_blink()
	if hp <= 0:
		_die()

func _blink() -> void:
	_visual.modulate = Color(1.7, 1.7, 1.7)
	var t := create_tween()
	t.tween_property(_visual, "modulate", Color(1, 1, 1), 0.08)

func _die() -> void:
	_dead = true
	EventBus.enemy_killed.emit(score_value, global_position)
	Audio.play("explode")
	queue_free()

func _spawn_bullet(dir: Vector2, spd: float) -> void:
	var pool := get_tree().get_first_node_in_group("enemy_bullet_pool")
	if pool == null:
		return
	var b := pool.call("acquire") as Node2D
	if b == null:
		return
	b.global_position = (global_position + dir.normalized() * 12.0).round()
	b.call("setup", dir, 1, spd, "enemy")

func _player_pos() -> Vector2:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return global_position + Vector2(0, 100)
	return p.global_position

func _offscreen() -> void:
	if position.y > get_viewport_rect().size.y + 40.0:
		queue_free()
