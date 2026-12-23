extends Node
signal changed
const PATH:= "user://settings.cfg"
const QUALITY_NAMES:= ["低", "中", "高"]
const DIFF_NAMES:= ["简单", "普通", "困难"]
var ai_on:= false
var ai_key:= ""
var ai_model:= "deepseek-flash"
var ai_effort:= "low"
var difficulty:= 1
var quality:= -1
var fps_cap:= 60
var show_fps:= false
var vibration:= true
var sfx_volume:= 1.0
var bgm_volume:= 0.6
var look_sens:= 1.0
# Same order as Battle.View. Defaults only affect the start of a match.
const VIEW_NAMES:= ["第一人称","第三人称","第二人称"]
const FOV_DEFAULT:= [75.0,62.0,72.0]
const FOLLOW_DEFAULT:= 3.0
var start_view:= 0
var view_fov:= FOV_DEFAULT.duplicate()
var follow_distance:= FOLLOW_DEFAULT
var joy_fixed:= true
var btn_size:= 1.0
var btn_alpha:= 0.95
var btn_layout:= {}
var voice_on:= true
var map_id:= "shinjuku"
var kit:= "gojo"
var auto_level:= -1
var render_scale_override:= 0.0
const CodexHostScript:= preload("res://scripts/codex_host.gd")
var codex: CodexHostScript
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	codex = CodexHostScript.new()
	codex.name = "CodexHost"
	add_child(codex)
	_load()
	_setup_input()
	apply_engine()
func effective_quality() -> int:
	if quality >= 0:
		return quality
	if auto_level >= 0:
		return auto_level
	return initial_auto_guess()
func initial_auto_guess() -> int:
	if not OS.has_feature("mobile"):
		return 2
	var gpu:= RenderingServer.get_video_adapter_name().to_lower()
	for weak in ["powervr", "ge8", "mali-4", "mali-t", "mali-g31", "mali-g51", "mali-g52", "adreno (tm) 3", "adreno (tm) 4", "adreno (tm) 50", "adreno (tm) 51", "adreno (tm) 60", "adreno (tm) 61"]:
		if gpu.contains(weak):
			return 0
	return 1
func buzz(ms: int) -> void:
	if vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
func quality_label() -> String:
	if quality < 0:
		return "自动（%s）" % QUALITY_NAMES[effective_quality()]
	return QUALITY_NAMES[quality]
func render_scale() -> float:
	if render_scale_override > 0.0:
		return render_scale_override
	return [0.6, 0.8, 1.0][effective_quality()]
func apply_engine() -> void:
	Engine.max_fps = fps_cap
	changed.emit()
func save() -> void:
	var cf:= ConfigFile.new()
	cf.set_value("game", "difficulty", difficulty)
	cf.set_value("video", "quality", quality)
	cf.set_value("video", "fps_cap", fps_cap)
	cf.set_value("video", "show_fps", show_fps)
	cf.set_value("game", "vibration", vibration)
	cf.set_value("audio", "sfx", sfx_volume)
	cf.set_value("audio", "bgm", bgm_volume)
	cf.set_value("game", "look_sens", look_sens)
	cf.set_value("camera","start_view",start_view)
	cf.set_value("camera","distance",follow_distance)
	for i in VIEW_NAMES.size():
		cf.set_value("camera","fov_%d"%i,view_fov[i])
	cf.set_value("controls", "joy_fixed", joy_fixed)
	cf.set_value("controls", "btn_size", btn_size)
	cf.set_value("controls", "btn_alpha", btn_alpha)
	cf.set_value("controls", "btn_layout", btn_layout)
	cf.set_value("voice", "on", voice_on)
	cf.set_value("game", "kit", kit)
	cf.set_value("game","map",map_id)
	cf.set_value("meta", "version", 2)
	cf.set_value("assist","roles",profiles)
	cf.set_value("assist","base",ai_base)
	cf.set_value("assist","codex_via",codex_via)
	cf.set_value("assist","model",ai_model)
	cf.set_value("assist","effort",ai_effort)
	cf.save(PATH)
func _load() -> void:
	var cf:= ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	var stored=cf.get_value("assist","roles",{})
	if stored is Dictionary:
		for id in ROLES:
			if stored.get(id) is Dictionary:
				profiles[id]=stored[id]
	ai_base=clampi(int(cf.get_value("assist","base",1)),1,2)
	codex_via=clampi(int(cf.get_value("assist","codex_via",0)),0,1)
	ai_model=str(cf.get_value("assist","model",ai_model))
	ai_effort=str(cf.get_value("assist","effort",ai_effort))
	difficulty = clampi(int(cf.get_value("game", "difficulty", difficulty)), 0, 2)
	quality = clampi(int(cf.get_value("video", "quality", quality)), -1, 2)
	fps_cap = 30 if int(cf.get_value("video", "fps_cap", fps_cap)) == 30 else 60
	show_fps = bool(cf.get_value("video", "show_fps", show_fps))
	vibration = bool(cf.get_value("game", "vibration", vibration))
	sfx_volume = clampf(float(cf.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	bgm_volume = clampf(float(cf.get_value("audio", "bgm", bgm_volume)), 0.0, 1.0)
	look_sens = clampf(float(cf.get_value("game", "look_sens", look_sens)), 0.4, 2.0)
	start_view = clampi(int(cf.get_value("camera","start_view",0)),0,VIEW_NAMES.size()-1)
	follow_distance = clampf(float(cf.get_value("camera","distance",FOLLOW_DEFAULT)),1.5,7.0)
	for i in VIEW_NAMES.size():
		view_fov[i] = clampf(float(cf.get_value("camera","fov_%d"%i,FOV_DEFAULT[i])),40,105)
	joy_fixed = bool(cf.get_value("controls", "joy_fixed", joy_fixed))
	btn_size = clampf(float(cf.get_value("controls", "btn_size", btn_size)), 0.6, 1.6)
	btn_alpha = clampf(float(cf.get_value("controls", "btn_alpha", btn_alpha)), 0.4, 1.0)
	var lay = cf.get_value("controls", "btn_layout", {})
	btn_layout = lay if lay is Dictionary else {}
	voice_on = bool(cf.get_value("voice", "on", voice_on))
	map_id = "sendai" if cf.get_value("game","map","shinjuku")=="sendai" else "shinjuku"
	var k:= str(cf.get_value("game", "kit", kit))
	kit = k if Kits.DEF.has(k) else "gojo"
	if int(cf.get_value("meta", "version", 1)) < 2:
		sfx_volume = 1.0
func _setup_input() -> void:
	var keys:= {
		"atk": [KEY_J], "blink": [KEY_K, KEY_SHIFT], "jump": [KEY_SPACE], "blue": [KEY_U],
		"red": [KEY_I], "purple": [KEY_O], "heal": [KEY_H], "domain": [KEY_P], "sdomain": [KEY_L], "reform":[KEY_R], "seal":[KEY_F],
		"pause": [KEY_ESCAPE], "mv_l": [KEY_A], "mv_r": [KEY_D], "mv_u": [KEY_W], "mv_d": [KEY_S],
		"look_l": [KEY_LEFT], "look_r": [KEY_RIGHT], "look_u": [KEY_UP], "look_d": [KEY_DOWN],
	}
	for a: String in keys:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		for k: Key in keys[a]:
			var ev:= InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(a, ev)

const ROLES:= ["combat","reply","judge","ending","review"]
const TITLES:= ["宿傩战术","宿傩对白","束缚裁判","倒地终幕","赛后评价"]
const BRIDGE:= "http://127.0.0.1:17643/"
var pairing:= ""
var ai_base:= 1
## 0 = 软件内置 Codex CLI 直连（无需 Termux/脚本），1 = Termux 本机配对（备用）。
var codex_via:= 0
var profiles:= {}
func route(id: String) -> Dictionary:
	var d: Dictionary=profiles.get(id,{})
	var via:= int(d.get("source",0))
	if via==0:
		via=ai_base
	var model:= str(d.get("model","")).strip_edges()
	if model=="" and via==1:
		model=ai_model
	var strength:= int(d.get("effort",0))
	return {"source":via,"model":model,"effort":ai_effort if strength==0 else ["low","high","max"][clampi(strength-1,0,2)],"notes":str(d.get("notes","")).left(2000)}
func codex_ready() -> bool:
	return codex.usable() if codex_via==0 else pairing!=""
func active(id: String) -> bool:
	var via:=int(route(id).source)
	return ai_on and ((via==1 and ai_key!="") or (via==2 and codex_ready()))
func separate(id: String) -> bool:
	var p: Dictionary=profiles.get(id,{})
	return int(p.get("source",0))!=0 or int(p.get("effort",0))!=0 or p.get("notes","")!="" or p.get("model","")!=""
func instruction(id: String) -> String:
	var note:=str(route(id).notes)
	return ("\n本项的玩家自定义要求（保留游戏数据格式与权限）\n"+note) if note!="" else ""
func send_model(h: HTTPRequest,id: String,payload: Dictionary,url: String) -> int:
	if not active(id):
		return ERR_UNAVAILABLE
	var local:= int(route(id).source)==2
	if local and codex_via==0:
		return codex.send(h,id,payload)
	var auth:=pairing if local else ai_key
	var address:= BRIDGE+id if local else url
	return h.request(address,PackedStringArray(["Content-Type: application/json","Authorization: Bearer "+auth]),HTTPClient.METHOD_POST,JSON.stringify(payload))
func cancel_model(h: HTTPRequest) -> void:
	if is_instance_valid(h):
		h.cancel_request()
		codex.cancel(h)
func model_busy(h: HTTPRequest) -> bool:
	return is_instance_valid(h) and (h.get_http_client_status()!=HTTPClient.STATUS_DISCONNECTED or codex.pending(h))
