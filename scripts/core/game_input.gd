extends Node
## 运行时注册输入映射，避免手写 project.godot 的 InputEvent 序列化。
## 键位按 PRD 第 3 节：移动 WASD/方向键、精准 Ctrl、闪避 空格/Shift、
## 副武器 J 或鼠标右键、必杀 Q、暂停 ESC。

func _enter_tree() -> void:
	_bind_key("move_left", [KEY_A, KEY_LEFT])
	_bind_key("move_right", [KEY_D, KEY_RIGHT])
	_bind_key("move_up", [KEY_W, KEY_UP])
	_bind_key("move_down", [KEY_S, KEY_DOWN])
	_bind_key("shoot", [KEY_Z])
	_bind_key("focus", [KEY_CTRL])
	_bind_key("dash", [KEY_SPACE, KEY_SHIFT])
	_bind_key("subweapon", [KEY_J])
	_bind_key("bomb", [KEY_Q])
	_bind_key("pause", [KEY_ESCAPE])
	_bind_mouse("subweapon", MOUSE_BUTTON_RIGHT)
	_bind_mouse("shoot", MOUSE_BUTTON_LEFT)

func _bind_key(action: String, keys: Array) -> void:
	_ensure(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)

func _bind_mouse(action: String, button: int) -> void:
	_ensure(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)

func _ensure(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
