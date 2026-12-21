extends Node
signal phrase_heard(label: String)
signal chant_level(tech: String, level: int)
signal status_changed
const PERM:= "android.permission.RECORD_AUDIO"
const WINDOW:= 12.0
const MODEL_FILES:= ["encoder.onnx", "decoder.onnx", "joiner.onnx", "tokens.txt"]
const CHANTS:= {
	"slash": ["龙鳞","反发","成双之流星"],
	"blue": ["位相", "黄昏", "智慧之瞳", "术式顺转"],
	"red": ["位相", "波罗蜜", "光之柱", "术式反转"],
	"purple": ["九纲", "偏光", "乌与声明", "表里之间", "虚式"],
	"domain": ["领域展开", "无量空处"],
}
const NAMES:= {"slash": "解", "blue": "苍", "red": "赫", "purple": "茈", "domain": "无量空处"}
var available:= false
var permitted:= false
var listening:= false
var level:= 0.0
var _heard:= {}
var _thread: Thread
var _mutex:= Mutex.new()
var _wake:= Semaphore.new()
var _queue:= PackedFloat32Array()
var _queue_rate:= 16000
var _results: Array = []
var _session:= 0
var _quit:= false
var _engine:= "idle"
var _mic: AudioStreamPlayer
var _capture: AudioEffectCapture
var _want:= false
var _asked:= false
var _pending:= false
var _test:= false
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	available = ClassDB.class_exists("ChantSpotter") and FileAccess.file_exists("res://addons/chant/keywords.txt")
	permitted = not OS.has_feature("android") or PERM in OS.get_granted_permissions()
	get_tree().on_request_permissions_result.connect(_on_permission)
func engine_state() -> String:
	_mutex.lock()
	var e:= _engine
	_mutex.unlock()
	return e
func status_text() -> String:
	if not available:
		return "本机不支持"
	if not Settings.voice_on:
		return "关"
	if _pending:
		return "开（等待授权…）"
	if not permitted:
		return "开（需要麦克风权限）"
	if engine_state() == "failed":
		return "开（识别模型加载失败）"
	return "开"
func request_mic() -> void:
	if not available or permitted or _pending:
		return
	if OS.request_permission(PERM):
		permitted = true
	else:
		_pending = true
	status_changed.emit()
func _on_permission(permission: String, granted: bool) -> void:
	if permission != PERM:
		return
	_pending = false
	permitted = granted
	if not granted:
		Settings.voice_on = false
		Settings.save()
	elif _want:
		start()
	status_changed.emit()
func start() -> void:
	_want = true
	if listening or not available or not Settings.voice_on:
		return
	if not permitted:
		if not _asked:
			_asked = true
			request_mic()
		return
	_ensure_worker()
	_ensure_mic()
	_mic.play()
	listening = true
func stop() -> void:
	_want = false
	listening = false
	_test = false
	if _mic:
		_mic.stop()
	if _capture:
		_capture.clear_buffer()
	_new_session()
	level = 0.0
func clear_progress() -> void:
	_heard.clear()
	_new_session()
func spend(tech: String) -> void:
	for p: String in CHANTS.get(tech, []):
		_heard.erase(p)
func _new_session() -> void:
	_mutex.lock()
	_session += 1
	_queue.clear()
	_results.clear()
	_mutex.unlock()
	_wake.post()
func feed(samples: PackedFloat32Array, rate: int) -> bool:
	if not available:
		return false
	_ensure_worker()
	_test = true
	_mutex.lock()
	if _queue_rate != rate:
		_queue.clear()
		_queue_rate = rate
	_queue.append_array(samples)
	_mutex.unlock()
	_wake.post()
	return true
func wait_ready(max_frames:= 600) -> bool:
	for i in max_frames:
		var e:= engine_state()
		if e == "ready":
			return true
		if e == "failed":
			return false
		await get_tree().process_frame
	return false
func _ensure_worker() -> void:
	if _thread != null:
		return
	_mutex.lock()
	_engine = "loading"
	_quit = false
	_mutex.unlock()
	_thread = Thread.new()
	if _thread.start(_worker) != OK:
		_thread = null
		_mutex.lock()
		_engine = "failed"
		_mutex.unlock()
		status_changed.emit.call_deferred()
func _model_dir() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://addons/chant/model")
	var out:= "user://chant_model"
	DirAccess.make_dir_recursive_absolute(out)
	for f: String in MODEL_FILES:
		var src:= "res://addons/chant/model/" + f
		var dst:= out + "/" + f
		var data:= FileAccess.get_file_as_bytes(src)
		if data.is_empty():
			return ""
		var ctx:= HashingContext.new()
		ctx.start(HashingContext.HASH_MD5)
		ctx.update(data)
		var want:= ctx.finish().hex_encode()
		if FileAccess.file_exists(dst) and FileAccess.get_md5(dst) == want:
			continue
		var tmp:= dst + ".tmp"
		var w:= FileAccess.open(tmp, FileAccess.WRITE)
		if w == null:
			return ""
		w.store_buffer(data)
		w.close()
		if FileAccess.get_md5(tmp) != want:
			DirAccess.remove_absolute(tmp)
			return ""
		DirAccess.remove_absolute(dst)
		if DirAccess.rename_absolute(tmp, dst) != OK:
			return ""
	return ProjectSettings.globalize_path(out)
func _worker() -> void:
	var spotter: Object = null
	var dir:= _model_dir()
	var kw:= FileAccess.get_file_as_string("res://addons/chant/keywords.txt")
	if dir != "" and kw != "":
		spotter = ClassDB.instantiate("ChantSpotter")
		if spotter != null and not spotter.call("load", dir, kw, 2.0, 0.15, 1):
			spotter = null
	_mutex.lock()
	_engine = "ready" if spotter != null else "failed"
	_mutex.unlock()
	status_changed.emit.call_deferred()
	if spotter == null:
		return
	var seen_session:= -1
	while true:
		_wake.wait()
		_mutex.lock()
		var quit:= _quit
		var session:= _session
		var chunk:= _queue
		var rate:= _queue_rate
		_queue = PackedFloat32Array()
		_mutex.unlock()
		if quit:
			break
		if session != seen_session:
			spotter.call("reset")
			seen_session = session
		if chunk.is_empty():
			continue
		spotter.call("accept", chunk, rate)
		var got: PackedStringArray = spotter.call("poll")
		if got.size() > 0:
			_mutex.lock()
			if session == _session:
				for g in got:
					_results.append([session, g])
			_mutex.unlock()
	spotter = null
func _ensure_mic() -> void:
	if _mic:
		return
	var idx:= AudioServer.get_bus_index("Mic")
	if idx < 0:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, "Mic")
		AudioServer.set_bus_send(idx, "Master")
		_capture = AudioEffectCapture.new()
		_capture.buffer_length = 0.5
		AudioServer.add_bus_effect(idx, _capture)
		AudioServer.set_bus_volume_db(idx, -80.0)
	else:
		_capture = AudioServer.get_bus_effect(idx, 0)
	_mic = AudioStreamPlayer.new()
	_mic.stream = AudioStreamMicrophone.new()
	_mic.bus = "Mic"
	add_child(_mic)
func _exit_tree() -> void:
	if _thread:
		_mutex.lock()
		_quit = true
		_mutex.unlock()
		_wake.post()
		_thread.wait_to_finish()
		_thread = null
func _process(_dt: float) -> void:
	if listening and _capture:
		var n:= _capture.get_frames_available()
		if n > 0:
			var buf:= _capture.get_buffer(n)
			var mono:= PackedFloat32Array()
			mono.resize(buf.size())
			var peak:= 0.0
			for i in buf.size():
				var v:= (buf[i].x + buf[i].y) * 0.5
				mono[i] = v
				peak = maxf(peak, absf(v))
			level = maxf(level * 0.85, clampf(peak * 2.0, 0.0, 1.0))
			_mutex.lock()
			var rate:= int(AudioServer.get_mix_rate())
			if _queue_rate != rate:
				_queue.clear()
				_queue_rate = rate
			_queue.append_array(mono)
			if _queue.size() > rate * 3:
				_queue = _queue.slice(_queue.size() - rate * 3)
			_mutex.unlock()
			_wake.post()
		else:
			level *= 0.9
	if not (listening or _test):
		return
	_mutex.lock()
	var res:= _results
	_results = []
	var session:= _session
	_mutex.unlock()
	for r: Array in res:
		if int(r[0]) == session:
			_on_phrase(r[1])
func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
func _on_phrase(label: String) -> void:
	var t:= _now()
	for p: String in _heard.keys():
		if t - float(_heard[p]) > WINDOW:
			_heard.erase(p)
	_heard[label] = t
	phrase_heard.emit(label)
	for tech: String in CHANTS:
		if not label in CHANTS[tech]:
			continue
		var lv:= chant_level_of(tech, t)
		if lv > 0:
			chant_level.emit(tech, lv)
			if lv == 2:
				spend(tech)
func chant_level_of(tech: String, t: float) -> int:
	var phrases: Array = CHANTS[tech]
	var n:= 0
	var unique:= false
	for p: String in phrases:
		if _heard.has(p) and t - float(_heard[p]) <= WINDOW:
			n += 1
			var shared:= false
			for other: String in CHANTS:
				if other != tech and p in CHANTS[other]:
					shared = true
			unique = unique or not shared
	if tech == "slash":
		return 2 if n == 3 else (1 if n == 2 else 0)
	if not unique:
		return 0
	return 2 if n >= maxi(1, phrases.size() / 2) else 1
