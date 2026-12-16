extends Area2D
## 掉落物：能量晶体（升一级火力）/ 修复包（回 1 格血）/ 能量块（必杀 +25%）。
## 只往下方漂，出屏或超时自动回收。

@export var kind: String = "crystal"
@export var fall_speed: float = 55.0
@export var life: float = 14.0

var _t := 0.0
var _taken := false
var _base_x := 0.0

@onready var _visual: Polygon2D = $Visual

func _ready() -> void:
	add_to_group("pickup")
	_base_x = position.x
	_build_visual()
	area_entered.connect(_on_area_entered)

func _build_visual() -> void:
	match kind:
		"repair":
			_visual.color = Color(0.45, 1.0, 0.6, 1)
			_visual.polygon = PackedVector2Array([
				-1.5, -5, 1.5, -5, 1.5, -1.5, 5, -1.5, 5, 1.5, 1.5, 1.5,
				1.5, 5, -1.5, 5, -1.5, 1.5, -5, 1.5, -5, -1.5, -1.5, -1.5,
			])
		"energy":
			_visual.color = Color(1.0, 0.85, 0.35, 1)
			_visual.polygon = PackedVector2Array([-3, -5, 3, -5, 3, 5, -3, 5])
		_:
			_visual.color = Color(0.35, 0.95, 1.0, 1)
			_visual.polygon = PackedVector2Array([0, -6, 5, 0, 0, 6, -5, 0])

func _physics_process(delta: float) -> void:
	_t += delta
	position.y += fall_speed * delta
	position.x = round(_base_x + sin(_t * 2.0) * 6.0)
	if position.y > get_viewport_rect().size.y + 20.0 or _t > life:
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if _taken or not area.is_in_group("player"):
		return
	_taken = true
	if area.has_method("collect"):
		area.call("collect", kind)
	queue_free()
