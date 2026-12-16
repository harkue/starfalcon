extends Node2D
## 关卡场景总控：起 BGM、跑波次、结算。

@export var level_path_template := "res://data/levels/%s.json"

@onready var _spawner: Node = $World/WaveSpawner
@onready var _hud: CanvasLayer = $HUD

var _finished := false
var _shake_t := 0.0
var _shake_amp := 0.0

func _ready() -> void:
	Game.reset_run(Game.current_level)
	EventBus.player_died.connect(_on_player_died)
	EventBus.boss_died.connect(_on_boss_died)
	EventBus.level_cleared.connect(_on_level_cleared)
	EventBus.player_hit.connect(_on_shake_request)
	EventBus.bomb_fired.connect(_on_shake_request)
	EventBus.boss_died.connect(_on_shake_request)
	Audio.play_bgm()
	var path := level_path_template % Game.current_level
	_spawner.call("start", path)

func _process(delta: float) -> void:
	if not _finished:
		Game.run_time += delta
	_tick_shake(delta)

func _on_shake_request() -> void:
	_shake(4.0, 0.22)

func _shake(amp: float, duration: float) -> void:
	if not bool(Game.settings.get("shake", true)):
		return
	_shake_amp = amp
	_shake_t = maxf(_shake_t, duration)

func _tick_shake(delta: float) -> void:
	var world := $World as Node2D
	if world == null:
		return
	if _shake_t > 0.0:
		_shake_t = maxf(_shake_t - delta, 0.0)
		var a := _shake_amp * (_shake_t / 0.22)
		world.position = Vector2(randf_range(-a, a), randf_range(-a, a)).round()
	elif world.position != Vector2.ZERO:
		world.position = Vector2.ZERO

func _on_boss_died() -> void:
	_finish(true, 2.2)

func _on_level_cleared() -> void:
	_finish(true, 1.2)

func _on_player_died() -> void:
	Audio.stop_bgm()
	_finish(false, 1.8)

func _finish(cleared: bool, delay: float) -> void:
	if _finished:
		return
	_finished = true
	await get_tree().create_timer(delay).timeout
	var hp_left := 0
	var p := get_tree().get_first_node_in_group("player")
	if p != null:
		hp_left = maxi(0, int(p.get("hp")))
	if cleared:
		var r := Game.finish_run(Game.current_level, hp_left)
		r["cleared"] = true
		Game.last_result = r
	else:
		Game.last_result = {
			"level": Game.current_level,
			"cleared": false,
			"score": Game.score,
			"total": Game.score,
			"time_bonus": 0,
			"hp_left": 0,
			"grazes": Game.grazes,
			"bombs": Game.bombs_used,
			"time": Game.run_time,
			"grade": "-",
		}
	get_tree().change_scene_to_file("res://scenes/ui/result.tscn")
