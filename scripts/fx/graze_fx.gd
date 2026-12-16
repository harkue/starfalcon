extends Node2D
## 擦弹反馈：一个亮点，0.22 秒放大淡出。像素风下比粒子系统更准。

@onready var _dot: Polygon2D = $Dot

func _ready() -> void:
	z_index = 5
	var t := create_tween()
	t.tween_property(_dot, "scale", Vector2(2.2, 2.2), 0.22)
	t.parallel().tween_property(_dot, "modulate:a", 0.0, 0.22)
	t.tween_callback(queue_free)
