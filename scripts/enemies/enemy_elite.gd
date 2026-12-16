extends "res://scripts/enemies/enemy_base.gd"
## 精英机：血厚、慢速下压，交替扇形与三连瞄准。掉率与分值都更高。

@export var fan_interval: float = 1.7
@export var aim_interval: float = 2.9
@export var amplitude: float = 46.0

var _t := 0.0
var _fan_t := 0.9
var _aim_t := 2.0
var _base_x := 0.0

func _ready() -> void:
	super._ready()
	_base_x = position.x

func _physics_process(delta: float) -> void:
	_t += delta
	position.y += speed * 0.4 * delta
	position.x = round(_base_x + sin(_t * 0.7) * amplitude)
	_offscreen()

	_fan_t -= delta
	_aim_t -= delta
	if _fan_t <= 0.0:
		_fan_t = fan_interval
		for deg in [-30.0, -15.0, 0.0, 15.0, 30.0]:
			_spawn_bullet(Vector2(0, 1).rotated(deg_to_rad(deg)), 115.0)
	if _aim_t <= 0.0:
		_aim_t = aim_interval
		var dir := (_player_pos() - global_position).normalized()
		for i in 3:
			_spawn_bullet(dir.rotated(deg_to_rad(-8.0 + 8.0 * float(i))), 150.0)
