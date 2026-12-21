extends Node
const NAMES:= [
	"hit", "heavy", "blackflash", "blue", "red", "red_boom", "purple_charge", "purple", "blink", "slash",
	"cleave", "fuga_charge", "fuga_boom", "domain", "shrine", "world_slash", "wheel", "heal", "click",
	"whoosh", "block", "perfect", "victory", "defeat", "summon", "slam", "break", "chant", "brain",
	"blood", "zap", "beam", "gavel", "katana", "clap",
]
const POOL:= 16
const BGM_PATH:= "res://assets/music/bgm.mp3"
const BGM_TRIM_DB:= -7.0
var streams:= {}
var _players: Array[AudioStreamPlayer] = []
var _next:= 0
var _bgm: AudioStreamPlayer
var _last_play:= {}
var recorder: Recorder
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	for n: String in NAMES:
		var p:= "res://assets/sfx/%s.sample" % n
		if ResourceLoader.exists(p):
			streams[n] = load(p)
	for i in POOL:
		var a:= AudioStreamPlayer.new()
		a.bus = "SFX"
		add_child(a)
		_players.append(a)
	_bgm = AudioStreamPlayer.new()
	_bgm.bus = "BGM"
	add_child(_bgm)
	if ResourceLoader.exists(BGM_PATH):
		var s: AudioStreamMP3 = load(BGM_PATH)
		s.loop = true
		_bgm.stream = s
	Settings.changed.connect(_on_settings)
	_apply_bgm_volume()
func _setup_buses() -> void:
	if AudioServer.get_bus_index("SFX") >= 0:
		return
	var master:= AudioServer.get_bus_index("Master")
	var lim:= AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.3
	AudioServer.add_bus_effect(master, lim)
	AudioServer.add_bus()
	var sfx:= AudioServer.bus_count - 1
	AudioServer.set_bus_name(sfx, "SFX")
	AudioServer.set_bus_send(sfx, "Master")
	var comp:= AudioEffectCompressor.new()
	comp.threshold = -18.0
	comp.ratio = 4.0
	comp.attack_us = 800.0
	comp.release_ms = 140.0
	comp.gain = 3.0
	AudioServer.add_bus_effect(sfx, comp)
	var slim:= AudioEffectHardLimiter.new()
	slim.ceiling_db = -4.0
	slim.release = 0.12
	AudioServer.add_bus_effect(sfx, slim)
	AudioServer.add_bus()
	var bgm:= AudioServer.bus_count - 1
	AudioServer.set_bus_name(bgm, "BGM")
	AudioServer.set_bus_send(bgm, "Master")
	var blim:= AudioEffectHardLimiter.new()
	blim.ceiling_db = -6.0
	blim.release = 0.3
	AudioServer.add_bus_effect(bgm, blim)
func play(name: String, vol_db:= 0.0, pitch:= 1.0, gap:= 0.04) -> void:
	if recorder:
		recorder.ev("sfx", [name, vol_db, pitch])
	if not streams.has(name) or Settings.sfx_volume <= 0.001:
		return
	var now:= Time.get_ticks_msec() / 1000.0
	if now - float(_last_play.get(name, -1.0)) < gap:
		return
	_last_play[name] = now
	var a:= _players[_next]
	_next = (_next + 1) % POOL
	a.stream = streams[name]
	a.volume_db = linear_to_db(Settings.sfx_volume) + vol_db
	a.pitch_scale = pitch * randf_range(0.96, 1.04)
	a.play()
func stop_all() -> void:
	for a in _players:
		a.stop()
func shutdown() -> void:
	stop_all()
	if _fade:
		_fade.kill()
	_bgm.stop()
	for a in _players:
		a.stream = null
	_bgm.stream = null
	streams.clear()
func _bgm_db() -> float:
	return 0.0
func _apply_bgm_volume() -> void:
	var idx:= AudioServer.get_bus_index("BGM")
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, Settings.bgm_volume <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(Settings.bgm_volume, 0.0001)) + BGM_TRIM_DB)
var _fade: Tween
func bgm_play(fade:= 1.2) -> void:
	if _bgm.stream == null:
		return
	if _fade:
		_fade.kill()
	if not _bgm.playing:
		_bgm.volume_db = -40.0
		_bgm.play()
	_fade = create_tween()
	_fade.tween_property(_bgm, "volume_db", _bgm_db(), fade).set_trans(Tween.TRANS_SINE)
func bgm_stop(fade:= 1.5) -> void:
	if not _bgm.playing:
		return
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_bgm, "volume_db", -40.0, fade).set_trans(Tween.TRANS_SINE)
	_fade.tween_callback(_bgm.stop)
func bgm_playing() -> bool:
	return _bgm.playing
func _on_settings() -> void:
	_apply_bgm_volume()
