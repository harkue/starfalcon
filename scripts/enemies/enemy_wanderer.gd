extends "res://scripts/enemies/enemy_base.gd"
## 游荡者：横向大幅摆动，三向扇形。移动慢，压的是走位空间。

@export var shoot_interval: float = 2.2
@export var amplitude: float = 70.0

var _t := 0.0
var _shoot_t := 0.0
var _base_x := 0.0

func _ready() -> void:
	super._ready()
	_base_x = position.x
	_shoot_t = randf_range(0.8, shoot_interval)

func _physics_process(delta: float) -> void:
	_t += delta
	position.y += speed * 0.55 * delta
	position.x = round(_base_x + sin(_t * 1.1) * amplitude)
	_offscreen()

	_shoot_t -= delta
	if _shoot_t <= 0.0:
		_shoot_t = shoot_interval
		var dir := (_player_pos() - global_position).normalized()
		for deg in [-18.0, 0.0, 18.0]:
			_spawn_bullet(dir.rotated(deg_to_rad(deg)), 110.0)
