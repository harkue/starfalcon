extends "res://scripts/enemies/enemy_base.gd"
## 炮台：进场后停在顶部定点，定时打环形弹。不打它就一直烦。

@export var hold_y: float = 70.0
@export var shoot_interval: float = 2.6
@export var stay_time: float = 20.0

var _t := 0.0
var _shoot_t := 1.2
var _base_x := 0.0

func _ready() -> void:
	super._ready()
	_base_x = position.x
	position.y = -20.0

func _physics_process(delta: float) -> void:
	_t += delta
	if position.y < hold_y:
		position.y = minf(hold_y, position.y + 60.0 * delta)
	position.x = round(_base_x + sin(_t * 0.9) * 10.0)
	if _t > stay_time:
		queue_free()
		return

	_shoot_t -= delta
	if _shoot_t <= 0.0:
		_shoot_t = shoot_interval
		for i in 8:
			var a := TAU * float(i) / 8.0 + _t
			_spawn_bullet(Vector2(cos(a), sin(a)), 95.0)
