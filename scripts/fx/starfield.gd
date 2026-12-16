extends Node2D
## 四层星空：靠 region_rect 平移做无限滚动。
## 相机固定，Parallax2D 只跟随相机，这里直接改 region 偏移更可控。

const TILE := 128.0
const FACTORS := [0.15, 0.3, 0.62, 1.6]
const SPEED := 46.0

var _layers: Array[Sprite2D] = []

func _ready() -> void:
	for c in get_children():
		if c is Sprite2D:
			_layers.append(c)

func _process(delta: float) -> void:
	for i in _layers.size():
		var s := _layers[i]
		var f: float = FACTORS[i] if i < FACTORS.size() else 1.0
		var r: Rect2 = s.region_rect
		r.position.y = fmod(r.position.y + SPEED * f * delta, TILE)
		s.region_rect = r
