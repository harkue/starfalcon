extends Node
## 全局事件总线。战斗模块之间不互相引用，只发信号。

signal enemy_killed(score_value: int, pos: Vector2)
signal player_hit
signal player_died
signal graze(pos: Vector2)
signal wave_changed(index: int, total: int)

signal boss_spawned(max_hp: int)
signal boss_hp_changed(hp: int, max_hp: int)
signal boss_phase(phase: int)
signal boss_died

signal level_cleared
signal weapon_changed(level: int)
signal bomb_energy(ratio: float)
signal bomb_fired
signal pickup_taken(kind: String)
