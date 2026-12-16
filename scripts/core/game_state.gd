extends Node
## 运行时状态 + 存档。存档只在结算时写盘（PRD 6.4），战斗中不碰磁盘。

const SAVE_PATH := "user://save.cfg"
const LEVELS := ["L01", "L02", "L03"]
const LEVEL_NAMES := {
	"L01": "陨石带",
	"L02": "残骸航道",
	"L03": "旗舰核心",
}
const LEVEL_TARGET := {"L01": 3200, "L02": 4200, "L03": 5200}

var current_level := "L01"
var score := 0
var grazes := 0
var bombs_used := 0
var run_time := 0.0
var last_result := {}
var settings := {"volume": 1.0, "shake": true, "flash": 1.0}

var _unlocked := {"L01": true}
var _best := {}

func _ready() -> void:
	load_save()

func apply_settings() -> void:
	Audio.master_volume = float(settings.get("volume", 1.0))

func reset_run(level_id: String) -> void:
	current_level = level_id
	score = 0
	grazes = 0
	bombs_used = 0
	run_time = 0.0

func add_score(n: int) -> void:
	score = maxi(0, score + n)

func is_unlocked(level_id: String) -> bool:
	return _unlocked.get(level_id, false)

func unlock(level_id: String) -> void:
	_unlocked[level_id] = true

func best_of(level_id: String) -> Dictionary:
	return _best.get(level_id, {})

func next_level_of(level_id: String) -> String:
	var i := LEVELS.find(level_id)
	if i >= 0 and i + 1 < LEVELS.size():
		return LEVELS[i + 1]
	return ""

## 结算：分数 + 剩余血量 ×500 + 用时奖励，按关卡目标分换算评级。
func finish_run(level_id: String, hp_left: int) -> Dictionary:
	var time_bonus := maxi(0, 300 - int(run_time * 2.0))
	var total := score + hp_left * 500 + time_bonus
	var target: int = LEVEL_TARGET.get(level_id, 3000)
	var ratio := float(total) / float(target)
	var grade := "C"
	if ratio >= 0.9:
		grade = "S"
	elif ratio >= 0.75:
		grade = "A"
	elif ratio >= 0.55:
		grade = "B"
	var result := {
		"level": level_id,
		"score": score,
		"total": total,
		"time_bonus": time_bonus,
		"hp_left": hp_left,
		"grazes": grazes,
		"bombs": bombs_used,
		"time": run_time,
		"grade": grade,
	}
	last_result = result
	_record_best(level_id, total, grade)
	var nxt := next_level_of(level_id)
	if nxt != "":
		unlock(nxt)
	save_save()
	return result

func _record_best(level_id: String, total: int, grade: String) -> void:
	var cur := best_of(level_id)
	if cur.is_empty() or int(cur.get("total", 0)) < total:
		_best[level_id] = {"total": total, "grade": grade}

func save_save() -> void:
	var cfg := ConfigFile.new()
	for id in LEVELS:
		cfg.set_value("unlocked", id, bool(_unlocked.get(id, false)))
		var b := best_of(id)
		if not b.is_empty():
			cfg.set_value("best", id, int(b.get("total", 0)))
			cfg.set_value("grade", id, str(b.get("grade", "")))
	for k in settings.keys():
		cfg.set_value("settings", k, settings[k])
	cfg.save(SAVE_PATH)

func load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for k in settings.keys():
		if cfg.has_section_key("settings", k):
			settings[k] = cfg.get_value("settings", k, settings[k])
	for id in LEVELS:
		if cfg.has_section_key("unlocked", id):
			_unlocked[id] = bool(cfg.get_value("unlocked", id, false))
		if cfg.has_section_key("best", id):
			_best[id] = {
				"total": int(cfg.get_value("best", id, 0)),
				"grade": str(cfg.get_value("grade", id, "")),
			}
