extends Control
## 选关：三个关卡按钮，未解锁显示锁定，已通关显示最高评级。

const Kit := preload("res://scripts/ui/ui_kit.gd")

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.09, 1)
	bg.size = Vector2(360, 640)
	add_child(bg)

	Kit.label(self, "选择关卡", 24, Vector2(0, 80))

	var y := 170.0
	for i in Game.LEVELS.size():
		var id: String = Game.LEVELS[i]
		var name: String = str(Game.LEVEL_NAMES.get(id, id))
		var unlocked := Game.is_unlocked(id)
		var best := Game.best_of(id)
		var text := "%d  %s" % [i + 1, name]
		if not unlocked:
			text = "%d  %s（锁定）" % [i + 1, name]
		elif not best.is_empty():
			text = "%d  %s  %s" % [i + 1, name, str(best.get("grade", ""))]
		var b := Kit.button(self, text, Vector2(70, y), 220, _on_pick.bind(id))
		b.disabled = not unlocked
		y += 56.0

	Kit.button(self, "返回", Vector2(90, 560), 180, _on_back)

func _on_pick(id: String) -> void:
	Audio.play("ui")
	Game.current_level = id
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_back() -> void:
	Audio.play("ui")
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
