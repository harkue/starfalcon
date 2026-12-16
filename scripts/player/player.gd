extends Area2D
## 玩家战机（像素风 360×640 基准）。
## 移速 160 px/s、判定 3×3 px、闪避 0.25s/冷却 2s、无敌 1.2s、3 格血。
## 主炮 5 级、副武器带冷却、必杀清弹。

signal hp_changed(hp: int, max_hp: int)

const GRAZE_FX := preload("res://scenes/fx/graze_fx.tscn")

## 每级射击间隔（秒），对应 PRD 4.2 的 8～9 发/秒
const FIRE_INTERVAL := [0.125, 0.125, 0.111, 0.111, 0.111]
const MAX_LEVEL := 5

@export var speed: float = 160.0
@export var focus_scale: float = 0.45
@export var dash_speed: float = 450.0
@export var dash_time: float = 0.25
@export var dash_cooldown: float = 2.0
@export var invuln_time: float = 1.2
@export var sub_cooldown: float = 3.0
@export var max_hp: int = 3
@export var auto_fire: bool = true
@export var bullet_scene: PackedScene

var hp: int = 0
var weapon_level: int = 1
var bomb_energy: float = 0.0

var _fire_cd: float = 0.0
var _dash_cd: float = 0.0
var _dash_left: float = 0.0
var _invuln: float = 0.0
var _sub_cd: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _pool: Node = null
var _alive := true

@onready var _visual: Polygon2D = $Visual
@onready var _hit_dot: Polygon2D = $HitDot
@onready var _graze: Area2D = $GrazeZone

func _ready() -> void:
	hp = max_hp
	add_to_group("player")
	var size := get_viewport_rect().size
	position = Vector2(size.x * 0.5, size.y - 90.0).floor()
	_pool = get_tree().get_first_node_in_group("player_bullet_pool")
	area_entered.connect(_on_area_entered)
	_graze.area_entered.connect(_on_graze)
	EventBus.enemy_killed.connect(_on_kill_energy)
	hp_changed.emit(hp, max_hp)
	EventBus.weapon_changed.emit(weapon_level)
	EventBus.bomb_energy.emit(0.0)

func _process(delta: float) -> void:
	if not _alive:
		return
	_tick_timers(delta)
	_move(delta)
	_handle_fire()
	_handle_subweapon()
	_handle_bomb()

func _tick_timers(delta: float) -> void:
	_fire_cd = maxf(_fire_cd - delta, 0.0)
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	_dash_left = maxf(_dash_left - delta, 0.0)
	_sub_cd = maxf(_sub_cd - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)

	if _invuln > 0.0:
		_visual.modulate.a = 0.35 if int(_invuln * 10.0) % 2 == 0 else 1.0
	else:
		_visual.modulate.a = 1.0

	var focusing := Input.is_action_pressed("focus")
	_hit_dot.visible = focusing

func _move(delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")

	if Input.is_action_just_pressed("dash") and _dash_cd <= 0.0 and dir.length() > 0.1:
		_dash_left = dash_time
		_dash_cd = dash_cooldown
		_dash_dir = dir.normalized()
		_invuln = maxf(_invuln, dash_time + 0.15)
		Audio.play("graze")

	if _dash_left > 0.0:
		position += _dash_dir * dash_speed * delta
	else:
		var spd := speed * (focus_scale if Input.is_action_pressed("focus") else 1.0)
		position += dir * spd * delta

	var size := get_viewport_rect().size
	var margin := 14.0
	position = position.clamp(Vector2(margin, margin), size - Vector2(margin, margin)).round()

## 主炮 5 级：单列 → 双列 → 双列+中心 → 三列扇形 → 三列+外侧
func _handle_fire() -> void:
	if _fire_cd > 0.0:
		return
	var want := auto_fire or Input.is_action_pressed("shoot")
	if not want:
		return
	_fire_cd = FIRE_INTERVAL[clampi(weapon_level - 1, 0, MAX_LEVEL - 1)]
	var origin := global_position + Vector2(0, -15)
	match weapon_level:
		1:
			_spawn_bullet(origin, Vector2(0, -1), 8)
		2:
			_spawn_bullet(origin + Vector2(-3, 0), Vector2(0, -1), 8)
			_spawn_bullet(origin + Vector2(3, 0), Vector2(0, -1), 8)
		3:
			_spawn_bullet(origin + Vector2(-3, 0), Vector2(0, -1), 8)
			_spawn_bullet(origin + Vector2(3, 0), Vector2(0, -1), 8)
			_spawn_bullet(origin, Vector2(0, -1), 8)
		4:
			for deg in [-6.0, 0.0, 6.0]:
				_spawn_bullet(origin, Vector2(0, -1).rotated(deg_to_rad(deg)), 8)
		_:
			for deg in [-22.0, -10.0, 0.0, 10.0, 22.0]:
				_spawn_bullet(origin, Vector2(0, -1).rotated(deg_to_rad(deg)), 8)
	Audio.play("shoot")

func _handle_subweapon() -> void:
	if _sub_cd > 0.0 or not Input.is_action_just_pressed("subweapon"):
		return
	_sub_cd = sub_cooldown
	var origin := global_position + Vector2(0, -12)
	for deg in [-26.0, 0.0, 26.0]:
		_spawn_bullet(origin, Vector2(0, -1).rotated(deg_to_rad(deg)), 12, 400.0)
	Audio.play("shoot")

func _handle_bomb() -> void:
	if not Input.is_action_just_pressed("bomb"):
		return
	if bomb_energy < 100.0:
		return
	bomb_energy = 0.0
	Game.bombs_used += 1
	EventBus.bomb_energy.emit(0.0)
	EventBus.bomb_fired.emit()
	Audio.play("bomb")
	_invuln = maxf(_invuln, 0.6)
	for b in get_tree().get_nodes_in_group("enemy_bullet"):
		if b.has_method("consume"):
			b.call("consume")
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.has_method("take_damage"):
			e.call("take_damage", 120)

func _spawn_bullet(pos: Vector2, dir: Vector2, dmg: int, spd: float = 500.0) -> void:
	if _pool == null:
		_pool = get_tree().get_first_node_in_group("player_bullet_pool")
	if _pool == null or bullet_scene == null:
		return
	var b := _pool.acquire() as Node2D
	if b == null:
		return
	b.global_position = pos.round()
	b.call("setup", dir, dmg, spd, "player")

func _on_area_entered(area: Area2D) -> void:
	if not _alive:
		return
	if area.is_in_group("enemy_bullet"):
		if area.has_method("consume"):
			area.call("consume")
		take_damage(1)
	elif area.is_in_group("pickup"):
		area.call("collect", self)
	elif area.is_in_group("enemy"):
		take_damage(1)

func _on_kill_energy(_score_value: int, _pos: Vector2) -> void:
	_add_energy(2.0)

func _on_graze(area: Area2D) -> void:
	if not _alive or area == null:
		return
	if not area.is_in_group("enemy_bullet"):
		return
	Game.grazes += 1
	Game.add_score(5)
	_add_energy(0.4)
	EventBus.graze.emit(area.global_position)
	Audio.play("graze")
	var fx := GRAZE_FX.instantiate() as Node2D
	fx.global_position = area.global_position
	get_parent().add_child(fx)

func _add_energy(amount: float) -> void:
	var before := bomb_energy
	bomb_energy = clampf(bomb_energy + amount, 0.0, 100.0)
	if not is_equal_approx(before, bomb_energy):
		EventBus.bomb_energy.emit(bomb_energy / 100.0)

func collect(kind: String) -> void:
	match kind:
		"crystal":
			if weapon_level < MAX_LEVEL:
				weapon_level += 1
				EventBus.weapon_changed.emit(weapon_level)
			Game.add_score(20)
		"repair":
			hp = mini(max_hp, hp + 1)
			hp_changed.emit(hp, max_hp)
		"energy":
			_add_energy(25.0)
	Audio.play("pickup")
	EventBus.pickup_taken.emit(kind)

func take_damage(amount: int) -> void:
	if not _alive or _invuln > 0.0:
		return
	hp -= amount
	_invuln = invuln_time
	hp_changed.emit(hp, max_hp)
	EventBus.player_hit.emit()
	Audio.play("hit")
	if hp <= 0:
		die()

func die() -> void:
	_alive = false
	set_process(false)
	hide()
	EventBus.player_died.emit()
	Audio.play("explode")

func is_alive() -> bool:
	return _alive
