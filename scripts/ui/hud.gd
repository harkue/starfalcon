extends CanvasLayer
## HUD：血量、分数、火力等级、波次、必杀槽、Boss 血条。
## 全部用等宽字符拼，避免在像素风里堆一堆 Control 布局。

const GAUGE_STEPS := 10
const BOSS_STEPS := 24

@onready var _hp: Label = $Root/HP
@onready var _score: Label = $Root/Score
@onready var _power: Label = $Root/Power
@onready var _wave: Label = $Root/Wave
@onready var _bomb: Label = $Root/Bomb
@onready var _boss: Label = $Root/BossBar
@onready var _flash: ColorRect = $Root/Flash

func _ready() -> void:
	EventBus.wave_changed.connect(_on_wave)
	EventBus.weapon_changed.connect(_on_weapon)
	EventBus.bomb_energy.connect(_on_bomb)
	EventBus.boss_spawned.connect(_on_boss_spawned)
	EventBus.boss_hp_changed.connect(_on_boss_hp)
	EventBus.boss_phase.connect(_on_boss_phase)
	EventBus.boss_died.connect(_on_boss_died)
	EventBus.player_hit.connect(_on_player_hit)
	EventBus.bomb_fired.connect(_on_bomb_fired)
	_boss.visible = false
	var p := get_tree().get_first_node_in_group("player")
	if p != null and p.has_signal("hp_changed"):
		p.hp_changed.connect(_on_hp)
		_on_hp(int(p.get("hp")), int(p.get("max_hp")))
	_on_weapon(1)
	_on_bomb(0.0)
	_refresh_score()

func _process(_delta: float) -> void:
	_refresh_score()

func _refresh_score() -> void:
	_score.text = "SCORE %06d" % Game.score

func _on_hp(hp: int, max_hp: int) -> void:
	var s := ""
	for i in max_hp:
		s += "#" if i < hp else "-"
	_hp.text = "HP " + s

func _on_weapon(level: int) -> void:
	_power.text = "PWR %d" % level

func _on_wave(index: int, total: int) -> void:
	_wave.text = "WAVE %d/%d  %s" % [index, total, str(Game.LEVEL_NAMES.get(Game.current_level, ""))]

func _on_bomb(ratio: float) -> void:
	var filled := int(round(clampf(ratio, 0.0, 1.0) * GAUGE_STEPS))
	var s := ""
	for i in GAUGE_STEPS:
		s += "#" if i < filled else "-"
	_bomb.text = "BOMB " + s
	_bomb.modulate = Color(1, 1, 0.55) if filled >= GAUGE_STEPS else Color(1, 1, 1)

func _on_boss_spawned(_max_hp: int) -> void:
	_boss.visible = true
	_boss.text = "BOSS " + "#".repeat(BOSS_STEPS) + "  P1"

func _on_boss_hp(hp: int, max_hp: int) -> void:
	var ratio := float(hp) / float(maxi(1, max_hp))
	var filled := int(round(ratio * BOSS_STEPS))
	_boss.text = "BOSS " + "#".repeat(filled) + "-".repeat(BOSS_STEPS - filled)

func _on_boss_phase(phase: int) -> void:
	_boss.text = _boss.text.split("  P")[0] + "  P%d" % phase

func _on_boss_died() -> void:
	_boss.visible = false

func _on_bomb_fired() -> void:
	var t := create_tween()
	t.tween_property(_flash, "modulate:a", 0.75 * float(Game.settings.get("flash", 1.0)), 0.06)
	t.tween_property(_flash, "modulate:a", 0.0, 0.28)

func _on_player_hit() -> void:
	var t := create_tween()
	t.tween_property(_flash, "modulate:a", 0.45 * float(Game.settings.get("flash", 1.0)), 0.05)
	t.tween_property(_flash, "modulate:a", 0.0, 0.15)
