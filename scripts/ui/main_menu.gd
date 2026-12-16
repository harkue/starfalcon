extends Control
## 主菜单。UI 全部代码搭，避免 .tscn 布局在无引擎环境下出错。

const Kit := preload("res://scripts/ui/ui_kit.gd")
const LEVEL_SCENE := "res://scenes/ui/level_select.tscn"

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.09, 1)
	bg.size = Vector2(360, 640)
	add_child(bg)

	Kit.label(self, "星隼突击", 40, Vector2(0, 120))
	Kit.label(self, "S T A R F A L C O N", 12, Vector2(0, 180))
	Kit.label(self, "纵向弹幕 · 像素风", 12, Vector2(0, 470))

	Kit.button(self, "开始出击", Vector2(90, 250), 180, _on_start)
	Kit.button(self, "关卡选择", Vector2(90, 296), 180, _on_select)
	Kit.button(self, "退出", Vector2(90, 342), 180, _on_quit)

	Audio.play_bgm()

func _on_start() -> void:
	Audio.play("ui")
	Game.current_level = "L01"
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_select() -> void:
	Audio.play("ui")
	get_tree().change_scene_to_file(LEVEL_SCENE)

func _on_quit() -> void:
	Audio.play("ui")
	get_tree().quit()
