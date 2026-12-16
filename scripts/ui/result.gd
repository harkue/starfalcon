extends Control
## 结算：评级、分数拆解、重玩 / 下一关。

const Kit := preload("res://scripts/ui/ui_kit.gd")

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.09, 1)
	bg.size = Vector2(360, 640)
	add_child(bg)

	var r := Game.last_result
	if r.is_empty():
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
		return

	var cleared: bool = bool(r.get("cleared", false))
	Kit.label(self, "关卡完成" if cleared else "战机损毁", 28, Vector2(0, 70))
	Kit.label(self, str(Game.LEVEL_NAMES.get(str(r.get("level", "")), "")), 12, Vector2(0, 108))
	Kit.label(self, str(r.get("grade", "-")), 64, Vector2(0, 132))

	var y := 250.0
	_restart_row(self, "击杀与擦弹", int(r.get("score", 0)), y)
	y += 26.0
	_restart_row(self, "剩余血量 ×500", int(r.get("hp_left", 0)) * 500, y)
	y += 26.0
	_restart_row(self, "用时奖励", int(r.get("time_bonus", 0)), y)
	y += 26.0
	_restart_row(self, "总分", int(r.get("total", 0)), y)

	Kit.label(self, "擦弹 %d 次   必杀 %d 次   用时 %.1f 秒" % [
		int(r.get("grazes", 0)), int(r.get("bombs", 0)), float(r.get("time", 0.0))
	], 10, Vector2(0, 400))

	var nxt := Game.next_level_of(str(r.get("level", "")))
	if cleared and nxt != "":
		Kit.button(self, "下一关", Vector2(90, 448), 180, _on_next)
		Kit.button(self, "重玩", Vector2(90, 492), 180, _on_retry)
	else:
		Kit.button(self, "重玩", Vector2(90, 448), 180, _on_retry)
	Kit.button(self, "返回选关", Vector2(90, 536), 180, _on_back)

func _restart_row(parent: Node, key: String, value: int, y: float) -> void:
	var l := Kit.label(parent, "%s    %d" % [key, value], 14, Vector2(0, y))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _on_retry() -> void:
	Audio.play("ui")
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_next() -> void:
	Audio.play("ui")
	var nxt := Game.next_level_of(Game.current_level)
	if nxt != "":
		Game.current_level = nxt
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_back() -> void:
	Audio.play("ui")
	get_tree().change_scene_to_file("res://scenes/ui/level_select.tscn")
