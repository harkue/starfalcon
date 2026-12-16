extends CanvasLayer
## 暂停 + 设置。树暂停时仍要能接收输入，所以 process_mode 设为 ALWAYS。

var _panel: Control
var _volume_btn: Button
var _shake_btn: Button
var _flash_btn: Button

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false

func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.82)
	dim.size = Vector2(360, 640)
	_panel.add_child(dim)

	var title := Label.new()
	title.text = "暂 停"
	title.add_theme_font_size_override("font_size", 28)
	title.position = Vector2(0, 140)
	title.size = Vector2(360, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(title)

	_make_button("继续", 240, _on_resume)
	_volume_btn = _make_button("", 286, _on_volume)
	_shake_btn = _make_button("", 332, _on_shake)
	_flash_btn = _make_button("", 378, _on_flash)
	_make_button("返回选关", 440, _on_back)
	_refresh_labels()

func _make_button(text: String, y: float, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = Vector2(90, y)
	b.size = Vector2(180, 32)
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(cb)
	_panel.add_child(b)
	return b

func _refresh_labels() -> void:
	_volume_btn.text = "音量  %d%%" % int(round(Game.settings.get("volume", 1.0) * 100.0))
	_shake_btn.text = "镜头震动  %s" % ("开" if bool(Game.settings.get("shake", true)) else "关")
	_flash_btn.text = "闪光强度  %d%%" % int(round(Game.settings.get("flash", 1.0) * 100.0))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle()
		get_viewport().set_input_as_handled()

func _toggle() -> void:
	visible = not visible
	get_tree().paused = visible
	Audio.play("ui")

func _on_resume() -> void:
	Audio.play("ui")
	visible = false
	get_tree().paused = false

func _on_volume() -> void:
	Audio.play("ui")
	var v := float(Game.settings.get("volume", 1.0))
	if v >= 0.99:
		v = 0.6
	elif v >= 0.59:
		v = 0.3
	else:
		v = 1.0
	Game.settings["volume"] = v
	Game.apply_settings()
	_refresh_labels()

func _on_shake() -> void:
	Audio.play("ui")
	Game.settings["shake"] = not bool(Game.settings.get("shake", true))
	_refresh_labels()

func _on_flash() -> void:
	Audio.play("ui")
	var f := float(Game.settings.get("flash", 1.0))
	if f >= 0.99:
		f = 0.5
	elif f >= 0.49:
		f = 0.2
	else:
		f = 1.0
	Game.settings["flash"] = f
	_refresh_labels()

func _on_back() -> void:
	Audio.play("ui")
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/level_select.tscn")
