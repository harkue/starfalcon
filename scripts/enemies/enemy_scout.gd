extends "res://scripts/enemies/enemy_base.gd"
## 侦察机：俯冲 + 轻微横摆 + 定时瞄准点射。

@export var shoot_interval: float = 1.8
@export var amplitude: float = 20.0

var _t := 0.0
var _shoot_t := 0.0
var _base_x := 0.0

func _ready() -> void:
	super._ready()
	_base_x = position.x
	_shoot_t = randf_range(0.5, shoot_interval)

func _physics_process(delta: float) -> void:
	_t += delta
	position.y += speed * delta
	position.x = round(_base_x + sin(_t * 2.2) * amplitude)
	_offscreen()

	_shoot_t -= delta
	if _shoot_t <= 0.0:
		_shoot_t = shoot_interval
		_spawn_bullet((_player_pos() - global_position).normalized(), 130.0)
