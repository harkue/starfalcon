extends Node
## 音频：8 个 SFX 播放器轮转 + 1 个 BGM 播放器。资源是程序生成的 wav。

const SFX := {
	"shoot": "res://assets/audio/sfx_shoot.wav",
	"hit": "res://assets/audio/sfx_hit.wav",
	"explode": "res://assets/audio/sfx_explode.wav",
	"graze": "res://assets/audio/sfx_graze.wav",
	"pickup": "res://assets/audio/sfx_pickup.wav",
	"bomb": "res://assets/audio/sfx_bomb.wav",
	"ui": "res://assets/audio/sfx_ui.wav",
	"warn": "res://assets/audio/sfx_warn.wav",
}
const BGM_PATH := "res://assets/audio/bgm_stage.wav"

var master_volume := 0.8

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _bgm: AudioStreamPlayer

func _ready() -> void:
	for k in SFX.keys():
		_streams[k] = load(SFX[k])
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_bgm = AudioStreamPlayer.new()
	_bgm.finished.connect(_replay_bgm)
	add_child(_bgm)
	master_volume = float(Game.settings.get("volume", 1.0))

func play(name: String) -> void:
	if not _streams.has(name):
		return
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _streams[name]
	p.volume_db = linear_to_db(clampf(master_volume, 0.0, 1.0))
	p.play()

func play_bgm() -> void:
	if _bgm.playing:
		return
	_bgm.stream = load(BGM_PATH)
	_bgm.volume_db = linear_to_db(clampf(master_volume * 0.55, 0.0, 1.0))
	_bgm.play()

func stop_bgm() -> void:
	if _bgm != null:
		_bgm.stop()

func _replay_bgm() -> void:
	if _bgm != null:
		_bgm.play()
