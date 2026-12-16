extends RefCounted
## 代码搭 UI 的小工具，菜单场景共用。像素风下统一字号与间距。

const W := 360.0
const H := 640.0

static func label(parent: Node, text: String, size: int, pos: Vector2, width: float = W) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.position = pos
	l.size = Vector2(width, float(size) + 8.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l

static func button(parent: Node, text: String, pos: Vector2, w: float = 180.0, on_press: Callable = Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = Vector2(w, 34.0)
	b.add_theme_font_size_override("font_size", 16)
	if on_press.is_valid():
		b.pressed.connect(on_press)
	parent.add_child(b)
	return b
