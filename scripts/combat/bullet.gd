extends Area2D
## 通用子弹：直线飞行 + 出屏回收。玩家弹与敌弹共用，靠 tag 区分。

@export var speed: float = 900.0
@export var damage: int = 8
@export var is_enemy: bool = false

var tag: String = "player"
var _dir: Vector2 = Vector2(0, -1)

func setup(dir: Vector2, dmg: int, spd: float, who: String) -> void:
	_dir = dir.normalized()
	damage = dmg
	speed = spd
	tag = who
	rotation = _dir.angle() + PI * 0.5

func _ready() -> void:
	if is_enemy:
		add_to_group("enemy_bullet")
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	position += _dir * speed * delta
	var size := get_viewport_rect().size
	if position.y < -80.0 or position.y > size.y + 80.0 \
			or position.x < -80.0 or position.x > size.x + 80.0:
		_recycle()

func _on_area_entered(area: Area2D) -> void:
	if tag != "player":
		return
	if area.is_in_group("enemy") and area.has_method("take_damage"):
		area.call("take_damage", damage)
		_recycle()

func consume() -> void:
	_recycle()

func _recycle() -> void:
	var p := get_parent()
	if p != null and p.has_method("release"):
		p.call("release", self)
	else:
		queue_free()
