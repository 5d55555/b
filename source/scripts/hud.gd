class_name Hud
extends CanvasLayer
var blue_finger:= -1
var blue_axis:= Vector2.ZERO
var blue_origin:= Vector2.ZERO
var blue_press:= false
const BTN:= [
	["seal","结印",Color("8ff3ff"),41.0,Vector2(-71,-280)],
	["reform","原身",Color("ffb04d"),42.0,Vector2(-317,-278)],
	["atk", "攻击", Color(0.92, 0.95, 1.0), 74.0, Vector2(0, 0)],
	["blink", "瞬移", Color(0.6, 0.85, 1.0), 46.0, Vector2(-168, 22)],
	["blue", "苍", Color(0.35, 0.6, 1.0), 46.0, Vector2(-150, -98)],
	["red", "赫", Color(1.0, 0.35, 0.3), 46.0, Vector2(-50, -168)],
	["purple", "茈", Color(0.75, 0.45, 1.0), 50.0, Vector2(72, -182)],
	["domain", "领域", Color(0.95, 0.95, 1.0), 48.0, Vector2(-190, -232)],
	["heal", "反转", Color(0.55, 1.0, 0.7), 40.0, Vector2(-292, 36)],
	["jump", "跳跃", Color(0.85, 0.95, 1.0), 44.0, Vector2(-292, -64)],
	["sdomain", "简易", Color(0.78, 0.86, 0.95), 40.0, Vector2(-302, -170)],
]
const ACTIONS:= ["atk", "blue", "red", "purple", "blink", "heal", "domain", "jump", "sdomain", "reform", "seal", "pause"]
const STEER:= ["atk", "blue", "red", "purple"]
const LOOK_K:= 2.4
const BTN_DEADZONE:= 14.0
const TOUCH_K:= 1.12
const GAP_K:= 1.14
var battle: Node
var recorder: Recorder
var ui: Control
var bars: Control
var overlay: Control
var stick: Control
var buttons:= {}
var _captions:= {}
var _bar_lbl:= {}
var _adapt_delay:= 0.0
var _btn_centers:= {}
var _btn_r:= {}
var _circle_tex: ImageTexture
var _ls:= {}
var _announce: Label
var _announce_t:= 0.0
var _announce_dur:= 1.0
var _sub: Label
var _sub_t:= 0.0
var _prompt: Label
var _prompt_t:= 0.0
var _toast: Label
var _toast_t:= 0.0
var _combo: Label
var _fps: Label
var _status: Label
var _title1: Label
var _title2: Label
var _title_t:= -1.0
var _names: Array[Label] = []
var _duel: Label
var _phase_lbl: Label
var _adapt_lbl: Label
var _letter_top: ColorRect
var _letter_bot: ColorRect
var _letter:= 0.0
var _letter_on:= false
var _flash: ColorRect
var _flash_t:= 0.0
var _flash_dur:= 0.2
var _flash_col:= Color.WHITE
var _hurt: TextureRect
var _hurt_t:= 0.0
var _slash_t:= 0.0
var _slash_lines: Array[PackedVector2Array] = []
var _numbers: Array[Dictionary] = []
var _num_i:= 0
var _clash_on:= false
var _stick_id:= -1
var _stick_origin:= Vector2.ZERO
var _stick_pos:= Vector2.ZERO
var _stick_vec:= Vector2.ZERO
var _look:= {}
var _look_acc:= Vector2.ZERO
var _tapped:= false
var _taps:= 0
var pause_btn: TouchScreenButton
var view_button: Label
var lock_button: Label
var _scale:= 1.0
var _stick_center:= Vector2.ZERO
var _stick_r:= 80.0
var editing:= false
var _edit_layout:= {}
var _edit_sel:= ""
var _edit_finger:= -1
var _edit_grab:= Vector2.ZERO
var _edit_done: Callable
var _edit_bar: HBoxContainer
var _edit_tip: Label
var _voice_lbl: Label
var _fade_rect: ColorRect
var _voice_t:= 0.0
var _hidden:= {}
var _kit:= "gojo"
func _ready() -> void:
	layer = 5
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	_circle_tex = _make_circle(96, 0.72, 8.0)
	for k in [[20, 4], [26, 5], [32, 6], [40, 7], [56, 9], [72, 10], [84, 12]]:
		var s:= LabelSettings.new()
		s.font_size = k[0]
		s.outline_size = k[1]
		s.outline_color = Color(0, 0, 0, 0.85)
		_ls[k[0]] = s
	_hurt = TextureRect.new()
	_hurt.texture = _make_vignette()
	_hurt.stretch_mode = TextureRect.STRETCH_SCALE
	_hurt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hurt.modulate = Color(1, 0.1, 0.1, 0)
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_hurt)
	_flash = ColorRect.new()
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 1, 1, 0)
	ui.add_child(_flash)
	bars = _canvas(func (): _draw_bars())
	overlay = _canvas(func (): _draw_overlay())
	stick = _canvas(func (): _draw_stick())
	for i in 2:
		var l:= _label(26, Color(0.92, 0.95, 1.0))
		_names.append(l)
	_duel = _label(17,Color("b0e9ff"))
	_duel.visible=false
	_phase_lbl = _label(20, Color(1, 0.75, 0.7))
	_adapt_lbl = _label(18, Color(1, 0.88, 0.55))
	_adapt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo = _label(40, Color(1, 0.9, 0.6))
	_fps = _label(20, Color(0.7, 1, 0.7))
	_status = _label(26, Color(1, 0.7, 0.55))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in 14:
		var l:= _label(32, Color.WHITE)
		l.visible = false
		_numbers.append({"l": l, "t": 0.0, "pos": Vector3.ZERO})
	_letter_top = ColorRect.new(); _letter_top.color = Color.BLACK; ui.add_child(_letter_top)
	_letter_bot = ColorRect.new(); _letter_bot.color = Color.BLACK; ui.add_child(_letter_bot)
	for r in [_letter_top, _letter_bot]:
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_announce = _label(72, Color.WHITE)
	_announce.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub = _label(32, Color.WHITE)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_prompt = _label(40, Color(1, 0.95, 0.5))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast = _label(26, Color(0.85, 1.0, 0.85))
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title1 = _label(56, Color(0.95, 0.95, 1.0))
	_title1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title2 = _label(84, Color(1, 1, 1))
	_title2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for k in ["hp", "ce", "tech", "dom", "maho", "zone", "sdom", "inf"]:
		var bl:= _label(20, Color.WHITE)
		_bar_lbl[k] = bl
	for b: Array in BTN:
		var t:= TouchScreenButton.new()
		t.texture_normal = _circle_tex
		t.action = b[0]
		var sh:= CircleShape2D.new()
		sh.radius = 96.0 * TOUCH_K
		t.shape = sh
		t.shape_centered = true
		t.passby_press = false
		t.modulate = Color(b[2].r, b[2].g, b[2].b, 0.9)
		add_child(t)
		_caption(b[0], b[1], 32 if b[3] > 60 else 26)
		buttons[b[0]] = t
		_btn_r[b[0]] = b[3]
	pause_btn = TouchScreenButton.new()
	pause_btn.texture_normal = _circle_tex
	pause_btn.action = "pause"
	var ps:= CircleShape2D.new()
	ps.radius = 96.0 * (34.0/28.0)
	pause_btn.shape = ps
	pause_btn.shape_centered = true
	pause_btn.modulate = Color(1, 1, 1, 0.7)
	add_child(pause_btn)
	_caption("pause", "II", 26)
	view_button = _camera_key()
	lock_button = _camera_key()
	_build_editor()
	_fade_rect = ColorRect.new()
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.color = Color(0, 0, 0, 0)
	ui.add_child(_fade_rect)
	ui.move_child(_fade_rect, 2)
	_voice_lbl = _label(26, Color(1, 0.9, 0.55))
	get_viewport().size_changed.connect(_layout)
	Settings.changed.connect(_layout)
	_layout()
	set_battle_visible(false)
func _caption(key: String, text: String, size: int) -> void:
	var l:= _label(size, Color.WHITE)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_captions[key] = l
func _canvas(cb: Callable) -> Control:
	var c:= Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(cb)
	ui.add_child(c)
	return c
func _camera_key() -> Label:
	var key:= _label(20,Color("d6f5ff"))
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var box:= StyleBoxFlat.new()
	box.bg_color = Color("0c1c2fcf")
	box.border_color = Color("8bd9f5bc")
	box.set_border_width_all(1)
	box.set_corner_radius_all(10)
	key.add_theme_stylebox_override("normal",box)
	key.visible = false
	return key
func _label(size: int, col: Color) -> Label:
	var l:= Label.new()
	l.label_settings = _ls.get(size, _ls[32]).duplicate()
	(l.label_settings as LabelSettings).font_color = col
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(l)
	return l
func _make_circle(r: int, fill: float, ring: float) -> ImageTexture:
	var img:= Image.create(r * 2, r * 2, false, Image.FORMAT_RGBA8)
	for y in r * 2:
		for x in r * 2:
			var d:= Vector2(x - r + 0.5, y - r + 0.5).length()
			var c:= Color(0, 0, 0, 0)
			if d <= r:
				var g:= lerpf(0.62, 0.48, d / r)
				c = Color(g, g, g, fill)
				if d > r - ring:
					c = Color(1, 1, 1, 1.0)
				c.a *= clampf(r - d, 0.0, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)
func _make_vignette() -> ImageTexture:
	var img:= Image.create(64, 36, false, Image.FORMAT_RGBA8)
	for y in 36:
		for x in 64:
			var d:= Vector2((x - 31.5) / 32.0, (y - 17.5) / 18.0).length()
			img.set_pixel(x, y, Color(1, 1, 1, clampf((d - 0.72) * 2.4, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)
# Both CanvasLayers use the same viewport-space rectangles. Reserve the
# full pause hit circle, which extends six units beyond the visible disc.
var top_slots: Dictionary
static func hud_scale(vs: Vector2) -> float:
	return minf(2.0,minf(vs.x/1280.0,vs.y/720.0))

static func top_controls(vs: Vector2) -> Dictionary:
	var s:=hud_scale(vs)
	var origin:=Vector2(vs.x*0.5,0)
	return {
		"say":Rect2(origin+Vector2(-142,11)*s,Vector2(100,50)*s),
		"pause":Rect2(origin+Vector2(-34,2)*s,Vector2(68,68)*s),
		"agito":Rect2(origin+Vector2(42,11)*s,Vector2(100,50)*s),
		"view":Rect2(origin+Vector2(-112,78)*s,Vector2(106,48)*s),
		"lock":Rect2(origin+Vector2(6,78)*s,Vector2(106,48)*s)}

func _layout() -> void:
	var vs:= get_viewport().get_visible_rect().size
	_scale = hud_scale(vs)
	top_slots = top_controls(vs)
	var s:= _scale
	var atk_c:= Vector2(vs.x - 150.0 * s, vs.y - 140.0 * s)
	var lay: Dictionary = _edit_layout if editing else Settings.btn_layout
	var names: Array[String] = []
	var cs: Array[Vector2] = []
	var rs: Array[float] = []
	var max_r:= vs.y * 0.17
	for b: Array in BTN:
		if _hidden.has(b[0]) and not editing:
			continue
		var r: float = b[3] * s * Settings.btn_size
		var c: Vector2 = atk_c + (b[4] as Vector2) * s
		if lay.has(b[0]):
			var e: Array = lay[b[0]]
			c = Vector2(float(e[0]) * vs.x, float(e[1]) * vs.y)
			r *= float(e[2])
		names.append(b[0])
		cs.append(c)
		rs.append(minf(r, max_r))
	_stick_center = Vector2(170.0 * s, vs.y - 160.0 * s)
	_stick_r = minf(80.0 * s * Settings.btn_size, vs.y * 0.2)
	if lay.has("stick"):
		var st: Array = lay["stick"]
		_stick_center = Vector2(float(st[0]) * vs.x, float(st[1]) * vs.y)
		_stick_r = minf(_stick_r * float(st[2]), vs.y * 0.2)
	_stick_center = _clamp_on_screen(_stick_center, _stick_r * 1.05, vs)
	_settle(cs, rs, vs)
	_btn_centers.clear()
	for i in names.size():
		_place(names[i], cs[i], rs[i])
		(buttons[names[i]] as TouchScreenButton).modulate.a = Settings.btn_alpha
		(_captions[names[i]] as Label).modulate.a = clampf(Settings.btn_alpha + 0.1, 0.0, 1.0)
	if is_instance_valid(_edit_bar):
		_edit_bar.position = Vector2(vs.x * 0.5 - _edit_bar.size.x * 0.5, 18.0 * s)
		_edit_tip.size = Vector2(vs.x, 40.0 * s)
		_edit_tip.position = Vector2(0, 18.0 * s + 78.0)
	var x0:= 26.0 * s
	var w0:= 400.0 * s
	_bar_lbl["hp"].position = Vector2(x0 + 6.0 * s, 40.0 * s)
	_bar_lbl["ce"].position = Vector2(x0 + w0 + 8.0 * s, 62.0 * s)
	# Keep long technique names over the health bar, away from top keys.
	var status: Label = _bar_lbl.inf
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.position = Vector2(192,12)*s
	status.size = Vector2(286,28)*s
	status.label_settings.font_size = roundi(19*s)
	status.clip_text = true
	_bar_lbl["tech"].position = Vector2(x0 + 4.0 * s, 98.0 * s)
	_bar_lbl["dom"].position = Vector2(x0 + w0 * 0.52 + 4.0 * s, 98.0 * s)
	_bar_lbl["maho"].position = Vector2(vs.x - 26.0 * s - 460.0 * s + 6.0 * s, 92.0 * s)
	_bar_lbl["zone"].position = Vector2(x0 + w0 * 0.25, 120.0 * s)
	_bar_lbl["sdom"].position = Vector2(vs.x - 26.0 * s - 460.0 * s + 230.0 * s + 6.0 * s, 62.0 * s)
	for key: Label in [view_button,lock_button]:
		var slot: Rect2 = top_slots.view if key==view_button else top_slots.lock
		key.label_settings.font_size = roundi(19*s)
		key.size = slot.size
		key.position = slot.position
	var disc:= (top_slots.pause as Rect2).grow(-6*s)
	pause_btn.scale = Vector2.ONE * (28.0 * s / 96.0)
	pause_btn.position = disc.position
	var pc: Label = _captions["pause"]
	pc.size = disc.size
	pc.position = disc.position
	_letter_top.size = Vector2(vs.x, 80.0 * s)
	_letter_bot.size = Vector2(vs.x, 80.0 * s)
	_flash.size = vs
	_hurt.size = vs
	for l in [_announce, _sub, _prompt, _toast, _title1, _title2]:
		l.size = Vector2(vs.x, 100.0 * s)
	_prompt.size = Vector2(vs.x * 0.64, 100.0 * s)
	_sub.size = Vector2(vs.x * 0.86, 100.0 * s)
	_status.size = Vector2(vs.x * 0.7, 40.0 * s)
	_status.position = Vector2(vs.x * 0.15, vs.y * 0.5 + 62.0 * s)
	_announce.position = Vector2(0, vs.y * 0.24)
	_prompt.position = Vector2(0, vs.y * 0.46)
	_toast.position = Vector2(0, vs.y * 0.68)
	_title1.position = Vector2(0, vs.y * 0.3)
	_title2.position = Vector2(0, vs.y * 0.42)
func _clamp_on_screen(c: Vector2, r: float, vs: Vector2) -> Vector2:
	var m:= 6.0
	# Keep dragged controls (including their invisible touch margin) away
	# from both rows, also after loading a layout for a different aspect.
	if absf(c.x-vs.x*0.5)<142*_scale+r+m:
		c.y=maxf(c.y,126*_scale+r+m)
	return Vector2(clampf(c.x, r + m, maxf(r + m, vs.x - r - m)), clampf(c.y, r + m, maxf(r + m, vs.y - r - m)))
func _settle(cs: Array[Vector2], rs: Array[float], vs: Vector2) -> void:
	for attempt in 6:
		if _settle_pass(cs, rs, vs):
			return
		for i in rs.size():
			rs[i] *= 0.94
func _settle_pass(cs: Array[Vector2], rs: Array[float], vs: Vector2) -> bool:
	for i in cs.size():
		cs[i] = _clamp_on_screen(cs[i], rs[i] * TOUCH_K, vs)
	for it in 80:
		var moved:= false
		for i in cs.size():
			for j in range(i + 1, cs.size()):
				var d:= cs[j] - cs[i]
				var need:= (rs[i] + rs[j]) * GAP_K
				if d.length() < need:
					var dir:= d.normalized() if d.length() > 0.01 else Vector2(1, 0).rotated(float(i + j))
					var push:= (need - d.length()) * 0.5 + 0.5
					cs[i] = _clamp_on_screen(cs[i] - dir * push, rs[i] * TOUCH_K, vs)
					cs[j] = _clamp_on_screen(cs[j] + dir * push, rs[j] * TOUCH_K, vs)
					moved = true
			if Settings.joy_fixed:
				var ds:= cs[i] - _stick_center
				var need_s:= rs[i] * TOUCH_K + _stick_r * 1.7
				if ds.length() < need_s:
					var dir_s:= ds.normalized() if ds.length() > 0.01 else Vector2.RIGHT
					cs[i] = _clamp_on_screen(_stick_center + dir_s * need_s, rs[i] * TOUCH_K, vs)
					moved = true
		if not moved:
			return true
	return false
func _place(name: String, c: Vector2, r: float) -> void:
	var t: TouchScreenButton = buttons[name]
	t.scale = Vector2.ONE * (r / 96.0)
	t.position = c - Vector2.ONE * r
	_btn_centers[name] = c
	_btn_r[name] = r
	if _captions.has(name):
		var l: Label = _captions[name]
		if name in ["blue","red","purple"]:
			l.label_settings.font_size = clampi(floori(1.6*r/maxi(1,l.text.length())),13,26)
		l.size = Vector2(r * 2.0, r * 2.0)
		l.position = c - Vector2.ONE * r
func set_battle_visible(v: bool) -> void:
	if not v and _duel:
		_duel.visible=false
	visible = v
	for k in buttons:
		(buttons[k] as TouchScreenButton).visible = v
	for k in _captions:
		(_captions[k] as Label).visible = v
	pause_btn.visible = v
	view_button.visible = false
	lock_button.visible = false
	if not v:
		reset_input()
func reset_input() -> void:
	_stick_id = -1
	_stick_vec = Vector2.ZERO
	blue_finger = -1
	blue_axis = Vector2.ZERO
	blue_press = false
	_look.clear()
	_look_acc = Vector2.ZERO
	_tapped = false
	_taps = 0
	for a in ACTIONS:
		Input.action_release(a)
func unbind() -> void:
	battle = null
	reset_input()
	set_battle_visible(false)
func bind_battle(b: Node) -> void:
	reset_input()
	battle = b
	_adapt_delay = 0.0
	_adapt_lbl.text = ""
	apply_kit(b.gojo.kit)
	set_battle_visible(true)
	_clash_on = false
	_letter_on = false
	_letter = 0.0
	_announce_t = 0.0
	_sub_t = 0.0
	_prompt_t = 0.0
	_title_t = -1.0
	_slash_t = 0.0
	fade(Color.BLACK, 0.0)
	for n in _numbers:
		(n["l"] as Label).visible = false
func apply_kit(kit: String) -> void:
	_kit = kit
	_hidden = {}
	var spec: Dictionary = Kits.BTN.get(kit, Kits.BTN["gojo"]).duplicate()
	if kit in ["gojo","yutajo"]:
		spec.seal = ["结印", Color("8ff3ff")]
	if battle and battle.gojo.domain_awakened:
		spec["domain"]=["领域",Gojo.LATENT_DOMAINS[kit][1]]
	if battle and battle.gojo.awakened:
		spec["heal"] = ["反转",Color("85ffbd")]
	for bb: Array in BTN:
		var name: String = bb[0]
		if name == "atk":
			continue
		if not spec.has(name):
			_hidden[name] = true
			continue
		var cap: Array = spec[name]
		(_captions[name] as Label).text = str(cap[0])
		var col: Color = cap[1]
		(buttons[name] as TouchScreenButton).modulate = Color(col.r, col.g, col.b, Settings.btn_alpha)
	_layout()
func btn_col(name: String) -> Color:
	if name=="domain" and battle and battle.gojo.domain_awakened:
		return Gojo.LATENT_DOMAINS[battle.gojo.kit][1]
	var spec: Dictionary = Kits.BTN.get(_kit, Kits.BTN["gojo"])
	if spec.has(name):
		return spec[name][1]
	for bb: Array in BTN:
		if bb[0] == name:
			return bb[2]
	return Color.WHITE
func _pilot()->bool:
	return is_instance_valid(battle) and battle.lab!=null and battle.lab.piloting

func _button_at(p: Vector2) -> String:
	for k: String in _btn_centers:
		if (k not in ["jump","atk"] if _pilot() else _hidden.has(k)):
			continue
		if p.distance_to(_btn_centers[k]) <= float(_btn_r[k]) * TOUCH_K:
			return k
	var vs:= get_viewport().get_visible_rect().size
	if p.distance_to(Vector2(vs.x * 0.5, 36.0 * _scale)) <= 34.0 * _scale:
		return "pause"
	return ""
func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		if editing:
			_edit_input(event)
		return
	if editing:
		_edit_input(event)
		return
	var vs:= get_viewport().get_visible_rect().size
	if event is InputEventKey and event.pressed and not event.echo and _fighting():
		if event.keycode==KEY_V:
			battle.cycle_view()
		elif event.keycode==KEY_B:
			battle.toggle_lock()
	if event is InputEventScreenTouch:
		var e:= event as InputEventScreenTouch
		if e.pressed:
			if _fighting():
				# Speech and summon are GUI Buttons handled after _input.
				# A tap here must never start a look drag.
				if (battle.main.say_entry.visible and top_slots.say.has_point(e.position)) or (battle.main.agito_entry.visible and top_slots.agito.has_point(e.position)):
					return
				if view_button.visible and view_button.get_global_rect().has_point(e.position):
					battle.cycle_view()
					return
				if lock_button.visible and lock_button.get_global_rect().has_point(e.position):
					battle.toggle_lock()
					return
			_tapped = true
			_taps += 1
			if not _fighting():
				return
			var btn:= _button_at(e.position)
			var on_stick:= e.position.distance_to(_stick_center) <= _stick_r * 1.7 if Settings.joy_fixed else (e.position.x < vs.x * 0.42 and e.position.y > vs.y * 0.22)
			if btn=="blue" and battle.gojo.is_gojo() and blue_finger<0:
				blue_finger = e.index
				blue_origin = e.position
				blue_press = true
				blue_axis = Vector2.ZERO
			elif btn == "" and _stick_id < 0 and on_stick:
				_stick_id = e.index
				_stick_origin = _stick_center if Settings.joy_fixed else e.position
				_stick_pos = e.position
				_stick_drag(e.position)
			elif btn == "" or btn in STEER:
				_look[e.index] = {"btn": btn != "", "start": e.position, "live": btn == ""}
		else:
			if e.index == blue_finger:
				blue_finger = -1
				blue_axis = Vector2.ZERO
			if e.index == _stick_id:
				_stick_id = -1
				_stick_vec = Vector2.ZERO
			_look.erase(e.index)
	elif event is InputEventScreenDrag:
		var d:= event as InputEventScreenDrag
		if d.index==blue_finger:
			var delta:= (d.position-blue_origin)/maxf(12.0,58.0*_scale)
			blue_axis = delta.limit_length() if delta.length()>0.13 else Vector2.ZERO
		elif d.index == _stick_id:
			_stick_drag(d.position)
		elif _look.has(d.index):
			var f: Dictionary = _look[d.index]
			if not f["live"] and d.position.distance_to(f["start"]) > BTN_DEADZONE * _scale:
				f["live"] = true
			if f["live"]:
				_look_acc += d.relative
func _stick_drag(p: Vector2) -> void:
	_stick_pos = p
	var v:= (_stick_pos - _stick_origin) / _stick_r
	if v.length() > 1.0:
		if not Settings.joy_fixed:
			_stick_origin = _stick_pos - v.normalized() * _stick_r
		v = v.normalized()
	_stick_vec = v if v.length() > 0.12 else Vector2.ZERO
func _fighting() -> bool:
	return is_instance_valid(battle) and battle.state == "fight"
func read_input(dt:= 1.0 / 60.0) -> Dictionary:
	var vs:= get_viewport().get_visible_rect().size
	var mv:= _stick_vec
	var kb:= Vector2(Input.get_axis("mv_l", "mv_r"), Input.get_axis("mv_u", "mv_d"))
	if kb.length() > 0.1:
		mv = kb.normalized()
	var look:= _look_acc * (LOOK_K / maxf(vs.y, 1.0)) * Settings.look_sens
	look += Vector2(Input.get_axis("look_l", "look_r"), Input.get_axis("look_u", "look_d")) * 2.2 * Settings.look_sens * dt
	_look_acc = Vector2.ZERO
	var inp:= {"blue_axis":blue_axis,"move": mv, "look": look, "mash": _taps, "skip": _tapped}
	for a in ACTIONS:
		inp[a] = Input.is_action_just_pressed(a)
	for a in ["atk", "blue", "red", "purple", "heal", "jump", "domain"]:
		inp[a + "_held"] = Input.is_action_pressed(a)
	# Release and re-press can arrive together on slow rendering frames.
	inp.jump_again=inp.jump and Input.is_action_just_released("jump")
	if blue_press:
		inp.blue = true
		blue_press = false
	if blue_finger>=0:
		inp.blue_held = true
	_tapped = false
	_taps = 0
	return inp
func announce(text: String, col:= Color.WHITE, size:= 64, dur:= 1.2) -> void:
	if recorder:
		recorder.ev("ann", [text, col, size, dur])
	_announce.text = text
	var s: LabelSettings = _ls.get(_nearest(size), _ls[56]).duplicate()
	s.font_color = col
	_announce.label_settings = s
	_announce_t = 0.0
	_announce_dur = dur
func _nearest(size: int) -> int:
	var best:= 56
	for k: int in _ls:
		if absi(k - size) < absi(best - size):
			best = k
	return best
func subtitle(text: String, dur:= 2.0, col:= Color.WHITE) -> void:
	if is_instance_valid(battle) and battle.training and text.begins_with("宿傩："):
		return
	if is_instance_valid(battle) and battle.state in ["fight","end"] and text.begins_with("宿傩："):
		battle.book.record("宿傩",text.trim_prefix("宿傩："))
	if recorder:
		recorder.ev("sub", [text, dur, col])
	_sub.text = text
	(_sub.label_settings as LabelSettings).font_color = col
	_sub_t = dur
func prompt(text: String, dur:= 1.2) -> void:
	_prompt.text = text
	_prompt_t = dur
func toast(text: String) -> void:
	_toast.text = text
	_toast_t = 2.5
func title_card(a: String, b: String) -> void:
	if recorder:
		recorder.ev("title", [a, b])
	_title1.text = a
	_title2.text = b
	_title_t = 0.0
func letterbox(on: bool) -> void:
	_letter_on = on
func screen_flash(col: Color, dur: float) -> void:
	if recorder:
		recorder.ev("flash", [col, dur])
	_flash_col = col
	_flash_t = dur
	_flash_dur = dur
func fade(col: Color, a: float) -> void:
	if recorder:
		recorder.ev("fade", [col, a])
	_fade_rect.color = Color(col.r, col.g, col.b, clampf(a, 0.0, 1.0))
	var vp:= get_viewport()
	if vp:
		_fade_rect.size = vp.get_visible_rect().size
func hurt_flash() -> void:
	_hurt_t = 0.35
func slash_mark() -> void:
	if recorder:
		recorder.ev("slash", [])
	var vs:= get_viewport().get_visible_rect().size
	_slash_t = 0.45
	_slash_lines.clear()
	for i in randi_range(2, 3):
		var a:= randf_range(-0.9, 0.9) + (PI * 0.5 if randf() < 0.3 else 0.0)
		var c:= vs * Vector2(randf_range(0.3, 0.7), randf_range(0.3, 0.7))
		var half:= Vector2(cos(a), sin(a)) * vs.length() * randf_range(0.25, 0.4)
		_slash_lines.append(PackedVector2Array([c - half, c + half]))
func voice_phrase(label: String) -> void:
	_voice_lbl.text = "「%s」" % label
	_voice_t = 2.5
func clash_show(on: bool) -> void:
	_clash_on = on
	if on:
		prompt("按住「领域」维持 · 再按住「攻击」压成球", 3.0)
func damage_number(world: Vector3, value: float, col: Color) -> void:
	if recorder:
		recorder.ev("num", [world, value, col])
	var n: Dictionary = _numbers[_num_i]
	_num_i = (_num_i + 1) % _numbers.size()
	var l: Label = n["l"]
	l.text = str(int(round(value)))
	(l.label_settings as LabelSettings).font_color = col
	l.visible = true
	n["t"] = 0.0
	n["pos"] = world + Vector3(randf_range(-0.2, 0.2), 0.35, randf_range(-0.2, 0.2))
	n["dx"] = randf_range(30.0, 70.0) * (1.0 if randf() < 0.5 else -1.0)
func update_battle(b: Node, dt: float) -> void:
	var vs:= get_viewport().get_visible_rect().size
	var s:= _scale
	_letter = move_toward(_letter, 1.0 if _letter_on else 0.0, dt * 4.0)
	_letter_top.position = Vector2(0, -80.0 * s * (1.0 - _letter))
	_letter_bot.position = Vector2(0, vs.y - 80.0 * s * _letter)
	var controls: bool = b.state == "fight"
	for k in buttons:
		var show_key:bool=controls and (k in ["jump","atk"] if _pilot() else not b.gojo.immobile and not _hidden.has(k))
		(buttons[k] as TouchScreenButton).visible=show_key
		(_captions[k] as Label).visible=show_key
	pause_btn.visible = controls
	view_button.visible = controls
	view_button.text = "交还操控" if _pilot() else ["第一人称","第三人称","第二人称"][b.view_mode]
	lock_button.visible = controls and b.view_mode!=Battle.View.FIRST
	lock_button.text = "锁定视角" if b.view_locked[b.view_mode] else "滑动视角"
	(_captions["pause"] as Label).visible = controls
	if not controls and not _look.is_empty():
		_look.clear()
	if _announce_t < _announce_dur:
		_announce_t += dt
		var p:= _announce_t / _announce_dur
		_announce.modulate.a = clampf(minf(p * 8.0, (1.0 - p) * 4.0), 0.0, 1.0)
		var sc:= 1.0 + maxf(0.0, 0.25 - p) * 1.6
		_announce.scale = Vector2(sc, sc)
		_announce.pivot_offset = _announce.size * 0.5
	else:
		_announce.modulate.a = 0.0
	_sub_t -= dt
	_sub.modulate.a = clampf(_sub_t * 3.0, 0.0, 1.0)
	_sub.position = Vector2(vs.x * 0.07, 150.0 * s) if controls else Vector2(vs.x * 0.07, vs.y - 90.0 * s)
	_announce.position = Vector2(0, vs.y * (0.3 if controls else 0.14))
	_prompt_t -= dt
	_prompt.modulate.a = clampf(_prompt_t * 3.0, 0.0, 1.0) * (0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.012))
	_toast_t -= dt
	_toast.modulate.a = clampf(_toast_t * 2.0, 0.0, 1.0)
	if _title_t >= 0.0:
		_title_t += dt
		var a:= clampf(minf(_title_t * 2.0, (3.4 - _title_t) * 2.0), 0.0, 1.0)
		_title1.modulate.a = a
		_title2.modulate.a = a
	else:
		_title1.modulate.a = 0.0
		_title2.modulate.a = 0.0
	if _flash_t > 0.0:
		_flash_t -= dt
		_flash.color = Color(_flash_col.r, _flash_col.g, _flash_col.b, _flash_col.a * maxf(0.0, _flash_t / _flash_dur))
	else:
		_flash.color.a = 0.0
	_hurt_t = maxf(0.0, _hurt_t - dt)
	_slash_t = maxf(0.0, _slash_t - dt)
	var g: Gojo = b.gojo
	var low:= 0.0
	if g.alive and g.hp < g.max_hp * 0.3:
		low = 0.16 + 0.08 * sin(Time.get_ticks_msec() * 0.003)
	_hurt.modulate.a = maxf(_hurt_t * 2.2, low)
	var cam: Camera3D = b.cam
	for n in _numbers:
		var l: Label = n["l"]
		if not l.visible:
			continue
		n["t"] += dt
		var t: float = n["t"]
		if t > 0.9 or cam.is_position_behind(n["pos"]):
			l.visible = false
			continue
		var sp:= cam.unproject_position(n["pos"] + Vector3(0, t * 1.2, 0))
		l.position = sp - Vector2(40, 20) + Vector2(float(n.get("dx", 0.0)) * minf(1.0, t * 4.0), 0)
		l.modulate.a = clampf((0.9 - t) * 4.0, 0.0, 1.0)
	_voice_t -= dt
	_voice_lbl.visible = controls and _voice_t > 0.0
	_voice_lbl.modulate.a = clampf(_voice_t * 2.0, 0.0, 1.0)
	_voice_lbl.position = Vector2(30.0 * s + 34.0 * s, vs.y * 0.44 - 16.0 * s)
	var combo: int = b._combo
	_combo.visible = combo >= 3 and controls
	_combo.text = "%d 连击" % combo
	_combo.position = Vector2(30.0 * s, vs.y * 0.34)
	_fps.visible = Settings.show_fps
	if Settings.show_fps:
		_fps.text = "%d FPS · %d DC" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
		_fps.position = Vector2(vs.x * 0.5 - 60.0 * s, 64.0 * s)
	var bar_vis: bool = b.state == "fight" or b.state == "end"
	bars.visible = bar_vis
	for l in _names + [_phase_lbl, _adapt_lbl]:
		l.visible = bar_vis
	for k in _bar_lbl:
		(_bar_lbl[k] as Label).visible = bar_vis
	_bar_lbl["hp"].text = "体力"
	_bar_lbl["ce"].text = "咒力" if g.max_ce > 0.0 else ""
	var inf_l: Label = _bar_lbl["inf"]
	if not g.is_gojo():
		var st: Array = b.roster.status()
		inf_l.text = st[0]
		(inf_l.label_settings as LabelSettings).font_color = st[1]
	elif g.burnout > 0.0:
		inf_l.text = "术式熔断 %.1f" % g.burnout
		(inf_l.label_settings as LabelSettings).font_color = Color(1, 0.45, 0.35)
	else:
		inf_l.text = "无下限 · 自动"
		if g.kit=="yutajo":
			var remain:= maxi(0,ceili(300.0-float(b.stats.time)))
			inf_l.text = "五分钟结束 · 身体停摆" if g.immobile else "无下限 · %d:%02d" % [remain/60,remain%60]
		(inf_l.label_settings as LabelSettings).font_color = Color(0.6, 0.95, 1.0)
	if g.immobile:
		inf_l.text = "五分钟结束 · 身体停摆"
	if g.chant.has("slash"):
		inf_l.text = "解 · %d%%  %.1f秒" % [150 if g.chant.slash.lv==2 else 125,g.chant.slash.t]
	if g.is_gojo():
		(_captions.seal as Label).text = "解印" if g.seal else "结印"
		(_captions.blue as Label).text = b.blue_title()
		if g.seal:
			inf_l.text = "帝释天印 · 领域瞬发"
		if b.blue_active():
			inf_l.text += "  ·  苍维持"
	(_captions.heal as Label).modulate = Color("7dffb5") if g.rct_focus>0 else Color.WHITE
	var pn:= _purple_name(g)
	if g.kit=="mai" and not b.roster.ammo_ready("purple"):
		_bar_lbl["tech"].text = "第七弹 · 已用" if b.roster.constructed else "第七弹 · 需空巢"
	elif pn == "":
		_bar_lbl["tech"].text = ""
	elif g.burnout > 0.0:
		_bar_lbl["tech"].text = pn + " · 熔断中"
	elif g.kit == "yuta" and g.tech >= 100.0 and g.rika_t <= 0.0:
		_bar_lbl["tech"].text = pn + " · 需要里香在场"
	elif g.kit == "kashimo" and g.amber_t > 0.0:
		_bar_lbl["tech"].text = "电磁炮" + (" · 就绪" if g.ready_for("purple") else "")
	elif g.kit == "kashimo" and g.amber_t < -1.5:
		_bar_lbl["tech"].text = "幻兽琥珀 · 已用"
	elif g.kit == "megumi" and b.roster.ally_of("maho") != null:
		_bar_lbl["tech"].text = pn + " · 仪式进行中"
	else:
		_bar_lbl["tech"].text = pn + " · 就绪" if g.ready_for("purple") else (pn if g.tech < 100.0 else pn + " · 咒力不足")
	if (g.K["domain"] as Array).is_empty():
		_bar_lbl["dom"].text = ""
	else:
		var dn:= "领域" if g.is_gojo() else str(g.K["domain"][0])
		_bar_lbl["dom"].text = dn + " · 就绪" if g.ready_for("domain") else dn+" %d%%"%int(g.dom)
		if g.battle.vow_delay>0:
			_bar_lbl["dom"].text=dn+" · 缓充 %.1f"%g.battle.vow_delay
	_bar_lbl["maho"].visible = bar_vis and b.mahoraga != null and b.mahoraga.alive
	_bar_lbl["maho"].text = "魔虚罗"
	_bar_lbl["zone"].visible = bar_vis and g.zone > 0.0
	_bar_lbl["zone"].text = "黑闪状态（判定更宽 · 输出 120%%）%s" % ("" if g.bf_chain < 2 else " · 连续 %d" % g.bf_chain)
	var sk: Sukuna = b.sukuna
	_bar_lbl["sdom"].text = ("宿傩 术式熔断 %.0f" % sk.burnout) if sk.burnout > 0.0 else "← 宿傩领域"
	if g.is_gojo():
		(_captions["heal"] as Label).text = "破脑" if g.burnout > 0.0 else "反转"
	(_captions["atk"] as Label).text="下降" if _pilot() else "攻击"
	if _pilot():
		(_captions["jump"] as Label).text="上升"
	elif g.can_fly():
		(_captions["jump"] as Label).text="悬浮中" if g.flight_hold else ("上升" if g.thrusting and g.kit!="uro" else "飞行")
	elif g.kit=="uro":
		(_captions["jump"] as Label).text="跳跃"
	elif g.kit == "kashimo":
		(_captions["purple"] as Label).text = "电磁" if g.amber_t > 0.0 else "琥珀"
	_status.visible = controls and g.burnout > 0.0 and g.alive and g.can_repair()
	if g.is_sukuna():
		(_captions["heal"] as Label).text = "修复" if g.burnout > 0.0 else "反转"
	if _status.visible and g.is_sukuna():
		_status.text = "长按攻击 + 点修复 · 解除熔断（咒力 %d）" % int(g.repair_cost())
	elif _status.visible:
		_status.text = "长按攻击 + 反转 = 破坏大脑（死亡率 %d%%）" % int(round(g.repair_death_chance() * 100.0))
	_names[0].text = str(g.K["name"])
	_names[0].position = Vector2(26.0 * s, 8.0 * s)
	_names[1].text = "两面宿傩"
	_names[1].position = Vector2(vs.x - 150.0 * s, 8.0 * s)
	_phase_lbl.text = ["", "第一阶段", "第二阶段 · 魔虚罗", "第三阶段 · 世界斩"][b.sukuna.phase]
	if b.wheel_actor and sk.phase<3:
		_phase_lbl.text = "调伏仪式"
	if sk.reformed:
		_phase_lbl.text = "原身 · 两面宿傩"
	if sk.brain>0:
		_phase_lbl.text = "脑伤 %.1fs" % sk.brain
	elif b.domain in ["shrine","clash"]:
		if b.domain == "shrine" and bool(b.shrine.get("sealed", false)):
			_phase_lbl.text = "御厨子 · 结界密闭粉尘！"
		elif b.domain == "shrine" and float(b.shrine.get("dust", 0.0)) >= 1.0:
			_phase_lbl.text = "御厨子 · 咒力 %d · 粉尘 %d%%" % [ceili(sk.ce), roundi(float(b.shrine.get("dust", 0.0)))]
		else:
			_phase_lbl.text = "御厨子 · 咒力 %d" % ceili(sk.ce)
	if b.summer:
		_names[1].text="禅院甚尔"
		_phase_lbl.text="苦夏 · 天逆鉾" if sk.action=="spear" else "苦夏 · 术师杀手"
		_bar_lbl["sdom"].text=("夏油杰  %d / %d"%[b.geto.hp,b.geto.max_hp]) if b.geto.alive else "夏油杰 · 倒下"
	var strip:= PackedStringArray()
	if b.director:
		var ctl=b.referee if b.referee and not b.vow_request.is_empty() else (b.talker if b.talker and b.talker.busy else b.director)
		var role_id:String="judge" if ctl.judging>=0 else ctl.mode
		if Settings.active(role_id):
			strip.append(("Codex" if Settings.route(role_id).source==2 else "DeepSeek")+" · "+str(ctl.status))
	if b.director or not b.conversation.is_empty():
		strip.append("怒 %d  赏 %d  玩心 %d"%[roundi(b.anger),roundi(b.respect),roundi(b.playfulness)])
	if b.agito and b.agito.alive:
		strip.append("敌颚吐 %d / %d"%[ceili(b.agito.hp),roundi(b.agito.max_hp)])
	if b.mahoraga and b.mahoraga.alive and b.mahoraga.order=="pause":
		strip.append("魔虚罗停手 %.1fs"%b.mahoraga.order_left)
	if b.disadvantage>=48.0:
		strip.append("劣势 %d"%roundi(b.disadvantage))
	if g.rct_focus>0:
		strip.append("反转增效 %.1fs"%g.rct_focus)
	if not g.pact.is_empty():
		strip.append(("待触发 " if g.pact.has("vm") and not g.pact.vm.active else "我方 ")+g.pact.terms+(" · 本局" if g.pact.get("permanent",false) else " %.0fs"%g.pact_time))
	if not sk.pact.is_empty():
		strip.append("宿傩 "+sk.pact.terms+" %.0fs"%sk.pact_time)
	if _pilot():
		strip=PackedStringArray(["宿傩视角    ·    %s 已定格    ·    高度 %.1f 米"%[g.display_name,sk.position.y]])
	elif g.can_fly() and (g.flying or g.flight_hold):
		var mode:="悬浮中，轻点下降" if g.flight_hold else ("长按上升" if g.thrusting else "轻点悬浮")
		strip.insert(0,"%s   %.1f / %d 米"%[mode,g.position.y,Gojo.FLY_MAX])
	_duel.text = "   ·   ".join(strip)
	_duel.visible = b.state=="fight" and strip.size()>0
	_duel.position = Vector2(24*s,195*s)
	_duel.size = Vector2(vs.x-48*s,35*s)
	_phase_lbl.position = Vector2(vs.x - 486.0 * s, 12.0 * s)
	var m: Mahoraga = b.mahoraga
	_adapt_delay -= dt
	_adapt_lbl.size.x = 490.0 * s
	_adapt_lbl.position = Vector2(vs.x - 516.0 * s, 105.0 * s)
	if b.wheel_actor:
		if _adapt_delay<=0:
			_adapt_delay = 0.1
			_adapt_lbl.text = b.wheel_actor.wheel_status()
	elif m and m.alive:
		if _adapt_delay <= 0.0:
			_adapt_delay = 0.10
			_adapt_lbl.text = m.wheel_status()
	elif b.maho_finish_t > 0.0:
		_adapt_lbl.text = "魔虚罗击破  ·  " + b.maho_finish
	else:
		_adapt_lbl.text = ""
	bars.queue_redraw()
	overlay.queue_redraw()
	stick.queue_redraw()
func _bar(c: Control, pos: Vector2, w: float, h: float, frac: float, col: Color, back:= Color(0, 0, 0, 0.55)) -> void:
	c.draw_rect(Rect2(pos - Vector2(2, 2), Vector2(w + 4, h + 4)), back)
	c.draw_rect(Rect2(pos, Vector2(w * clampf(frac, 0.0, 1.0), h)), col)
func _draw_bars() -> void:
	if not is_instance_valid(battle):
		return
	var vs:= get_viewport().get_visible_rect().size
	var s:= _scale
	var g: Gojo = battle.gojo
	var x:= 26.0 * s
	var w:= 400.0 * s
	_bar(bars, Vector2(x, 44.0 * s), w, 18.0 * s, g.hp / g.max_hp, Color(0.92, 0.95, 1.0))
	if g.max_ce > 0.0:
		_bar(bars, Vector2(x, 68.0 * s), w, 9.0 * s, g.ce / g.max_ce, Color(0.3, 0.85, 1.0) if g.burnout <= 0.0 else Color(0.55, 0.45, 0.5))
	if g.burnout > 0.0:
		var bmax: float = Gojo.BURNOUT if g.is_gojo() else maxf(1.0, float(g.K["burnout"]))
		bars.draw_rect(Rect2(Vector2(x, 79.0 * s), Vector2(w * minf(1.0, g.burnout / bmax), 3.0 * s)), Color(1, 0.35, 0.25))
	var pcol:= btn_col("purple")
	if _purple_name(g) != "":
		var tf:= g.tech / 100.0
		if g.kit == "kashimo" and g.amber_t > 0.0:
			tf = g.amber_t / float(Gojo.AMBER_T[battle.diff])
			pcol = Color(0.6, 0.88, 1.0)
		_bar(bars, Vector2(x, 84.0 * s), w * 0.48, 13.0 * s, tf, pcol.darkened(0.25) if g.tech < 100.0 else pcol.lightened(0.3))
	if not (g.K["domain"] as Array).is_empty():
		_bar(bars, Vector2(x + w * 0.52, 84.0 * s), w * 0.48, 13.0 * s, g.dom / 100.0, Color(0.55, 0.65, 0.85) if g.dom < 100.0 else Color(1, 1, 1))
	if g.zone > 0.0:
		bars.draw_rect(Rect2(Vector2(x, 124.0 * s), Vector2(w * g.zone / maxf(1.0, float(g.K["zone"])), 4.0 * s)), Color(1, 0.2, 0.25))
	_draw_arms(Vector2(x + w + 12.0 * s, 44.0 * s), g.arm_hp, Gojo.ARM_MAX)
	if g.sd > 0.0:
		_bar(bars, Vector2(x, 132.0 * s), w * 0.48, 8.0 * s, g.sd / 100.0, Color(0.8, 0.9, 1.0))
	var sk: Sukuna = battle.sukuna
	var sx:= vs.x - 26.0 * s - 460.0 * s
	var sw:= 460.0 * s
	var arm_pos:=Vector2(sx-52*s,44*s)
	if arm_pos.x<top_slots.agito.end.x+6*s:
		arm_pos=Vector2(sx+sw-42*s,68*s)
	if not battle.summer:_draw_arms(arm_pos,sk.arm_hp,Sukuna.ARM_MAX)
	_bar(bars, Vector2(sx, 44.0 * s), sw, 20.0 * s, sk.hp / sk.max_hp, Color(0.95, 0.22, 0.25))
	if sk.soul > 1.0:
		var sf:= clampf(sk.soul / sk.max_hp, 0.0, 1.0)
		bars.draw_rect(Rect2(Vector2(sx + sw * (1.0 - sf), 44.0 * s), Vector2(sw * sf, 20.0 * s)), Color(0.35, 0.18, 0.55, 0.85))
	if g.kit == "kashimo":
		var ch: float = battle.roster.charge_of(sk)
		if ch > 0.5:
			bars.draw_rect(Rect2(Vector2(sx, 66.0 * s), Vector2(sw * ch / 100.0, 3.0 * s)), Color(0.6, 0.9, 1.0))
	for mark in ([] if battle.summer else [0.65, 0.3]):
		bars.draw_rect(Rect2(Vector2(sx + sw * mark - 1.5 * s, 40.0 * s), Vector2(3.0 * s, 28.0 * s)), Color(1, 1, 1, 0.75))
	if battle.summer:
		_bar(bars,Vector2(sx,70*s),sw*0.5,9*s,battle.geto.hp/battle.geto.max_hp,Color("70e1c4"))
	else:_bar(bars, Vector2(sx, 70.0 * s), sw * 0.5, 6.0 * s, sk.dom / 100.0, Color(0.7, 0.1, 0.15) if sk.burnout <= 0.0 else Color(0.4, 0.35, 0.35))
	var m: Mahoraga = battle.mahoraga
	if g.aim_target == sk and m and m.alive:
		bars.draw_rect(Rect2(Vector2(sx - 4, 40.0 * s), Vector2(sw + 8, 28.0 * s)), Color(1, 1, 1, 0.9), false, 2.0 * s)
	if m and m.alive:
		_bar(bars, Vector2(sx, 82.0 * s), sw, 12.0 * s, m.hp / m.max_hp, Color(0.95, 0.88, 0.65))
		if g.aim_target == m:
			bars.draw_rect(Rect2(Vector2(sx - 4, 78.0 * s), Vector2(sw + 8, 20.0 * s)), Color(1, 1, 1, 0.9), false, 2.0 * s)
		var wc:= Vector2(sx - 34.0 * s, 86.0 * s)
		bars.draw_arc(wc, 22.0 * s, 0, TAU, 24, Color(0.85, 0.7, 0.3), 3.0 * s)
		if not m.recent.is_empty():
			var prog: float = m.adapt[m.recent[0]].work
			bars.draw_arc(wc, 26.0 * s, -PI * 0.5, -PI * 0.5 + TAU * prog, 36, Color(0.55, 1.0, 0.82), 2.5 * s)
		for i in 8:
			var a:= TAU * i / 8.0 + m._shown_turn
			bars.draw_line(wc, wc + Vector2(cos(a), sin(a)) * 22.0 * s, Color(0.85, 0.7, 0.3), 2.0 * s)
func _draw_arms(at: Vector2, hp: Dictionary, mx: float) -> void:
	var s:= _scale
	var i:= 0
	for side: String in ["l", "r"]:
		var k:= clampf(float(hp[side]) / mx, 0.0, 1.0)
		var c:= at + Vector2(i * 22.0 * s + 9.0 * s, 9.0 * s)
		var col:= Color(1, 1, 1).lerp(Color(1, 0.2, 0.2), 1.0 - k)
		bars.draw_circle(c, 8.0 * s, Color(col.r, col.g, col.b, 0.85))
		if k <= 0.0:
			bars.draw_line(c - Vector2(8, 8) * s, c + Vector2(8, 8) * s, Color(0.1, 0, 0), 3.0 * s)
			bars.draw_line(c + Vector2(-8, 8) * s, c + Vector2(8, -8) * s, Color(0.1, 0, 0), 3.0 * s)
		i += 1
func _draw_overlay() -> void:
	if not is_instance_valid(battle):
		return
	if _slash_t > 0.0:
		var a:= _slash_t / 0.45
		for ln in _slash_lines:
			overlay.draw_line(ln[0], ln[1], Color(1, 0.25, 0.25, 0.5 * a), 10.0 * _scale * a)
			overlay.draw_line(ln[0], ln[1], Color(1, 1, 1, 0.85 * a), 2.5 * _scale)
	if battle.state != "fight":
		if _clash_on:
			_draw_clash()
		return
	var g: Gojo = battle.gojo
	if _pilot() or g.immobile:
		return
	var tnow:= Time.get_ticks_msec() * 0.001
	if battle.view_mode!=Battle.View.SECOND:
		_draw_crosshair(g, tnow)
		_draw_arrows(tnow)
	_draw_mic(tnow)
	for b: Array in BTN:
		var name: String = b[0]
		if _hidden.has(name):
			continue
		var c: Vector2 = _btn_centers[name]
		var r: float = _btn_r[name]
		var col: Color = btn_col(name)
		if name=="blue" and g.is_gojo():
			overlay.draw_arc(c,r*1.13,0,TAU,40,Color(0.3,0.76,1,0.58),2.0*_scale,true)
			if blue_finger>=0:
				var nub:= c+blue_axis*r*1.23
				overlay.draw_line(c,nub,Color("84dcff"),3.0*_scale,true)
				overlay.draw_circle(nub,12.0*_scale,Color("b6f0ffdd"))
		if name=="seal" and g.seal:
			overlay.draw_arc(c,r+5.0,0,TAU,50,Color("99fffb"),4.0*_scale,true)
		var frac:= 0.0
		var usable:= true
		var ce_ok:= func (cost: float) -> bool: return g.max_ce <= 0.0 or g.ce >= cost
		match name:
			"blue", "red", "heal", "blink":
				frac = g.cd.get(name, 0.0) / maxf(0.001, g.cd_max(name))
				usable = ce_ok.call(g.cost_of(name))
				if name == "heal" and g.burnout > 0.0 and g.can_repair():
					frac = 0.0
					usable = g.ce >= g.repair_cost()
				if name == "red" and g.kit == "yuta" and g.rika_t > 0.0:
					frac = 1.0 - g.rika_t / 20.0
			"purple":
				frac = 1.0 - g.tech / 100.0
				usable = ce_ok.call(g.cost_of("purple"))
				if g.kit == "kashimo" and g.amber_t > 0.0:
					frac = g.cd.get("purple", 0.0) / g.cd_max("purple")
				elif g.kit == "kashimo" and g.amber_t < -1.5:
					frac = 1.0
					usable = false
				elif g.kit == "yuta" and g.rika_t <= 0.0:
					usable = false
			"domain":
				frac = 1.0 - g.dom / 100.0
				usable = ce_ok.call(g.cost_of("domain")) and g.hands_ok()
			"sdomain":
				if g.K.get("x4", false):
					frac = g.cd.get("sdomain", 0.0) / maxf(0.001, g.cd_max("sdomain"))
					usable = ce_ok.call(g.cost_of("sdomain")) and not (g.kit == "sukuna_megumi" and battle.roster.ally_of("maho") != null)
				else:
					frac = g.cd.get("sdomain", 0.0) / g.cd_max("sdomain")
					usable = g.sd > 0.0 or g.ce >= g.cost_of("sdomain")
				if g.sd > 0.0:
					overlay.draw_arc(c, r * 1.22, 0, TAU, 40, Color(0.85, 0.95, 1.0, 0.95), 5.0 * _scale)
		if name=="blue" and g.is_gojo() and battle.blue_active():
			frac = 0
			usable = true
		if name=="domain" and battle.domain=="pshrine":
			frac = 0
			usable = true
		if (name=="domain" and g.pact.get("cost")=="domain") or (name=="heal" and g.pact.get("cost")=="rct"):
			usable = false
		var burnt: bool = g.burnout > 0.0 and name in g.techniques()
		if frac > 0.001 and not burnt:
			_pie(c, r * 0.94, frac, Color(0, 0, 0, 0.55))
		if burnt:
			overlay.draw_circle(c, r * 0.94, Color(0.15, 0.0, 0.0, 0.6))
			overlay.draw_arc(c, r * 0.94, 0, TAU, 32, Color(1, 0.3, 0.25, 0.8), 3.0 * _scale)
			overlay.draw_line(c + Vector2(-0.6, -0.6) * r, c + Vector2(0.6, 0.6) * r, Color(1, 0.3, 0.3, 0.9), 4.0 * _scale)
			overlay.draw_line(c + Vector2(-0.6, 0.6) * r, c + Vector2(0.6, -0.6) * r, Color(1, 0.3, 0.3, 0.9), 4.0 * _scale)
		elif not usable:
			overlay.draw_circle(c, r * 0.94, Color(0.1, 0.0, 0.0, 0.45))
			overlay.draw_line(c + Vector2(-0.6, 0.6) * r, c + Vector2(0.6, -0.6) * r, Color(1, 0.3, 0.3, 0.9), 4.0 * _scale)
		if not burnt and ((name == "purple" and g.ready_for("purple")) or (name == "domain" and g.ready_for("domain"))):
			var pulse:= 0.5 + 0.5 * sin(tnow * 8.0)
			overlay.draw_arc(c, r * (1.08 + 0.06 * pulse), 0, TAU, 40, Color(col.r, col.g, col.b, 0.5 + 0.5 * pulse), 4.0 * _scale)
		if name == "domain" and battle.counter_window and g.ready_for("domain"):
			overlay.draw_arc(c, r * 1.3, 0, TAU, 40, Color(1, 0.9, 0.3, 0.9), 6.0 * _scale)
		if name == "atk" and g.bf_window > 0.0:
			overlay.draw_arc(c, r * 1.12, 0, TAU, 48, Color(1, 0.25, 0.3, 0.95), 7.0 * _scale)
		if name == "heal" and g.burnout > 0.0:
			var p2:= 0.5 + 0.5 * sin(tnow * 6.0)
			overlay.draw_arc(c, r * (1.1 + 0.08 * p2), 0, TAU, 40, Color(1, 0.25, 0.2, 0.6 + 0.4 * p2), 4.0 * _scale)
		if g.chant.has(name) or (g.chant.has("slash") and name==("purple" if g.kit=="yuji" else "blue")):
			var lv: int = g.chant.get(name,g.chant.get("slash",{}))["lv"]
			var pg:= 0.6 + 0.4 * sin(tnow * 7.0)
			overlay.draw_arc(c, r * 1.22, 0, TAU, 40, Color(1, 0.82, 0.3, pg), 4.0 * _scale)
			if lv >= 2:
				overlay.draw_arc(c, r * 1.34, 0, TAU, 40, Color(1, 0.9, 0.5, pg), 3.0 * _scale)
		var hold:= _hold_frac(g, name)
		if hold >= 0.0:
			overlay.draw_arc(c, r * 1.16, - PI * 0.5, - PI * 0.5 + TAU * hold, 48, Color(col.r, col.g, col.b, 0.95).lightened(0.3), 6.0 * _scale)
	if _clash_on:
		_draw_clash()
func _hold_frac(g: Gojo, name: String) -> float:
	if not g.is_gojo():
		match name:
			"red":
				if g.action == "guard":
					return clampf(g.action_t / 2.0, 0.0, 1.0)
			"purple":
				if g.action in ["beam", "railgun"]:
					return clampf(g.action_t / (0.8 if g.action == "beam" else 0.4), 0.0, 1.0)
				if g.action == "amber":
					return clampf(g.action_t / 0.9, 0.0, 1.0)
		return -1.0
	match name:
		"blue":
			if g.action == "blue":
				return clampf(g.action_t / Gojo.HOLD, 0.0, 1.0) * 0.25
			if g.action == "blue_max":
				return 0.25 + 0.75 * clampf(g.action_t / 3.5, 0.0, 1.0)
		"red":
			if g.action == "red":
				return clampf(g.action_t / Gojo.HOLD, 0.0, 1.0) * 0.25
			if g.action == "red_max":
				return 0.25 + 0.75 * clampf(g.action_t / 2.5, 0.0, 1.0)
		"purple":
			if g.action == "purple":
				return clampf(g.action_t / Gojo.PURPLE_FULL, 0.0, 1.0)
		"atk":
			if g.repair_t >= 0.0:
				return clampf(g.repair_t / Gojo.REPAIR_TIME, 0.0, 1.0)
		"jump":
			if (g.thrusting or g.flight_hold) and g.position.y > 2.0:
				return clampf(g.position.y / Gojo.FLY_MAX, 0.0, 1.0)
	return -1.0
func _draw_crosshair(g: Gojo, tnow: float) -> void:
	var vs:= get_viewport().get_visible_rect().size
	var c:= vs * 0.5
	var s:= _scale
	var on_target:= g.aim_target != null
	var col:= Color(1, 0.35, 0.3, 0.95) if on_target else Color(1, 1, 1, 0.85)
	var gap:= (7.0 if on_target else 10.0) * s
	var ln:= 9.0 * s
	for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		overlay.draw_line(c + d * gap, c + d * (gap + ln), Color(0, 0, 0, 0.5), 4.0 * s)
		overlay.draw_line(c + d * gap, c + d * (gap + ln), col, 2.0 * s)
	overlay.draw_circle(c, 2.2 * s, col)
	if not g.is_gojo():
		if g.sword_t > 0.0:
			overlay.draw_arc(c, 30.0 * s, 0, TAU, 40, Color(1, 0.85, 0.45, 0.6 + 0.2 * sin(tnow * 8.0)), 2.5 * s)
		return
	if g.burnout > 0.0:
		var spin:= tnow * 1.5
		for i in 6:
			var a0:= spin + TAU * i / 6.0
			overlay.draw_arc(c, 30.0 * s, a0, a0 + 0.55, 6, Color(1, 0.35, 0.25, 0.8), 2.0 * s)
	else:
		overlay.draw_arc(c, 30.0 * s, 0, TAU, 40, Color(0.6, 0.95, 1.0, 0.22 + 0.08 * sin(tnow * 3.0)), 1.5 * s)
func _draw_arrows(tnow: float) -> void:
	var vs:= get_viewport().get_visible_rect().size
	var s:= _scale
	var cam: Camera3D = battle.cam
	var c:= vs * 0.5
	var inv:= cam.global_transform.affine_inverse()
	for e: Fighter in battle.enemies:
		if not e.alive:
			continue
		var p:= e.center()
		var local: Vector3 = inv * p
		if local.z < 0.0:
			var sp:= cam.unproject_position(p)
			if sp.x > 40.0 * s and sp.x < vs.x - 40.0 * s and sp.y > 40.0 * s and sp.y < vs.y - 40.0 * s:
				continue
		var d:= Vector2(local.x, - local.y)
		if local.z > 0.0 and d.length() < 0.3:
			d = Vector2(0, 1)
		d = d.normalized()
		var ax:= vs.x * 0.44
		var ay:= vs.y * 0.4
		var k:= 1.0 / sqrt(pow(d.x / ax, 2) + pow(d.y / ay, 2))
		var tip:= c + d * k
		var col:= Color(1, 0.25, 0.25) if e is Sukuna else Color(0.95, 0.8, 0.4)
		var dist:= e.position.distance_to(battle.gojo.position)
		var near:= dist < 7.0
		var a:= 0.55 + (0.45 * (0.5 + 0.5 * sin(tnow * 14.0)) if near else 0.25)
		var sz:= (20.0 if near else 15.0) * s
		var side:= Vector2(- d.y, d.x)
		var pts:= PackedVector2Array([tip, tip - d * sz * 1.6 + side * sz, tip - d * sz * 1.6 - side * sz])
		overlay.draw_colored_polygon(pts, Color(col.r, col.g, col.b, a))
		overlay.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(0, 0, 0, 0.6), 2.0 * s)
func _draw_mic(tnow: float) -> void:
	if battle and battle.gojo.kit=="mahoraga":
		return
	if not Voice.listening:
		return
	var s:= _scale
	var vs:= get_viewport().get_visible_rect().size
	var c:= Vector2(30.0 * s + 14.0 * s, vs.y * 0.44)
	var lv:= clampf(Voice.level, 0.0, 1.0)
	overlay.draw_circle(c, 16.0 * s, Color(0, 0, 0, 0.45))
	overlay.draw_circle(c, 16.0 * s * (0.3 + 0.7 * lv), Color(1, 0.85, 0.4, 0.35 + 0.5 * lv))
	overlay.draw_arc(c, 16.0 * s, 0, TAU, 28, Color(1, 0.85, 0.4, 0.9), 2.0 * s)
	overlay.draw_rect(Rect2(c + Vector2(-3, -9) * s, Vector2(6, 11) * s), Color(1, 1, 1, 0.95))
	overlay.draw_arc(c + Vector2(0, -1) * s, 6.0 * s, 0.2, PI - 0.2, 10, Color(1, 1, 1, 0.95), 1.6 * s)
	overlay.draw_line(c + Vector2(0, 5) * s, c + Vector2(0, 9) * s, Color(1, 1, 1, 0.95), 1.6 * s)
func _pie(c: Vector2, r: float, frac: float, col: Color) -> void:
	# A full sector repeats its first vertex. Draw the disk directly.
	if frac>=0.999:
		overlay.draw_circle(c,r,col)
		return
	var pts:= PackedVector2Array([c])
	var n:= maxi(3, int(32 * frac))
	for i in n + 1:
		var a:= - PI * 0.5 + TAU * frac * i / n
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	overlay.draw_colored_polygon(pts, col)
func _draw_clash() -> void:
	var vs:= get_viewport().get_visible_rect().size
	var s:= _scale
	var p: float = battle.clash.get("p", 0.0)
	var w:= 520.0 * s
	var pos:= Vector2(vs.x * 0.5 - w * 0.5, 140.0 * s)
	var v: float = battle.clash.get("v", p)
	overlay.draw_rect(Rect2(pos - Vector2(3, 3), Vector2(w + 6, 22.0 * s + 6)), Color(0, 0, 0, 0.7))
	overlay.draw_rect(Rect2(pos, Vector2(w * clampf(v, 0.0, 1.0), 22.0 * s)), Color(0.55, 0.75, 1.0) if battle.clash.get("small", false) == false else Color(0.8, 0.9, 1.0))
	overlay.draw_rect(Rect2(Vector2(pos.x + w * clampf(v, 0.0, 1.0), pos.y), Vector2(w * (1.0 - clampf(v, 0.0, 1.0)), 22.0 * s)), Color(0.75, 0.1, 0.15, 0.85))
func _draw_stick() -> void:
	if editing:
		_draw_editor()
		return
	if not is_instance_valid(battle) or battle.state != "fight":
		return
	var s:= _scale
	var o:= _stick_origin if _stick_id >= 0 else _stick_center
	var a:= 0.6 if _stick_id >= 0 else 0.4
	var r:= _stick_r
	stick.draw_circle(o, r, Color(1, 1, 1, a * 0.28))
	stick.draw_arc(o, r, 0, TAU, 40, Color(1, 1, 1, a + 0.2), 3.0 * s)
	stick.draw_circle(o + _stick_vec * r, r * 0.42, Color(1, 1, 1, a + 0.3))
func _build_editor() -> void:
	_edit_bar = HBoxContainer.new()
	_edit_bar.add_theme_constant_override("separation", 14)
	var sb:= StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.12, 0.2, 0.95)
	sb.border_color = Color(0.6, 0.8, 1.0, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	var sbh:= sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color(0.2, 0.26, 0.42, 0.98)
	for spec in [["缩小", func (): _edit_resize(-0.1)], ["放大", func (): _edit_resize(0.1)],
			["恢复默认", _edit_reset], ["保存", func (): end_layout_edit(true)],
			["取消", func (): end_layout_edit(false)]]:
		var b:= Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(130, 64)
		b.add_theme_font_size_override("font_size", 26)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sbh)
		b.add_theme_stylebox_override("pressed", sbh)
		b.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
		b.pressed.connect(spec[1])
		_edit_bar.add_child(b)
	_edit_bar.visible = false
	ui.add_child(_edit_bar)
	_edit_tip = _label(26, Color(1, 0.95, 0.7))
	_edit_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit_tip.text = "拖动按键或摇杆到想要的位置；点选后可放大 / 缩小"
	_edit_tip.visible = false
func begin_layout_edit(done: Callable) -> void:
	editing = true
	_edit_done = done
	_edit_layout = Settings.btn_layout.duplicate(true)
	_edit_sel = ""
	_edit_finger = -1
	process_mode = Node.PROCESS_MODE_ALWAYS
	reset_input()
	for k in buttons:
		(buttons[k] as TouchScreenButton).action = ""
	visible = true
	bars.visible = false
	overlay.visible = false
	for k in buttons:
		(buttons[k] as TouchScreenButton).visible = true
		(_captions[k] as Label).visible = true
	pause_btn.visible = false
	(_captions["pause"] as Label).visible = false
	_edit_bar.visible = true
	_edit_tip.visible = true
	_layout()
	_layout.call_deferred()
	stick.queue_redraw()
func end_layout_edit(save: bool) -> void:
	if save:
		Settings.btn_layout = _edit_layout.duplicate(true)
		Settings.save()
	editing = false
	for b: Array in BTN:
		(buttons[b[0]] as TouchScreenButton).action = b[0]
	_edit_bar.visible = false
	_edit_tip.visible = false
	process_mode = Node.PROCESS_MODE_PAUSABLE
	bars.visible = true
	overlay.visible = true
	reset_input()
	_layout()
	set_battle_visible(is_instance_valid(battle))
	if _edit_done.is_valid():
		_edit_done.call()
func _edit_reset() -> void:
	_edit_layout = {}
	_edit_sel = ""
	_layout()
	stick.queue_redraw()
func _edit_item_at(p: Vector2) -> String:
	var best:= ""
	var bd:= INF
	for k: String in _btn_centers:
		var d:= p.distance_to(_btn_centers[k])
		if d <= float(_btn_r[k]) * 1.25 and d < bd:
			best = k
			bd = d
	if best == "" and p.distance_to(_stick_center) <= _stick_r * 1.25:
		best = "stick"
	return best
func _edit_center(name: String) -> Vector2:
	return _stick_center if name == "stick" else _btn_centers[name]
func _edit_input(event: InputEvent) -> void:
	var vs:= get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var e:= event as InputEventScreenTouch
		if e.pressed:
			if Rect2(_edit_bar.position, _edit_bar.size).has_point(e.position):
				return
			var it:= _edit_item_at(e.position)
			if it != "":
				_edit_sel = it
				_edit_finger = e.index
				_edit_grab = _edit_center(it) - e.position
		elif e.index == _edit_finger:
			_edit_finger = -1
		stick.queue_redraw()
	elif event is InputEventScreenDrag:
		var d:= event as InputEventScreenDrag
		if d.index == _edit_finger and _edit_sel != "":
			var c:= d.position + _edit_grab
			c.x = clampf(c.x, 40.0, vs.x - 40.0)
			c.y = clampf(c.y, 40.0, vs.y - 40.0)
			var cur: Array = _edit_layout.get(_edit_sel, [0, 0, 1.0])
			_edit_layout[_edit_sel] = [c.x / vs.x, c.y / vs.y, float(cur[2])]
			_layout()
			stick.queue_redraw()
func _edit_resize(step: float) -> void:
	if _edit_sel == "":
		return
	var vs:= get_viewport().get_visible_rect().size
	var c:= _edit_center(_edit_sel)
	var cur: Array = _edit_layout.get(_edit_sel, [c.x / vs.x, c.y / vs.y, 1.0])
	_edit_layout[_edit_sel] = [cur[0], cur[1], clampf(float(cur[2]) + step, 0.6, 1.8)]
	_layout()
	stick.queue_redraw()
func _draw_editor() -> void:
	var vs:= get_viewport().get_visible_rect().size
	stick.draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.45))
	stick.draw_circle(_stick_center, _stick_r, Color(1, 1, 1, 0.18))
	stick.draw_arc(_stick_center, _stick_r, 0, TAU, 40, Color(1, 1, 1, 0.8), 3.0 * _scale)
	stick.draw_circle(_stick_center, _stick_r * 0.42, Color(1, 1, 1, 0.6))
	if _edit_sel != "":
		var c:= _edit_center(_edit_sel)
		var r: float = _stick_r if _edit_sel == "stick" else float(_btn_r[_edit_sel])
		stick.draw_arc(c, r * 1.15, 0, TAU, 48, Color(1, 0.85, 0.2, 1.0), 5.0 * _scale)
func _purple_name(g: Gojo) -> String:
	if not g.has_slot("purple"):return ""
	if g.kit in Kits.CASTS or g.kit in ["shoko","inumaki","mahoraga"]:
		return str(Kits.BTN[g.kit].purple[0])
	match g.kit:
		"gojo", "yutajo":
			return "茈"
		"yuji":
			return "解"
		"yuta":
			return "纯爱炮"
		"kashimo":
			return "幻兽琥珀"
		"maki":
			return "奇袭"
		"todo":
			return "振动拍"
		"sukuna_yuji", "sukuna_true":
			return "开"
		"sukuna_megumi":
			return "世界斩"
		"megumi":
			return "魔虚罗"
		"angel":
			return "天梯"
		"toji":
			return "游云"
	return ""
