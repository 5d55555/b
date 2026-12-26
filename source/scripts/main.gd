extends Node
var env: Environment
var sun: DirectionalLight3D
var cam: Camera3D
var arena: Arena
var fx: Fx
var hud: Hud
var battle: Battle
var replay: Replay
var menu_layer: CanvasLayer
var menu_root: Control
var panels:= {}
var _theme: Theme
var _show_rigs: Array[Rig] = []
var _title_t:= 0.0
const BAKE_EXPECTED:= 905
var _args:= {}
var _last_result:= {}
var _app_active:= true
var _help_page:= 0
var _title_vs: Label
var _sel_kit:= "gojo"
var _sel_btns:= {}
var _sel_info: Label
const UroPreview:=preload("res://scripts/uro_preview.gd")
var _uro_view: UroPreview
var _uro_button: Button
var _sel_name: Label
var _sel_stats: Control
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		var kv:= a.split("=", true, 1)
		_args[kv[0].trim_prefix("--")] = kv[1] if kv.size() > 1 else "1"
	MeshKit.bake_mode = _args.has("bake")
	var t0:= Time.get_ticks_usec()
	_build_world()
	_build_menus()
	apply_quality()
	print("TIMING startup_build_ms=%.1f" % ((Time.get_ticks_usec() - t0) / 1000.0))
	if _args.has("flight_test"):
		_flight_check.call_deferred()
	elif _args.has("tailor_test"):
		_test_tailor.call_deferred()
	elif _args.has("miwa_test"):
		_run_miwa_tests.call_deferred()
	elif _args.has("summer_test"):
		_run_summer_tests.call_deferred()
	elif _args.has("labtest"):
		_run_lab_tests.call_deferred()
	elif _args.has("sendaitest"):
		_run_sendai_tests.call_deferred()
	elif _args.has("motion202"):
		_test_motion202.call_deferred()
	elif _args.has("codextest"):
		_codex_suite.call_deferred()
	elif _args.has("v20test"):
		_v20_suite.call_deferred()
	elif _args.has("v19test"):
		_v19_suite.call_deferred()
	elif _args.has("v18test"):
		_v18_suite.call_deferred()
	elif _args.has("v17test"):
		_v17_suite.call_deferred()
	elif _args.has("v16test"):
		_v16_suite.call_deferred()
	elif _args.has("v15test"):
		_v15_suite.call_deferred()
	elif _args.has("v14test"):
		_v14_suite.call_deferred()
	elif _args.has("bake"):
		_bake.call_deferred()
	elif _args.has("deaths"):
		_death_shots.call_deferred(_args["deaths"])
	elif _args.has("flyshots"):
		_fly_shots.call_deferred(_args["flyshots"])
	elif _args.has("portraits"):
		_portraits.call_deferred(_args["portraits"])
	elif _args.has("v7shots"):
		_v7_shots.call_deferred(_args["v7shots"])
	elif _args.has("introshots"):
		_intro_shots.call_deferred(_args["introshots"])
	elif _args.has("v10shots"):
		_v10_shots.call_deferred(_args["v10shots"])
	elif _args.has("replayshots"):
		_replay_shots.call_deferred(_args["replayshots"])
	elif _args.has("gojoreplay"):
		_gojo_replay_shots.call_deferred(_args["gojoreplay"])
	elif _args.has("meshtime"):
		_mesh_timing.call_deferred()
	elif _args.has("autotest"):
		_autotest.call_deferred(int(_args["autotest"]))
	elif _args.has("rostershots"):
		_roster_shots.call_deferred(str(_args["rostershots"]))
	elif _args.has("v12test"):
		_v12_only.call_deferred()
	elif _args.has("v13test"):
		_v13_only.call_deferred()
	elif _args.has("kitfights"):
		_kit_fights.call_deferred(str(_args["kitfights"]))
	elif _args.has("shots"):
		_shots.call_deferred(_args["shots"])
	elif _args.has("bench"):
		_bench.call_deferred(_args["bench"])
	elif _args.has("hands"):
		_hand_shots.call_deferred(_args["hands"])
	else:
		show_title()
func _build_world() -> void:
	env = Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9aa4b0")
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 70.0
	env.fog_depth_end = 320.0
	env.fog_depth_curve = 1.2
	env.fog_light_color = Arena.FOG
	env.fog_sky_affect = 0.6
	env.glow_intensity = 0.7
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	var we:= WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -35, 0)
	sun.light_energy = 1.15
	sun.light_color = Color("fff1dc")
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	sun.shadow_blur = 1.0
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 62.0
	cam.far = 420.0
	cam.near = 0.1
	add_child(cam)
	cam.current = true
	arena = Arena.new()
	add_child(arena)
	env.sky = arena.make_sky()
	arena.setup(env, sun, Settings.effective_quality())
	fx = Fx.new()
	add_child(fx)
	fx.setup(cam)
	hud = Hud.new()
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(hud)
	var g:= Rig.build_player(Settings.kit, false)
	var s:= Rig.build_sukuna(false)
	add_child(g)
	add_child(s)
	g.position = Vector3(0, 0, 4.5)
	g.rotation.y = PI
	s.position = Vector3(0, 0, -4.5)
	s.set_base("spread")
	s.pose("spread")
	s.snap()
	_show_rigs = [g, s]
func _set_title_rig(kit: String) -> void:
	if _show_rigs.is_empty():
		return
	var old: Rig = _show_rigs[0]
	var g:= Rig.build_player(kit, Settings.effective_quality() == 0)
	add_child(g)
	g.position = old.position
	g.rotation = old.rotation
	g.visible = old.visible
	old.queue_free()
	_show_rigs[0] = g
	if is_instance_valid(_title_vs):
		_title_vs.text = "%s  VS  两面宿傩" % Kits.name_of(kit)
func apply_quality(full:= true) -> void:
	var q:= Settings.effective_quality()
	var vp:= get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = Settings.render_scale()
	vp.msaa_3d = Viewport.MSAA_2X if q >= 2 else Viewport.MSAA_DISABLED
	arena.apply_quality(q, full)
	fx.amount_mult = [0.5, 0.75, 1.0][q]
	if battle:
		battle.deco = 0.5 if q == 0 else 1.0
	if not full:
		return
	var per_vertex:= q == 0
	var rigs: Array[Rig] = _show_rigs.duplicate()
	if battle:
		for f in [battle.gojo, battle.sukuna, battle.mahoraga, battle.roster.rika if battle.roster else null]:
			if f:
				rigs.append(f.rig)
	for r in rigs:
		r.set_quality(per_vertex)
func _process(delta: float) -> void:
	_say_frame()
	if is_instance_valid(_uro_view) and Input.is_action_just_pressed("ui_cancel"):
		_close_uro()
		return
	if Input.is_action_just_pressed("pause") and battle and battle.state != "end" and not panels["result"].visible and not hud.editing:
		toggle_pause()
	if battle == null and panels["title"].visible:
		_title_t += delta
		var a:= _title_t * 0.12
		cam.global_position = Vector3(sin(a) * 15.0, 3.2 + sin(_title_t * 0.3) * 0.6, cos(a) * 15.0)
		cam.look_at(Vector3(0, 1.6, 0), Vector3.UP)
		for r in _show_rigs:
			r.animate(delta)
		fx.tick(delta)
func _build_menus() -> void:
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 10
	add_child(menu_layer)
	menu_root = Control.new()
	menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_layer.add_child(menu_root)
	_theme = Theme.new()
	var sb:= StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.12, 0.82)
	sb.border_color = Color(0.55, 0.75, 1.0, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	var sbh:= sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color(0.16, 0.2, 0.34, 0.9)
	sbh.border_color = Color(0.8, 0.9, 1.0)
	var sbp:= sb.duplicate() as StyleBoxFlat
	sbp.bg_color = Color(0.4, 0.3, 0.7, 0.95)
	_theme.set_stylebox("normal", "Button", sb)
	_theme.set_stylebox("hover", "Button", sbh)
	_theme.set_stylebox("pressed", "Button", sbp)
	_theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	_theme.set_font_size("font_size", "Button", 30)
	_theme.set_font_size("font_size", "Label", 28)
	_theme.set_color("font_color", "Button", Color(0.92, 0.95, 1.0))
	var panel_sb:= StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.02, 0.02, 0.05, 0.86)
	panel_sb.set_corner_radius_all(16)
	panel_sb.set_border_width_all(2)
	panel_sb.border_color = Color(0.5, 0.4, 0.9, 0.7)
	panel_sb.content_margin_left = 40
	panel_sb.content_margin_right = 40
	panel_sb.content_margin_top = 30
	panel_sb.content_margin_bottom = 30
	_theme.set_stylebox("panel", "PanelContainer", panel_sb)
	menu_root.theme = _theme
	_build_title()
	panels["settings"] = _panel("设置", [])
	panels["lens"] = _panel("镜头设置", [])
	panels["help"] = _panel("操作说明", [])
	panels["lab"] = _panel("训练场  /  调试", [])
	panels["pause"] = _panel("暂停", [["继续", _resume], ["训练调试", _open_lab], ["设置", func (): _open_settings("pause")], ["操作说明", func (): _show_panel("help")], ["重新开始", _restart], ["返回标题", _quit_to_title]])
	panels["result"] = _panel("", [["战斗回放", start_replay], ["再战一场", _restart], ["返回标题", _quit_to_title]])
	_loading_bg = TextureRect.new()
	_loading_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_loading_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_loading_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading_bg.visible = false
	menu_root.add_child(_loading_bg)
	menu_root.move_child(_loading_bg, 0)
	panels["loading"] = _panel("加载中…", [])
	_build_select()
	_ai_menu()
	_say_menu()
	_fill_help()
	for k in panels:
		panels[k].visible = false
func _build_title() -> void:
	var root:= Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(root)
	var shade:= TextureRect.new()
	var grad:= Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.78))
	grad.set_color(1, Color(0, 0, 0, 0.0))
	var gt:= GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 256
	gt.height = 8
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 620
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var v:= VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_TOP_LEFT)
	v.position = Vector2(60, 70)
	v.add_theme_constant_override("separation", 10)
	root.add_child(v)
	var t1:= Label.new()
	t1.text = "咒术回战 同人 · 人外魔境"
	t1.add_theme_font_size_override("font_size", 30)
	t1.add_theme_color_override("font_color", Color(0.85, 0.88, 1.0))
	t1.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	t1.add_theme_constant_override("outline_size", 8)
	v.add_child(t1)
	var t2:= Label.new()
	t2.text = "新宿决战"
	t2.add_theme_font_size_override("font_size", 96)
	t2.add_theme_color_override("font_outline_color", Color(0.3, 0.1, 0.5))
	t2.add_theme_constant_override("outline_size", 12)
	v.add_child(t2)
	var t3:= Label.new()
	_title_vs = t3
	t3.text = "%s  VS  两面宿傩" % Kits.name_of(Settings.kit)
	t3.add_theme_font_size_override("font_size", 34)
	t3.add_theme_color_override("font_color", Color(1, 0.78, 0.78))
	t3.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	t3.add_theme_constant_override("outline_size", 8)
	v.add_child(t3)
	var sp:= Control.new()
	sp.custom_minimum_size = Vector2(0, 20)
	v.add_child(sp)
	var start:= _button("开始战斗", func (): _open_select())
	start.custom_minimum_size = Vector2(340, 72)
	var play:=HBoxContainer.new()
	play.alignment=BoxContainer.ALIGNMENT_CENTER
	play.add_theme_constant_override("separation",12)
	v.add_child(play)
	start.custom_minimum_size=Vector2(213,66)
	play.add_child(start)
	var summer_button:=_button("苦夏",_open_summer)
	summer_button.name="Summer"
	summer_button.custom_minimum_size=Vector2(150,66)
	summer_button.modulate=Color("ffe0aa")
	play.add_child(summer_button)
	panels["summer"]=_panel("苦夏   /   两人协战",[["五条悟（高专）出战",func():start_battle(-1,false,"gojo_school",false,true)],["返回",func():_show_panel("none");panels.title.show()]])
	var brief:=Label.new()
	brief.text="五条悟（你）  +  夏油杰（AI）    对战    禅院甚尔\n\n用苍拉近甚尔，落花之情迎击突刺。\n夏油自动牵制和召唤咒灵。你倒下则挑战结束。"
	brief.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	brief.add_theme_font_size_override("font_size",22)
	panels.summer.get_node("VBoxContainer/Body").add_child(brief)
	var diff:= _button("", Callable())
	diff.pressed.connect(func ():
		Settings.difficulty = (Settings.difficulty + 1) % 3
		Settings.save()
		diff.text = "难度：%s" % Settings.DIFF_NAMES[Settings.difficulty])
	diff.text = "难度：%s" % Settings.DIFF_NAMES[Settings.difficulty]
	v.add_child(diff)
	v.add_child(_button("设置", func (): _open_settings("title")))
	v.add_child(_button("操作说明", func (): _show_panel("help")))
	var note:= Label.new()
	note.text = "v21.6   /   新宿 × 仙台    ·    %d 名角色可选    ·    非官方同人作品" % Kits.ORDER.size()
	note.add_theme_font_size_override("font_size", 18)
	note.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	note.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	note.add_theme_constant_override("outline_size", 6)
	v.add_child(note)
	panels["title"] = root
func _open_summer() -> void:
	panels.title.hide()
	_show_panel("summer")
func _build_select() -> void:
	var p:= _panel("选择角色", [])
	p.get_node("VBoxContainer/Title").add_theme_font_size_override("font_size",34)
	panels["select"] = p
	var body: VBoxContainer = p.get_node("VBoxContainer/Body")
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	body.add_child(row)
	var list:= GridContainer.new()
	list.columns = 3
	list.add_theme_constant_override("h_separation", 8)
	list.add_theme_constant_override("v_separation", 4)
	row.add_child(list)
	for k: String in Kits.ORDER:
		var b:= _button(str(Kits.DEF[k]["name"]), func (): _select_kit(k))
		b.custom_minimum_size = Vector2(186, 39)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", 17 if b.text.length()>7 else 20)
		list.add_child(b)
		_sel_btns[k] = b
	var right:= VBoxContainer.new()
	right.add_theme_constant_override("separation", 7)
	right.custom_minimum_size = Vector2(500, 0)
	row.add_child(right)
	_sel_name = Label.new()
	_sel_name.add_theme_font_size_override("font_size", 26)
	_sel_name.add_theme_color_override("font_outline_color", Color(0.3, 0.1, 0.5))
	_sel_name.add_theme_constant_override("outline_size", 8)
	var heading:=HBoxContainer.new()
	right.add_child(heading)
	_sel_name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.add_child(_sel_name)
	_uro_button=_button("预览",_inspect_uro)
	_uro_button.name="inspect_uro"
	_uro_button.custom_minimum_size=Vector2(100,42)
	_uro_button.add_theme_font_size_override("font_size",19)
	_uro_button.visible=false
	heading.add_child(_uro_button)
	_sel_stats = Control.new()
	_sel_stats.custom_minimum_size = Vector2(500, 150)
	_sel_stats.draw.connect(_draw_sel_stats)
	right.add_child(_sel_stats)
	_sel_info = Label.new()
	_sel_info.add_theme_font_size_override("font_size", 19)
	_sel_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sel_info.custom_minimum_size = Vector2(510, 180)
	right.add_child(_sel_info)
	var maps:= HBoxContainer.new()
	maps.add_theme_constant_override("separation",12)
	right.add_child(maps)
	var map_group:= ButtonGroup.new()
	for key: String in ["shinjuku","sendai"]:
		var pick:= _button("新宿  ·  决战区" if key=="shinjuku" else "仙台  ·  车站西口",func ():
			Settings.map_id = key
			Settings.save())
		pick.name = key
		pick.custom_minimum_size = Vector2(245,50)
		pick.add_theme_font_size_override("font_size",21)
		pick.toggle_mode = true
		pick.button_group = map_group
		pick.button_pressed = Settings.map_id==key
		maps.add_child(pick)
	var btns:= HBoxContainer.new()
	btns.add_theme_constant_override("separation", 8)
	right.add_child(btns)
	var go:= _button("出战", func (): _start_selected())
	ai_entry = _button("模型设置 · 离线",_open_ai)
	ai_entry.custom_minimum_size = Vector2(158,58)
	ai_entry.add_theme_font_size_override("font_size",19)
	ai_entry.clip_text = true
	go.custom_minimum_size = Vector2(108,58)
	go.add_theme_font_size_override("font_size",22)
	btns.add_child(ai_entry)
	var practice:= _button("训练场", func (): _start_selected(true))
	practice.custom_minimum_size = Vector2(112,58)
	practice.add_theme_font_size_override("font_size",22)
	btns.add_child(practice)
	btns.add_child(go)
	var back:= _button("返回", func ():
		_show_panel("none")
		panels["title"].visible = true)
	back.custom_minimum_size = Vector2(96,58)
	back.add_theme_font_size_override("font_size",22)
	btns.add_child(back)
func _inspect_uro() -> void:
	if _sel_kit not in ["nanami","uro","choso","miwa","miwa_grad","shoko","mai","utahime","naoya","gojo_school"] or is_instance_valid(_uro_view):
		return
	_uro_view=UroPreview.new()
	_uro_view.kit=_sel_kit
	_uro_view.closed.connect(_close_uro)
	panels.select.hide()
	menu_root.add_child(_uro_view)
	if _sel_kit in ["miwa","miwa_grad","shoko"]:
		_uro_view.show_count(_visible_triangles(_uro_view.model))

func _close_uro() -> void:
	if is_instance_valid(_uro_view):
		_uro_view.hide()
		_uro_view.queue_free()
		_uro_view=null
		panels.select.show()

func _open_select() -> void:
	panels["title"].visible = false
	_select_kit(Settings.kit)
	_show_panel("select")
func _select_kit(k: String) -> void:
	_sel_kit = k if Kits.DEF.has(k) else "gojo"
	for kk: String in _sel_btns:
		var b: Button = _sel_btns[kk]
		b.modulate = Color(1, 0.92, 0.55) if kk == _sel_kit else Color(1, 1, 1, 0.85)
	var d: Dictionary = Kits.DEF[_sel_kit]
	_uro_button.visible=_sel_kit in ["nanami","uro","choso","miwa","miwa_grad","shoko","mai","utahime","naoya","gojo_school"]
	_sel_name.add_theme_font_size_override("font_size",21 if _uro_button.visible else 26)
	_sel_name.text = "%s · %s" % [str(d["name"]), str(d["title"])]
	var extra:= []
	extra.append("体力 %d · 移动 %.1f m/s · 承受伤害 ×%.2f" % [int(d["hp"]), float(d["speed"]), float(d["dmg_in"])])
	if float(d["bf"]) > 0.0:
		extra.append("黑闪判定 ×%.1f · 最多连续 %d 次" % [float(d["bf"]), int(d["bf_chain"])])
	elif not d.ce:
		extra.append("天与咒缚 · 零咒力")
	_sel_info.text = "\n".join(Kits.DESC[_sel_kit]) + "\n" + "　".join(extra)
	_sel_stats.queue_redraw()
	if _sel_kit != Settings.kit:
		Settings.kit = _sel_kit
		Settings.save()
		_set_title_rig(_sel_kit)
	if panels["select"].visible:
		panels["select"].reset_size()
		panels["select"].position = (menu_root.size - panels["select"].size) * 0.5
func _draw_sel_stats() -> void:
	var r: Array = Kits.RATING.get(_sel_kit, [3, 3, 3, 3, 3])
	var names:= ["体力", "速度", "近战", "术式", "上手难度"]
	var font:= ThemeDB.fallback_font if _theme.default_font == null else _theme.default_font
	for i in 5:
		var y:= 8.0 + i * 28.0
		_sel_stats.draw_string(font, Vector2(0, y + 18.0), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.85, 0.88, 1.0))
		for j in 5:
			var on: bool = j < int(r[i])
			var col:= Color(1, 0.8, 0.35) if i == 4 else Color(0.55, 0.8, 1.0)
			_sel_stats.draw_rect(Rect2(Vector2(130.0 + j * 46.0, y + 2.0), Vector2(38.0, 18.0)), col if on else Color(1, 1, 1, 0.12))
func _start_selected(practice:= false) -> void:
	Settings.kit = _sel_kit
	Settings.save()
	start_battle(-1,false,"",practice)
func _button(text: String, cb: Callable) -> Button:
	var b:= Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 60)
	b.focus_mode = Control.FOCUS_NONE
	if cb.is_valid():
		b.pressed.connect(cb)
	b.pressed.connect(func (): Sfx.play("click", -4.0))
	return b
func _panel(title: String, items: Array) -> PanelContainer:
	var p:= PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	menu_root.add_child(p)
	var v:= VBoxContainer.new()
	v.name = "VBoxContainer"
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	var l:= Label.new()
	l.name = "Title"
	l.text = title
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 44)
	v.add_child(l)
	var body:= VBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override("separation", 10)
	v.add_child(body)
	for it: Array in items:
		var b:= _button(it[0], it[1])
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(b)
	p.resized.connect(func (): p.position = (menu_root.size - p.size) * 0.5)
	return p
var _loading_bg: TextureRect
func _show_panel(name: String) -> void:
	if name=="pause":
		var button:Button=panels.pause.get_node("VBoxContainer").get_child(3)
		button.visible=is_instance_valid(battle) and battle.training and not replay
	if _loading_bg:
		_loading_bg.visible = name == "loading"
		_loading_bg.texture = load("res://assets/tex/key_art.png") if name == "loading" else null
	for k in panels:
		if k != "title":
			panels[k].visible = false
	if panels.has(name):
		var p: Control = panels[name]
		p.visible = true
		p.reset_size()
		p.position = (menu_root.size - p.size) * 0.5
const HELP_PAGES:= [
	["训练与视角", "在选角页点「训练场」，暂停后进入「训练调试」，宿傩固定在原地，血量耗尽后回满。开场可直接使用领域。\n点发言下方的人称键，依次切换第一、第三和第二人称。第二人称从宿傩眼中看自己。点右侧切换锁定或滑动，电脑按 V 和 B。设置里的「镜头设置」可选开局人称、调视野和跟随距离。\n乌鹭在领域内可隔空扭曲目标周围的天空，石流龙在领域内咒力放出必中。术式熔断时，乌鹭的天空消失，飞行和偏转停止。"],
	["调试与换装", "训练场暂停后点「训练调试」。点「接管宿傩」定格原角色。摇杆移动，滑动转向，上升和下降调整高度，点「交还操控」或按 V 返回。\n飞行角色长按上升至 66 米。松开后轻点悬浮，保持上升动作。再点下降，长按继续上升。\n可切换熔断、无限咒力、无冷却与特效。服装和武器分别选，两个槽都选空时练习徒手格斗。换武器改变普攻动作与距离，技能跟随角色。"],
	["黑闪觉醒 · v21.6","连续黑闪第 2 击起可领悟反转术式。具备咒力和生得术式、符合觉醒条件的角色，从第 4 击起另行判定领域，每击成功率 8%、16%、24%、32%、40%，此后维持 40%。觉醒后本场解锁领域，首次充满领域槽。\n京都校三轮需守住原地，毕业三轮的简易领域可随身移动。乌鹭熔断时改用点按跳跃。"],
	["仙台 · v21.6", "选角时可切换新宿与仙台。仙台站西口有两侧楼梯，可登上步行平台。向车站反方向走可到达定禅寺通的中央绿道。\n胀相 · 穿血命中后凝聚血珠。赤鳞跃动强化近身战，超新星消耗血珠。\n乌鹭亨子 · 扭空偏转正面攻击，反弹飞来的斩击，趁势打出宇守罗弹。\n石流龙 · 近战和花岗岩爆射命中积累输出，极射贯穿建筑。\n黑沐死 · 虫群持续啃噬，烂生刀延迟孵化。每场可再生一次。"],
	["新宿决战 · v16", "五条悟与乙骨悟　长按苍蓄力，松手进入维持。向上拖动升高，向左拖动左移。轻点取消，再次原地长按则发动牵引，绕自身一圈后消散。向维持中的苍发射赫可融合成无限制的虚式「茈」。\n点「结印」切换帝释天印。领域槽与咒力足够时直接点领域就能瞬发。结印时移速和拳力下降，对拳处于劣势。宿傩会瞄准结印与咏唱的空隙。\n双方近战命中时差小于 0.1 秒会互相格挡。拳击消耗咒力，咒力不足时威力下降。黑闪让反转术式在 12 秒内增强，冷却缩短。\n无量空处命中宿傩时，使其僵直 1 秒并受到 9 秒脑伤。伏魔御厨子按咒力维持，玩家再次点领域可以收起。"],
	["束缚 · 语音与对手", "开启语音后，依次念出三段。\n第一段「束缚」。第二段选一个代价「献出体力」「献出咒力」「舍弃领域」「舍弃反转」。第三段选一个收益「强化输出」「提升速度」「恢复咒力」。\n举例「束缚，献出体力，强化输出」。付出 12% 最大体力，换取 15 秒输出提升 24%。宿傩在 12 米内能听到立誓。双方的束缚各自生效。\n选角页点「模型设置」可切换离线、DeepSeek 或本机 Codex CLI。启用后可选择账户模型与思考强度，由宿傩根据文字战报做判断。默认低强度，模型默认对束缚持保守态度。"],

	["新宿决战 · v15", "家入硝子　正能量输出近身更强。再生持续 5 秒并减伤 30%，全开治疗 40% 体力并击退周围敌人。\\n狗卷棘　别动可打断并定身，接弹开或压溃有额外伤害。咒言负担达到 100 时反噬，按润喉解除失声并恢复咒力。\\n惠宿、虎宿　按「原身」恢复伤势，切换为四臂形态，每场一次。电脑宿傩会判断受伤程度、双方体力、魔虚罗存活情况和玩家的冷却、熔断状态。\\n咏唱　打开麦克风后念「龙鳞」「反发」「成双之流星」。宿傩和虎杖念出两句，下一发解的威力提升至 125%，念齐三句提升至 150%。有效期 15 秒。\\n初始拥有咒力且尚未掌握反转术式的角色，从连续第二次黑闪起有机会觉醒，按反转回血。\\n乙骨悟的行动时间为五分钟。时间耗尽后停在原地，对手仍可攻击。"],
	["反转与法轮", "选择角色页可选十六名角色。\n乙骨悟：以五条之躯参战，开局可用茈。准星对着敌人，按「录音」播放狗卷的咒言，再接茈。\n宿傩：三种形态都可以在术式熔断时长按「攻击」再点「修复」。修复后，领域槽满即可再次展开领域。\n魔虚罗：接触现象后，法轮开始解析。复杂的术式耗时更久，连续接触和反复命中会加快解析。\n每转一次恢复 8.5% 体力。同一现象适应四次后伤害归零，继续接触仍会再生。\n一直拉开距离会让魔虚罗的追击变快。右上方显示最近两项解析和最后一击。"],
	["选择角色", "五条悟：无下限、飞行、六眼（每个术式只耗 1 咒力），见后面几页。\n虎杖悠仁：体力最高的近战型，黑闪判定最宽。灵魂打击：宿傩的反转治不回这部分伤害（宿傩血条末端的紫色段）。\n乙骨忧太：咒力最多、反转回 30%。里香完全显现 20 秒，纯爱炮需要里香在场。\n鹿紫云一：速度快，打中积蓄电荷，「放电」必中。幻兽琥珀一生一次：强化 + 电磁炮，时间一到身体崩溃而死。\n日车宽见：开局就能开庭（罪证随战斗时间和宿傩对你造成的伤害增加，开得越早越可能只判没收），之后领域槽涨得最快。诛伏赐死：审判期间禁止暴力，判「没收」= 宿傩 20 秒无术式，判「死刑」= 处刑人之剑，砍中即死。\n禅院真希：零咒力，没有黑闪；最快最耐打，必中只受 40%；释魂刀造成灵魂伤；居合、龙骨、奇袭。\n东堂葵：不义游戏——拍手与宿傩换位，打断他的招；假拍骗他转身；振动拍乱舞。\n除五条悟与乙骨悟外：没有无下限（远程的「解」「开」都会命中），「跳跃」是起跳而不是飞行，「冲刺」代替瞬移（短暂无敌），\n　咒力按各自的消耗计算（只有六眼能把消耗降到 1），五条悟、乙骨悟与宿傩都能修复熔断；有领域的角色领域结束后术式熔断 10 秒。"],
	["虎杖悠仁 · 乙骨忧太", "虎杖悠仁（体力 1500 · 承伤 ×0.8）\n　「迳庭」迳庭拳：拳头先到、咒力晚 0.22 秒再打一次（第二下 120，硬直）。「穿血」赤血操术：远程血箭，消耗 2% 体力。\n　「解」（紫槽满）：他自己的御厨子之斩，切开沿途建筑，全部是灵魂伤。「领域」：6 秒必中的灵魂打击，期间宿傩的反转无效。\n　「反转」回 15%（冷却 6 秒）·「简易」简易领域 · 黑闪判定 ×1.7，最多连续 6 次，黑闪状态 12 秒。\n乙骨忧太（体力 1250 · 咒力回复快）\n　「咒言」：「别动」——视线前方 40 米内的宿傩定身约 1 秒，喉咙反噬扣 4% 体力（冷却 9 秒）。\n　「里香」：完全显现 20 秒，冲上去抓宿傩，并替你承受 35% 的伤害；退去后 30 秒才能再显现。\n　「纯爱」（紫槽满 + 里香在场）：纯爱炮，一道贯穿城市的光束，伤害 950。\n　「领域」真赝相爱：6.5 秒，刀中复制的术式轮流必中——咒言、捌、雅各布的天梯（短暂封住宿傩术式）、石流龙。\n　「反转」回 30%（冷却 4 秒）。"],
	["鹿紫云一 · 日车宽见", "鹿紫云一（体力 1150 · 移动最快之一）\n　棍击每下给目标积蓄 15% 电荷（宿傩血条下的蓝线）；「雷击」远程电弹 +40% 电荷。\n　「放电」：电流必定流向带电荷的目标，伤害 40 + 2.6 × 电荷，60% 以上还会硬直；没有电荷时是身边一圈电击。\n　「琥珀」幻兽琥珀（开局就能用，一生一次）：移动 ×1.45、出拳更快更重（×1.8）、承伤 ×0.7、电荷加倍，「琥珀」键变成「电磁炮」。\n　　持续 26 / 22 / 19 秒（简单 / 普通 / 困难），时间一到身体崩溃而死——要在那之前打倒宿傩。没有反转、没有领域。\n日车宽见（体力 1050）\n　木槌连击（最后一下巨大化）·「巨槌」巨大化木槌砸地 · 「掷槌」远程。开局领域槽就是满的（但开得越早罪证越少，多半只判没收），之后涨得比别人快 2.2 倍。\n　「领域」诛伏赐死：审判约 3 秒，期间双方都不能造成伤害。判决（宿傩的罪状太重，多半是死刑）：\n　　死刑 → 处刑人之剑 12 / 9 / 7 秒，攻击（连同巨槌、掷槌）碰到宿傩或魔虚罗就是即死；宿傩会拼命躲开。\n　　没收 → 宿傩 20 秒内用不了任何术式（解、捌、开、领域、世界斩），只能肉搏。"],
	["禅院真希 · 东堂葵", "禅院真希（体力 1550 · 移动最快 · 承伤 ×0.7）\n　零咒力：没有咒力条、不会黑闪；伏魔御厨子的必中锁定不了她，只受 40%；宿傩感知不到咒力，对移动中的她「解」会偏。\n　释魂刀：一半伤害是灵魂伤。「居合」：突进 10 米，沿途斩中（短暂无敌）。\n　「龙骨」：按住格挡（正面伤害只受 25%，挡下的力道存起来），松开把存下的力道 ×2 打回去，最多按 2 秒。\n　「奇袭」（开局就能用，之后要攒紫槽）：5 秒内宿傩找不到她，只会对着最后看到的位置出招；这期间的下一刀 ×2.5。\n东堂葵（体力 1500 · 承伤 ×0.8 · 黑闪判定 ×1.5）\n　「换位」不义游戏：拍手与准星上的敌人（没瞄准时是宿傩）互换位置，宿傩正在放的「解」「开」「冲撞」落空，视角自动转向他。\n　「假拍」：只拍手不换位，宿傩以为你要换到背后而转身，0.8 秒破绽（伤害 ×1.5）；每用一次，他上当的机会少 20%（最低 25%）。\n　「乱舞」振动拍（紫槽满）：1.4 秒内连续换位 7 次，从四面八方打他，最后一拳击飞。\n　左手是振动拍（原作中左手已失去）。没有反转、没有领域。"],
	["咏唱降耗与颚吐", "例 [束缚：使用苍必须咏唱，降低苍的消耗]。可让裁判定价，默认每次发动前自动咏唱1.2秒，省40%启动和维持费用。轻点发射，长按进入最大输出，咏唱时嘴部受击会中断。\n消耗咒力时仍按平时的四分之一恢复，黑闪增益继续生效。\n惠宿点顶部「颚吐」或按 G，消耗20咒力召唤22秒，冷却40秒。能与魔虚罗共同作战。敌方宿傩在第二阶段可召唤一次，颚吐会用雷击、尾击和反转治疗。"],
	["发言、束缚与调伏仪式", "战斗顶部点发言或按 T，编辑时游戏暂停。直接说话，宿傩会听见。方括号里写 [束缚：献出20%体力，换宿傩术式熔断4秒]。每次一条，模型裁决，普通对话可写在括号外。生命代价须确认，生效后角色到期阵亡。\n宿傩会根据愤怒、欣赏和玩心改变策略，也能指挥自己的式神。\n选魔虚罗时自动进入调伏仪式。每次适应再生8.5%，同类攻击四次适应后免疫。追击逃跑中的宿傩能提升速度。此模式关闭输入框、语音和玩家束缚。"],
	["宿傩 · 三种形态", "对手是电脑控制的宿傩（调伏仪式中由玩家操控魔虚罗）；选宿傩时就是「宿傩对宿傩」。\n共同：「解」远程斩击（切开沿途建筑）·「捌」近身斩，伤害随对手的最大体力增加 ·「反转」回 22% · 黑闪判定 ×1.2。\n领域「伏魔御厨子」：开放式（没有结界），以你为中心半径 45 / 50 / 55 米内每 0.22 秒必中斩击，消耗咒力维持。\n　两个伏魔御厨子相撞时比手指：十五根（虎杖之躯）输给对手，二十根（伏黑惠之躯）同归于尽，原身必胜；输的一方术式熔断。\n宿傩（虎杖之躯 · 涩谷）体力 1600 · 承伤 ×0.85\n　「开」（开局就能放，之后要攒紫槽）：火焰之矢，半径 32 米，爆炸基础伤害 740，留下 3 秒火海。\n宿傩（伏黑惠之躯 · 新宿）体力 1700 · 承伤 ×0.85 · 原作中这副身体没有用过「开」\n　「世界斩」（开局就能放，之后要攒紫槽）：咏唱 1 秒后沿准星斩断 95 米，宿傩 15% 体力、魔虚罗 30%。\n　「魔虚罗」：召唤已调伏的魔虚罗为你作战 20 秒（冷却 45 秒，场上只能有一只）。\n宿傩（原身 · 平安）体力 2100 · 承伤 ×0.75 · 视角更高\n　四只手：「解」一次两道，「捌」连斩两下；「开」爆炸半径 38 米，基础伤害 980。\n　腹部的嘴负责咏唱：「世界斩」只要 0.3 秒（宿傩 12% 体力）、冷却 25 秒，术式熔断中也能用。"],
	["伏黑惠 · 天使 · 伏黑甚尔（v13）", "伏黑惠（体力 1250 · 没有反转）十种影法术，场上最多两只式神：\n　「玉犬」先白后黑，每只跟着你咬宿傩 15 秒（冷却 15 秒）·「鵺」从天而降一次电击（冷却 6 秒）\n　「满象」大水砸在准星处：伤害 150，宿傩被压住 0.8 秒（冷却 12 秒）\n　「魔虚罗」（开局就能召唤，之后要攒紫槽）：未调伏——20 秒后调伏仪式转向你，一击打掉你一半体力（原作设定）。\n　领域「嵌合暗翳庭」7 秒：影子每 0.8 秒伤害宿傩并让他减速 40%，式神出手快一倍，「影」冲刺距离 ×1.8。\n天使·来栖华（体力 1000 · 按住「飞翔」上升）术式消灭：\n　每一掌都会打断宿傩正在放的术式，对魔虚罗伤害 ×2。「光枪」：远程，沿途抹掉宿傩的斩击。\n　「消除」：1.5 秒内身边 9 米的斩击和火焰消失，9 米内宿傩的术式被打断，伏魔御厨子伤不到你。\n　「天梯」（开局就能放，之后要攒紫槽）：雅各布的天梯落在宿傩身上，伤害 460（魔虚罗 ×3），打破他的领域，封住他的术式 4 秒。\n伏黑甚尔（体力 1650 · 移动 18 · 承伤 ×0.65）天与咒缚，零咒力：没有黑闪、领域、反转；伏魔御厨子只受 30%。\n　游云（三节棍）近战。「天逆鉾」：突刺打断宿傩的术式，连伏魔御厨子一起解除，4 秒内他的反转无效。\n　「万里锁」：24 米内把目标拽到面前，打断「解」「开」。「游云」（开局就能用，之后要攒紫槽）：8 秒狂攻，出手快 35%、伤害 ×1.6。\n　原作中甚尔没有参加新宿决战，这是假设的对决。"],
	["视角与攻击", "第一人称：操纵选中的角色。左侧按住拖动 = 移动；右侧空白处拖动 = 自由转动视角（不会自动锁定）。\n屏幕中央是准星，对准敌人时变红；敌人在视野外时，屏幕边缘的红色箭头指向宿傩、金色箭头指向魔虚罗。\n「攻击」：四段连击，最后一击震退。按住「攻击」滑动手指也能转视角。\n黑闪（v12 加强）：一拳打中的瞬间（攻击键亮红圈）再按攻击，提前乱按不会触发。伤害 = 2.5 倍拳力 + 固定 180 的空间扭曲冲击；\n　打在宿傩手上也不再减半；之后进入「黑闪状态」10 秒：判定宽 60%、所有伤害 ×1.2；连续黑闪每次再 +25%（最多 4 连，虎杖 6 连），\n　宿傩挨黑闪一定硬直，直到连击用完才会反击挣脱。\n被打中会掉血并被击退，但不会硬直，被击退时也能照常移动。\nv10：被宿傩近身（6 米内）打中会打断正在结的印——蓄「茈」、长按苍/赫的最大输出、领域展开的手印；反转、破坏大脑、出拳、点按苍/赫不用结印，不会被打断。\n新宿没有边界：往任何方向走，街道会一直生成下去；楼房是实心的，打坏的楼在这一局里一直是废墟。\n出拳途中按任何术式，术式立刻发动。反转术式和破坏大脑在体内进行、不用手，出拳、施术、蓄茈、结印时都能同时用。\n搬起障碍物：准星对着身边 4 米内的汽车或大块碎石，长按「攻击」= 举起来；松开「攻击」朝准星砸出去，威力等于普攻 20 次。\n搬起整栋大楼：准星对着 7 米内的楼墙长按「攻击」，整栋楼会从地里拔出来、横举在头顶；松开「攻击」朝准星砸过去（落在准星对着的敌人或地面上），沿途撞到的楼一起倒塌，落地有冲击波，威力同样是普攻 20 次。宿傩也会搬东西、甚至整栋楼砸你（无下限挡得住，熔断时会被砸中）。"],
	["战斗回放", "每一局都会自动录下来。打完后在结算画面点「战斗回放」，从开场的楼顶茈一直看到最后一击。\n底部：-5秒 / 暂停·播放 / +5秒 / 速度（0.25× · 0.5× · 1× · 2×）/ 进度条（拖到任意时刻，城市会恢复成那一刻的样子）。\n三种镜头：\n　「自由」：左下角摇杆飞行（方向跟着视线，看着天上就往上飞），右侧拖动转视角，「升」「降」垂直移动。\n　「跟随」：自动从侧面拍下两人的打斗，距离随两人远近变化；拖动屏幕绕着他们转。\n　「第一视角」：你当时看到的画面和双手；再点一次换成宿傩（或魔虚罗）的眼睛。\n「隐藏界面」只留画面，点屏幕任意处恢复。「退出回放」或返回键回到结算画面。\n键盘：空格 播放/暂停　1 自由　2 跟随　3 第一视角　[ ] 后退/前进 5 秒　自由镜头 WASD 移动 Q/E 升降 方向键 转视角　Esc 退出"],
	["跳跃 · 瞬移", "「跳跃」：只能按住——按住就一直上升（最高 22 米），松开立刻停止上升、按重力落下，没有悬停。\n不耗咒力，术式熔断时也能用。空中摇杆照常移动。\n地面上的近身攻击够不着空中的你，但宿傩会跳起来突进、魔虚罗会跃起挥剑；「解」和世界斩不受高度影响。\n「瞬移」：一次 9 米，冷却 0.225 秒；不会打断正在做的动作（反转、蓄茈、结印照常继续）。"],
	["无下限与术式熔断", "「无下限」自动运转，不用按：远距离的「解」、「开」的火焰、魔虚罗适应前的剑都碰不到你。\n挡不住的：宿傩用「领域展延」近身的体术、伏魔御厨子的必中斩击、世界斩（即死）、适应后的魔虚罗。\n「捌」：只有你在术式熔断中、或在伏魔御厨子范围内且没开简易领域时才能命中，每次扣 25% 血。\n　→ 看到宿傩冲过来就「瞬移」拉开距离。世界斩：看到地上的红线立刻离开，碰到就死。\n术式熔断：自己的领域结束后（或领域对决落败）15 秒内无下限停转，苍·赫·茈·瞬移·领域都用不了，\n　这期间远距离的「解」也会命中你。"],
	["反转术式 · 修复熔断", "三种宿傩长按「攻击」再点「修复」，消耗 12 咒力，连续修复每次多消耗 3，最高 24。领域槽满可再展开。\n五条悟与乙骨悟在术式熔断期间：长按「攻击」不放再按「反转」（或先按住「反转」再长按「攻击」）= 用反转术式破坏大脑并修复，立刻解除熔断。\n长按攻击 0.15 秒后按反转即可，修复只需 0.1 秒；被攻击时也能发动，过程中不会被打断，修复时也能走动。\n代价：有 25% 概率失败当场死亡（伪随机，每次独立判定）。\n连续修复：每成功修复一次，下一次的死亡概率 +10%（25% → 35% → 45% …）。\n　等熔断自然结束，概率回到 25%。准星下方会显示当前死亡率。\n宿傩在视野里（面前 60°、40 米内、中间没有楼）看到你修复，就学会了：之后他熔断时也会自己修复，\n　修复后重新积蓄领域槽，蓄满就能再次展开伏魔御厨子。"],
	["宿傩的招式 · 双手", "「解」有四种（越往后威力越大、出手越慢、冷却越长）：\n　① 不指定、不结印、不咏唱：几乎瞬发，冷却 0.5 秒，伤害最低，但照样切开障碍物——包括你举在头顶的楼和车。\n　② 手势指定方向：方向在起手时就定死，不再追踪你。③ 结印 + 单手指定。④ 咏唱 + 手势 + 结印：最强。\n网格之「解」（把鹿紫云切成方块的那招）：地上出现红圈 0.4 秒后，范围内的楼被切成碎块消失，你举着的楼也会被切碎。\n「捌」：极快、冷却 1 秒，会切开面前的楼。世界斩：特殊的「解」，碰到即死（第三阶段开头那一下无预兆的除外，见版本说明）。\n宿傩的反转术式和你一样：0.1 秒回 22% 血，冷却 5 秒，同时治好双手。\n双手：双方的左右手都是单独的部位，血条旁的两个手形图标显示状态。\n　准星对着宿傩的手出拳 = 打手：身体只吃一半伤害，但手会受创。宿傩单手受创只能单手强开领域（输出降低、半径最多 100 米），\n　双手受创就开不了领域、也用不了要结印的「解」。宿傩看到你要结印或领域槽满时，会专门打你的手；\n　你双手都受损就无法结印展开领域，用「反转」治好。"],
	["领域 · 简易领域", "「领域」：无量空处，敌人被定身。领域槽满后点按，手印 0.5 秒。\n伏魔御厨子是开放式领域、没有结界：必中只在它的半径内生效，跑得够远（连续瞬移）就能逃出去。\n　宿傩会按情况调整半径，你快逃出去时他会迅速扩大，最大 200 米。\n领域对决：宿傩必胜（开放式领域碾压封闭式领域）。对决期间你可以照常移动、出拳、用术式，\n　但必须一直按住「领域」维持无量空处，一松手立刻崩溃；同时按住「领域」和「攻击」= 把领域压缩成篮球大小，\n　崩溃得慢得多。宿傩把领域收得越小，压垮你的领域越快，但最快也要 1.5 秒。落败后你术式熔断，伏魔御厨子继续。\n「简易」= 新阴流·简易领域（开关，耗 1 咒力）：脚下展开小结界，抵消必中的斩击（也挡住「捌」），\n　在伏魔御厨子里会被逐渐侵蚀，耗尽后 3 秒才能再开。领域外开着不消耗。"],
	["咏唱（麦克风）", "开战后对着手机念五条悟的咒词，识别成功会强化下一次对应的术式（设置里可关闭，需要麦克风权限）：\n「苍」：位相、黄昏、智慧之瞳。术式顺转——　「赫」：位相、波罗蜜、光之柱。术式反转——\n「茈」：九纲、偏光、乌与声明、表里之间。虚式——　「领域」：领域展开·无量空处\n判定很宽：念出任何一句只属于这招的咒词 = 咏唱（威力 ×1.25）；12 秒内念对约一半（苍/赫 4 句中 2 句、茈 5 句中 2 句、领域 1 句）= 完全咏唱（×1.5）。\n场上还有没消散的苍 / 赫 / 茈（包括无限制「茈」）时，念它的咒词会让场上的那一个当场扩大、伤害提高（可叠加，最多 ×2.25）；场上没有时才强化下一次。\n完全咏唱后再长按蓄到 120% = 200%「茈」。咏唱的领域持续更久，领域对决起手占优。15 秒内有效，按钮上的金环表示已咏唱。\n识别完全在手机本地进行，不录音、不上传。"],
	["苍 · 赫 · 茈 · 领域", "点按「苍」：吸引并持续伤害。长按「苍」= 术式顺转「苍」· 最大输出：\n　苍球出现在准星处，按得越久越巨大，伤害与吸力越强；拖动苍键独立控制，松手维持，轻点收回。\n点按「赫」：爆炸击飞，能打断吟唱。长按「赫」= 术式反转「赫」· 最大输出：越蓄越大，松手朝准星发射。\n苍在场上维持 3.2 秒，最大输出的苍消耗咒力维持；咏唱能让场上的苍和赫变大、变强、维持更久。\n「茈」：紫色槽满后释放，结印 1.2 秒（容易被近身的宿傩打断）。长按「茈」蓄到 120% 再松手 = 120%「茈」。\n无限制「茈」：场上的「苍」还没消散时，朝它发射「赫」（准星靠近苍时赫会自动对准它），苍与赫重叠合成巨大的茈，\n　沿赫的方向缓慢推进，沿途建筑全部抹除，伤害极高；苍和赫越大（最大输出、咏唱），合成的茈越大。「赫」会直接打穿建筑。\n六眼：所有术式（苍、赫、茈、120% 茈、最大输出、反转术式、瞬移）都只消耗 1 点咒力。\n废墟：倒塌的楼和被拔走的楼坑会留下碎石堆，有碰撞，可以踩上去；足够强的攻击会把它们打成粉末、原地消失。\n投掷的伤害取决于大小：碎石小于汽车，整栋楼按体积最多 ×8。\n键盘：WASD 移动 方向键 转视角 J 攻击 空格 跳跃 K 瞬移 U 苍 I 赫 O 茈 H 反转 P 领域 F 结印 L 简易 Esc 暂停"],
]
func _fill_help() -> void:
	var body: VBoxContainer = panels["help"].get_node("VBoxContainer/Body")
	var txt:= Label.new()
	txt.name = "Text"
	txt.add_theme_font_size_override("font_size", 24)
	txt.custom_minimum_size = Vector2(820, 0)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(txt)
	var row:= HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	body.add_child(row)
	var prev:= _button("上一页", func (): _help_turn(-1))
	var next:= _button("下一页", func (): _help_turn(1))
	var back:= _button("返回", func (): _show_panel("pause" if battle and get_tree().paused else "none"))
	for b in [prev, next, back]:
		b.custom_minimum_size = Vector2(200, 60)
		row.add_child(b)
	_help_turn(0)
func _help_turn(d: int) -> void:
	_help_page = posmod(_help_page + d, HELP_PAGES.size())
	var p: PanelContainer = panels["help"]
	(p.get_node("VBoxContainer/Title") as Label).text = "操作说明 %d/%d · %s" % [_help_page + 1, HELP_PAGES.size(), HELP_PAGES[_help_page][0]]
	(p.get_node("VBoxContainer/Body/Text") as Label).text = HELP_PAGES[_help_page][1]
	if p.visible:
		p.reset_size()
		p.position = (menu_root.size - p.size) * 0.5
var _settings_from:= "title"
func _open_lens() -> void:
	var body: VBoxContainer = panels.lens.get_node("VBoxContainer/Body")
	for old in body.get_children():
		body.remove_child(old)
		old.queue_free()
	var choices:= HBoxContainer.new()
	choices.alignment=BoxContainer.ALIGNMENT_CENTER
	body.add_child(choices)
	var group:=ButtonGroup.new()
	for i in Settings.VIEW_NAMES.size():
		var b:=_button(Settings.VIEW_NAMES[i],func ():
			Settings.start_view=i
			Settings.save())
		b.custom_minimum_size=Vector2(250,58)
		b.toggle_mode=true
		b.button_group=group
		b.button_pressed=i==Settings.start_view
		choices.add_child(b)
	var tip:=Label.new()
	tip.text="上方选择下局的开局视角。视野越小，画面越近。"
	tip.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_font_size_override("font_size",21)
	body.add_child(tip)
	for i in 4:
		var follow:=i==3
		var row:=HBoxContainer.new()
		body.add_child(row)
		var name_lbl:=Label.new()
		name_lbl.text="第三人称跟随距离" if follow else Settings.VIEW_NAMES[i]+"视野"
		name_lbl.custom_minimum_size.x=224
		name_lbl.add_theme_font_size_override("font_size",24)
		row.add_child(name_lbl)
		var slider:=HSlider.new()
		slider.name="Distance" if follow else "Fov%d"%i
		slider.custom_minimum_size=Vector2(440,66)
		slider.min_value=1.5 if follow else 40.0
		slider.max_value=7.0 if follow else 105.0
		slider.step=0.05 if follow else 1.0
		slider.value=Settings.follow_distance if follow else Settings.view_fov[i]
		row.add_child(slider)
		var value_lbl:=Label.new()
		value_lbl.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		value_lbl.custom_minimum_size.x=110
		value_lbl.add_theme_font_size_override("font_size",24)
		row.add_child(value_lbl)
		var update:=func (v:float):
			value_lbl.text=("%.2f 米"%v) if follow else ("%.0f°"%v)
			if follow:
				Settings.follow_distance=v
			else:
				Settings.view_fov[i]=v
		update.call(slider.value)
		slider.value_changed.connect(update)
		slider.drag_ended.connect(func (changed:bool):
			if changed:
				Settings.save())
	var foot:=HBoxContainer.new()
	foot.alignment=BoxContainer.ALIGNMENT_CENTER
	body.add_child(foot)
	foot.add_child(_button("恢复默认",func ():
		Settings.start_view=Battle.View.FIRST
		Settings.follow_distance=Settings.FOLLOW_DEFAULT
		Settings.view_fov=Settings.FOV_DEFAULT.duplicate()
		Settings.save()
		_open_lens()))
	foot.add_child(_button("保存并返回",_close_lens))
	_show_panel("lens")

func _close_lens() -> void:
	Settings.save()
	_open_settings(_settings_from)

func _open_settings(from: String) -> void:
	_settings_from = from
	if not Voice.status_changed.is_connected(_on_voice_status):
		Voice.status_changed.connect(_on_voice_status)
	var body: VBoxContainer = panels["settings"].get_node("VBoxContainer/Body")
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	var rows:= [
		["画质", func (): return Settings.quality_label(), func ():
			Settings.quality = [-1, 0, 1, 2][([-1, 0, 1, 2].find(Settings.quality) + 1) % 4]
			Settings.auto_level = -1
			Settings.render_scale_override = 0.0
			apply_quality()],
		["帧率上限", func (): return "%d FPS" % Settings.fps_cap, func ():
			Settings.fps_cap = 30 if Settings.fps_cap == 60 else 60
			Settings.apply_engine()],
		["镜头设置", func (): return Settings.VIEW_NAMES[Settings.start_view]+" 开局", _open_lens],
		["视角灵敏度", func (): return "%.1f" % Settings.look_sens, func ():
			var steps:= [0.6, 0.8, 1.0, 1.3, 1.6, 2.0]
			var i:= 0
			while i < steps.size() and steps[i] <= Settings.look_sens + 0.01:
				i += 1
			Settings.look_sens = steps[i % steps.size()]],
		["摇杆", func (): return "固定位置" if Settings.joy_fixed else "跟随手指", func (): Settings.joy_fixed = not Settings.joy_fixed],
		["按键大小", func (): return "%d%%" % int(round(Settings.btn_size * 100)), func ():
			var sizes:= [0.8, 0.9, 1.0, 1.15, 1.3]
			var i:= 0
			while i < sizes.size() and sizes[i] <= Settings.btn_size + 0.01:
				i += 1
			Settings.btn_size = sizes[i % sizes.size()]],
		["按键亮度", func (): return "%d%%" % int(round(Settings.btn_alpha * 100)), func ():
			Settings.btn_alpha = 0.6 if Settings.btn_alpha >= 0.99 else minf(1.0, Settings.btn_alpha + 0.2)],
		["按键布局", func (): return "拖动调整…" if Settings.btn_layout.is_empty() else "已自定义 · 拖动调整…", func (): _edit_layout(from)],
		["咏唱识别（麦克风）", func (): return Voice.status_text(), func ():
			Settings.voice_on = not Settings.voice_on
			if Settings.voice_on:
				Voice.request_mic()],
		["显示帧数", func (): return "开" if Settings.show_fps else "关", func (): Settings.show_fps = not Settings.show_fps],
		["震动", func (): return "开" if Settings.vibration else "关", func (): Settings.vibration = not Settings.vibration],
		["难度（下一局生效）" if from == "pause" else "难度", func (): return Settings.DIFF_NAMES[Settings.difficulty], func (): Settings.difficulty = (Settings.difficulty + 1) % 3],
		["音效音量", func (): return "%d%%" % int(round(Settings.sfx_volume * 100)), func ():
			Settings.sfx_volume = 0.0 if Settings.sfx_volume >= 0.99 else minf(1.0, Settings.sfx_volume + 0.25)],
		["战斗音乐", func (): return "%d%%" % int(round(Settings.bgm_volume * 100)), func ():
			Settings.bgm_volume = 0.0 if Settings.bgm_volume >= 0.99 else minf(1.0, Settings.bgm_volume + 0.25)
			Settings.apply_engine()],
	]
	var grid:= GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)
	for r: Array in rows:
		var b:= _button("", Callable())
		var label_fn: Callable = r[1]
		var act: Callable = r[2]
		var name: String = r[0]
		b.text = "%s：%s" % [name, label_fn.call()]
		b.custom_minimum_size = Vector2(430, 54)
		b.pressed.connect(func ():
			act.call()
			Settings.save()
			Settings.changed.emit()
			b.text = "%s：%s" % [name, label_fn.call()])
		grid.add_child(b)
	var back:= _button("返回", func ():
		if from == "pause":
			_show_panel("pause")
		else:
			_show_panel("none"))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(back)
	_show_panel("settings")
func _on_voice_status() -> void:
	if panels["settings"].visible:
		_open_settings(_settings_from)
func _edit_layout(from: String) -> void:
	var title_was: bool = panels["title"].visible
	panels["title"].visible = false
	_show_panel("none")
	for r in _show_rigs:
		r.visible = false
	hud.begin_layout_edit(func ():
		panels["title"].visible = title_was
		for r in _show_rigs:
			r.visible = title_was
		_open_settings(from))
func show_title() -> void:
	panels["title"].visible = true
	_show_panel("none")
	hud.set_battle_visible(false)
	for r in _show_rigs:
		r.visible = true
	if arena.map_id!=Settings.map_id:
		arena.select_map(Settings.map_id)
		arena.reset_destruction()
	arena.set_mode("normal")
	Sfx.bgm_play()
func start_battle(seed_value:= -1, autoplay:= false, kit:= "", practice:= false, summer_mode:=false) -> void:
	if replay:
		replay.close()
	panels["title"].visible = false
	_show_panel("loading")
	for r in _show_rigs:
		r.visible = false
	if battle:
		hud.unbind()
		battle.set_process(false)
		battle.queue_free()
		battle = null
	get_tree().paused = false
	Sfx.stop_all()
	fx.clear()
	cam.global_position = Vector3(0, 2, 6)
	cam.look_at(Vector3(0, 1.5, 0))
	fx.warmup(Vector3(0, 1.5, 2))
	arena.void_sphere.visible = true
	arena.shrine.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	arena.set_mode("normal")
	fx.clear()
	var t0:= Time.get_ticks_usec()
	battle = Battle.new()
	battle.summer=summer_mode
	battle.training = practice and not summer_mode
	if summer_mode:kit="gojo_school"
	battle.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(battle)
	battle.finished.connect(_on_finished)
	battle.setup(self, seed_value if seed_value >= 0 else randi(), autoplay, kit)
	print("TIMING battle_setup_ms=%.1f" % ((Time.get_ticks_usec() - t0) / 1000.0))
	apply_quality()
	_show_panel("none")
	if not _app_active and not get_tree().paused:
		toggle_pause()
func _on_finished(win: bool, stats: Dictionary) -> void:
	_last_result = stats
	hud.set_battle_visible(false)
	if _args.has("autotest"):
		return
	var p: PanelContainer = panels["result"]
	(p.get_node("VBoxContainer/Title") as Label).text = "胜利" if win else "败北"
	var body: VBoxContainer = p.get_node("VBoxContainer/Body")
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	var l:= Label.new()
	l.add_theme_font_size_override("font_size", 26)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var t: float = stats["time"]
	var kit: String = battle.gojo.kit if battle else "gojo"
	if kit == "gojo":
		l.text = "评价 %s\n用时 %d:%02d · 难度 %s\n黑闪 %d（最多连续 %d）· 无下限挡下 %d · 茈 %d（120%% %d）· 无量空处 %d\n最大输出 苍 %d · 赫 %d · 破坏大脑 %d 次\n造成伤害 %d · 承受伤害 %d · 最大连击 %d" % [
			stats.get("rank", "-"), int(t) / 60, int(t) % 60, Settings.DIFF_NAMES[Settings.difficulty],
			stats["bf"], int(stats.get("bf_chain", 0)), stats["blocked"], stats["purple"], stats["purple120"], stats["void"], stats["max_blue"], stats["max_red"], stats["repairs"],
			int(stats["dealt"]), int(stats["taken"]), stats["max_combo"]]
	else:
		l.text = "%s · 评价 %s\n用时 %d:%02d · 难度 %s\n黑闪 %d（最多连续 %d）· 最大连击 %d\n%s\n造成伤害 %d · 承受伤害 %d" % [
			Kits.name_of(kit), stats.get("rank", "-"), int(t) / 60, int(t) % 60, Settings.DIFF_NAMES[Settings.difficulty],
			stats["bf"], int(stats.get("bf_chain", 0)), stats["max_combo"], _kit_result_line(kit, stats), int(stats["dealt"]), int(stats["taken"])]
	if stats.has("maho_finish"):
		l.text += "\n魔虚罗击破 · %s    法轮 %d 转" % [stats["maho_finish"], stats["maho_turns"]]
	var summary:=l.text.substr(l.text.find("\n")+1)
	l.free()
	_review_screen(p,body,battle,summary)
	_show_panel("result")
func _kit_result_line(kit: String, st: Dictionary) -> String:
	if kit in Kits.CASTS:
		var counts:= PackedStringArray()
		for slot: String in Kits.CASTS[kit]:
			counts.append("%s %d"%[Kits.BTN[kit][slot][0],st.get(kit+"_"+slot,0)])
		if kit=="uro":
			counts.append("偏转成功 %d"%st.get("bends",0))
		if kit=="kurourushi":
			counts.append("再生 %d"%st.get("rebirth",0))
		return " · ".join(counts)
	match kit:
		"yutajo":
			return "咒言录音 %d · 茈 %d · 无量空处 %d" % [int(st.get("speech", 0)), st["purple"], st["void"]]
		"yuji":
			return "灵魂伤 %d · 解 %d 次 · 领域 %d 次" % [int(st.get("soul", 0.0)), int(st.get("yuji_dis", 0)), int(st.get("pdomain", 0))]
		"yuta":
			return "里香显现 %d 次 · 纯爱炮 %d · 咒言 %d · 领域 %d 次" % [int(st.get("rika", 0)), int(st.get("beam", 0)), int(st.get("speech", 0)), int(st.get("pdomain", 0))]
		"kashimo":
			return "放电 %d · 电磁炮 %d · 幻兽琥珀 %s" % [int(st.get("discharge", 0)), int(st.get("railgun", 0)), "已发动" if int(st.get("amber", 0)) > 0 else "未发动"]
		"higuruma":
			return "开庭 %d 次 · 判决 %s · 死刑执行 %d" % [int(st.get("verdicts", 0)), str(st.get("verdict", "—")), int(st.get("executed", 0))]
		"maki":
			return "灵魂伤 %d · 奇袭命中 %d / %d" % [int(st.get("soul", 0.0)), int(st.get("ambush_hits", 0)), int(st.get("ambush", 0))]
		"todo":
			return "换位 %d · 假拍得手 %d" % [int(st.get("swaps", 0)), int(st.get("feints_ok", 0))]
		"sukuna_yuji", "sukuna_megumi", "sukuna_true":
			return "解 %d · 开 %d · 世界斩 %d · 领域 %d 次（对决 %d，落败 %d）" % [int(st.get("p_dis", 0)), int(st.get("p_fuga", 0)), int(st.get("p_world", 0)),
				int(st.get("pdomain", 0)), int(st.get("clash", 0)), int(st.get("clash_lost", 0))]
		"megumi":
			return "召唤式神 %d 次 · 魔虚罗反噬 %d · 领域 %d 次" % [int(st.get("summons", 0)), int(st.get("maho_backlash", 0)), int(st.get("pdomain", 0))]
		"angel":
			return "天梯 %d · 消除斩击 %d · 打断术式 %d" % [int(st.get("ladder", 0)), int(st.get("dispelled", 0)), int(st.get("extinguished", 0))]
		"toji":
			return "天逆鉾 %d · 万里锁 %d · 游云全力 %d" % [int(st.get("spear", 0)), int(st.get("chain", 0)), int(st.get("berserk", 0))]
	return ""
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_on_back()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_app_active = false
			if battle and battle.state != "end" and not get_tree().paused and not panels["result"].visible:
				toggle_pause()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_app_active = true
func _on_back() -> void:
	if is_instance_valid(_uro_view):
		_close_uro()
		return
	if replay:
		replay.close()
		return
	if hud.editing:
		hud.end_layout_edit(false)
		return
	if panels.lab.visible:
		_show_panel("pause")
		return
	if panels.lens.visible:
		_close_lens()
		return
	if panels["settings"].visible or panels["help"].visible:
		_show_panel("pause" if battle and get_tree().paused else "none")
	elif panels["pause"].visible:
		_resume()
	elif battle and not panels["result"].visible and battle.state != "end":
		toggle_pause()
	elif panels["result"].visible:
		_quit_to_title()
	elif panels.ai.visible:
		_cancel_ai()
	elif panels["select"].visible:
		_show_panel("none")
		panels["title"].visible = true
	elif panels["title"].visible:
		get_tree().quit()
func _open_lab() -> void:
	if is_instance_valid(battle) and battle.lab and not replay:
		battle.lab.open(self)

func toggle_pause() -> void:
	if panels.speech.visible:
		_say_cancel()
		return
	if get_tree().paused:
		_resume()
	else:
		get_tree().paused = true
		hud.reset_input()
		Voice.stop()
		_show_panel("pause")
func _resume() -> void:
	get_tree().paused = false
	_show_panel("none")
func _restart() -> void:
	get_tree().paused = false
	start_battle(-1,false,"",is_instance_valid(battle) and battle.training,is_instance_valid(battle) and battle.summer)
func start_replay() -> void:
	if replay or battle == null or battle.rec == null or battle.rec.frames.size() < 2:
		return
	_show_panel("none")
	replay = Replay.new()
	add_child(replay)
	replay.closed.connect(_on_replay_closed)
	replay.setup(self, battle)
func _on_replay_closed() -> void:
	replay = null
	if battle:
		_show_panel("result")
func _quit_to_title() -> void:
	if replay:
		replay.close()
	get_tree().paused = false
	if battle:
		hud.unbind()
		battle.set_process(false)
		battle.queue_free()
		battle = null
	fx.clear()
	Sfx.stop_all()
	show_title()
func _autotest(n: int) -> void:
	var results:= []
	var ok:= true
	Settings.kit = "gojo"
	for diff in 3:
		Settings.difficulty = diff
		for i in n:
			var seed_value:= 1000 * diff + i
			await start_battle(seed_value, true)
			battle.set_process(false)
			battle.bot.skill = [0.9, 0.8, 0.75][diff]
			var steps:= 0
			var phases_seen:= {}
			var max_proj:= 0
			while battle.state != "end" or not battle.book.result_sent:
				battle.step(1.0 / 60.0)
				steps += 1
				phases_seen[battle.sukuna.phase] = true
				max_proj = maxi(max_proj, battle.projectiles.size())
				if steps % 600 == 0:
					await get_tree().process_frame
				if steps > 60 * 900:
					ok = false
					print("AUTOTEST TIMEOUT diff=%d seed=%d hp=%.0f/%.0f" % [diff, seed_value, battle.gojo.hp, battle.sukuna.hp])
					break
			var s: Dictionary = battle.stats
			var line:= "AUTOTEST diff=%d seed=%d win=%s time=%.1fs phases=%s bf=%d blocked=%d purple=%d p120=%d void=%d maxblue=%d maxred=%d repairs=%d death=%s dealt=%d taken=%d mahoraga=%s maxproj=%d" % [
				diff, seed_value, str(s.get("win", false)), s["time"], str(phases_seen.keys()), s["bf"], s["blocked"], s["purple"], s["purple120"], s["void"],
				s["max_blue"], s["max_red"], s["repairs"], s.get("death_cause", "-"), int(s["dealt"]), int(s["taken"]),
				"spawned" if battle.mahoraga else "no", max_proj]
			print(line)
			print("   taken_by=", s["taken_by"], " results=", s["results"])
			results.append(s)
	ok = (await _selftests()) and ok
	if battle:
		hud.unbind()
		battle.queue_free()
		battle = null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.2).timeout
	print("AUTOTEST DONE fights=%d ok=%s" % [results.size(), str(ok)])
	get_tree().quit(0 if ok else 1)
func _kit_fights(spec: String) -> void:
	var parts:= spec.split(":")
	if _args.has("map"):
		Settings.map_id = "sendai" if _args.map=="sendai" else "shinjuku"
	var kits: Array = Kits.ORDER if parts[0] == "all" else Array(parts[0].split(","))
	var n:= int(parts[1]) if parts.size() > 1 else 2
	var ok:= true
	for kit: String in kits:
		var wins:= 0
		var fights:= 0
		for diff in 3:
			Settings.difficulty = diff
			for i in n:
				var seed_value:= 1000 * diff + i
				var line:= await _one_kit_fight(kit, seed_value)
				ok = ok and not line.contains("TIMEOUT")
				print(line)
				fights += 1
				if battle.stats.get("win", false):
					wins += 1
		print("KITSUM %s wins=%d/%d" % [kit, wins, fights])
	if battle:
		hud.unbind()
		battle.queue_free()
		battle = null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.2).timeout
	print("KITFIGHTS DONE ok=%s" % str(ok))
	get_tree().quit(0 if ok else 1)
func _one_kit_fight(kit: String, seed_value: int) -> String:
	await start_battle(seed_value, true, kit)
	battle.set_process(false)
	battle.bot.skill = [0.9, 0.8, 0.75][Settings.difficulty]
	var steps:= 0
	var timeout:= false
	while battle.state != "end" or not battle.book.result_sent:
		battle.step(1.0 / 60.0)
		steps += 1
		if steps % 600 == 0:
			await get_tree().process_frame
		if steps > 60 * 900:
			timeout = true
			break
	var st: Dictionary = battle.stats
	var g: Gojo = battle.gojo
	var tu:= []
	for k in g.techs_used:
		tu.append("%s=%d" % [k, g.techs_used[k]])
	return "KITFIGHT %s diff=%d seed=%d win=%s time=%.1fs death=%s dealt=%d taken=%d bf=%d chain=%d soul=%d sk_hp=%d/%d phase=%d techs=[%s] extra=%s%s" % [
		kit, Settings.difficulty, seed_value, str(st.get("win", false)), st["time"], st.get("death_cause", "-"), int(st["dealt"]), int(st["taken"]),
		st["bf"], int(st.get("bf_chain", 0)), int(st.get("soul", 0.0)), int(battle.sukuna.hp), int(battle.sukuna.max_hp), battle.sukuna.phase,
		",".join(tu), _kit_result_line(kit, st), " TIMEOUT" if timeout else ""]
func _selftests() -> bool:
	var ok:= true
	var check:= func (name: String, cond: bool) -> void:
		print("SELFTEST %s %s" % ["PASS" if cond else "FAIL", name])
	Settings.difficulty = 1
	await start_battle(5, true)
	for i in 300:
		battle.step(1.0 / 60.0)
	var t0:= battle.t_total
	get_tree().paused = true
	for i in 10:
		await get_tree().process_frame
	var frozen:= is_equal_approx(battle.t_total, t0)
	get_tree().paused = false
	check.call("pause freezes battle", frozen)
	ok = ok and frozen
	battle.set_process(false)
	var mhp0:= battle.gojo.max_hp
	battle.gojo.max_hp = 99999.0
	battle.gojo.hp = 99999.0
	battle.gojo.dom = 100.0
	battle.sukuna.dom = 100.0
	battle.sukuna.end_action()
	battle.sukuna._start("domain")
	for i in 30:
		battle.step(1.0 / 60.0)
	battle.gojo.end_action()
	battle.gojo.start_action("domain")
	var saw_clash:= false
	var hp_before:= battle.gojo.hp
	var spent:= true
	for i in 400:
		battle.step(1.0 / 60.0)
		if battle.domain == "clash":
			if not saw_clash:
				spent = battle.gojo.dom < 1.0 and battle.sukuna.dom < 1.0
			saw_clash = true
			hp_before = minf(hp_before, battle.gojo.hp)
	check.call("domain clash starts", saw_clash)
	check.call("clash spends both gauges", spent)
	ok = ok and saw_clash and spent
	if battle.domain != "":
		battle._end_domain()
	battle.gojo.burnout = 0.0
	battle.sukuna.burnout = 0.0
	battle.gojo.max_hp = mhp0
	battle.gojo.hp = mhp0
	for i in 120:
		battle.step(1.0 / 60.0)
	battle.sukuna.hp = battle.sukuna.max_hp * 0.6
	battle.gojo.hp = battle.gojo.max_hp
	var saw_cut:= false
	for i in 300:
		battle.step(1.0 / 60.0)
		saw_cut = saw_cut or battle.state == "cutscene"
	var summoned: bool = battle.mahoraga != null and battle.sukuna.phase >= 2
	check.call("phase 2: 魔虚罗 summoned (%s) with no cutscene (%s)" % [summoned, not saw_cut], summoned and not saw_cut)
	ok = ok and summoned and not saw_cut
	var counts:= []
	for k in 3:
		await start_battle(10 + k, true)
		battle.set_process(false)
		for i in 120:
			battle.step(1.0 / 60.0)
		await get_tree().process_frame
		await get_tree().process_frame
		counts.append(get_tree().get_node_count())
	var stable: bool = counts[2] <= counts[1] + 2 and counts[1] <= counts[0] + 2
	check.call("restart keeps node count stable %s" % str(counts), stable)
	ok = ok and stable
	ok = (await _selftests_v2(check)) and ok
	ok = (await _selftests_v3(check)) and ok
	if _args.has("gameplay-only"):
		print("SELFTEST SKIP native voice suite (gameplay-only)")
	else:
		ok = (await _selftests_voice(check)) and ok
	ok = (await _selftests_controls(check)) and ok
	ok = (await _selftests_v4(check)) and ok
	ok = (await _selftests_v5(check)) and ok
	ok = (await _selftests_v6(check)) and ok
	ok = (await _selftests_v7(check)) and ok
	ok = (await _selftests_v7_audit(check)) and ok
	ok = (await _selftests_v8(check)) and ok
	ok = (await _selftests_v8_audit(check)) and ok
	ok = (await _selftests_v8_chant(check)) and ok
	ok = (await _selftests_v9(check)) and ok
	ok = (await _selftests_v10(check)) and ok
	ok = (await _selftests_v10_audit(check)) and ok
	ok = (await _selftests_v11(check)) and ok
	ok = (await _selftests_v11_audit(check)) and ok
	ok = (await _selftests_v11_1(check)) and ok
	ok = (await _selftests_v11_1_audit(check)) and ok
	ok = (await _selftests_v12(check)) and ok
	ok = (await _selftests_v13(check)) and ok
	return ok
func _selftests_v2(check: Callable) -> bool:
	var ok:= true
	var steps:= func (n: int) -> void:
		for i in n:
			battle.step(1.0 / 60.0)
	await start_battle(21, true)
	battle.set_process(false)
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	battle.bot = null
	battle.test_input = {"move": Vector2.ZERO}
	var g: Gojo = battle.gojo
	var hit:= func (kind: String) -> float:
		g.invuln = 0.0
		g.end_action()
		g.hitstun = 0.0
		var before:= g.hp
		battle._hit_player(battle.sukuna, {"dmg": 40.0, "kind": kind}, Vector3.BACK)
		return before - g.hp
	var blocked_ok: bool = hit.call("dismantle") == 0.0 and battle.stats["blocked"] >= 1 and battle.vm.current_gesture() == "block"
	var melee_ok: bool = hit.call("melee") > 0.0
	g.start_burnout()
	var burn_ok: bool = hit.call("dismantle") > 0.0 and not g.infinity_on() and not g.ready_for("blue")
	check.call("Infinity blocks ranged 解 automatically", blocked_ok)
	check.call("领域展延 melee pierces Infinity", melee_ok)
	check.call("术式熔断: 解 lands, techniques locked", burn_ok)
	ok = ok and blocked_ok and melee_ok and burn_ok
	var hold:= func (inp: Dictionary, frames: int) -> void:
		for i in frames:
			battle.test_input = inp
			battle.step(1.0 / 60.0)
	var prep:= func () -> void:
		g.hp = g.max_hp * 0.6
		g.burnout = 12.0
		g.invuln = 5.0
		g.hitstun = 0.0
		g.stunned = 0.0
		g.end_action()
		hold.call({"move": Vector2.ZERO}, 30)
	prep.call()
	hold.call({"move": Vector2.ZERO, "atk": true, "atk_held": true, "heal": true, "heal_held": true}, 1)
	hold.call({"move": Vector2.ZERO}, 2)
	var tap_no:= g.repair_t < 0.0
	prep.call()
	g.repair_streak = -5
	hold.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
	hold.call({"move": Vector2.ZERO, "atk_held": true}, 22)
	hold.call({"move": Vector2.ZERO, "atk_held": true, "heal": true, "heal_held": true}, 1)
	var order_a:= g.repair_t >= 0.0
	hold.call({"move": Vector2.ZERO}, 12)
	prep.call()
	g.repair_streak = -5
	g.ce = 80.0
	g.cd["heal"] = 0.0
	var reps0: int = battle.stats["repairs"]
	hold.call({"move": Vector2.ZERO, "heal": true, "heal_held": true}, 1)
	var healing:= g.heal_t >= 0.0
	hold.call({"move": Vector2.ZERO, "heal_held": true, "atk": true, "atk_held": true}, 1)
	hold.call({"move": Vector2.ZERO, "heal_held": true, "atk_held": true}, 22)
	var order_b: bool = healing and battle.stats["repairs"] == reps0 + 1 and g.burnout <= 0.0
	g.end_action()
	check.call("破坏大脑 input: tap=no, 长按攻击→反转=yes, 反转→长按攻击=yes", tap_no and order_a and order_b)
	ok = ok and tap_no and order_a and order_b
	prep.call()
	g.burnout = 24.0 / 60.0 + Gojo.REPAIR_TIME * 0.4
	g.repair_streak = 2
	hold.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
	hold.call({"move": Vector2.ZERO, "atk_held": true}, 22)
	hold.call({"move": Vector2.ZERO, "atk_held": true, "heal": true, "heal_held": true}, 1)
	var rolls_before: int = battle.stats["repairs"]
	hold.call({"move": Vector2.ZERO}, 100)
	var expiry_ok: bool = g.alive and g.repair_t < 0.0 and battle.stats["repairs"] == rolls_before and g.repair_streak == 0
	check.call("术式熔断 ends during the repair: no roll, odds reset", expiry_ok)
	ok = ok and expiry_ok
	var odds_ok:= true
	var deaths:= 0
	var repairs:= 0
	var seen:= []
	for trial in 5:
		await start_battle(30 + trial, true)
		battle.set_process(false)
		while battle.state != "fight":
			battle.step(1.0 / 60.0)
		battle.bot = null
		g = battle.gojo
		var streak:= 0
		for attempt in 10:
			g.hp = g.max_hp
			g.burnout = 12.0
			var want:= minf(1.0, 0.25 + 0.1 * streak)
			odds_ok = odds_ok and is_equal_approx(g.repair_death_chance(), want)
			seen.append(int(round(g.repair_death_chance() * 100.0)))
			g.invuln = 5.0
			g.hitstun = 0.0
			g.stunned = 0.0
			g.end_action()
			hold.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
			hold.call({"move": Vector2.ZERO, "atk_held": true}, 22)
			hold.call({"move": Vector2.ZERO, "atk_held": true, "heal": true, "heal_held": true}, 1)
			odds_ok = odds_ok and g.repair_t >= 0.0
			for i in 100:
				hold.call({"move": Vector2.ZERO}, 1)
				if g.repair_t < 0.0 or not g.alive:
					break
			if not g.alive:
				deaths += 1 if battle.stats.get("death_cause", "") == "repair" else 0
				break
			streak += 1
			repairs += 1
			odds_ok = odds_ok and g.burnout <= 0.0 and g.repair_streak == streak
	check.call("破坏大脑 odds %s… (%d repairs, %d/5 repair deaths)" % [str(seen.slice(0, 12)), repairs, deaths], odds_ok and deaths == 5 and repairs >= 3)
	ok = ok and odds_ok and deaths == 5 and repairs >= 3
	await start_battle(22, true)
	battle.set_process(false)
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	battle.bot = null
	battle.test_input = {"move": Vector2.ZERO}
	g = battle.gojo
	g.repair_streak = 3
	g.burnout = 0.05
	steps.call(12)
	var reset_ok: bool = g.repair_streak == 0 and is_equal_approx(g.repair_death_chance(), 0.25)
	check.call("waiting out 术式熔断 resets the odds to 25%", reset_ok)
	ok = ok and reset_ok
	g.invuln = 60.0
	g.ce = 100.0
	g.cd["blue"] = 0.0
	battle.test_input = {"move": Vector2.ZERO, "blue": true, "blue_held": true}
	battle.step(1.0 / 60.0)
	battle.test_input = {"move": Vector2.ZERO, "blue_held": true}
	steps.call(40)
	var r0:= _zone_r("blue_max")
	steps.call(100)
	var r1:= _zone_r("blue_max")
	battle.test_input = {"move": Vector2.ZERO}
	steps.call(150)
	var blue_ok: bool = r0 > 0.0 and r1 > r0 * 1.5 and battle.blue_active() and g.ce<99.0 and battle.stats["max_blue"] == 1
	check.call("最大输出「苍」 grows %.2f→%.2f then stays active on CE" % [r0, r1], blue_ok)
	ok = ok and blue_ok
	battle.test_input = {"move":Vector2.ZERO,"blue":true}
	steps.call(1)
	check.call("tap to release the sustained orb",not battle.blue_active())
	ok = ok and not battle.blue_active()
	g.ce = 100.0
	g.cd["red"] = 0.0
	battle.test_input = {"move": Vector2.ZERO, "red": true, "red_held": true}
	battle.step(1.0 / 60.0)
	battle.test_input = {"move": Vector2.ZERO, "red_held": true}
	steps.call(120)
	battle.test_input = {"move": Vector2.ZERO}
	battle.step(1.0 / 60.0)
	var big_red:= battle.projectiles.any(func (p): return p["kind"] == "red" and float(p.get("k", 0.0)) > 0.5)
	check.call("最大输出「赫」 fires a charged shot", big_red and battle.stats["max_red"] == 1)
	ok = ok and big_red and battle.stats["max_red"] == 1
	steps.call(120)
	g.end_action()
	g.ce = 100.0
	g.tech = 100.0
	battle.test_input = {"move": Vector2.ZERO, "purple": true, "purple_held": true}
	battle.step(1.0 / 60.0)
	battle.test_input = {"move": Vector2.ZERO, "purple_held": true}
	steps.call(140)
	battle.test_input = {"move": Vector2.ZERO}
	steps.call(3)
	var p120: bool = battle.stats["purple120"] == 1 and battle.projectiles.any(func (p): return p["kind"] == "purple" and float(p.get("s", 1.0)) > 1.2)
	check.call("长按「茈」 → 120%「茈」", p120)
	ok = ok and p120
	battle.test_input = {}
	return ok
func _selftests_v3(check: Callable) -> bool:
	var ok:= true
	var fresh:= func (seed_value: int) -> void:
		await start_battle(seed_value, true)
		battle.set_process(false)
		while battle.state != "fight":
			battle.step(1.0 / 60.0)
		battle.bot = null
		battle.test_input = {"move": Vector2.ZERO}
	await fresh.call(40)
	var g: Gojo = battle.gojo
	var s: Sukuna = battle.sukuna
	s.phase = 2
	s.hp = s.max_hp * 0.25
	g.invuln = 0.0
	g.hitstun = 0.0
	g.end_action()
	var hp0:= g.hp
	battle.step(1.0 / 60.0)
	var instant: bool = s.recover_t > 0.0 and s.phase == 3 and g.hp < hp0 - g.max_hp * 0.3
	var hp1:= g.hp
	for i in 140:
		battle.step(1.0 / 60.0)
	var recovering: bool = s.recover_t > 0.0 and g.hp >= hp1 - 0.01
	var left:= s.recover_t
	battle._deal(s, 50.0, "red", Vector3.ZERO, 1.0)
	battle.step(1.0 / 60.0)
	recovering = recovering and absf(s.recover_t - (left - 1.0 / 60.0)) < 0.02
	check.call("first 世界斩: instant hit (%.0f dmg), then open recovery" % (hp0 - hp1), instant and recovering)
	ok = ok and instant and recovering
	await fresh.call(41)
	s = battle.sukuna
	s.phase = 2
	battle._spawn_mahoraga()
	s.hp = s.max_hp * 0.2
	battle.step(1.0 / 60.0)
	var waits: bool = s.phase == 2 and s.recover_t <= 0.0
	s.hp = s.max_hp * 0.04
	battle.step(1.0 / 60.0)
	var low: bool = s.phase == 3 and s.recover_t > 0.0
	check.call("魔虚罗 alive: no 世界斩 at 20%, instant 世界斩 under 5%", waits and low)
	ok = ok and waits and low
	await fresh.call(42)
	g = battle.gojo
	battle.sukuna.position = g.position + Vector3(0, 0, -3.0)
	battle.sukuna.stunned = 5.0
	g.look_yaw = PI
	var p0:= g.position
	battle.test_input = {"move": Vector2.ZERO, "atk": true, "atk_held": true}
	battle.step(1.0 / 60.0)
	battle.test_input = {"move": Vector2.ZERO}
	for i in 30:
		battle.step(1.0 / 60.0)
	var moved:= Vector2(g.position.x - p0.x, g.position.z - p0.z).length()
	check.call("attack does not lunge forward (moved %.2f m)" % moved, moved < 0.15)
	ok = ok and moved < 0.15
	battle.test_input = {}
	return ok
func _intro_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await start_battle(42, true)
	battle.set_process(false)
	battle.bot = null
	print("INTRO ROOF ", battle.cut.get("roof", {}))
	var marks:= [[0.4, "i1_street_up_at_roof"], [1.25, "i2_over_the_shoulder"], [2.3, "i3_hand_sign_chant"], [2.95, "i4_fired"],
		[3.25, "i5_across_the_city"], [3.6, "i6_through_buildings"]]
	var mi:= 0
	var hit_shot:= false
	var blink_shot:= false
	for i in 900:
		battle.test_input = {}
		battle.step(1.0 / 60.0)
		await get_tree().process_frame
		if battle.state != "intro":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/i9_fight_start.png" % dir)
			break
		var t: float = battle.cut.get("t", 0.0)
		var snap:= ""
		if mi < marks.size() and t >= float(marks[mi][0]):
			snap = marks[mi][1]
			mi += 1
		elif not hit_shot and float(battle.cut.get("hit_t", -1.0)) >= 0.0 and t >= float(battle.cut["hit_t"]) + 0.15:
			hit_shot = true
			snap = "i7_hits_sukuna"
		elif not blink_shot and float(battle.cut.get("blink_t", -1.0)) >= 0.0 and t >= float(battle.cut["blink_t"]) + 0.5:
			blink_shot = true
			snap = "i8_blinked_down"
		if snap != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, snap])
			print("INTROSHOT ", snap, " t=", t)
	print("INTROSHOTS DONE")
	get_tree().quit()
func _v7_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var a: Arena = arena
	var snap:= func (name: String) -> void:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
		print("V7SHOT ", name)
	var fresh:= func (seed_value: int) -> void:
		await start_battle(seed_value, true)
		battle.set_process(false)
		while battle.state != "fight":
			battle.step(1.0 / 60.0)
			await get_tree().process_frame
		battle.bot = null
		battle.sukuna.stunned = 99.0
		battle.gojo.invuln = 99.0
		for i in 90:
			battle.test_input = {"move": Vector2.ZERO}
			battle.step(1.0 / 60.0)
	var run:= func (inp: Dictionary, n: int) -> void:
		for i in n:
			battle.test_input = inp
			battle.step(1.0 / 60.0)
			await get_tree().process_frame
	await fresh.call(120)
	var g: Gojo = battle.gojo
	var s: Sukuna = battle.sukuna
	var inf:= a.find_throwable_near(Vector3.ZERO, 120.0)
	if not inf.is_empty():
		var oc: Vector3 = inf["centre"]
		g.position = Vector3(oc.x, 0, oc.z + 3.0)
		g.look_yaw = PI
		g.look_pitch = atan2(oc.y - g.eye().y, 3.0)
		s.position = g.position + Vector3(0, 0, -16.0)
		await run.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
		await run.call({"move": Vector2.ZERO, "atk_held": true}, 22)
		g.look_pitch = 0.02
		await run.call({"move": Vector2.ZERO, "atk_held": true}, 12)
		await snap.call("v7_01_lift_car")
		await run.call({"move": Vector2.ZERO}, 8)
		await snap.call("v7_02_throw_flight")
		await run.call({"move": Vector2.ZERO}, 14)
		await snap.call("v7_03_throw_impact")
	await fresh.call(121)
	g = battle.gojo
	s = battle.sukuna
	var bi:= -1
	for i in a.active_slots():
		var sc: Vector3 = a._b_xf[i].basis.get_scale()
		if a._b_t[i] < 0.0 and sc.y > 14.0 and sc.x < 16.0 and absf(a._b_xf[i].basis.get_euler().x) < 0.01:
			bi = i
			break
	if bi >= 0:
		var bx: Transform3D = a._b_xf[bi]
		var c:= bx.origin + Vector3(0, 3.0, 0)
		g.position = Vector3(c.x - bx.basis.get_scale().x * 0.5 - 14.0, 0.0, c.z + 4.0)
		var to:= c - g.eye()
		g.look_yaw = atan2(to.x, to.z)
		g.look_pitch = 0.1
		s.position = Vector3(c.x + 60.0, 0, c.z + 30.0)
		await run.call({"move": Vector2.ZERO, "red": true, "red_held": true}, 1)
		await run.call({"move": Vector2.ZERO, "red_held": true}, 80)
		await run.call({"move": Vector2.ZERO}, 9)
		await snap.call("v7_04_red_pierce")
		await run.call({"move": Vector2.ZERO}, 14)
		await snap.call("v7_05_red_through")
	await fresh.call(122)
	g = battle.gojo
	s = battle.sukuna
	g.position = Vector3.ZERO
	g.look_yaw = PI
	g.look_pitch = 0.05
	g.ce = 100.0
	s.position = Vector3(70, 0, 50)
	await run.call({"move": Vector2.ZERO, "blue": true, "blue_held": true}, 1)
	await run.call({"move": Vector2.ZERO, "blue_held": true}, 100)
	await run.call({"move": Vector2.ZERO}, 6)
	await snap.call("v7_06_blue_on_the_field")
	await run.call({"move": Vector2.ZERO, "red": true}, 1)
	await run.call({"move": Vector2.ZERO}, 2)
	await snap.call("v7_07_red_into_blue")
	await run.call({"move": Vector2.ZERO}, 12)
	await snap.call("v7_08_unlimited_fused")
	await run.call({"move": Vector2.ZERO}, 150)
	await snap.call("v7_09_unlimited_street")
	battle.step(1.0 / 60.0)
	cam.global_position = Vector3(38.0, 55.0, 30.0)
	cam.look_at(Vector3(0, 0, -80.0), Vector3.UP)
	await snap.call("v7_10_unlimited_aerial")
	await fresh.call(130)
	g = battle.gojo
	s = battle.sukuna
	var wall:= -1
	for i in a.active_slots():
		if wall >= 0:
			break
		if a._b_t[i] >= 0.0 or a._b_xf[i].basis.get_scale().y < 20.0:
			continue
		var xf: Transform3D = a._b_xf[i]
		for f in 4:
			var lp: Vector3 = [Vector3(0, 0, -0.5), Vector3(0, 0, 0.5), Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0)][f]
			var w:= xf * lp
			var n:= (xf.basis * lp).normalized()
			n = Vector3(n.x, 0, n.z).normalized()
			var p:= Vector3(w.x, 0, w.z) + n * 4.0
			if a.building_at(p, 1.0) >= 0:
				continue
			g.position = p
			g.look_yaw = atan2(- n.x, - n.z)
			g.look_pitch = 0.15
			if a.find_building(g.eye(), g.aim_dir(), Battle.BLD_REACH) == i and a.find_throwable(g.eye(), g.aim_dir(), 4.5).is_empty():
				wall = i
				break
	if wall >= 0:
		g.look_pitch = 0.35
		await run.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
		await run.call({"move": Vector2.ZERO, "atk_held": true}, 30)
		await snap.call("v8_01_tear_out")
		await run.call({"move": Vector2.ZERO, "atk_held": true}, 14)
		await snap.call("v8_02_swing_up")
		g.position = Vector3(0, 0, 22.0)
		g.look_yaw = PI
		g.look_pitch = 0.04
		s.position = Vector3(0, 0, -12.0)
		await run.call({"move": Vector2.ZERO, "atk_held": true}, 50)
		await snap.call("v8_03_held_overhead")
		await run.call({"move": Vector2.ZERO}, 14)
		await snap.call("v8_04_thrown")
		await run.call({"move": Vector2.ZERO}, 26)
		await snap.call("v8_05_coming_down")
		await run.call({"move": Vector2.ZERO}, 30)
		await snap.call("v8_06_impact")
	await fresh.call(133)
	g = battle.gojo
	s = battle.sukuna
	var tb: int = a.find_building_near(s.position, 200.0)
	if tb >= 0:
		g.position = s.position + Vector3(0, 0, 30.0)
		g.look_yaw = PI
		g.invuln = 0.0
		s.stunned = 0.0
		s.hitstun = 0.0
		s._throw_target = {"type": "building", "slot": tb, "key": a._b_key[tb]}
		s.cd["throw"] = 0.0
		s._start("throw")
		var side:= func () -> void:
			cam.fov = 62.0
			cam.global_position = g.position + Vector3(7.0, 9.0, 16.0)
			cam.look_at(s.position + Vector3(0, 6.0, 0), Vector3.UP)
			battle.vm.visible = false
		hud.visible = false
		battle.vm.visible = false
		g.rig.visible = true
		for i in 70:
			battle.test_input = {"move": Vector2.ZERO}
			battle.step(1.0 / 60.0)
			if i % 6 == 0:
				await get_tree().process_frame
		side.call()
		await snap.call("v8_07_sukuna_lifts_a_building")
		for i in 160:
			battle.test_input = {"move": Vector2.ZERO}
			battle.step(1.0 / 60.0)
			var stopped:= false
			for t: Dictionary in battle._thrown:
				if t.get("bld", false) and int(t["team"]) == 2:
					stopped = true
			if stopped:
				break
		for i in 3:
			battle.step(1.0 / 60.0)
		side.call()
		await snap.call("v8_08_infinity_stops_it")
	print("V7SHOTS DONE")
	get_tree().quit()
func _portraits(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await start_battle(110, true)
	battle.set_process(false)
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	battle.bot = null
	battle.sukuna.stunned = 99.0
	battle.gojo.invuln = 99.0
	for i in 150:
		battle.test_input = {"move": Vector2.ZERO}
		battle.step(1.0 / 60.0)
	battle._spawn_mahoraga()
	hud.visible = false
	battle.vm.visible = false
	var g: Gojo = battle.gojo
	var s: Sukuna = battle.sukuna
	var m: Mahoraga = battle.mahoraga
	m._rising = 0.0
	g.rig.visible = true
	var cast:= [[g, Vector3(-3.4, 0, 0)], [s, Vector3(0, 0, 0)], [m, Vector3(4.2, 0, 0)]]
	for c: Array in cast:
		var f: Fighter = c[0]
		f.position = c[1]
		f.yaw = 0.0
		f.rotation.y = 0.0
		f.rig.run_amt = 0.0
		f.rig.pose(f.rig.base_pose, 30.0)
		f.rig.snap()
	var settle:= func (n: int) -> void:
		for i in n:
			for c: Array in cast:
				(c[0] as Fighter).rig.animate(1.0 / 60.0)
				(c[0] as Fighter).rotation.y = (c[0] as Fighter).yaw
	var shoot:= func (name: String, eye: Vector3, at: Vector3, fov:= 50.0) -> void:
		cam.fov = fov
		cam.global_position = eye
		cam.look_at(at, Vector3.UP)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
		print("PORTRAIT ", name)
	settle.call(30)
	await shoot.call("01_group_front", Vector3(0.4, 1.9, 9.5), Vector3(0.4, 1.5, 0))
	await shoot.call("02_group_three_quarter", Vector3(6.5, 2.4, 7.5), Vector3(0.4, 1.4, 0))
	await shoot.call("03_gojo_face", g.rig.head_tip.global_position + Vector3(0.0, -0.25, 1.0), g.rig.head_tip.global_position + Vector3(0, -0.2, 0), 40.0)
	await shoot.call("04_sukuna_face", s.rig.head_tip.global_position + Vector3(0.0, -0.25, 1.0), s.rig.head_tip.global_position + Vector3(0, -0.2, 0), 40.0)
	await shoot.call("05_mahoraga_upper", m.rig.head_tip.global_position + Vector3(0.0, -0.6, 3.0), m.rig.head_tip.global_position + Vector3(0, -0.6, 0), 45.0)
	await shoot.call("06_sukuna_profile", Vector3(3.2, 1.3, 0.0), Vector3(0, 1.1, 0), 45.0)
	var poses:= ["cleave_wind", "cleave", "dash", "flick", "lift", "throw", "bow", "hands_sign"]
	for i in poses.size():
		s.rig.pose(poses[i], 30.0)
		settle.call(40)
		await shoot.call("%02d_pose_%s" % [7 + i, poses[i]], Vector3(1.6, 1.6, 4.2), Vector3(0, 1.1, 0), 45.0)
	s.rig.pose(s.rig.base_pose, 30.0)
	settle.call(30)
	s.rig.run_amt = 1.0
	for i in 6:
		for k in 5:
			s.rig.animate(1.0 / 60.0)
		await shoot.call("%02d_run_%d" % [15 + i, i], Vector3(3.5, 1.4, 1.5), Vector3(0, 1.0, 0), 45.0)
	get_tree().quit()
func _roster_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var snap:= func (name: String) -> void:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
		print("ROSTERSHOT ", name)
	if _args.has("rosterkits"):
		for k: String in str(_args["rosterkits"]).split(","):
			await _kit_fp_shots(k, dir, snap)
		get_tree().quit()
		return
	show_title()
	_set_title_rig("yuji")
	for i in 30:
		await get_tree().process_frame
	await snap.call("00_title")
	_open_select()
	_select_kit("kashimo")
	for i in 5:
		await get_tree().process_frame
	await snap.call("00_select_kashimo")
	_select_kit("higuruma")
	for i in 5:
		await get_tree().process_frame
	await snap.call("00_select_higuruma")
	_select_kit("sukuna_true")
	for i in 5:
		await get_tree().process_frame
	await snap.call("00_select_sukuna_true")
	_show_panel("none")
	await start_battle(110, true, "gojo")
	battle.set_process(false)
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	battle.bot = null
	battle.sukuna.stunned = 99.0
	battle.gojo.invuln = 99.0
	for i in 120:
		battle.test_input = {"move": Vector2.ZERO}
		battle.step(1.0 / 60.0)
	hud.visible = false
	battle.vm.visible = false
	battle.gojo.rig.visible = false
	battle.sukuna.visible = false
	var cast: Array[Rig] = []
	var x:= -0.85*(Kits.ORDER.size()-1)
	for k: String in Kits.ORDER:
		var r:= Rig.build_player(k, Settings.effective_quality() == 0)
		battle.add_child(r)
		r.position = battle.gojo.position + Vector3(x, 0, 0)
		r.rotation.y = 0.0
		r.pose("relaxed", 30.0)
		r.snap()
		cast.append(r)
		x += 1.7
	var ax:= -9.0
	for kind: String in ["rika", "dog", "dogb", "nue", "maho"]:
		var rk:= Rig.build_ally(kind, Settings.effective_quality() == 0)
		battle.add_child(rk)
		rk.position = battle.gojo.position + Vector3(ax, {"rika": 0.5, "nue": 2.6}.get(kind, 0.0), -3.5)
		rk.pose(rk.base_pose, 30.0)
		rk.snap()
		cast.append(rk)
		ax += 4.5
	for i in 40:
		for r in cast:
			r.animate(1.0 / 60.0)
	var c0:= battle.gojo.position
	cam.fov = 58.0
	cam.global_position = c0 + Vector3(0.0, 2.4, 21.0)
	cam.look_at(c0 + Vector3(0.0, 1.5, -1.0), Vector3.UP)
	await snap.call("01_cast_front")
	cam.global_position = c0 + Vector3(9.0, 2.6, 9.0)
	cam.look_at(c0 + Vector3(0.5, 1.4, 0), Vector3.UP)
	await snap.call("02_cast_three_quarter")
	cam.global_position = c0 + Vector3(-4.0, 2.2, -8.0)
	cam.look_at(c0 + Vector3(0.5, 1.4, 0), Vector3.UP)
	await snap.call("03_cast_back")
	for i in Kits.ORDER.size():
		var r: Rig = cast[i]
		var ht:= r.head_tip.global_position
		cam.fov = 40.0
		cam.global_position = ht + Vector3(0.25, -0.3, 1.05)
		cam.look_at(ht + Vector3(0, -0.22, 0), Vector3.UP)
		await snap.call("04_face_%s" % Kits.ORDER[i])
		cam.fov = 45.0
		cam.global_position = r.global_position + Vector3(1.6, 1.4, 3.4)
		cam.look_at(r.global_position + Vector3(0, 1.0, 0), Vector3.UP)
		await snap.call("05_body_%s" % Kits.ORDER[i])
	for r in cast:
		r.queue_free()
	for k: String in Kits.ORDER:
		if k == "gojo":
			continue
		await _kit_fp_shots(k, dir, snap)
	get_tree().quit()
func _kit_fp_shots(k: String, dir: String, snap: Callable) -> void:
	await start_battle(120, true, k)
	battle.set_process(false)
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	battle.bot = null
	var g: Gojo = battle.gojo
	var sk: Sukuna = battle.sukuna
	sk.stunned = 99.0
	g.invuln = 999.0
	hud.visible = true
	var steps:= func (inp: Dictionary, n: int) -> void:
		for i in n:
			battle.test_input = inp
			battle.step(1.0 / 60.0)
	var face:= func (dist: float) -> void:
		var to:= g.position - sk.position
		to.y = 0.0
		g.position = sk.position + to.normalized() * dist
		var t2:= sk.center() - g.eye()
		g.look_yaw = atan2(t2.x, t2.z)
		g.look_pitch = atan2(t2.y, Vector2(t2.x, t2.z).length())
	face.call(7.0)
	steps.call({"move": Vector2.ZERO}, 90)
	await snap.call("10_%s_fp_idle" % k)
	g.tech = 100.0
	g.dom = 100.0
	g.ce = g.max_ce
	match k:
		"yuji":
			face.call(2.0)
			steps.call({"atk": true, "atk_held": true}, 1)
			steps.call({}, 6)
			await snap.call("11_yuji_punch")
			g.bf_armed = true
			g.start_action("atk")
			g.combo = 1
			steps.call({}, 7)
			await snap.call("12_yuji_black_flash")
			face.call(9.0)
			steps.call({"red": true, "red_held": true}, 1)
			steps.call({}, 14)
			await snap.call("13_yuji_piercing_blood")
			steps.call({}, 30)
			steps.call({"purple": true}, 1)
			steps.call({}, 20)
			await snap.call("14_yuji_dismantle")
			steps.call({}, 30)
			g.dom = 100.0
			steps.call({"domain": true, "domain_held": true}, 1)
			steps.call({}, 70)
			await snap.call("15_yuji_domain")
		"yuta":
			steps.call({"red": true}, 1)
			steps.call({}, 50)
			await snap.call("11_yuta_rika")
			face.call(2.4)
			steps.call({"atk": true, "atk_held": true}, 1)
			steps.call({}, 7)
			await snap.call("12_yuta_katana")
			face.call(10.0)
			steps.call({}, 30)
			g.tech = 100.0
			steps.call({"purple": true, "purple_held": true}, 1)
			steps.call({"purple_held": true}, 40)
			await snap.call("13_yuta_beam_charge")
			steps.call({}, 10)
			await snap.call("14_yuta_pure_love")
			steps.call({}, 40)
			g.dom = 100.0
			steps.call({"domain": true}, 1)
			steps.call({}, 80)
			await snap.call("15_yuta_domain")
		"kashimo":
			face.call(2.6)
			for i in 6:
				steps.call({"atk": true, "atk_held": true}, 1)
				steps.call({}, 18)
			await snap.call("11_kashimo_staff_charge")
			face.call(9.0)
			steps.call({"blue": true}, 1)
			steps.call({}, 7)
			await snap.call("12_kashimo_discharge")
			g.tech = 100.0
			steps.call({"purple": true}, 1)
			steps.call({}, 40)
			await snap.call("13_kashimo_amber")
			steps.call({}, 260)
			steps.call({"purple": true}, 1)
			steps.call({}, 26)
			await snap.call("14_kashimo_railgun")
		"higuruma":
			face.call(2.4)
			steps.call({"atk": true, "atk_held": true}, 1)
			steps.call({}, 8)
			await snap.call("11_higuruma_gavel")
			face.call(6.0)
			steps.call({}, 30)
			steps.call({"blue": true}, 1)
			steps.call({}, 26)
			await snap.call("12_higuruma_giant_gavel")
			steps.call({}, 30)
			g.dom = 100.0
			steps.call({"domain": true}, 1)
			steps.call({}, 90)
			await snap.call("13_higuruma_court")
			steps.call({}, 150)
			await snap.call("14_higuruma_verdict")
			if g.sword_t > 0.0:
				face.call(2.2)
				steps.call({"atk": true, "atk_held": true}, 1)
				steps.call({}, 7)
				await snap.call("15_higuruma_sword")
		"maki":
			face.call(2.6)
			steps.call({"atk": true, "atk_held": true}, 1)
			steps.call({}, 5)
			await snap.call("11_maki_katana")
			face.call(8.0)
			steps.call({}, 30)
			steps.call({"blue": true}, 1)
			steps.call({}, 6)
			await snap.call("12_maki_iai")
			steps.call({}, 30)
			steps.call({"red": true, "red_held": true}, 1)
			steps.call({"red_held": true}, 20)
			await snap.call("13_maki_dragon_bone")
			steps.call({}, 30)
			steps.call({"purple": true}, 1)
			steps.call({}, 20)
			await snap.call("14_maki_ambush")
		"todo":
			face.call(8.0)
			steps.call({"blue": true}, 1)
			steps.call({}, 4)
			await snap.call("11_todo_swap")
			steps.call({}, 40)
			face.call(2.2)
			steps.call({"atk": true, "atk_held": true}, 1)
			steps.call({}, 7)
			await snap.call("12_todo_punch")
			g.tech = 100.0
			steps.call({"purple": true}, 1)
			steps.call({}, 30)
			await snap.call("13_todo_flurry")
		"sukuna_yuji", "sukuna_megumi", "sukuna_true":
			face.call(9.0)
			steps.call({"blue": true}, 1)
			steps.call({}, 5)
			await snap.call("11_%s_dismantle" % k)
			steps.call({}, 30)
			face.call(2.4)
			steps.call({"red": true}, 1)
			steps.call({}, 8)
			await snap.call("12_%s_cleave" % k)
			steps.call({}, 30)
			face.call(14.0)
			g.tech = 100.0
			g.ce = g.max_ce
			steps.call({"purple": true}, 1)
			steps.call({}, 64 if k == "sukuna_megumi" else 46)
			await snap.call("13_%s_%s" % [k, "world_slash" if k == "sukuna_megumi" else "fuga"])
			steps.call({}, 40)
			if k != "sukuna_yuji":
				g.ce = g.max_ce
				steps.call({"sdomain": true}, 1)
				steps.call({}, 60 if k == "sukuna_megumi" else 22)
				await snap.call("14_%s_%s" % [k, "mahoraga" if k == "sukuna_megumi" else "world_slash"])
				steps.call({}, 30)
			g.dom = 100.0
			g.ce = g.max_ce
			g.burnout = 0.0
			steps.call({"domain": true, "domain_held": true}, 1)
			steps.call({}, 90)
			await snap.call("15_%s_shrine" % k)
		"megumi":
			steps.call({"blue": true}, 1)
			steps.call({}, 40)
			await snap.call("11_megumi_divine_dog")
			steps.call({"red": true}, 1)
			steps.call({}, 30)
			await snap.call("12_megumi_nue")
			steps.call({"sdomain": true}, 1)
			steps.call({}, 20)
			await snap.call("13_megumi_max_elephant")
			steps.call({}, 40)
			g.tech = 100.0
			steps.call({"purple": true}, 1)
			steps.call({}, 80)
			await snap.call("14_megumi_mahoraga")
			g.dom = 100.0
			g.ce = g.max_ce
			steps.call({"domain": true}, 1)
			steps.call({}, 90)
			await snap.call("15_megumi_domain")
		"angel":
			face.call(10.0)
			steps.call({"blue": true}, 1)
			steps.call({}, 6)
			await snap.call("11_angel_lance")
			steps.call({}, 30)
			steps.call({"red": true}, 1)
			steps.call({}, 6)
			await snap.call("12_angel_dispel")
			steps.call({}, 30)
			steps.call({"jump": true, "jump_held": true}, 1)
			steps.call({"jump_held": true}, 50)
			await snap.call("13_angel_flight")
			steps.call({}, 90)
			face.call(12.0)
			g.tech = 100.0
			g.ce = g.max_ce
			steps.call({"purple": true}, 1)
			steps.call({}, 52)
			await snap.call("14_angel_jacobs_ladder")
		"toji":
			face.call(2.4)
			steps.call({"atk": true, "atk_held": true}, 1)
			steps.call({}, 6)
			await snap.call("11_toji_playful_cloud")
			steps.call({}, 30)
			face.call(3.0)
			steps.call({"blue": true}, 1)
			steps.call({}, 8)
			await snap.call("12_toji_inverted_spear")
			steps.call({}, 40)
			face.call(14.0)
			steps.call({"red": true}, 1)
			steps.call({}, 10)
			await snap.call("13_toji_chain")
			steps.call({}, 30)
			g.tech = 100.0
			steps.call({"purple": true}, 1)
			steps.call({}, 10)
			await snap.call("14_toji_berserk")
	hud.visible = false
	g.rig.visible = true
	battle.vm.visible = false
	cam.global_position = g.position + g.forward().rotated(Vector3.UP, 2.2) * 3.6 + Vector3(0, 1.6, 0)
	cam.look_at(g.center(), Vector3.UP)
	battle.set_process(false)
	await snap.call("19_%s_third_person" % k)
	g.rig.visible = false
	hud.visible = true
func _fly_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await start_battle(71, true)
	battle.set_process(false)
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	battle.bot = null
	var g: Gojo = battle.gojo
	battle.sukuna.stunned = 99.0
	battle.sukuna.position = Vector3(0, 0, -9)
	g.position = Vector3(0, 0, 6)
	g.look_yaw = PI
	g.look_pitch = 0.0
	var frames:= [["fly_0_ground", 1, {"move": Vector2.ZERO}], ["fly_1_hold_jump", 20, {"move": Vector2.ZERO, "jump": true, "jump_held": true}],
		["fly_2_still_holding", 70, {"move": Vector2.ZERO, "jump_held": true}], ["fly_3_holding_look_down", 30, {"move": Vector2.ZERO, "jump_held": true, "look": Vector2(0, 260)}],
		["fly_4_released_falling", 30, {"move": Vector2(0, -1)}], ["fly_5_landed", 60, {"move": Vector2.ZERO}]]
	for f: Array in frames:
		var n: int = f[1]
		for i in n:
			var inp: Dictionary = (f[2] as Dictionary).duplicate()
			if i > 0:
				inp.erase("jump")
				inp.erase("look")
			battle.test_input = inp
			battle.step(1.0 / 60.0)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, f[0]])
		print("FLYSHOT %s gojo_y=%.2f eye_y=%.2f cam_y=%.2f pitch=%.2f flying=%s" % [f[0], g.position.y, g.eye().y, battle.cam.global_position.y, g.look_pitch, g.flying])
	await start_battle(72, true)
	battle.set_process(false)
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	battle.bot = null
	g = battle.gojo
	battle.sukuna.stunned = 99.0
	battle.sukuna.position = Vector3(30, 0, 30)
	var a: Arena = arena
	var best:= -1
	var bd:= INF
	for i in a.active_slots():
		var o: Vector3 = a._b_xf[i].origin
		var d:= Vector2(o.x, o.z).length()
		if d > 34.0 and d < bd and a._b_xf[i].basis.get_scale().y > 25.0:
			bd = d
			best = i
	var o2: Vector3 = a._b_xf[best].origin
	g.position = Vector3(o2.x, 0, o2.z) * (1.0 - 30.0 / Vector2(o2.x, o2.z).length())
	var to:= o2 - g.position
	g.look_yaw = atan2(to.x, to.z)
	g.look_pitch = 0.28
	a.damage_at(o2 + Vector3(0, 4, 0), 6.0, 99999.0)
	var t:= 0.0
	for mark: float in [0.6, 1.4, 2.4]:
		while t < mark:
			battle.test_input = {"move": Vector2.ZERO}
			battle.step(1.0 / 60.0)
			t += 1.0 / 60.0
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/collapse_%.1fs.png" % [dir, mark])
		print("COLLAPSE %.1fs sank=%.1f m destroyed=%d" % [mark, a._b_xf[best].origin.y - a.b_now[best].origin.y, a.destroyed])
	get_tree().quit()
func _death_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	Settings.difficulty = 1
	for kind in ["world", "maho", "beaten", "fire", "shrine", "cut", "repair"]:
		await start_battle(70, true)
		battle.set_process(false)
		while battle.state != "fight":
			battle.step(1.0 / 60.0)
		battle.bot = null
		battle.test_input = {"move": Vector2.ZERO}
		var g: Gojo = battle.gojo
		var s: Sukuna = battle.sukuna
		g.look_yaw = PI
		g.look_pitch = 0.0
		g.position = Vector3(0, 0, 6)
		s.position = Vector3(0, 0, 2.5)
		s.yaw = 0.0
		s.stunned = 0.0
		g.hp = 1.0
		g.invuln = 0.0
		match kind:
			"world":
				battle.world_slash(s, s.flat_dir_to(g.position), true)
			"maho":
				battle._spawn_mahoraga()
				battle.mahoraga.position = Vector3(0, 0, 3.5)
				battle.mahoraga.yaw = 0.0
				battle.enemy_melee(battle.mahoraga, {"dmg": 300.0, "range": 4.0, "angle": 360.0, "kind": "blade", "knock": 11.0, "stun": 0.6, "pierce": true})
			"beaten":
				battle.enemy_melee(s, {"dmg": 300.0, "range": 4.0, "angle": 360.0, "kind": "melee", "knock": 9.0, "stun": 0.6})
			"fire":
				g.burnout = 10.0
				battle._hit_player(s, {"dmg": 300.0, "kind": "fuga", "knock": 4.0, "stun": 0.6}, Vector3.BACK)
			"shrine":
				battle._hit_player(s, {"dmg": 300.0, "kind": "shrine", "knock": 0.0, "stun": 0.0}, Vector3.ZERO)
			"cut":
				g.burnout = 10.0
				battle._hit_player(s, {"dmg": 300.0, "kind": "dismantle", "knock": 3.0, "stun": 0.3}, Vector3.BACK)
			"repair":
				g.hp = g.max_hp
				g.burnout = 10.0
				g.repair_streak = 50
				g.repair_t = 0.0
				battle.on_repair_roll(g)
		var taken:= {}
		var t:= 0.0
		while t < 6.0:
			battle.step(1.0 / 30.0)
			t += 1.0 / 30.0
			await get_tree().process_frame
			for mark in [0.6, 1.6, 3.2]:
				if battle.state == "end" and battle._end_t >= mark and not taken.has(mark):
					taken[mark] = true
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/%s_%.1f.png" % [dir, kind, mark])
					print("DEATH ", kind, " ", mark, " kind=", battle.death_kind)
	get_tree().quit()
func _mesh_timing() -> void:
	for baked in [false, true]:
		MeshKit.force_build = not baked
		var t0:= Time.get_ticks_usec()
		for i in 5:
			for f in [Rig.build_gojo(false), Rig.build_sukuna(false), Rig.build_mahoraga(false)]:
				f.free()
			var vm:= Viewmodel.new()
			vm.build(false)
			vm.free()
		print("MESHTIME %s %.1f ms per fight setup" % ["loaded" if baked else "generated", (Time.get_ticks_usec() - t0) / 5000.0])
	MeshKit.force_build = false
	get_tree().quit()
func _bake() -> void:
	for f in [Rig.build_gojo(false), Rig.build_sukuna(false), Rig.build_mahoraga(false), Rig.build_rika(false),
			Rig.build_ally("dog", false), Rig.build_ally("dogb", false), Rig.build_ally("nue", false)]:
		f.free()
	for k: String in Kits.ORDER:
		if k != "gojo":
			Rig.build_player(k, false).free()
		var vm:= Viewmodel.new()
		vm.build(false, k)
		vm.free()
	var n:= 0
	for key: String in MeshKit.bake_saved:
		var res:= ResourceLoader.load(MeshKit.BAKE_DIR+key+".res","",ResourceLoader.CACHE_MODE_IGNORE)
		var pieces:= []
		if res is MeshLibrary:
			for id in res.get_item_list():
				pieces.append(res.get_item_mesh(id))
		elif res is ArrayMesh:
			pieces.append(res)
		if pieces.size()!=MeshKit.bake_saved[key]:
			MeshKit.bake_failed.append(key)
		for m in pieces:
			if not (m is ArrayMesh) or m.get_surface_count()==0 or m.surface_get_array_len(0)==0:
				MeshKit.bake_failed.append(key)
			else:
				n += 1
	print("BAKED %d meshes in %d resources" % [n,MeshKit.bake_saved.size()])
	if not MeshKit.bake_failed.is_empty() or n<BAKE_EXPECTED:
		push_error("bake failed: saved %d, expected %d, errors %s" % [n,BAKE_EXPECTED,MeshKit.bake_failed])
		get_tree().quit(1)
		return
	get_tree().quit()
func _selftests_v4(check: Callable) -> bool:
	var ok:= true
	var fresh:= func (seed_value: int) -> void:
		await start_battle(seed_value, true)
		battle.set_process(false)
		while battle.state != "fight":
			battle.step(1.0 / 60.0)
		battle.bot = null
		battle.test_input = {"move": Vector2.ZERO}
		battle.sukuna.stunned = 99.0
	var steps:= func (inp: Dictionary, n: int) -> void:
		for i in n:
			battle.test_input = inp
			battle.step(1.0 / 60.0)
	await fresh.call(60)
	var g: Gojo = battle.gojo
	g.burnout = 12.0
	g.repair_streak = -5
	g.invuln = 0.0
	steps.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
	steps.call({"move": Vector2.ZERO, "atk_held": true}, 14)
	steps.call({"move": Vector2.ZERO, "atk_held": true, "heal": true, "heal_held": true}, 1)
	var started: bool = g.repair_t >= 0.0
	g.apply_damage(30.0, Vector3.BACK * 3.0, 1.4)
	steps.call({"move": Vector2.ZERO}, 3)
	var kept: bool = g.repair_t >= 0.0 and g.hitstun <= 0.0 and g.stunned <= 0.0
	steps.call({"move": Vector2.ZERO}, 16)
	var done_fast: bool = g.repair_t < 0.0 and g.burnout <= 0.0
	check.call("破坏大脑 survives a heavy hit and repairs in ~%.2f s" % Gojo.REPAIR_TIME, started and kept and done_fast)
	ok = ok and started and kept and done_fast
	g.hp = g.max_hp * 0.5
	g.ce = 100.0
	g.cd["heal"] = 0.0
	g.hitstun = 0.0
	g.end_action()
	steps.call({"move": Vector2.ZERO, "heal": true}, 1)
	steps.call({"move": Vector2.ZERO}, 16)
	var healed: bool = g.hp > g.max_hp * 0.6 and g.heal_t < 0.0
	check.call("反转术式 heals in ~%.2f s" % Gojo.HEAL_TIME, healed)
	ok = ok and healed
	g.position = Vector3(0, 0, 10)
	g.look_yaw = PI
	g.ce = 100.0
	g.cd["blink"] = 0.0
	g.end_action()
	steps.call({"move": Vector2(0, -1), "blink": true}, 1)
	var dist:= Vector2(g.position.x, g.position.z).distance_to(Vector2(0, 10))
	steps.call({"move": Vector2.ZERO}, 15)
	var blink_ok: bool = dist > 8.5 and dist < 9.5 and g.ready_for("blink")
	check.call("瞬移 9 m (%.1f m), cooldown 0.225 s" % dist, blink_ok)
	ok = ok and blink_ok
	g.position = Vector3.ZERO
	g.vel = Vector3.ZERO
	g.ce = 100.0
	g.end_action()
	steps.call({"move": Vector2.ZERO, "jump": true, "jump_held": true}, 1)
	steps.call({"move": Vector2.ZERO, "jump_held": true}, 90)
	var high:= g.position.y
	steps.call({"move": Vector2.ZERO}, 6)
	var falling: bool = g.vel.y < 0.0
	steps.call({"move": Vector2.ZERO}, 24)
	var dropped:= high - g.position.y
	steps.call({"move": Vector2.ZERO}, 150)
	var landed: bool = g.position.y < 0.05
	var fly_ok: bool = high > 8.0 and falling and dropped > 2.0 and landed
	check.call("跳跃: held 1.5 s → %.1f m, released → falls (%.1f m in 0.5 s, no hover), landed=%s" % [high, dropped, landed], fly_ok)
	ok = ok and fly_ok
	g.position = Vector3(0, 8.0, 0)
	g.invuln = 0.0
	var hp_air:= g.hp
	battle.sukuna.position = Vector3(0, 0, -1.5)
	battle.sukuna.yaw = 0.0
	battle.enemy_melee(battle.sukuna, {"dmg": 50.0, "range": 3.0, "angle": 360.0, "kind": "melee", "knock": 1.0, "stun": 0.2})
	var air_safe: bool = is_equal_approx(g.hp, hp_air)
	g.position = Vector3.ZERO
	check.call("ground melee cannot reach a flying 五条悟", air_safe)
	ok = ok and air_safe
	var a: Arena = arena
	var bi:= 0
	var best:= INF
	for i in a.active_slots():
		var o: Vector3 = a._b_xf[i].origin
		if Vector2(o.x, o.z).length() < best:
			best = Vector2(o.x, o.z).length()
			bi = i
	var at: Vector3 = a._b_xf[bi].origin + Vector3(0, 2, 0)
	var y0: float = a.b_now[bi].origin.y
	a.damage_at(at, 6.0, 99999.0)
	for i in 200:
		battle.step(1.0 / 60.0)
	var y1: float = a.b_now[bi].origin.y
	var fell: bool = a.destroyed >= 1 and y1 < y0 - 2.0
	await fresh.call(61)
	var rebuilt: bool = a.destroyed == 0 and is_equal_approx(a.b_now[bi].origin.y, y0)
	check.call("building destroyed (sank %.1f m) and rebuilt next fight" % (y0 - y1), fell and rebuilt)
	ok = ok and fell and rebuilt
	g = battle.gojo
	g.hp = 1.0
	g.invuln = 0.0
	battle.world_slash(battle.sukuna, battle.sukuna.flat_dir_to(g.position), true)
	for i in 30:
		battle.step(1.0 / 60.0)
	var legs: bool = battle.death_kind == "world" and g.rig.visible and not (g.rig.joints["spine"] as Node3D).visible
	await fresh.call(62)
	g = battle.gojo
	battle.sukuna.stunned = 99.0
	battle._spawn_mahoraga()
	g.hp = 1.0
	g.invuln = 0.0
	battle.mahoraga.position = g.position + Vector3(0, 0, -2.0)
	battle.mahoraga.yaw = 0.0
	battle.enemy_melee(battle.mahoraga, {"dmg": 90.0, "range": 4.0, "angle": 360.0, "kind": "blade", "knock": 11.0, "stun": 0.6, "pierce": true})
	var maho: bool = battle.death_kind == "maho"
	check.call("death scenes: world slash → legs left standing (%s), 魔虚罗 → its own scene (%s)" % [legs, maho], legs and maho)
	ok = ok and legs and maho
	await fresh.call(63)
	g = battle.gojo
	battle.sukuna.hp = 1.0
	battle.sukuna.apply_damage(9999.0, Vector3.ZERO, 0.0)
	g.hp = 1.0
	g.invuln = 0.0
	battle.sukuna.position = g.position + Vector3(0, 0, -1.5)
	battle.enemy_melee(battle.sukuna, {"dmg": 90.0, "range": 4.0, "angle": 360.0, "kind": "melee", "knock": 3.0, "stun": 0.3, "pierce": true})
	battle.step(1.0 / 60.0)
	var dko: bool = battle.state == "end" and not battle._won and battle.death_kind != ""
	check.call("double KO → defeat with his death scene (state=%s won=%s kind=%s)" % [battle.state, battle._won, battle.death_kind], dko)
	ok = ok and dko
	await fresh.call(64)
	g = battle.gojo
	battle.sukuna.stunned = 0.0
	battle.sukuna.cd["rush"] = 0.0
	g.position = Vector3(0, 20.0, 0)
	g.ce = g.max_ce
	battle.sukuna.position = Vector3(0, 0, -7.0)
	var top:= 0.0
	for i in 600:
		battle.test_input = {"move": Vector2.ZERO, "jump_held": true}
		battle.step(1.0 / 60.0)
		top = maxf(top, battle.sukuna.position.y)
		g.ce = g.max_ce
		g.invuln = 0.0
	var reach: bool = top > 17.0
	check.call("宿傩 reaches a 五条悟 holding 跳跃 at 20 m+ (rose to %.1f m)" % top, reach)
	ok = ok and reach
	await fresh.call(65)
	g = battle.gojo
	g.burnout = 12.0
	g.repair_streak = -5
	g.invuln = 0.0
	steps.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
	steps.call({"move": Vector2.ZERO, "atk_held": true}, 14)
	steps.call({"move": Vector2.ZERO, "atk_held": true, "heal": true, "heal_held": true}, 1)
	var rep_started: bool = g.repair_t >= 0.0
	var r0: int = battle.stats["repairs"]
	battle.sukuna.hp = battle.sukuna.max_hp * 0.6
	steps.call({"move": Vector2.ZERO}, 10)
	var resolved: bool = rep_started and battle.state == "fight" and battle.stats["repairs"] == r0 + 1 and g.burnout <= 0.0 and battle.sukuna.phase == 2
	check.call("phase 2 during 破坏大脑: no cutscene, the repair finishes (started=%s state=%s burnout=%.1f)" % [rep_started, battle.state, g.burnout], resolved)
	ok = ok and resolved
	battle.test_input = {}
	return ok
func _selftests_v5(check: Callable) -> bool:
	var ok:= true
	var freeze:= [0.0]
	var fresh:= func (seed_value: int) -> void:
		await start_battle(seed_value, true)
		battle.set_process(false)
		while battle.state != "fight":
			battle.step(1.0 / 60.0)
		battle.bot = null
		battle.sukuna.stunned = 99.0
		battle.sukuna.position = Vector3(0, 0, -30)
	var hit_steps:= func (inp: Dictionary, n: int) -> void:
		for i in n:
			battle.gojo.invuln = 0.0
			if i % 6 == 0:
				battle._hit_player(battle.sukuna, {"dmg": 4.0, "kind": "melee", "knock": 11.0, "stun": 1.5}, Vector3(0, 0, 1))
			freeze[0] = maxf(freeze[0], maxf(battle._hitstop, battle._slowmo))
			battle.test_input = inp.duplicate()
			battle.step(1.0 / 60.0)
			if i == 0:
				inp = inp.duplicate()
				for k in ["atk", "heal", "purple", "domain", "jump", "blink", "red", "blue"]:
					inp.erase(k)
	await fresh.call(80)
	var g: Gojo = battle.gojo
	g.max_hp = 99999.0
	g.hp = 99999.0
	g.position = Vector3(0, 0, -20)
	g.look_yaw = PI * 0.5
	var p0:= g.position
	hit_steps.call({"move": Vector2(0, -1)}, 60)
	var walked:= g.position.x - p0.x
	var knocked:= g.position.z - p0.z
	var walk_ok: bool = walked > 13.5 and walked < 15.0 and knocked > 1.0 and g.hitstun == 0.0 and g.stunned == 0.0
	check.call("walks %.1f m in 1 s (2× speed) while hit 10×/s and knocked %.1f m: no stun" % [walked, knocked], walk_ok)
	ok = ok and walk_ok
	g.hp = 50000.0
	g.ce = 100.0
	g.cd["heal"] = 0.0
	var hp0:= g.hp
	hit_steps.call({"move": Vector2.ZERO, "heal": true}, 10)
	var heal_ok: bool = g.hp > hp0 + g.max_hp * 0.22 - 10 * 4.0 - 1.0 and g.heal_t < 0.0
	check.call("反转术式 completes while hit every frame", heal_ok)
	ok = ok and heal_ok
	g.max_hp = 1300.0
	g.hp = 1300.0
	g.burnout = 12.0
	g.repair_streak = -5
	var r0: int = battle.stats["repairs"]
	hit_steps.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
	hit_steps.call({"move": Vector2.ZERO, "atk_held": true}, 10)
	hit_steps.call({"move": Vector2.ZERO, "atk_held": true, "heal": true, "heal_held": true}, 1)
	var rep_started: bool = g.repair_t >= 0.0
	hit_steps.call({"move": Vector2.ZERO}, 8)
	var rep_ok: bool = rep_started and battle.stats["repairs"] == r0 + 1 and g.burnout <= 0.0
	check.call("破坏大脑 starts and resolves while hit every frame (started=%s, rolled=%s)" % [rep_started, battle.stats["repairs"] == r0 + 1], rep_ok)
	ok = ok and rep_ok
	g.hp = 1300.0
	g.tech = 100.0
	g.ce = 100.0
	var pu0: int = battle.stats["purple"]
	hit_steps.call({"move": Vector2.ZERO, "purple": true, "purple_held": true}, 1)
	hit_steps.call({"move": Vector2.ZERO, "purple_held": true}, 15)
	g.start_burnout()
	hit_steps.call({"move": Vector2.ZERO, "purple_held": true}, 30)
	hit_steps.call({"move": Vector2.ZERO}, 45)
	var pu_ok: bool = battle.stats["purple"] == pu0 + 1
	check.call("茈 fires while hit every frame from 10 m away, even with 术式熔断 starting mid-charge", pu_ok)
	ok = ok and pu_ok
	g.burnout = 0.0
	g.dom = 100.0
	hit_steps.call({"move": Vector2.ZERO, "domain": true}, 1)
	hit_steps.call({"move": Vector2.ZERO}, 40)
	var dom_ok: bool = battle.domain == "void"
	check.call("领域展开 hand sign completes while hit every frame (domain=%s)" % battle.domain, dom_ok)
	ok = ok and dom_ok
	check.call("no freeze frame or slow motion during any of it (max %.3f)" % freeze[0], freeze[0] == 0.0)
	ok = ok and freeze[0] == 0.0
	await fresh.call(81)
	g = battle.gojo
	g.ce = 100.0
	battle.test_input = {"move": Vector2.ZERO, "atk": true, "atk_held": true}
	battle.step(1.0 / 60.0)
	var punching: bool = g.action == "atk"
	var red_cd: float = g.cd["red"]
	battle.test_input = {"move": Vector2.ZERO, "red": true}
	battle.step(1.0 / 60.0)
	var cancel_ok: bool = punching and red_cd <= 0.0 and g.cd["red"] > 0.0 and g.action != "atk"
	check.call("赫 tapped mid-punch goes off at once (punch → %s, 赫 cooldown started=%s)" % [g.action if g.action != "" else "fired", g.cd["red"] > 0.0], cancel_ok)
	ok = ok and cancel_ok
	battle.test_input = {"move": Vector2.ZERO}
	for i in 40:
		battle.step(1.0 / 60.0)
	g.hp = g.max_hp * 0.5
	g.cd["heal"] = 0.0
	g.cd["blink"] = 0.0
	g.ce = 100.0
	var bp:= g.position
	battle.test_input = {"move": Vector2.ZERO, "heal": true}
	battle.step(1.0 / 60.0)
	battle.test_input = {"move": Vector2(1, 0), "blink": true}
	battle.step(1.0 / 60.0)
	var still_heal: bool = g.heal_t >= 0.0
	var bd:= Vector2(g.position.x - bp.x, g.position.z - bp.z).length()
	var blink_heal_ok: bool = still_heal and bd > 8.5
	check.call("瞬移 (%.1f m) during 反转术式 does not cancel it (healing=%s)" % [bd, still_heal], blink_heal_ok)
	ok = ok and blink_heal_ok
	await fresh.call(82)
	g = battle.gojo
	g.tech = 100.0
	g.ce = 100.0
	g.hp = g.max_hp * 0.5
	g.cd["heal"] = 0.0
	battle.test_input = {"move": Vector2.ZERO, "purple": true, "purple_held": true}
	battle.step(1.0 / 60.0)
	battle.test_input = {"move": Vector2.ZERO, "purple_held": true, "heal": true}
	battle.step(1.0 / 60.0)
	var both: bool = g.action == "purple" and g.heal_t >= 0.0
	for i in 10:
		battle.test_input = {"move": Vector2.ZERO, "purple_held": true}
		battle.step(1.0 / 60.0)
	var side_ok: bool = both and g.hp > g.max_hp * 0.7 and g.action == "purple"
	check.call("反转术式 heals while 茈 keeps charging (both=%s, hp %.0f%%)" % [both, g.hp / g.max_hp * 100.0], side_ok)
	ok = ok and side_ok
	await fresh.call(83)
	g = battle.gojo
	battle.test_input = {"move": Vector2.ZERO, "jump": true, "jump_held": true}
	battle.step(1.0 / 60.0)
	var tap_top:= 0.0
	for i in 40:
		battle.test_input = {"move": Vector2.ZERO}
		battle.step(1.0 / 60.0)
		tap_top = maxf(tap_top, g.position.y)
	for i in 120:
		battle.test_input = {"move": Vector2.ZERO, "jump_held": true}
		battle.step(1.0 / 60.0)
	var at_top:= g.position.y
	var y_a:= g.position.y
	battle.step(1.0 / 60.0)
	var steady: bool = absf(g.position.y - y_a) < 0.2
	battle.test_input = {"move": Vector2.ZERO}
	battle.step(1.0 / 60.0)
	var after_release:= g.vel.y
	var strict_ok: bool = tap_top < 0.4 and at_top > 14.0 and steady and after_release <= 0.0
	check.call("跳跃 only by holding: tap %.2f m, held 2 s → %.1f m, release → vy %.1f" % [tap_top, at_top, after_release], strict_ok)
	ok = ok and strict_ok
	await fresh.call(84)
	g = battle.gojo
	g.position = Vector3(0, 0, 5)
	battle.sukuna.stunned = 0.0
	battle.sukuna.position = Vector3(0, 0, 5.3)
	var gp:= g.position
	battle.test_input = {"move": Vector2.ZERO}
	battle.step(1.0 / 60.0)
	var shove:= Vector2(g.position.x - gp.x, g.position.z - gp.z).length()
	check.call("an enemy body pressing into him never shoves him (moved %.2f m)" % shove, shove < 0.01)
	ok = ok and shove < 0.01
	await fresh.call(85)
	g = battle.gojo
	g.ce = 100.0
	battle.test_input = {"move": Vector2.ZERO, "atk": true, "atk_held": true}
	battle.step(1.0 / 60.0)
	battle.test_input = {"move": Vector2(1, 0), "blink": true}
	battle.step(1.0 / 60.0)
	var punch_kept: bool = g.action == "atk"
	check.call("瞬移 mid-punch: the punch carries on (action=%s)" % g.action, punch_kept)
	ok = ok and punch_kept
	for i in 40:
		battle.test_input = {"move": Vector2.ZERO}
		battle.step(1.0 / 60.0)
	g.tech = 100.0
	g.ce = 100.0
	g.cd["blue"] = 0.0
	battle.test_input = {"move": Vector2.ZERO, "purple": true, "purple_held": true}
	battle.step(1.0 / 60.0)
	for i in 66:
		battle.test_input = {"move": Vector2.ZERO, "purple_held": true}
		battle.step(1.0 / 60.0)
	battle.test_input = {"move": Vector2.ZERO, "purple_held": true, "blue": true}
	battle.step(1.0 / 60.0)
	var blue_waited: bool = g.action == "purple" and g.cd["blue"] <= 0.0
	for i in 40:
		battle.test_input = {"move": Vector2.ZERO}
		battle.step(1.0 / 60.0)
	var buf_ok: bool = blue_waited and g.cd["blue"] > 0.0
	check.call("苍 pressed while 茈 charges is kept and goes off after it (%s)" % buf_ok, buf_ok)
	ok = ok and buf_ok
	battle.test_input = {}
	return ok
func _selftests_v6(check: Callable) -> bool:
	var ok:= true
	await start_battle(90, true)
	battle.set_process(false)
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	battle.bot = null
	battle.sukuna.stunned = 99.0
	battle.sukuna.position = Vector3(0, 0, -30)
	var g: Gojo = battle.gojo
	var a: Arena = arena
	g.position = Vector3(0, 0, 0)
	g.look_yaw = PI * 0.5
	g.tech = 100.0
	g.ce = 100.0
	g.hp = g.max_hp * 0.5
	g.cd["heal"] = 0.0
	battle.test_input = {"move": Vector2.ZERO, "purple": true, "purple_held": true, "heal": true}
	battle.step(1.0 / 60.0)
	g.invuln = 0.0
	battle._hit_player(battle.sukuna, {"dmg": 10.0, "kind": "melee", "knock": 11.0, "stun": 1.5}, Vector3(0, 0, 1))
	var z0:= g.position.z
	var x0:= g.position.x
	var hp_before:= g.hp
	for i in 30:
		battle.test_input = {"move": Vector2(0, -1), "purple_held": true}
		battle.step(1.0 / 60.0)
	var kb:= g.position.z - z0
	var side:= g.position.x - x0
	var kb_ok: bool = kb > 1.2 and side > 6.0 and g.action == "purple" and g.hp > hp_before and g.hitstun == 0.0
	check.call("knockback %.1f m while walking %.1f m, 茈 still charging (%s), heal landed (%s)" % [kb, side, g.action == "purple", g.hp > hp_before], kb_ok)
	ok = ok and kb_ok
	for i in 90:
		battle.test_input = {"move": Vector2.ZERO}
		battle.step(1.0 / 60.0)
	var sig:= func (key: Vector2i) -> String:
		var parts:= []
		for i in a.active_slots():
			if a._b_key[i] == key:
				parts.append(str(a._b_xf[i]))
		parts.sort()
		return "|".join(parts)
	var probe:= Vector2i(2, 1)
	var before: String = sig.call(probe)
	var far:= Vector3(2000.0, 0.0, -1500.0)
	g.position = far
	a.update_stream(g.position, 999)
	var want:= (2 * a.load_r + 1) * (2 * a.load_r + 1)
	var near_origin:= false
	for key: Vector2i in a._chunks:
		near_origin = near_origin or (absi(key.x) <= 2 and absi(key.y) <= 2)
	var around:= 0
	for i in a.active_slots():
		if Vector2(a._b_xf[i].origin.x - far.x, a._b_xf[i].origin.z - far.z).length() < 120.0:
			around += 1
	var stream_ok: bool = a.loaded_count == want and not near_origin and around >= 6
	check.call("2 km away: %d chunks loaded (want %d), %d buildings within 120 m, the crossing unloaded (%s)" % [a.loaded_count, want, around, not near_origin], stream_ok)
	ok = ok and stream_ok
	g.position = Vector3(0, 0, 0)
	a.update_stream(g.position, 999)
	var again: String = sig.call(probe)
	var same_ok: bool = before != "" and before == again
	check.call("walking back: chunk %s is rebuilt identically (%d chars of layout)" % [str(probe), before.length()], same_ok)
	ok = ok and same_ok
	var tl:= Time.get_ticks_usec()
	a.update_stream(Vector3(-5000.0, 0.0, 7000.0), 999)
	var per_chunk:= (Time.get_ticks_usec() - tl) / 1000.0 / float(a.loaded_count)
	print("TIMING chunk_load_ms=%.3f (%d chunks)" % [per_chunk, a.loaded_count])
	a.update_stream(Vector3.ZERO, 999)
	g.position = Vector3(600.0, 0.0, 0.0)
	var t0:= Time.get_ticks_usec()
	battle.test_input = {"move": Vector2.ZERO}
	battle.step(1.0 / 60.0)
	var one_frame:= (Time.get_ticks_usec() - t0) / 1000.0
	var c1: int = a.loaded_count
	for i in 60:
		battle.step(1.0 / 60.0)
	var budget_ok: bool = a.loaded_count == want and a._stream_at == Arena.chunk_of(g.position)
	check.call("streaming after a jump: %.2f ms for the first frame, filled in over ~%d frames" % [one_frame, want], budget_ok)
	ok = ok and budget_ok
	g.position = Vector3.ZERO
	a.update_stream(g.position, 999)
	var slot:= -1
	for i in a.active_slots():
		if a._b_key[i] == Vector2i(1, 1):
			slot = i
			break
	var ruin_ok:= false
	if slot >= 0:
		var key: Vector2i = a._b_key[slot]
		var j:= slot % Arena.K_B
		a.collapse(slot, Vector3.RIGHT)
		for i in 200:
			battle.step(1.0 / 60.0)
		g.position = Vector3(3000.0, 0.0, 3000.0)
		a.update_stream(g.position, 999)
		var gone: bool = not a._chunks.has(key)
		g.position = Vector3.ZERO
		a.update_stream(g.position, 999)
		var s2: int = a._chunks[key] * Arena.K_B + j
		ruin_ok = gone and a._b_on[s2] and a._b_t[s2] >= 99.0 and a.b_now[s2].origin.y < a._b_xf[s2].origin.y - 1.0
	check.call("a destroyed building is still a ruin after its chunk unloads and reloads", ruin_ok)
	ok = ok and ruin_ok
	var target:= -1
	for i in a.active_slots():
		if a._b_t[i] < 0.0 and a._b_xf[i].basis.get_scale().y > 10.0 and a._b_xf[i].basis.get_scale().x > 8.0:
			target = i
			break
	var wall_ok:= false
	var smash_ok:= false
	if target >= 0:
		var bx: Transform3D = a._b_xf[target]
		var c:= bx.origin
		var half:= bx.basis.get_scale().x * 0.5
		g.position = Vector3(c.x - half - 4.0, 0.0, c.z)
		g.look_yaw = PI * 0.5
		g.vel = Vector3.ZERO
		var inside:= false
		for i in 60:
			battle.test_input = {"move": Vector2(0, -1)}
			battle.step(1.0 / 60.0)
			var l: Vector3 = a._b_inv[target] * g.position
			inside = inside or (absf(l.x) < 0.5 and absf(l.z) < 0.5)
		wall_ok = not inside and g.position.x < c.x - half
		var hp0: float = a._b_hp[target]
		var s: Sukuna = battle.sukuna
		s.stunned = 0.0
		s.position = Vector3(c.x, 0.0, c.z - bx.basis.get_scale().z * 0.5 + 0.2)
		battle.step(1.0 / 60.0)
		smash_ok = a._b_hp[target] < hp0 or a._b_t[target] >= 0.0
		s.stunned = 99.0
	check.call("walking into a building stops at its wall (%s); 宿傩 pressed into one smashes it (%s)" % [wall_ok, smash_ok], wall_ok and smash_ok)
	ok = ok and wall_ok and smash_ok
	var roof:= -1
	for i in a.active_slots():
		var scl: Vector3 = a._b_xf[i].basis.get_scale()
		if a._b_t[i] < 0.0 and scl.x > 9.0 and scl.z > 9.0 and absf(a._b_xf[i].basis.get_euler().x) < 0.01:
			roof = i
			break
	var roof_ok:= false
	if roof >= 0:
		var rx: Transform3D = a._b_xf[roof]
		var top: float = (rx * Vector3(0, 1, 0)).y
		g.position = rx * Vector3(0, 1, 0) + Vector3(0, 4.0, 0)
		g.vel = Vector3.ZERO
		for i in 90:
			battle.test_input = {"move": Vector2.ZERO}
			battle.step(1.0 / 60.0)
		roof_ok = absf(g.position.y - top) < 0.15 and g.supported
		check.call("lands on a roof %.1f m up (at %.2f m, supported=%s)" % [top, g.position.y, g.supported], roof_ok)
	else:
		check.call("lands on a roof (no flat building found)", false)
	ok = ok and roof_ok
	var inside_p: Vector3 = a._b_xf[target].origin + Vector3(0, 1, 0) if target >= 0 else Vector3.ZERO
	a.set_mode("void")
	var void_free: bool = target >= 0 and a.push_out(inside_p, 0.5).is_equal_approx(inside_p)
	a.set_mode("normal")
	check.call("无量空处: no invisible building walls", void_free)
	ok = ok and void_free
	g.position = Vector3(900.0, 0.0, 400.0)
	a.update_stream(g.position, 999)
	a.set_mode("void")
	var vd:= Vector2(a.void_sphere.global_position.x - g.position.x, a.void_sphere.global_position.z - g.position.z).length()
	a.set_mode("normal")
	check.call("无量空处 is centred on the fight 1 km out (%.1f m off)" % vd, vd < 1.0)
	ok = ok and vd < 1.0
	battle.test_input = {}
	return ok
func _selftests_v7(check: Callable) -> bool:
	var ok:= true
	var fresh:= func (seed_value: int) -> void:
		await start_battle(seed_value, true)
		battle.set_process(false)
		while battle.state != "fight":
			battle.step(1.0 / 60.0)
		battle.bot = null
		battle.sukuna.stunned = 99.0
	var run:= func (inp: Dictionary, n: int) -> void:
		for i in n:
			battle.test_input = inp
			battle.step(1.0 / 60.0)
	await fresh.call(100)
	var g: Gojo = battle.gojo
	var s: Sukuna = battle.sukuna
	var a: Arena = arena
	var hp0:= s.hp
	battle._deal(s, 100.0, "melee", Vector3.ZERO, 0.0)
	var dealt:= hp0 - s.hp
	var bal_ok: bool = absf(dealt - 100.0 * Battle.DMG_OUT * 1.5) < 1.0 and Gojo.COOLDOWN["heal"] == 5.0 and Sukuna.RCT_CD == 5.0
	check.call("damage ×%.1f out (100 → %.0f on a stunned 宿傩), 反转 cooldown 5 s — 宿傩's the same" % [Battle.DMG_OUT, dealt], bal_ok)
	ok = ok and bal_ok
	s.phase = 2
	s.hp = s.max_hp * 0.4
	s.stunned = 0.0
	s.hitstun = 0.0
	s.start_action("rct")
	var hp_r:= s.hp
	for i in 90:
		battle.test_input = {"move": Vector2.ZERO}
		battle.step(1.0 / 60.0)
	var rct_ok: bool = s.hp >= hp_r + s.max_hp * 0.219 and s.cd["rct"] > 3.0 and s.cd["rct"] <= 5.0
	check.call("宿傩's 反转术式: +%.0f%% like 五条悟's, then a %.1f s cooldown left of 5 (reusable)" % [(s.hp - hp_r) / s.max_hp * 100.0, s.cd["rct"]], rct_ok)
	ok = ok and rct_ok
	s.stunned = 99.0
	g.position = Vector3(0, 0, 0)
	g.look_yaw = PI
	battle.spawn_purple(g)
	var pr:= 0.0
	for p: Dictionary in battle.projectiles:
		if p["kind"] == "purple":
			pr = p["r"]
	check.call("虚式「茈」 radius %.1f m (v6: 1.7 m)" % pr, pr >= 3.3)
	ok = ok and pr >= 3.3
	battle._clear_transients()
	var bi:= -1
	for i in a.active_slots():
		var sc: Vector3 = a._b_xf[i].basis.get_scale()
		if a._b_t[i] < 0.0 and sc.y > 14.0 and sc.x < 16.0 and absf(a._b_xf[i].basis.get_euler().x) < 0.01:
			bi = i
			break
	var pierce_ok:= false
	if bi >= 0:
		var bx: Transform3D = a._b_xf[bi]
		var c:= bx.origin + Vector3(0, 3.0, 0)
		g.position = Vector3(c.x - bx.basis.get_scale().x * 0.5 - 8.0, 0.0, c.z)
		g.look_yaw = PI * 0.5
		g.look_pitch = 0.08
		s.position = Vector3(c.x + 60.0, 0, c.z + 30.0)
		var hpb: float = a._b_hp[bi]
		battle.spawn_red(g)
		var beyond:= false
		for i in 50:
			battle.test_input = {"move": Vector2.ZERO}
			battle.step(1.0 / 60.0)
			for p: Dictionary in battle.projectiles:
				if p["kind"] == "red" and (p["pos"] as Vector3).x > c.x + bx.basis.get_scale().x * 0.5 + 1.0:
					beyond = true
		pierce_ok = beyond and (a._b_hp[bi] < hpb - 600.0 or a._b_t[bi] >= 0.0)
	check.call("赫 tears through a building and flies on (building hp −650+)", pierce_ok)
	ok = ok and pierce_ok
	await fresh.call(101)
	g = battle.gojo
	s = battle.sukuna
	var inf:= a.find_throwable_near(Vector3.ZERO, 120.0)
	var throw_ok:= false
	if not inf.is_empty():
		var oc: Vector3 = inf["centre"]
		g.position = Vector3(oc.x, 0, oc.z + 3.0)
		g.look_yaw = PI
		g.look_pitch = atan2(oc.y - g.eye().y, 3.0)
		run.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
		run.call({"move": Vector2.ZERO, "atk_held": true}, 24)
		var lifted: bool = g.action == "carry" and not g.carrying.is_empty()
		s.position = g.position + Vector3(0, 0, -14.0)
		s.stunned = 99.0
		g.look_pitch = 0.0
		var hp_s:= s.hp
		run.call({"move": Vector2.ZERO}, 40)
		var dmg_s:= hp_s - s.hp
		var gone: bool = a._props[inf["page"]][inf["type"]][inf["i"]] == null
		throw_ok = lifted and dmg_s >= Gojo.THROW_MULT * 16.0 * Battle.DMG_OUT * 0.99 and gone
		check.call("long-press lifts a %s (%s), the throw hits 宿傩 for %.0f (≥ 20 punches), it is gone from the street" % [inf["type"], lifted, dmg_s], throw_ok)
	else:
		check.call("an obstacle to lift near the crossing", false)
	ok = ok and throw_ok
	await fresh.call(102)
	g = battle.gojo
	s = battle.sukuna
	var inf2:= a.find_throwable_near(Vector3.ZERO, 120.0)
	var st_ok:= false
	if not inf2.is_empty():
		s.position = Vector3(0, 0, -8.0)
		s.stunned = 0.0
		s.hitstun = 0.0
		g.position = Vector3(0, 0, 8.0)
		var hp_g:= g.hp
		s._throw_target = inf2
		s._start("throw")
		for i in 90:
			battle.test_input = {"move": Vector2.ZERO}
			battle.step(1.0 / 60.0)
		var blocked: bool = is_equal_approx(g.hp, hp_g) and int(battle.stats["results"].get("throw:blocked", 0)) >= 1
		var inf3:= a.find_throwable_near(Vector3.ZERO, 120.0)
		var landed_ok:= false
		if not inf3.is_empty():
			g.burnout = 12.0
			s.position = Vector3(0, 0, -8.0)
			g.position = Vector3(0, 0, 8.0)
			s.cd["throw"] = 0.0
			s._throw_target = inf3
			s._start("throw")
			var hp_b:= g.hp
			for i in 90:
				battle.test_input = {"move": Vector2.ZERO}
				battle.step(1.0 / 60.0)
			landed_ok = g.hp < hp_b - 200.0
		st_ok = blocked and landed_ok
		check.call("宿傩 throws a car: stopped by 无下限 (%s), lands in 术式熔断 (%s)" % [blocked, landed_ok], st_ok)
	else:
		check.call("an obstacle near 宿傩", false)
	ok = ok and st_ok
	await fresh.call(103)
	g = battle.gojo
	s = battle.sukuna
	g.position = Vector3.ZERO
	g.look_yaw = PI
	g.ce = 100.0
	s.position = Vector3(0, 0, -140)
	s.stunned = 99.0
	var ce_u:= g.recovered_ce
	var hp_u:= s.hp
	var d0: int = a.destroyed
	run.call({"move": Vector2.ZERO, "blue": true}, 1)
	run.call({"move": Vector2.ZERO}, 12)
	var blue_out: bool = battle.zones.any(func (z: Dictionary) -> bool: return z["kind"] == "blue")
	run.call({"move": Vector2.ZERO, "red": true}, 1)
	run.call({"move": Vector2.ZERO}, 24)
	var fused: bool = int(battle.stats.get("purple_unl", 0)) == 1 and not battle.zones.any(func (z: Dictionary) -> bool: return z["kind"] == "blue")
	var ce_used:= 100.0 - g.ce+g.recovered_ce-ce_u
	run.call({"move": Vector2.ZERO}, 430)
	var unl_dmg:= hp_u - s.hp
	var unl_ok: bool = blue_out and fused and absf(ce_used - 2.0) < 0.01 and unl_dmg >= 2400.0 * Battle.DMG_OUT * 0.99 and a.destroyed - d0 >= 2
	check.call("无限制「茈」 = 苍 on the field + 赫 into it: fused (%s), 咒力 spent %.0f (1 + 1), hits for %.0f, buildings erased +%d" % [fused, ce_used, unl_dmg, a.destroyed - d0], unl_ok)
	ok = ok and unl_ok
	var target:= -1
	for i in a.active_slots():
		if a._b_t[i] < 0.0 and a._b_xf[i].basis.get_scale().y > 10.0:
			target = i
			break
	var clip_ok:= target >= 0
	if target >= 0:
		var bx2: Transform3D = a._b_xf[target]
		a._debris(bx2 * Vector3(0.0, 1.3, 0.0), Vector3(0, -2, 0), 1.0)
		a._debris(bx2 * Vector3(0.8, 0.3, 0.0), Vector3(-8, 0, 0), 1.0)
		for i in 120:
			a.tick_destruction(1.0 / 60.0)
		for d: Dictionary in a._deb:
			if d["on"] or (d["p"] as Vector3).y > -10.0:
				var l: Vector3 = a._b_inv[target] * (d["p"] as Vector3)
				if absf(l.x) < 0.45 and absf(l.z) < 0.45 and l.y < 0.97 and l.y > 0.0:
					clip_ok = false
	var rub_in:= 0
	for page: int in a._props:
		for rec in (a._props[page]["rub"] as Array):
			if rec == null:
				continue
			var p: Vector3 = (rec[0] as Transform3D).origin
			for i in a.active_slots():
				var l2: Vector3 = a._b_inv[i] * p
				if absf(l2.x) < 0.5 and absf(l2.z) < 0.5:
					rub_in += 1
	check.call("debris lands on roofs / bounces off walls, never inside (%s); street rubble inside buildings: %d" % [clip_ok, rub_in], clip_ok and rub_in == 0)
	ok = ok and clip_ok and rub_in == 0
	battle.test_input = {}
	return ok
func _selftests_v9(check: Callable) -> bool:
	var ok:= true
	await start_battle(160, true)
	battle.set_process(false)
	battle.bot = null
	var roof: Dictionary = battle.cut.get("roof", {})
	var g: Gojo = battle.gojo
	var s: Sukuna = battle.sukuna
	var on_roof: bool = not roof.is_empty() and g.position.y > 25.0
	var roof_y:= g.position.y
	var d0:= Vector2(g.position.x - s.position.x, g.position.z - s.position.z).length()
	var hp0:= s.hp
	var hit_at:= -1.0
	var max_cam_y:= 0.0
	for i in 900:
		battle.test_input = {}
		battle.step(1.0 / 60.0)
		if battle.state != "intro":
			break
		if hit_at < 0.0 and battle.cut.has("sk_hit_t"):
			hit_at = float(battle.cut["sk_hit_t"])
	var dist_after:= Vector2(g.position.x - s.position.x, g.position.z - s.position.z).length()
	var intro_ok: bool = on_roof and d0 > 60.0 and hit_at > 0.0 and s.hp < hp0 and battle.state == "fight" and g.position.y < 1.0 and dist_after < 30.0
	check.call("opening: on a roof %.0f m up, %.0f m from 宿傩 (%s); the 200%%「茈」 lands at %.1f s (−%.0f); then he blinks down %.0f m from him and the fight starts (%s)" % [roof_y, d0, on_roof, hit_at, hp0 - s.hp, dist_after, battle.state], intro_ok)
	ok = ok and intro_ok
	await start_battle(161, true)
	battle.set_process(false)
	battle.bot = null
	s = battle.sukuna
	var hp1:= s.hp
	for i in 60:
		battle.test_input = {}
		battle.step(1.0 / 60.0)
	battle.test_input = {"atk": true}
	battle.step(1.0 / 60.0)
	battle.test_input = {}
	var skip_ok: bool = battle.state == "fight" and s.hp < hp1 and battle.gojo.position.y < 1.0
	check.call("a tap skips the opening: fight (%s), the 茈 still landed (%s)" % [battle.state, s.hp < hp1], skip_ok)
	ok = ok and skip_ok
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	s = battle.sukuna
	s.stunned = 99.0
	var rig: Rig = s.rig
	var sleeve: Dictionary = {}
	var sash: Dictionary = {}
	for d: Dictionary in rig.dangles:
		var nm: String = ((d["n"] as Node3D).get_child(0) as MeshInstance3D).mesh.resource_path
		if d["n"].get_parent() == rig.joints["el_r"]:
			sleeve = d
		elif d["n"].get_parent() == rig.joints["hips"] and sash.is_empty():
			sash = d
	rig.pose("punch_r", 30.0)
	for i in 90:
		rig.animate(1.0 / 60.0)
	var tip: Vector3 = (sleeve["n"] as Node3D).global_transform.basis.orthonormalized() * Vector3.DOWN if not sleeve.is_empty() else Vector3.ZERO
	var arm: Vector3 = (rig.joints["el_r"] as Node3D).global_transform.basis.orthonormalized() * Vector3.DOWN
	var hangs: bool = tip.dot(Vector3.DOWN) > 0.6 and absf(arm.dot(Vector3.DOWN)) < 0.5
	rig.pose(rig.base_pose, 30.0)
	for i in 60:
		rig.animate(1.0 / 60.0)
	var max_swing:= 0.0
	for i in 30:
		s.position += Vector3(0.0, 0.0, 0.5)
		rig.animate(1.0 / 60.0)
		if not sash.is_empty():
			max_swing = maxf(max_swing, (sash["rot"] as Vector2).length())
	var dangle_ok: bool = rig.dangles.size() >= 8 and hangs and max_swing > 0.1
	check.call("secondary motion: %d hanging panels on 宿傩; the sleeve of an arm held out hangs straight down (%s, %.2f); his sash swings %.0f° when he dashes" % [rig.dangles.size(), hangs, tip.dot(Vector3.DOWN), rad_to_deg(max_swing)], dangle_ok)
	ok = ok and dangle_ok
	var blinked:= false
	for i in 400:
		rig.animate(1.0 / 60.0)
		for lid: MeshInstance3D in rig.lids:
			if lid.visible and lid.scale.y > 0.9:
				blinked = true
	rig.pose("cleave", 40.0)
	for i in 12:
		rig.animate(1.0 / 60.0)
	var mouth_open: bool = rig.mouth_node != null and rig.mouth_node.visible and rig.mouth_node.scale.y > 0.5
	rig.pose("punch_r", 30.0)
	var fist: bool = (rig._hands["r"]["fist"] as MeshInstance3D).visible and not (rig._hands["r"]["open"] as MeshInstance3D).visible
	rig.pose("relaxed", 30.0)
	var open_again: bool = (rig._hands["r"]["open"] as MeshInstance3D).visible
	var face_ok: bool = blinked and mouth_open and fist and open_again
	check.call("faces and hands: blinks (%s), the mouth opens on the 捌 (%s), fists to punch (%s) and open again (%s)" % [blinked, mouth_open, fist, open_again], face_ok)
	ok = ok and face_ok
	var drops:= []
	for when in [1.0, 3.2, -1.0]:
		await start_battle(162, true)
		battle.set_process(false)
		battle.bot = null
		var sk: Sukuna = battle.sukuna
		var h0:= sk.hp
		for i in 900:
			battle.test_input = {}
			battle.step(1.0 / 60.0)
			var tt: float = battle.cut.get("t", 0.0)
			var landed_gone: bool = battle.cut.has("sk_hit_t") and not battle.projectiles.any(func (p: Dictionary) -> bool: return p.get("intro", false))
			if (when > 0.0 and tt >= when) or (when < 0.0 and landed_gone and float(battle.cut.get("blink_t", -1.0)) < 0.0):
				break
		battle.test_input = {"atk": true}
		battle.step(1.0 / 60.0)
		battle.test_input = {}
		for i in 120:
			battle.step(1.0 / 60.0)
		drops.append(snappedf(h0 - sk.hp, 0.1))
	var one: float = battle.sukuna.max_hp * 0.08 * Battle.DMG_OUT
	var skip_dmg_ok: bool = drops.size() == 3 and drops.all(func (x: float) -> bool: return absf(x - one) < 1.0)
	check.call("a skip before firing / in flight / after it landed costs 宿傩 one 200%%「茈」 each time: %s (one = %.1f)" % [str(drops), one], skip_dmg_ok)
	ok = ok and skip_dmg_ok
	await start_battle(163, true)
	battle.set_process(false)
	battle.bot = null
	for i in 900:
		battle.test_input = {}
		battle.step(1.0 / 60.0)
		if float(battle.cut.get("blink_t", -1.0)) >= 0.0:
			break
	battle.test_input = {"atk": true}
	battle.step(1.0 / 60.0)
	battle.test_input = {}
	var after_blink: bool = battle.state == "fight"
	await start_battle(164, true)
	battle.set_process(false)
	battle.bot = null
	battle.cut["roof"] = {}
	battle.gojo.position = Vector3(0, 0, 11)
	var low:= INF
	for tt2 in [0.05, 0.4, 0.75, 1.2]:
		battle.cut["t"] = tt2
		battle._camera(1.0 / 60.0)
		low = minf(low, battle.cam.global_position.y)
	var cam_ok: bool = after_blink and low > 0.9
	check.call("after the blink a tap starts the fight (%s); with no roof the opening camera stays %.1f m above the street" % [after_blink, low], cam_ok)
	ok = ok and cam_ok
	var gr: Rig = battle.gojo.rig
	for i in 150:
		gr.animate(1.0 / 30.0)
	var wob:= 0.0
	var prev:= []
	for d: Dictionary in gr.dangles:
		prev.append(d["rot"])
	for i in 30:
		gr.animate(1.0 / 30.0)
		for j in gr.dangles.size():
			wob = maxf(wob, ((gr.dangles[j]["rot"] as Vector2) - (prev[j] as Vector2)).length())
	var sr: Rig = battle.sukuna.rig
	sr.set_base("idle")
	sr.pose("hands_sign", 20.0)
	var sign_open: bool = (sr._hands["r"]["open"] as MeshInstance3D).visible and (sr._hands["l"]["open"] as MeshInstance3D).visible
	sr.pose("idle", 20.0)
	var stance_fists: bool = (sr._hands["r"]["fist"] as MeshInstance3D).visible
	var settle_ok: bool = rad_to_deg(wob) < 0.5 and sign_open and stance_fists
	check.call("at 30 FPS the hanging panels settle (still moving %.2f°); hand signs are open hands (%s), the fighting stance makes fists (%s)" % [rad_to_deg(wob), sign_open, stance_fists], settle_ok)
	ok = ok and settle_ok
	battle.test_input = {}
	return ok
func _selftests_v8_chant(check: Callable) -> bool:
	var ok:= true
	var fresh:= func (seed_value: int) -> void:
		await start_battle(seed_value, true)
		battle.set_process(false)
		while battle.state != "fight":
			battle.step(1.0 / 60.0)
		battle.bot = null
		battle.sukuna.stunned = 99.0
		battle.sukuna.position = Vector3(60, 0, 60)
	var run:= func (inp: Dictionary, n: int) -> void:
		for i in n:
			battle.test_input = inp
			battle.step(1.0 / 60.0)
	await fresh.call(150)
	var g: Gojo = battle.gojo
	var all_one:= true
	for k: String in Gojo.COST:
		all_one = all_one and is_equal_approx(float(Gojo.COST[k]), 1.0)
	g.look_yaw = PI
	g.ce = 100.0
	run.call({"move": Vector2.ZERO, "blue": true, "blue_held": true}, 1)
	run.call({"move": Vector2.ZERO, "blue_held": true}, 180)
	var held_max: bool = g.action == "blue_max"
	var ce_max:= g.ce
	run.call({"move": Vector2.ZERO}, 2)
	var cost_ok: bool = all_one and held_max and ce_max >= 98.99
	check.call("every technique costs 1 咒力 (%s); a max-output 苍 held 3 s leaves %.0f / 100" % [all_one, ce_max], cost_ok)
	ok = ok and cost_ok
	await fresh.call(151)
	g = battle.gojo
	g.look_yaw = PI
	run.call({"move": Vector2.ZERO, "blue": true}, 1)
	run.call({"move": Vector2.ZERO}, 6)
	var bz: Dictionary = {}
	for z: Dictionary in battle.zones:
		if z["kind"] == "blue":
			bz = z
	var blue_ok:= false
	if not bz.is_empty():
		var life0: float = bz["life"]
		battle._on_chant("blue", 2)
		blue_ok = is_equal_approx(float(bz.get("boost", 1.0)), 1.5) and is_equal_approx(float(bz["pow"]), 1.5) and float(bz["life"]) > life0 and not g.chant.has("blue")
	check.call("咏唱 with a 苍 on the field: that 苍 grows ×1.5 at once (%s), nothing saved for later (%s)" % [blue_ok, not g.chant.has("blue")], blue_ok)
	ok = ok and blue_ok
	battle.spawn_red(g)
	var rp: Dictionary = {}
	for p: Dictionary in battle.projectiles:
		if p["kind"] == "red":
			rp = p
	var red_ok:= false
	if not rp.is_empty():
		var r0: float = rp["r"]
		battle._on_chant("red", 2)
		var once:= float(rp["r"]) / r0
		battle._on_chant("red", 2)
		battle._on_chant("red", 2)
		var capped:= float(rp["r"]) / r0
		red_ok = is_equal_approx(once, 1.5) and is_equal_approx(capped, 2.25)
		check.call("咏唱 with a 赫 in flight: ×%.2f, three chants ×%.2f (cap 2.25)" % [once, capped], red_ok)
	else:
		check.call("a 赫 in flight", false)
	ok = ok and red_ok
	await fresh.call(152)
	g = battle.gojo
	battle.spawn_purple_unlimited_at(Vector3(0, 2, -10), Vector3.FORWARD)
	var up: Dictionary = battle.projectiles[battle.projectiles.size() - 1]
	var ur0: float = up["r"]
	battle._on_chant("purple", 1)
	var unl_grow:= float(up["r"]) / ur0
	battle._clear_transients()
	battle._on_chant("blue", 2)
	var queued: bool = g.chant.has("blue") and int(g.chant["blue"]["lv"]) == 2
	var up_ok: bool = is_equal_approx(unl_grow, 1.25) and queued
	check.call("咏唱 grows a rolling 无限制「茈」 ×%.2f; with nothing out the chant waits for the next cast (%s)" % [unl_grow, queued], up_ok)
	ok = ok and up_ok
	await fresh.call(153)
	g = battle.gojo
	g.position = Vector3.ZERO
	g.look_yaw = PI
	battle.spawn_purple_unlimited_at(g.eye() + Vector3(0, 0, -6.0), Vector3(0, 0, -1))
	var cp: Dictionary = battle.projectiles[battle.projectiles.size() - 1]
	battle._on_chant("purple", 2)
	battle._on_chant("purple", 2)
	var inside:= 0
	for i in 30:
		battle.test_input = {"move": Vector2(0, -1)}
		battle.step(1.0 / 60.0)
		for p: Dictionary in battle.projectiles:
			if p["kind"] == "purple":
				var vr: float = ((p["vis"] as Dictionary)["mi"] as MeshInstance3D).scale.x
				if battle.cam.global_position.distance_to(p["pos"]) <= vr:
					inside += 1
	battle._clear_transients()
	g.tech = 100.0
	run.call({"move": Vector2.ZERO, "purple": true}, 1)
	run.call({"move": Vector2.ZERO}, 46)
	for i in 4:
		battle.step(1.0 / 60.0)
		for p: Dictionary in battle.projectiles:
			if p["kind"] == "purple":
				var vr2: float = ((p["vis"] as Dictionary)["mi"] as MeshInstance3D).scale.x
				if battle.cam.global_position.distance_to(p["pos"]) <= vr2:
					inside += 1
	var cam_ok: bool = inside == 0 and is_equal_approx(float(cp["chant_boost"]), 2.25)
	check.call("the camera is never inside a 茈 (chanted ×%.2f, walking into it; a normal 茈 leaving his hands): frames inside %d" % [float(cp["chant_boost"]), inside], cam_ok)
	ok = ok and cam_ok
	await fresh.call(154)
	g = battle.gojo
	g.look_yaw = PI
	run.call({"move": Vector2.ZERO, "blue": true}, 1)
	run.call({"move": Vector2.ZERO}, 6)
	var bz2: Dictionary = {}
	for z: Dictionary in battle.zones:
		if z["kind"] == "blue":
			bz2 = z
	var steps_ok:= false
	if not bz2.is_empty():
		battle._on_chant("blue", 1)
		var s1:= float(bz2["chant_boost"])
		battle._on_chant("blue", 2)
		var s2:= float(bz2["chant_boost"])
		battle._on_chant("blue", 1)
		battle._on_chant("blue", 2)
		var s3:= float(bz2["chant_boost"])
		steps_ok = is_equal_approx(s1, 1.25) and is_equal_approx(s2, 1.5) and is_equal_approx(s3, 2.25)
		check.call("咏唱 builds up on a 苍 out there: ×%.2f → ×%.2f (complete) → ×%.2f (a second chant, capped)" % [s1, s2, s3], steps_ok)
	else:
		check.call("a 苍 out on the field", false)
	ok = ok and steps_ok
	await fresh.call(155)
	g = battle.gojo
	g.look_yaw = PI
	run.call({"move": Vector2.ZERO, "red": true, "red_held": true}, 1)
	run.call({"move": Vector2.ZERO, "red_held": true}, 90)
	battle._on_chant("red", 2)
	battle._on_chant("red", 2)
	run.call({"move": Vector2.ZERO}, 2)
	var rp2: Dictionary = {}
	for p: Dictionary in battle.projectiles:
		if p["kind"] == "red":
			rp2 = p
	var cap_ok:= false
	if not rp2.is_empty():
		var pw0:= float(rp2["pow"])
		battle._on_chant("red", 2)
		cap_ok = is_equal_approx(float(rp2["chant_boost"]), 2.25) and is_equal_approx(float(rp2["pow"]), pw0)
		check.call("a max-output 赫 chanted while held (×%.2f) gets no more in flight (pow %.2f → %.2f)" % [float(rp2["chant_boost"]), pw0, float(rp2["pow"])], cap_ok)
	else:
		check.call("a max-output 赫 in flight", false)
	ok = ok and cap_ok
	await fresh.call(156)
	g = battle.gojo
	g.ce = 50.0
	g.ce_delay = 9.0
	var ce0:= g.recovered_ce
	g.dom = 100.0
	run.call({"move": Vector2.ZERO, "domain": true}, 1)
	var dom_cost:= 50.0 - g.ce+g.recovered_ce-ce0
	battle._end_domain() if battle.domain != "" else null
	g.burnout = 6.0
	g.ce = 50.0
	g.ce_delay = 9.0
	ce0 = g.recovered_ce
	battle.rule_rng.seed = 7
	run.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
	run.call({"move": Vector2.ZERO, "atk_held": true, "heal_held": true}, 12)
	var rep_cost:= 50.0 - g.ce+g.recovered_ce-ce0
	var dc_ok: bool = is_equal_approx(dom_cost, 1.0) and is_equal_approx(rep_cost, 1.0)
	check.call("领域展开 costs %.0f 咒力, 破坏大脑 costs %.0f" % [dom_cost, rep_cost], dc_ok)
	ok = ok and dc_ok
	battle.test_input = {}
	return ok
func _selftests_v8_audit(check: Callable) -> bool:
	var ok:= true
	var fresh:= func (seed_value: int) -> void:
		await start_battle(seed_value, true)
		battle.set_process(false)
		while battle.state != "fight":
			battle.step(1.0 / 60.0)
		battle.bot = null
		battle.sukuna.stunned = 99.0
	var a: Arena = arena
	var in_box:= func (node: Node3D, f: Fighter) -> bool:
		var inv:= node.global_transform.affine_inverse()
		for hy: float in [0.15, f.height * 0.5, f.height - 0.1]:
			var l: Vector3 = inv * (f.position + Vector3(0, hy, 0))
			if absf(l.x) < 0.5 and absf(l.z) < 0.5 and l.y > 0.0 and l.y < 1.0:
				return true
		return false
	await fresh.call(140)
	var g: Gojo = battle.gojo
	var s: Sukuna = battle.sukuna
	var spot:= false
	for i in a.active_slots():
		if spot:
			break
		var sc: Vector3 = a._b_xf[i].basis.get_scale()
		if a._b_t[i] >= 0.0 or sc.y > 24.0:
			continue
		var xf: Transform3D = a._b_xf[i]
		for lp: Vector3 in [Vector3(0, 0, -0.5), Vector3(0, 0, 0.5), Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0)]:
			var n:= (xf.basis * lp).normalized()
			n = Vector3(n.x, 0, n.z).normalized()
			var w:= xf * lp
			var p:= Vector3(w.x, 0, w.z) + n * 5.0
			var pg:= p + n * 30.0
			if a.building_at(p, 1.0) >= 0 or a.building_at(pg, 1.0) >= 0:
				continue
			s.position = p
			g.position = pg
			spot = true
			break
	var ai_ok:= false
	var near_ok:= true
	if spot:
		s.stunned = 0.0
		s.hitstun = 0.0
		s.burnout = 0.0
		s.dom = 0.0
		for k: String in s.cd.keys():
			s.cd[k] = 0.0 if k == "throw" else 99.0
		for i in 900:
			battle.test_input = {"move": Vector2.ZERO}
			battle.step(1.0 / 60.0)
			g.position = s.position + (g.position - s.position).normalized() * 26.0
			for k: String in s.cd.keys():
				if k != "throw":
					s.cd[k] = 99.0
			if s.action == "throw" and str(s._throw_target.get("type", "")) == "building":
				var tb: int = s._throw_target["slot"]
				var c0: Vector3 = a._b_xf[tb].origin
				near_ok = Vector2(g.position.x - c0.x, g.position.z - c0.z).length() > 10.0
				ai_ok = true
				break
	check.call("宿傩's own AI heaves a whole building (%s), never one beside 五条悟 (%s)" % [ai_ok, near_ok], ai_ok and near_ok)
	ok = ok and ai_ok and near_ok
	await fresh.call(141)
	g = battle.gojo
	var bi:= -1
	for i in a.active_slots():
		if a._b_t[i] < 0.0 and a._b_xf[i].basis.get_scale().y > 15.0:
			bi = i
			break
	var low_ok:= false
	var min_low:= INF
	if bi >= 0:
		var c: Dictionary = battle._bld_carry_begin(a.lift_building(bi))
		c["c"] = g.position + Vector3(0, 30.0, -20.0)
		c["q"] = Quaternion(Vector3(1, 0.3, 0.2).normalized(), 1.1)
		battle._bld_launch(c, g.position + Vector3(0, 0, -45.0), 0, g, 0.0)
		for i in 240:
			battle.test_input = {"move": Vector2.ZERO}
			battle.step(1.0 / 60.0)
			var any:= false
			for t: Dictionary in battle._thrown:
				if t.get("bld", false):
					any = true
					min_low = minf(min_low, (t["c"] as Vector3).y - battle._bld_drop_below(t["q"], t["sc"]))
			if not any:
				break
		low_ok = min_low > -0.15 and battle._thrown.is_empty()
	check.call("a thrown building lands on its lowest corner (lowest point %.2f m), it never sinks into the street" % min_low, low_ok)
	ok = ok and low_ok
	await fresh.call(142)
	g = battle.gojo
	s = battle.sukuna
	var tb2: int = a.find_building_near(s.position, 200.0)
	var inf_ok:= false
	var overlaps:= 0
	var was_blocked:= false
	if tb2 >= 0:
		g.position = s.position + Vector3(0, 0, 26.0)
		s.stunned = 0.0
		s.hitstun = 0.0
		s._throw_target = {"type": "building", "slot": tb2, "key": a._b_key[tb2]}
		s.cd["throw"] = 0.0
		s._start("throw")
		var hp_g:= g.hp
		for i in 260:
			# Keep the next rush out of the throw collision test.
			if s.action == "":
				s.think_t = 10.0
			battle.test_input = {"move": Vector2.ZERO}
			battle.step(1.0 / 60.0)
			for t: Dictionary in battle._thrown:
				if t.get("bld", false):
					if int(t["team"]) == 2:
						was_blocked = true
					if in_box.call(t["node"], g):
						overlaps += 1
			for sk: Fighter in battle._enemy_carry.keys():
				var ec: Dictionary = battle._enemy_carry[sk]
				if ec.get("bld", false) and in_box.call(ec["node"], g):
					overlaps += 1
		inf_ok = was_blocked and overlaps == 0 and is_equal_approx(g.hp, hp_g)
	check.call("a building stopped by 无下限 falls aside: blocked (%s), frames inside 五条悟: %d" % [was_blocked, overlaps], inf_ok)
	ok = ok and inf_ok
	await fresh.call(143)
	g = battle.gojo
	var bi4:= -1
	for i in a.active_slots():
		if a._b_t[i] < 0.0:
			bi4 = i
			break
	var void_ok:= false
	if bi4 >= 0:
		battle._carry_bld = battle._bld_carry_begin(a.lift_building(bi4))
		g.carrying = battle._carry_bld["inf"]
		g.start_action("carry")
		var node4: Node3D = battle._carry_bld["node"]
		a.set_mode("void")
		battle.test_input = {"move": Vector2.ZERO, "atk_held": true}
		battle.step(1.0 / 60.0)
		var hidden: bool = not node4.visible and not battle._carry_bld.is_empty()
		a.set_mode("normal")
		battle.step(1.0 / 60.0)
		var shown: bool = node4.visible
		void_ok = hidden and shown
	check.call("无量空处 hides a carried building (%s) and it is back after (%s)" % [void_ok, void_ok], void_ok)
	ok = ok and void_ok
	var roof_ok:= false
	var rb:= -1
	for i in a.active_slots():
		if a._b_t[i] < 0.0 and a._b_xf[i].basis.get_scale().y > 8.0:
			rb = i
			break
	if rb >= 0:
		var top: Vector3 = a._b_xf[rb] * Vector3(0, 1, 0)
		g.position = top
		g.look_pitch = -1.3
		roof_ok = a.find_building(g.eye(), g.aim_dir(), Battle.BLD_REACH) != rb
	check.call("the building he stands on cannot be pulled out from under him (%s)" % roof_ok, roof_ok)
	ok = ok and roof_ok
	battle.test_input = {}
	return ok
func _selftests_v8(check: Callable) -> bool:
	var ok:= true
	var fresh:= func (seed_value: int) -> void:
		await start_battle(seed_value, true)
		battle.set_process(false)
		while battle.state != "fight":
			battle.step(1.0 / 60.0)
		battle.bot = null
		battle.sukuna.stunned = 99.0
	var run:= func (inp: Dictionary, n: int) -> void:
		for i in n:
			battle.test_input = inp
			battle.step(1.0 / 60.0)
	var a: Arena = arena
	var face_wall:= func (g: Gojo) -> int:
		for i in a.active_slots():
			if a._b_t[i] >= 0.0 or a._b_xf[i].basis.get_scale().y < 12.0:
				continue
			var xf: Transform3D = a._b_xf[i]
			for f in 4:
				var lp: Vector3 = [Vector3(0, 0, -0.5), Vector3(0, 0, 0.5), Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0)][f]
				var w:= xf * lp
				var n:= (xf.basis * lp).normalized()
				n = Vector3(n.x, 0, n.z).normalized()
				var p:= Vector3(w.x, 0, w.z) + n * 4.0
				if a.building_at(p, 1.0) >= 0:
					continue
				g.position = p
				g.look_yaw = atan2(- n.x, - n.z)
				g.look_pitch = 0.15
				if a.find_building(g.eye(), g.aim_dir(), Battle.BLD_REACH) == i and a.find_throwable(g.eye(), g.aim_dir(), 4.5).is_empty():
					return i
		return -1
	await fresh.call(130)
	var g: Gojo = battle.gojo
	var s: Sukuna = battle.sukuna
	var bi: int = face_wall.call(g)
	var lift_ok:= false
	var throw_ok:= false
	var key:= Vector2i.ZERO
	var jj:= 0
	if bi >= 0:
		key = a._b_key[bi]
		jj = bi % Arena.K_B
		var c0: Vector3 = a._b_c[bi]
		run.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
		run.call({"move": Vector2.ZERO, "atk_held": true}, 24)
		var lifted: bool = str(g.carrying.get("type", "")) == "building" and g.action == "carry"
		var gone: bool = a._b_t[bi] >= 99.0 and a.building_at(c0, 0.5) != bi
		run.call({"move": Vector2.ZERO, "atk_held": true}, 40)
		var up: bool = not battle._carry_bld.is_empty() and (battle._carry_bld["c"] as Vector3).y > g.eye().y + 3.0
		lift_ok = lifted and gone and up
		check.call("long-press facing a wall: the whole building is torn out (%s), gone from the street (%s), held overhead (%s)" % [lifted, gone, up], lift_ok)
		g.look_yaw += PI
		g.look_pitch = 0.0
		var fwd:= Vector3(sin(g.look_yaw), 0, cos(g.look_yaw))
		s.position = g.position + fwd * 30.0
		s.stunned = 99.0
		run.call({"move": Vector2.ZERO, "atk_held": true}, 20)
		var hp0:= s.hp
		var d0: int = a.destroyed
		run.call({"move": Vector2.ZERO}, 150)
		var dmg:= hp0 - maxf(s.hp, 0.0)
		var want:= Gojo.THROW_MULT * float(Gojo.MELEE[0]["dmg"]) * Battle.DMG_OUT * 1.5 * 0.99
		throw_ok = dmg >= minf(hp0, want) and battle._carry_bld.is_empty() and battle._thrown.is_empty()
		check.call("the building comes down on 宿傩 30 m away: %.0f damage (20 punches = %.0f), +%d more buildings wrecked" % [dmg, want / 0.99, a.destroyed - d0], throw_ok)
	else:
		check.call("a building to lift", false)
	ok = ok and lift_ok and throw_ok
	var pit_ok:= false
	if bi >= 0:
		a.update_stream(Vector3(2400, 0, 0), 999)
		var unloaded: bool = not a._chunks.has(key)
		a.update_stream(Vector3.ZERO, 999)
		var slot: int = int(a._chunks.get(key, -1)) * Arena.K_B + jj
		var still: bool = a._chunks.has(key) and a._b_t[slot] >= 99.0 and a.b_now[slot].origin.y < -100.0
		a.reset_destruction()
		var slot2: int = int(a._chunks.get(key, -1)) * Arena.K_B + jj
		var back: bool = a._chunks.has(key) and a._b_t[slot2] < 0.0
		pit_ok = unloaded and still and back
		check.call("a lifted building is still gone after its chunk unloads (%s) and reloads (%s); a new fight puts it back (%s)" % [unloaded, still, back], pit_ok)
	ok = ok and pit_ok
	await fresh.call(131)
	var b2:= -1
	for i in a.active_slots():
		if a._b_t[i] < 0.0:
			b2 = i
			break
	var sweep_ok:= false
	if b2 >= 0:
		var n: int = battle._bld_sweep_city(a._b_c[b2], Quaternion(Vector3.FORWARD, PI * 0.5), Vector3(12, 40, 12), Vector3(30, 0, 0))
		sweep_ok = n >= 1 and a._b_t[b2] >= 0.0
	check.call("a flying building that passes through another brings it down (%s)" % sweep_ok, sweep_ok)
	ok = ok and sweep_ok
	await fresh.call(132)
	g = battle.gojo
	s = battle.sukuna
	var sk_ok:= false
	var blocked:= false
	var landed:= false
	for attempt in 2:
		var tb: int = a.find_building_near(s.position, 200.0)
		if tb < 0:
			break
		g.position = s.position + Vector3(0, 0, 26.0)
		g.burnout = 0.0 if attempt == 0 else 12.0
		s.stunned = 0.0
		s.hitstun = 0.0
		s._throw_target = {"type": "building", "slot": tb, "key": a._b_key[tb]}
		s.cd["throw"] = 0.0
		s._start("throw")
		var hp_g:= g.hp
		for i in 200:
			# Keep the next rush out of the throw collision test.
			if s.action == "":
				s.think_t = 10.0
			battle.test_input = {"move": Vector2.ZERO}
			battle.step(1.0 / 60.0)
			if s.action == "" and battle._thrown.is_empty() and i > 90:
				break
		if attempt == 0:
			blocked = is_equal_approx(g.hp, hp_g) and int(battle.stats["results"].get("throw:blocked", 0)) >= 1
		else:
			landed = g.hp < hp_g - 200.0
	sk_ok = blocked and landed
	check.call("宿傩 throws a building: 无下限 stops it dead (%s); in 术式熔断 it lands (%s)" % [blocked, landed], sk_ok)
	ok = ok and sk_ok
	battle.test_input = {}
	return ok
func _selftests_v7_audit(check: Callable) -> bool:
	var ok:= true
	var fresh:= func (seed_value: int) -> void:
		await start_battle(seed_value, true)
		battle.set_process(false)
		while battle.state != "fight":
			battle.step(1.0 / 60.0)
		battle.bot = null
		battle.sukuna.stunned = 99.0
	var run:= func (inp: Dictionary, n: int) -> void:
		for i in n:
			battle.test_input = inp
			battle.step(1.0 / 60.0)
	var a: Arena = arena
	var face_prop:= func (g: Gojo) -> Dictionary:
		var inf:= a.find_throwable_near(Vector3.ZERO, 120.0)
		if inf.is_empty():
			return inf
		var oc: Vector3 = inf["centre"]
		g.position = Vector3(oc.x, 0, oc.z + 3.0)
		g.look_yaw = PI
		g.look_pitch = atan2(oc.y - g.eye().y, 3.0)
		return inf
	await fresh.call(110)
	var g: Gojo = battle.gojo
	var s: Sukuna = battle.sukuna
	var inf:= face_prop.call(g) as Dictionary
	run.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
	run.call({"move": Vector2.ZERO, "atk_held": true}, 24)
	var lifted: bool = g.action == "carry"
	battle._start_clash()
	run.call({"move": Vector2.ZERO, "atk_held": true, "domain_held": true}, 10)
	var clash_ok: bool = not inf.is_empty() and lifted and not g.carrying.is_empty() and battle._carry_vis != null and g.action == "carry" and battle.domain == "clash"
	check.call("a domain clash while lifting: he keeps control and still holds it (lifted %s, action %s)" % [lifted, g.action], clash_ok)
	battle._end_domain()
	g.burnout = 0.0
	ok = ok and clash_ok
	await fresh.call(111)
	g = battle.gojo
	s = battle.sukuna
	var near:= a.find_throwable_near(s.position, 150.0)
	var p2_ok:= false
	if not near.is_empty() and battle.enemy_pickup(s, near):
		battle._phase2()
		p2_ok = not battle._enemy_carry.has(s) and battle._thrown.size() == 1 and int(battle._thrown[0]["team"]) == 2
	check.call("宿傩 lifting when 魔虚罗 is summoned: the prop drops (%s)" % p2_ok, p2_ok)
	ok = ok and p2_ok
	await fresh.call(112)
	s = battle.sukuna
	s.phase = 2
	s.hp = s.max_hp * 0.4
	s.stunned = 0.0
	s.hitstun = 0.0
	s.cd["rct"] = 0.0
	s.start_action("rct")
	var hp_r:= s.hp
	run.call({"move": Vector2.ZERO}, 9)
	s.end_action()
	var rcd_ok: bool = s.hp > hp_r and s.cd["rct"] >= 4.8
	check.call("宿傩's 反转术式 cut short after the heal still costs its cooldown (%.1f s)" % s.cd["rct"], rcd_ok)
	ok = ok and rcd_ok
	await fresh.call(113)
	g = battle.gojo
	var inf4:= face_prop.call(g) as Dictionary
	var rr:= RandomNumberGenerator.new()
	var good_seed:= 0
	for sd in 200:
		rr.seed = sd
		if rr.randf() > 0.7:
			good_seed = sd
			break
	battle.rule_rng.seed = good_seed
	g.burnout = 6.0
	run.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
	run.call({"move": Vector2.ZERO, "atk_held": true, "heal_held": true}, 40)
	var rep_ok: bool = not inf4.is_empty() and g.alive and g.burnout <= 0.0 and g.action != "carry" and g.carrying.is_empty()
	check.call("破坏大脑 by the car: repaired (%s), nothing lifted (%s)" % [g.burnout <= 0.0, g.carrying.is_empty()], rep_ok)
	ok = ok and rep_ok
	await fresh.call(114)
	g = battle.gojo
	s = battle.sukuna
	g.position = Vector3.ZERO
	g.look_yaw = PI
	g.look_pitch = 0.0
	g.ce = 100.0
	s.position = Vector3(0, 0, -9.0)
	s.stunned = 99.0
	var hp_pb:= s.hp
	run.call({"move": Vector2.ZERO, "blue": true}, 1)
	run.call({"move": Vector2.ZERO}, 12)
	run.call({"move": Vector2.ZERO, "red": true}, 1)
	run.call({"move": Vector2.ZERO}, 14)
	var pb:= hp_pb - maxf(s.hp, 0.0)
	var pb_ok: bool = int(battle.stats.get("purple_unl", 0)) == 1 and pb >= minf(hp_pb, 2400.0 * Battle.DMG_OUT * 0.99)
	check.call("无限制「茈」 fused right beside 宿傩 (苍 on him, then 赫) hits for %.0f at once" % pb, pb_ok)
	ok = ok and pb_ok
	await fresh.call(115)
	battle.sukuna.phase = 2
	battle._spawn_mahoraga()
	var m: Mahoraga = battle.mahoraga
	for i in 3:
		m.register_hit("throw")
	var ad_ok: bool = m.adapt_lv.get("throw", 0) == 0
	for fr in 180:
		m._analyse(1.0 / 60.0)
	ad_ok = ad_ok and m.adapt_mult("throw") == 0.75
	check.call("投掷 needs analysis time", ad_ok)
	ok = ok and ad_ok
	battle.test_input = {}
	return ok
func _read_wav(path: String) -> Array:
	var b:= FileAccess.get_file_as_bytes(path)
	if b.size() < 44:
		return []
	var rate:= b.decode_u32(24)
	var i:= 12
	while i + 8 <= b.size():
		var id:= b.slice(i, i + 4).get_string_from_ascii()
		var n:= b.decode_u32(i + 4)
		if id == "data":
			var out:= PackedFloat32Array()
			out.resize(n / 2)
			for k in n / 2:
				out[k] = b.decode_s16(i + 8 + k * 2) / 32768.0
			return [out, rate]
		i += 8 + n + (n % 2)
	return []
func _selftests_voice(check: Callable) -> bool:
	var ok:= true
	if not Voice.available:
		check.call("voice engine available on this build", false)
		return false
	var voice_was:= Settings.voice_on
	Settings.voice_on = false
	Voice.stop()
	Voice.clear_progress()
	Voice.feed(PackedFloat32Array([0.0]), 16000)
	var loaded: bool = await Voice.wait_ready()
	check.call("voice engine loads on its worker thread (%s)" % Voice.engine_state(), loaded)
	ok = ok and loaded
	var expect:= {"blue_full": ["blue", 2], "red_full": ["red", 2], "purple_full": ["purple", 2],
		"domain_full": ["domain", 2], "red_partial": ["red", 1], "negative": ["", 0]}
	var got:= {}
	var on_level:= func (tech: String, lv: int) -> void:
		got[tech] = maxi(lv, int(got.get(tech, 0)))
	Voice.chant_level.connect(on_level)
	var lines:= []
	var all_ok:= true
	for clip: String in expect:
		Voice.clear_progress()
		got.clear()
		var w:= _read_wav("res://tests/voice/%s.wav" % clip)
		var fed: bool = not w.is_empty() and Voice.feed(w[0], w[1])
		for i in 120:
			await get_tree().process_frame
		var want: Array = expect[clip]
		var pass_clip: bool = fed and (got.is_empty() if want[0] == "" else int(got.get(want[0], 0)) >= int(want[1]))
		all_ok = all_ok and pass_clip
		lines.append("%s→%s" % [clip, str(got)])
	Voice.chant_level.disconnect(on_level)
	check.call("咏唱识别 on synthetic voices: " + "; ".join(lines), all_ok)
	ok = ok and all_ok
	await start_battle(50, true)
	battle.set_process(false)
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	battle.bot = null
	battle.test_input = {"move": Vector2.ZERO}
	var g: Gojo = battle.gojo
	var w2:= _read_wav("res://tests/voice/red_full.wav")
	Voice.clear_progress()
	Voice.feed(w2[0], w2[1])
	for i in 120:
		await get_tree().process_frame
		battle.step(1.0 / 60.0)
		if g.chant.has("red"):
			break
	var queued: bool = g.chant.has("red") and int(g.chant["red"]["lv"]) == 2
	g.ce = 100.0
	g.cd["red"] = 0.0
	g.end_action()
	battle.test_input = {"move": Vector2.ZERO, "red": true}
	battle.step(1.0 / 60.0)
	battle.test_input = {"move": Vector2.ZERO}
	var pw:= 0.0
	for i in 40:
		battle.step(1.0 / 60.0)
		for p: Dictionary in battle.projectiles:
			if p["kind"] == "red":
				pw = maxf(pw, float(p.get("pow", 1.0)))
	var g2_red:= 0.0
	g.cd["red"] = 0.0
	g.ce = 100.0
	g.end_action()
	g.hitstun = 0.0
	g.stunned = 0.0
	g.invuln = 5.0
	battle.sukuna.stunned = 5.0
	battle.test_input = {"move": Vector2.ZERO, "red": true}
	battle.step(1.0 / 60.0)
	battle.test_input = {"move": Vector2.ZERO}
	for i in 20:
		battle.step(1.0 / 60.0)
		for p: Dictionary in battle.projectiles:
			if p["kind"] == "red" and float(p["t"]) < 0.3:
				g2_red = maxf(g2_red, float(p.get("pow", 1.0)))
	pw = pw if is_equal_approx(g2_red, 1.0) else - pw
	var boosted: bool = not g.chant.has("red") and int(battle.stats.get("chants_used", 0)) == 1
	var only_next: bool = is_equal_approx(pw, 1.5) and g2_red > 0.0
	check.call("full chant → next 赫 ×1.5, the one after ×1 (queued=%s spent=%s power=%.2f)" % [queued, boosted, pw], queued and boosted and only_next)
	ok = ok and queued and boosted and only_next
	battle.test_input = {}
	Voice.stop()
	Settings.voice_on = voice_was
	return ok
func _selftests_controls(check: Callable) -> bool:
	var ok:= true
	var saved_layout: Dictionary = Settings.btn_layout.duplicate(true)
	var saved_fixed:= Settings.joy_fixed
	await start_battle(51, true)
	battle.set_process(false)
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	Settings.joy_fixed = true
	hud._layout()
	var c: Vector2 = hud._stick_center
	var touch:= InputEventScreenTouch.new()
	touch.index = 3
	touch.pressed = true
	touch.position = c + Vector2(hud._stick_r * 0.9, 0)
	hud._input(touch)
	var fixed_ok: bool = hud._stick_id == 3 and hud._stick_origin == c and hud._stick_vec.x > 0.5
	touch.pressed = false
	hud._input(touch)
	check.call("fixed joystick: origin stays at its place, push = move", fixed_ok)
	ok = ok and fixed_ok
	var done:= [false]
	hud.begin_layout_edit(func (): done[0] = true)
	var a0: Vector2 = hud._btn_centers["atk"]
	var t2:= InputEventScreenTouch.new()
	t2.index = 4
	t2.pressed = true
	t2.position = a0
	hud._input(t2)
	var d:= InputEventScreenDrag.new()
	d.index = 4
	d.position = a0 + Vector2(-120, -60)
	hud._input(d)
	t2.pressed = false
	t2.position = d.position
	hud._input(t2)
	hud._edit_resize(0.2)
	hud.end_layout_edit(true)
	hud._layout()
	var a1: Vector2 = hud._btn_centers["atk"]
	var vs:= get_viewport().get_visible_rect().size
	var want:= (a0 + Vector2(-120, -60)) / vs
	var saved: bool = Settings.btn_layout.has("atk") and Vector2(Settings.btn_layout["atk"][0], Settings.btn_layout["atk"][1]).distance_to(want) < 0.01 and float(Settings.btn_layout["atk"][2]) > 1.15
	var moved: bool = done[0] and saved and a1.distance_to(a0) > 40.0
	check.call("layout editor: 攻击 dragged %s → %s and enlarged, saved" % [str(a0.round()), str(a1.round())], moved)
	ok = ok and moved
	var apart:= true
	for size in [Settings.btn_size, 1.3]:
		Settings.btn_size = size
		hud._layout()
		var ks: Array = hud._btn_centers.keys()
		for i in ks.size():
			var ci: Vector2 = hud._btn_centers[ks[i]]
			var ri: float = hud._btn_r[ks[i]]
			apart = apart and ci.x - ri >= 0.0 and ci.y - ri >= 0.0 and ci.x + ri <= vs.x and ci.y + ri <= vs.y
			for j in range(i + 1, ks.size()):
				var rj: float = hud._btn_r[ks[j]]
				apart = apart and ci.distance_to(hud._btn_centers[ks[j]]) >= (ri + rj) * Hud.TOUCH_K - 0.5
	Settings.btn_size = 1.0
	check.call("buttons never share a touch area and stay on screen (also at 130%)", apart)
	ok = ok and apart
	Settings.btn_layout = saved_layout
	Settings.joy_fixed = saved_fixed
	Settings.save()
	hud._layout()
	return ok
func _zone_r(kind: String) -> float:
	for z: Dictionary in battle.zones:
		if z["kind"] == kind and float(z.get("life", 0.0)) > float(z.get("t", 0.0)):
			return float(z.get("r", 0.0))
	return -1.0
func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var shot:= func (name: String) -> void:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
		print("SHOT ", name, " dc=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " prim=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	show_title()
	for i in 20:
		await get_tree().process_frame
	await shot.call("00_title")
	_show_panel("help")
	await get_tree().process_frame
	await shot.call("01_help")
	_open_settings("title")
	for i in 3:
		await get_tree().process_frame
	await shot.call("01a_settings")
	_edit_layout("title")
	for i in 4:
		await get_tree().process_frame
	hud._edit_sel = "atk"
	hud.stick.queue_redraw()
	await get_tree().process_frame
	await shot.call("01b_layout_editor")
	hud.end_layout_edit(false)
	_show_panel("none")
	Settings.difficulty = 1
	await start_battle(42, true)
	battle.sukuna.max_hp *= 2.5
	battle.sukuna.hp = battle.sukuna.max_hp
	battle.set_process(false)
	var plan:= {
		0.5: "02_intro", 2.3: "02b_intro_chant", 3.3: "03_intro_purple", 8.5: "04_fight_start",
		12.0: "05_combat", 18.0: "06_combat", 24.0: "07_combat",
	}
	var t:= 0.0
	var forced:= {}
	var taken:= {}
	var dt:= 1.0 / 30.0
	var last_shot:= 0.0
	var hold:= {"key": "", "t": 0.0, "len": 0.0}
	var g: Gojo = battle.gojo
	var start_hold:= func (key: String, length: float) -> void:
		g.end_action()
		g.hitstun = 0.0
		g.stunned = 0.0
		g.ce = 100.0
		if g.cd.has(key):
			g.cd[key] = 0.0
		hold["key"] = key
		hold["t"] = 0.0
		hold["len"] = length
		g.invuln = length + 0.5
		battle.test_input = {"move": Vector2.ZERO, key: true, key + "_held": true}
	while t < 150.0 and battle.state != "end":
		battle.step(dt)
		t += dt
		await get_tree().process_frame
		if g.alive and g.hp < g.max_hp * 0.45 and not forced.has("end"):
			g.hp = g.max_hp * 0.85
		if hold["key"] != "":
			hold["t"] += dt
			var target: Vector3 = battle.sukuna.center()
			if hold["t"] >= hold["len"]:
				hold["key"] = ""
				battle.test_input = {}
			else:
				battle.test_input = {"move": Vector2.ZERO, hold["key"] + "_held": true, "look": battle.bot._look_at(g, target, dt)}
		if g.action == "domain" and g.action_t > 0.45 and not taken.has("sign"):
			taken["sign"] = true
			await shot.call("25_domain_hand_sign")
		if battle.vm.current_gesture() == "block" and battle.vm._gest_t > 0.15 and g.action == "" and not taken.has("blockpalm"):
			taken["blockpalm"] = true
			await shot.call("26_infinity_block_palm")
		if t > 31.0 and not forced.has("beckon") and battle.state == "fight" and g.action == "" and battle.domain == "":
			forced["beckon"] = true
			battle.vm.gesture("beckon")
		if battle.vm.current_gesture() == "beckon" and battle.vm._gest_t > 0.5 and not taken.has("beckon"):
			taken["beckon"] = true
			await shot.call("27_idle_beckon")
		if g.action == "heal" and g.action_t > 0.5 and not taken.has("heal"):
			taken["heal"] = true
			await shot.call("28_reverse_cursed_technique")
		if t > 17.0 and not forced.has("bld") and battle.state == "fight":
			forced["bld"] = true
			var a: Arena = arena
			var best:= -1
			var bd:= INF
			for i in a.active_slots():
				var o: Vector3 = a._b_xf[i].origin - g.position
				var d:= Vector2(o.x, o.z).length()
				if d > 25.0 and d < 60.0 and d < bd:
					bd = d
					best = i
			if best >= 0:
				a.damage_at(a._b_xf[best].origin + Vector3(0, 3, 0), 4.0, 99999.0)
				forced["bld_i"] = best
		if forced.has("bld_i") and not taken.has("bld"):
			var bi: int = forced["bld_i"]
			var o: Vector3 = arena._b_xf[bi].origin - g.position
			g.look_yaw = atan2(o.x, o.z)
			g.look_pitch = 0.12
			if arena._b_t[bi] > 1.9:
				taken["bld"] = true
				await shot.call("29_building_collapse")
		if t > 19.0 and not forced.has("bmax") and battle.state == "fight" and battle.domain == "" and g.burnout <= 0.0:
			forced["bmax"] = true
			start_hold.call("blue", 2.8)
		if hold["key"] == "blue" and hold["t"] > 2.3 and g.action == "blue_max" and not taken.has("bmax"):
			taken["bmax"] = true
			await shot.call("20_blue_max_output")
		if t > 49.0 and not forced.has("rmax") and battle.state == "fight" and battle.domain == "" and g.burnout <= 0.0:
			forced["rmax"] = true
			start_hold.call("red", 2.2)
		if hold["key"] == "red" and hold["t"] > 1.9 and g.action == "red_max" and not taken.has("rmax"):
			taken["rmax"] = true
			await shot.call("21_red_max_charge")
		if battle.projectiles.any(func (p): return p["kind"] == "red" and float(p.get("k", 0.0)) > 0.5 and p["t"] > 0.15) and not taken.has("rfire"):
			taken["rfire"] = true
			await shot.call("22_red_max_fire")
		if hold["key"] == "purple" and hold["t"] > Gojo.PURPLE_FULL + 0.05 and g.action == "purple" and not taken.has("p120c"):
			taken["p120c"] = true
			await shot.call("13a_purple120_charge")
		if t > 78.0 and not forced.has("burn") and battle.state == "fight" and battle.domain == "":
			forced["burn"] = true
			g.start_burnout()
			hud.subtitle("无下限停转：苍·赫·茈·瞬移·领域暂时不可用", 3.0, Color(1, 0.75, 0.6))
		if forced.has("burn") and g.burnout > 0.0 and g.burnout < Gojo.BURNOUT - 1.2 and not taken.has("burn"):
			taken["burn"] = true
			await shot.call("23_burnout")
			g.end_action()
			g.invuln = 3.0
			battle.test_input = {}
			battle.bot._repair_t = 0.0
		if g.repair_t >= 0.0 and not taken.has("repair"):
			taken["repair"] = true
			g.repair_streak = -3
			await shot.call("24_brain_repair")
		for k: float in plan:
			if t >= k and not taken.has(k):
				taken[k] = true
				await shot.call(plan[k])
		if t > 26.0 and not forced.has("void"):
			forced["void"] = true
			battle.gojo.dom = 100.0
		if battle.domain == "void" and battle.domain_t > 0.6 and not taken.has("void"):
			taken["void"] = true
			await shot.call("08_unlimited_void")
		if battle.domain == "void" and battle.domain_t > 2.4 and not taken.has("void2"):
			taken["void2"] = true
			await shot.call("08b_unlimited_void_late")
		if t > 34.0 and battle.domain == "" and not forced.has("shrine"):
			forced["shrine"] = true
			battle.sukuna.dom = 100.0
		if t > 40.0 and battle.domain == "" and battle.state == "fight" and not forced.has("clash"):
			forced["clash"] = true
			battle.sukuna.dom = 100.0
			battle.gojo.dom = 100.0
			battle.gojo.burnout = 0.0
			battle.sukuna.burnout = 0.0
		if battle.domain == "clash" and not taken.has("clash"):
			taken["clash"] = true
			await shot.call("09_domain_clash")
		if battle.domain == "shrine" and battle.domain_t > 0.8 and not taken.has("shrine"):
			taken["shrine"] = true
			await shot.call("10_malevolent_shrine")
		if t > 44.0 and not forced.has("p2") and battle.domain == "":
			forced["p2"] = true
			battle.sukuna.hp = battle.sukuna.max_hp * 0.6
		if battle.mahoraga and battle.mahoraga._rising <= 0.0 and not taken.has("summon"):
			taken["summon"] = true
			await shot.call("11_mahoraga_summon")
		if battle.mahoraga and battle.state == "fight" and t > 52.0 and not taken.has("mfight"):
			taken["mfight"] = true
			await shot.call("12_vs_mahoraga")
		if t > 60.0 and not forced.has("purple") and battle.state == "fight" and battle.domain == "" and g.burnout <= 0.0:
			forced["purple"] = true
			battle.gojo.tech = 100.0
			start_hold.call("purple", 2.5)
		if battle.state == "fight" and battle.projectiles.any(func (p): return p["kind"] == "purple" and p["t"] > 0.25) and not taken.has("purple"):
			taken["purple"] = true
			await shot.call("13_hollow_purple")
		if t > 66.0 and not forced.has("p3") and battle.domain == "":
			forced["p3"] = true
			battle.sukuna.hp = battle.sukuna.max_hp * 0.04
		if battle.sukuna.action == "world_instant" and battle.sukuna.action_t > 0.05 and not taken.has("winst"):
			taken["winst"] = true
			await shot.call("14b_world_slash_instant")
		if battle.sukuna.action == "world_instant" and battle.sukuna.action_t > 1.0 and not taken.has("wrec"):
			taken["wrec"] = true
			await shot.call("14c_world_slash_recovery")
		if battle.sukuna.action == "world" and battle.sukuna.action_t > 1.4 and not taken.has("world"):
			taken["world"] = true
			await shot.call("14_world_slash_telegraph")
		if battle.sukuna.action == "fuga" and battle.sukuna.action_t > 0.8 and not taken.has("fuga"):
			taken["fuga"] = true
			await shot.call("15_fuga")
		if battle.gojo.bf_count > 0 and not taken.has("bf") and battle._slowmo > 0.0:
			taken["bf"] = true
			await shot.call("16_black_flash")
		if t > 84.0 and t - last_shot > 8.0:
			last_shot = t
			await shot.call("17_late_%03d" % int(t))
		if t > 92.0 and not forced.has("end") and battle.state == "fight":
			forced["end"] = true
			battle.gojo.hp = battle.gojo.max_hp
			battle.gojo.invuln = 30.0
			battle.sukuna.hp = 1.0
			battle.sukuna.stunned = 5.0
	while battle.state == "end" and battle._end_t < 2.7:
		battle.step(dt)
		await get_tree().process_frame
	await shot.call("18_ending")
	for i in 4:
		await get_tree().process_frame
	await shot.call("19_result")
	get_tree().quit()
func _hand_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	Settings.difficulty = 0
	await start_battle(3, true)
	battle.set_process(false)
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	battle.bot = null
	battle.test_input = {"move": Vector2.ZERO}
	for i in 60:
		battle.step(1.0 / 60.0)
	battle._clear_transients()
	hud.visible = false
	var g: Gojo = battle.gojo
	battle.sukuna.position = g.position + Vector3(0, 0, -9)
	battle.sukuna.stunned = 999.0
	g.look_yaw = PI
	g.look_pitch = -0.05
	var plan:= [
		["01_relax", "", 0.0, {}], ["02_jab", "atk", 0.12, {"combo": 0}], ["03_hook", "atk", 0.14, {"combo": 2}],
		["04_palm_strike", "atk", 0.2, {"combo": 3}], ["05_blue_claw", "blue_max", 1.0, {}], ["06_red_point", "red_max", 1.0, {}],
		["07_purple_charge", "purple", 0.9, {}], ["08_purple_push", "purple", 1.4, {"fired": true}],
		["09_domain_sign", "domain", 0.5, {}], ["10_heal", "heal", 0.6, {}], ["11_brain_repair", "repair", 0.8, {"burnout": true}],
		["12_blink_swipe", "blink", 0.08, {}], ["13_block_palm", "", 0.0, {"gesture": "block"}],
		["14_beckon", "", 0.0, {"gesture": "beckon"}], ["15_peace", "", 0.0, {"gesture": "peace"}],
		["16_burnout_temple", "", 0.0, {"gesture": "temple", "burnout": true}], ["17_victory", "victory", 0.5, {"gesture": "victory"}],
	]
	for row: Array in plan:
		var opt: Dictionary = row[3]
		g.end_action()
		g.burnout = 12.0 if opt.get("burnout", false) else 0.0
		g.combo = int(opt.get("combo", 0))
		g.purple120 = false
		g.move_world = Vector3.ZERO
		g.hitstun = 0.0
		if row[1] != "":
			g.start_action(row[1])
			g.action_t = row[2]
			if opt.get("fired", false):
				g._action_flags["fired"] = 1.25
		if opt.has("gesture"):
			battle.vm.gesture(opt["gesture"], 30.0)
		for i in 40:
			if opt.has("gesture"):
				battle.vm._gest_t = 0.4
			battle._camera(1.0 / 60.0)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, row[0]])
		battle.vm._gest = ""
		print("HAND ", row[0])
	get_tree().quit()
func _on_finished_for_shots() -> void:
	var s: Dictionary = battle.stats
	s["rank"] = s.get("rank", "A")
	_on_finished(true, s)
func _bench(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	Settings.difficulty = 1
	await start_battle(7, true)
	battle.set_process(false)
	for i in 400:
		battle.step(1.0 / 30.0)
		if i % 20 == 0:
			await get_tree().process_frame
	var out:= {}
	for q in [0, 1, 2]:
		Settings.quality = q
		apply_quality()
		for i in 6:
			battle.step(1.0 / 60.0)
			await get_tree().process_frame
		var dc:= 0.0
		var prim:= 0.0
		var obj:= 0.0
		for i in 10:
			battle.step(1.0 / 60.0)
			await RenderingServer.frame_post_draw
			dc = maxf(dc, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			prim = maxf(prim, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			obj = maxf(obj, Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		get_viewport().get_texture().get_image().save_png(path.get_base_dir() + "/bench_q%d.png" % q)
		out[str(q)] = {"draw_calls": dc, "primitives": prim, "objects": obj, "render_scale": Settings.render_scale(), "shadows": sun.shadow_enabled, "glow": env.glow_enabled}
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f:= FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("cannot write %s" % path)
		get_tree().quit(1)
		return
	f.store_string(JSON.stringify(out, "  "))
	f.close()
	print("BENCH ", JSON.stringify(out))
	get_tree().quit()
func _selftests_v10(check: Callable) -> bool:
	var ok:= true
	var fresh:= func (seed_value: int) -> void:
		await start_battle(seed_value, true)
		battle.set_process(false)
		while battle.state != "fight":
			battle.step(1.0 / 60.0)
		battle.bot = null
		battle.sukuna.stunned = 99.0
		battle.gojo.max_hp = 1300.0
		battle.gojo.hp = 1300.0
	var run:= func (inp: Dictionary, n: int) -> void:
		for i in n:
			battle.test_input = inp
			battle.step(1.0 / 60.0)
	var a: Arena = arena
	var face_wall:= func (g: Gojo) -> int:
		for i in a.active_slots():
			if a._b_t[i] >= 0.0 or a._b_xf[i].basis.get_scale().y < 12.0:
				continue
			var xf: Transform3D = a._b_xf[i]
			for f in 4:
				var lp: Vector3 = [Vector3(0, 0, -0.5), Vector3(0, 0, 0.5), Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0)][f]
				var w:= xf * lp
				var n:= (xf.basis * lp).normalized()
				n = Vector3(n.x, 0, n.z).normalized()
				var p:= Vector3(w.x, 0, w.z) + n * 4.0
				if a.building_at(p, 1.0) >= 0:
					continue
				g.position = p
				g.look_yaw = atan2(- n.x, - n.z)
				g.look_pitch = 0.15
				if a.find_building(g.eye(), g.aim_dir(), Battle.BLD_REACH) == i and a.find_throwable(g.eye(), g.aim_dir(), 4.5).is_empty():
					return i
		return -1
	var lift:= func (g: Gojo) -> bool:
		if face_wall.call(g) < 0:
			return false
		run.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
		run.call({"move": Vector2.ZERO, "atk_held": true}, 60)
		return not battle._carry_bld.is_empty()
	await fresh.call(200)
	var g: Gojo = battle.gojo
	var s: Sukuna = battle.sukuna
	var dp: Array = Battle.DIS_P
	var sp: Array = Sukuna.DIS
	var mono:= true
	for v in range(1, 4):
		mono = mono and float(dp[v][2]) > float(dp[v - 1][2]) and float(sp[v][1]) > float(sp[v - 1][1]) and float(sp[v][0]) > float(sp[v - 1][0])
	var cast:= []
	for v in range(1, 5):
		s.end_action()
		s.stunned = 0.0
		s.hitstun = 0.0
		g.position = s.position + s.forward() * 20.0
		for k in ["dismantle", "dis2", "dis3", "dis4"]:
			s.cd[k] = 0.0
		s.dis_ver = v
		s._start("dismantle")
		var got:= -1.0
		var t:= 0.0
		for i in 90:
			run.call({"move": Vector2.ZERO}, 1)
			t += 1.0 / 60.0
			for p: Dictionary in battle.projectiles:
				if p["kind"] == "dismantle" and int(p.get("ver", 0)) == v and got < 0.0:
					got = float(p["dmg"])
			if got >= 0.0:
				break
		cast.append("%d:%.0f@%.2fs" % [v, got, t])
		mono = mono and got == float(dp[v - 1][2]) and absf(t - float(sp[v - 1][0])) < 0.06
		battle.projectiles.clear()
	s.stunned = 99.0
	check.call("four 解 — damage / cooldown / wind-up rise with each: cast %s, cooldowns %s" % [str(cast), str(sp.map(func (x: Array) -> float: return x[1]))], mono)
	ok = ok and mono
	await fresh.call(201)
	g = battle.gojo
	s = battle.sukuna
	var lifted: bool = lift.call(g)
	var cut_ok:= false
	if lifted:
		var c: Vector3 = battle._carry_bld["c"]
		var away:= Vector3(g.position.x - c.x, 0, g.position.z - c.z).normalized().rotated(Vector3.UP, 1.2)
		s.position = Vector3(c.x, 0, c.z) + away * 30.0
		var from:= s.rig.hand_r.global_position
		battle.spawn_dismantle(s, 1, (c - from).normalized())
		run.call({"move": Vector2.ZERO, "atk_held": true}, 50)
		cut_ok = battle._carry_bld.is_empty() and g.carrying.is_empty() and int(battle.stats.get("carried_cut", 0)) == 1 and g.action != "carry"
	check.call("the plain 解 cuts the building he carries to pieces (lifted %s, cut %s)" % [lifted, cut_ok], cut_ok)
	ok = ok and cut_ok
	await fresh.call(202)
	g = battle.gojo
	s = battle.sukuna
	var bi:= -1
	for i in a.active_slots():
		if a._b_t[i] < 0.0 and a._b_c[i].distance_to(s.position) < 120.0 and a._b_c[i].distance_to(s.position) > 25.0:
			bi = i
			break
	var b_cut:= false
	if bi >= 0:
		var aim: Vector3 = a._b_xf[bi] * Vector3(0, 0.1, 0)
		var from2:= s.rig.hand_r.global_position
		battle.spawn_dismantle(s, 2, (aim - from2).normalized())
		run.call({"move": Vector2.ZERO}, 90)
		b_cut = a._b_t[bi] >= 0.0
	check.call("解 cuts the building in its way (slot %d down: %s)" % [bi, b_cut], b_cut)
	ok = ok and b_cut
	await fresh.call(203)
	g = battle.gojo
	s = battle.sukuna
	var place:= func () -> void:
		g.position = s.position + s.forward() * 1.8
		g.vel = Vector3.ZERO
		g.invuln = 0.0
	var res:= []
	place.call()
	var h0:= g.hp
	battle.sukuna_cleave(s)
	res.append(h0 - g.hp)
	g.burnout = 5.0
	place.call()
	h0 = g.hp
	battle.sukuna_cleave(s)
	res.append(h0 - g.hp)
	g.burnout = 0.0
	g.hp = g.max_hp
	battle._start_shrine(s, 1.0)
	place.call()
	h0 = g.hp
	battle.sukuna_cleave(s)
	res.append(h0 - g.hp)
	g.hp = g.max_hp
	g.sd = 100.0
	place.call()
	h0 = g.hp
	battle.sukuna_cleave(s)
	res.append(h0 - g.hp)
	g.sd = 0.0
	battle._end_domain()
	var q:= g.max_hp * 0.25
	var cl_ok: bool = res[0] == 0.0 and absf(res[1] - q) < 1.0 and absf(res[2] - q) < 1.0 and res[3] == 0.0
	check.call("捌: blocked by 无下限 (−%.0f); in 术式熔断 −%.0f; in the shrine −%.0f (= 25%% of %.0f); with 简易领域 −%.0f" % [res[0], res[1], res[2], g.max_hp, res[3]], cl_ok)
	ok = ok and cl_ok
	await fresh.call(204)
	g = battle.gojo
	s = battle.sukuna
	g.position = s.position + s.forward() * 15.0
	g.invuln = 0.0
	battle.world_slash(s, s.forward(), false)
	var ws_ok: bool = not g.alive or g.hp <= 0.0
	check.call("世界斩 kills from full health (alive %s, hp %.0f)" % [g.alive, g.hp], ws_ok)
	ok = ok and ws_ok
	await fresh.call(205)
	g = battle.gojo
	s = battle.sukuna
	g.max_hp = 99999.0
	g.hp = 99999.0
	var hit:= func (dist: float) -> void:
		s.position = g.position - Vector3(0, 0, dist)
		g.invuln = 0.0
		battle._hit_player(s, {"dmg": 5.0, "kind": "melee", "knock": 0.0, "stun": 0.0}, Vector3(0, 0, 1))
	var br:= {}
	g.tech = 100.0
	var pu0: int = battle.stats["purple"]
	run.call({"move": Vector2.ZERO, "purple": true, "purple_held": true}, 1)
	run.call({"move": Vector2.ZERO, "purple_held": true}, 20)
	hit.call(3.0)
	run.call({"move": Vector2.ZERO}, 90)
	br["purple"] = g.action != "purple" and battle.stats["purple"] == pu0
	g.dom = 100.0
	run.call({"move": Vector2.ZERO, "domain": true}, 1)
	run.call({"move": Vector2.ZERO}, 10)
	hit.call(3.0)
	run.call({"move": Vector2.ZERO}, 40)
	br["domain"] = battle.domain == "" and g.action != "domain"
	g.cd["blue"] = 0.0
	run.call({"move": Vector2.ZERO, "blue": true, "blue_held": true}, 1)
	run.call({"move": Vector2.ZERO, "blue_held": true}, 30)
	var was_max: bool = g.action == "blue_max"
	hit.call(3.0)
	br["max"] = was_max and g.action != "blue_max"
	run.call({"move": Vector2.ZERO}, 10)
	g.cd["blue"] = 0.0
	run.call({"move": Vector2.ZERO, "blue": true, "blue_held": true}, 1)
	run.call({"move": Vector2.ZERO, "blue_held": true}, 5)
	hit.call(3.0)
	br["tap_kept"] = g.action == "blue"
	run.call({"move": Vector2.ZERO}, 60)
	g.tech = 100.0
	pu0 = battle.stats["purple"]
	run.call({"move": Vector2.ZERO, "purple": true, "purple_held": true}, 1)
	run.call({"move": Vector2.ZERO, "purple_held": true}, 20)
	hit.call(10.0)
	run.call({"move": Vector2.ZERO}, 90)
	br["far_kept"] = battle.stats["purple"] == pu0 + 1
	var br_ok: bool = br.values().all(func (x: bool) -> bool: return x)
	check.call("close hits break hand signs: %s" % str(br), br_ok)
	ok = ok and br_ok
	await fresh.call(206)
	g = battle.gojo
	s = battle.sukuna
	g.dom = 100.0
	g.arm_hp = {"l": 0.0, "r": 0.0}
	var no_sign: bool = not g.ready_for("domain")
	g.hp = g.max_hp * 0.5
	g.cd["heal"] = 0.0
	run.call({"move": Vector2.ZERO, "heal": true}, 1)
	run.call({"move": Vector2.ZERO}, 12)
	var mended: bool = g.ready_for("domain") and g.arm_hp["l"] == Gojo.ARM_MAX
	s.arm_hp = {"l": 0.0, "r": Sukuna.ARM_MAX}
	var pw1: float = battle.sukuna_domain_power()
	battle.enemy_domain_cast(s)
	var one_hand: bool = battle.domain == "shrine" and float(battle.shrine["power"]) < 1.0 and float(battle.shrine["rmax"]) == 100.0
	battle._end_domain()
	s.burnout = 0.0
	s.arm_hp = {"l": 0.0, "r": 0.0}
	battle.enemy_domain_cast(s)
	var none: bool = battle.domain == ""
	s.arm_hp = {"l": Sukuna.ARM_MAX, "r": Sukuna.ARM_MAX}
	s.rig.snap()
	var hand:= s.rig.hand_r.global_position
	g.position = s.position + s.forward() * 1.6
	var to_h:= hand - g.eye()
	g.look_yaw = atan2(to_h.x, to_h.z)
	g.look_pitch = atan2(to_h.y, Vector2(to_h.x, to_h.z).length())
	var on_hand: String = battle._arm_under_aim(g, s)
	var hp_s:= s.hp
	var arm0: float = s.arm_hp["r"]
	battle.player_melee(g, Gojo.MELEE[0], false)
	var body_hit:= hp_s - s.hp
	var punched: bool = on_hand == "r" and s.arm_hp["r"] < arm0
	var to_c:= s.center() - g.eye()
	g.look_yaw = atan2(to_c.x, to_c.z)
	g.look_pitch = atan2(to_c.y, Vector2(to_c.x, to_c.z).length())
	var on_body: String = battle._arm_under_aim(g, s)
	var hp_s2:= s.hp
	battle.player_melee(g, Gojo.MELEE[0], false)
	var body_hit2:= hp_s2 - s.hp
	var arm_ok: bool = no_sign and mended and absf(pw1 - 0.6) < 0.01 and one_hand and none and punched and on_body == "" and body_hit > 0.0 and body_hit < body_hit2 * 0.75
	check.call("hands: 五条悟 both hands hurt → no 领域 (%s), 反转 mends (%s); 宿傩 one hand → one-handed domain ×%.1f ≤100 m (%s), none → no domain (%s); a punch on his hand %s (body −%.0f vs −%.0f)" % [no_sign, mended, pw1, one_hand, none, on_hand, body_hit, body_hit2], arm_ok)
	ok = ok and arm_ok
	s.arm_hp = {"l": 0.0, "r": 0.0}
	s.stunned = 0.0
	s.hitstun = 0.0
	s.cd["rct"] = 0.0
	s.end_action()
	s._start("rct")
	run.call({"move": Vector2.ZERO}, 10)
	var s_mend: bool = s.arm_hp["l"] == Sukuna.ARM_MAX and s.arm_hp["r"] == Sukuna.ARM_MAX
	check.call("宿傩's 反转术式 mends his hands too (%s)" % s_mend, s_mend)
	ok = ok and s_mend
	await fresh.call(207)
	g = battle.gojo
	s = battle.sukuna
	g.max_hp = 99999.0
	var clash_len:= func (inp: Dictionary) -> Array:
		g.hp = 99999.0
		g.burnout = 0.0
		g.dom = 100.0
		g.position = s.position + s.forward() * 15.0
		battle._start_shrine(s, 1.0)
		run.call({"move": Vector2.ZERO, "domain": true, "domain_held": true}, 1)
		var t:= 0.0
		var started:= false
		var p0:= g.position
		for i in 900:
			var inp2:= inp.duplicate()
			if i < 40:
				inp2["move"] = Vector2(1, 0)
			run.call(inp2, 1)
			if battle.domain == "clash":
				started = true
				t += 1.0 / 60.0
			elif started:
				break
		var moved:= g.position.distance_to(p0)
		var after:= battle.domain
		var burnt:= g.burnout > 0.0
		battle._end_domain()
		return [t, moved, after, burnt, started]
	var r_let: Array = clash_len.call({})
	var r_hold: Array = clash_len.call({"domain_held": true})
	var r_ball: Array = clash_len.call({"domain_held": true, "atk_held": true})
	var cl2_ok: bool = r_let[4] and r_hold[4] and r_ball[4] and float(r_let[0]) < 0.7 and float(r_hold[0]) > 1.5 and float(r_hold[0]) < 4.0 and float(r_ball[0]) > float(r_hold[0]) * 2.0 and float(r_hold[1]) > 2.0 and r_hold[2] == "shrine" and r_hold[3] and r_ball[2] == "shrine"
	check.call("clash: let go %.2f s, 领域 held %.2f s, 领域+攻击 (a ball) %.2f s — always lost, then the shrine (%s) and 术式熔断 (%s); he walked %.1f m during it" % [r_let[0], r_hold[0], r_ball[0], r_hold[2], r_hold[3], r_hold[1]], cl2_ok)
	ok = ok and cl2_ok
	await fresh.call(208)
	g = battle.gojo
	s = battle.sukuna
	g.max_hp = 99999.0
	g.hp = 99999.0
	g.position = s.position + s.forward() * 20.0
	battle._start_shrine(s, 1.0)
	var r0: float = battle.shrine["R"]
	g.position = s.position + s.forward() * 150.0
	var hp_far:= g.hp
	run.call({"move": Vector2.ZERO}, 2)
	var escaped: bool = int(battle.stats.get("shrine_escaped", 0)) == 1
	run.call({"move": Vector2.ZERO}, 200)
	var caught: bool = battle.in_shrine(g.position) and float(battle.shrine["R"]) <= 200.0
	g.position = s.position + s.forward() * 260.0
	var hp_out:= g.hp
	run.call({"move": Vector2.ZERO}, 150)
	var r_max: float = battle.shrine.get("R", 0.0)
	var out_safe: bool = g.hp == hp_out and not battle.in_shrine(g.position)
	battle._end_domain()
	battle._start_shrine(s, 0.6)
	var one_max: float = battle.shrine["rmax"]
	battle._end_domain()
	var esc_ok: bool = escaped and caught and absf(r_max - 200.0) < 0.01 and out_safe and one_max == 100.0 and hp_far >= 0.0
	check.call("open domain: starts at %.0f m; at 150 m he is out (%s), it widens to catch him (%s); at 260 m it stops at %.0f m and nothing lands (%s); one-handed ≤ %.0f m" % [r0, escaped, caught, r_max, out_safe, one_max], esc_ok)
	ok = ok and esc_ok
	await fresh.call(209)
	g = battle.gojo
	s = battle.sukuna
	g.max_hp = 99999.0
	g.hp = 99999.0
	g.position = s.position + s.forward() * 10.0
	var ce0:= g.ce
	run.call({"move": Vector2.ZERO, "sdomain": true}, 1)
	var on: bool = g.sd == 100.0 and absf(ce0 - g.ce - Gojo.COST["sdomain"]) < 0.5
	battle._start_shrine(s, 1.0)
	var h1:= g.hp
	run.call({"move": Vector2.ZERO}, 60)
	var held_off: bool = g.hp == h1 and g.sd < 100.0 and g.sd > 0.0 and int(battle.stats.get("sure_hit_negated", 0)) > 0
	run.call({"move": Vector2.ZERO, "sdomain": true}, 1)
	var h2:= g.hp
	run.call({"move": Vector2.ZERO}, 60)
	var lands: bool = g.sd == 0.0 and g.hp < h2
	battle._end_domain()
	var sd_ok: bool = on and held_off and lands
	check.call("简易领域: on (%s), the sure-hit negated for 1 s (%s, %.0f left), off → it lands (%s)" % [on, held_off, g.sd, lands], sd_ok)
	ok = ok and sd_ok
	await fresh.call(210)
	g = battle.gojo
	s = battle.sukuna
	s.stunned = 0.0
	g.position = s.position - s.forward() * 12.0
	battle.on_repair_begin(g)
	var unseen: bool = not s.knows_repair
	g.position = s.position + s.forward() * 12.0
	battle.on_repair_begin(g)
	var seen: bool = s.knows_repair
	s.end_action()
	s.start_burnout(10.0)
	g.position = s.position + s.forward() * 12.0
	var fixed:= false
	for i in 300:
		run.call({"move": Vector2.ZERO}, 1)
		if s.repair_count > 0:
			fixed = s.burnout <= 0.0
			break
	var rp_ok: bool = unseen and seen and fixed and s.dom >= 40.0
	check.call("宿傩 observes and repairs burnout, domain gauge available", rp_ok)
	ok = ok and rp_ok
	await fresh.call(211)
	g = battle.gojo
	var ri:= -1
	for i in a.active_slots():
		if a._b_t[i] < 0.0 and a._b_xf[i].basis.get_scale().y > 25.0:
			ri = i
			break
	var heap_ok:= false
	var dust_ok:= false
	var weak_ok:= false
	var reload_ok:= false
	var pit_ok:= false
	var heap:= 0.0
	if ri >= 0:
		var key: Vector2i = a._b_key[ri]
		var j:= ri % Arena.K_B
		var o: Vector3 = a._b_xf[ri].origin
		a.collapse(ri, Vector3.RIGHT)
		for i in 200:
			a.tick_destruction(1.0 / 60.0)
		heap = a.heap_height(ri, Vector3(o.x, 0, o.z), 0.4)
		var pp:= a.push_out(Vector3(o.x, 0, o.z), 0.4, 0.0)
		heap_ok = heap > 2.0 and pp.y > 2.0 and a.landed
		a.damage_at(Vector3(o.x, 1.0, o.z), 3.0, 120.0)
		weak_ok = a._b_t[ri] < Arena.DUST
		a.damage_at(Vector3(o.x, 1.0, o.z), 3.0, 600.0)
		dust_ok = a._b_t[ri] == Arena.DUST and a.heap_height(ri, Vector3(o.x, 0, o.z), 0.4) < 0.0 and a.push_out(Vector3(o.x, 0, o.z), 0.4, 0.0).y == 0.0
		a._unload(key)
		a._load(key)
		for k2 in a.active_slots():
			if a._b_key[k2] == key and k2 % Arena.K_B == j:
				reload_ok = a._b_t[k2] == Arena.DUST
		for k3 in a.active_slots():
			if a._b_t[k3] < 0.0 and k3 != ri:
				var inf:= a.lift_building(k3)
				if not inf.is_empty():
					var o3: Vector3 = a._b_xf[k3].origin
					var hp3:= a.heap_height(k3, Vector3(o3.x, 0, o3.z), 0.4)
					pit_ok = hp3 > 0.4 and hp3 < 1.0
					break
	var ruin_ok: bool = heap_ok and weak_ok and dust_ok and reload_ok and pit_ok
	check.call("ruins: a heap %.1f m high you stand on (%s); a weak hit leaves it (%s), ≥400 grinds it to dust (%s), still dust after a reload (%s); a lifted building's pit is a low heap (%s)" % [heap, heap_ok, weak_ok, dust_ok, reload_ok, pit_ok], ruin_ok)
	ok = ok and ruin_ok
	var m_car:= Battle.throw_mult({"type": "car"})
	var m_rub:= Battle.throw_mult({"type": "rub", "size": 0.9})
	var m_small:= Battle.throw_mult({"type": "building", "xf": Transform3D(Basis.from_scale(Vector3(8, 12, 8)), Vector3.ZERO)})
	var m_big:= Battle.throw_mult({"type": "building", "xf": Transform3D(Basis.from_scale(Vector3(22, 70, 20)), Vector3.ZERO)})
	await fresh.call(212)
	g = battle.gojo
	var thrown_dmg:= -1.0
	var want:= -1.0
	if lift.call(g):
		want = Gojo.THROW_MULT * float(Gojo.MELEE[0]["dmg"]) * Battle.throw_mult(battle._carry_bld["inf"])
		run.call({"move": Vector2.ZERO}, 1)
		if battle._thrown.size() > 0:
			thrown_dmg = float(battle._thrown[-1]["dmg"])
	var size_ok: bool = m_car == 1.0 and m_rub < 1.0 and m_small > 2.0 and m_big > m_small and m_big <= 8.0 and want > 0.0 and absf(thrown_dmg - want) < 0.01
	check.call("throws hit by size: slab ×%.2f, car ×%.0f, small building ×%.1f, tower ×%.1f; a thrown building does %.0f (expected %.0f)" % [m_rub, m_car, m_small, m_big, thrown_dmg, want], size_ok)
	ok = ok and size_ok
	await fresh.call(213)
	g = battle.gojo
	s = battle.sukuna
	var gb:= -1
	for i in a.active_slots():
		if a._b_t[i] < 0.0:
			gb = i
			break
	var diced:= false
	if gb >= 0:
		var gc: Vector3 = a._b_xf[gb].origin
		battle.grid_slash(s, gc + Vector3(0, 1, 0))
		diced = a._b_t[gb] == Arena.DUST
	var grid_carry:= false
	if lift.call(g):
		battle.grid_slash(s, battle.grid_target(s))
		grid_carry = battle._carry_bld.is_empty() and int(battle.stats.get("carried_cut", 0)) >= 1
	var grid_ok: bool = diced and grid_carry
	check.call("grid of 解: a building in it is diced to nothing (%s); the one he carries is cut up (%s)" % [diced, grid_carry], grid_ok)
	ok = ok and grid_ok
	await fresh.call(214)
	g = battle.gojo
	battle.spawn_blue(g)
	var z: Dictionary = battle.zones[-1]
	var life0: float = z["life"]
	run.call({"move": Vector2.ZERO}, 120)
	var alive2: bool = z in battle.zones
	var left0: float = float(z["life"]) - float(z["t"])
	battle.chant_on_field("blue", 2)
	var left1: float = float(z["life"]) - float(z["t"])
	g.cd["blue"] = 0.0
	run.call({"move": Vector2.ZERO, "blue": true, "blue_held": true}, 1)
	run.call({"move": Vector2.ZERO, "blue_held": true}, 40)
	run.call({"move": Vector2.ZERO}, 1)
	var hang:= -1.0
	for zz: Dictionary in battle.zones:
		if zz["kind"] == "blue_max" and not zz["held"]:
			hang = float(zz["life"]) - float(zz["t"])
	var blue_ok: bool = life0 == 3.2 and alive2 and left1 > left0 * 1.3 and hang > 2.3
	check.call("苍 lasts %.1f s (still there at 2 s: %s); a chant stretches the %.2f s left to %.2f s; a released 最大输出 hangs %.2f s" % [life0, alive2, left0, left1, hang], blue_ok)
	ok = ok and blue_ok
	return ok
func _v10_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var a: Arena = arena
	var snap:= func (name: String) -> void:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
		print("V10SHOT ", name)
	var fresh:= func (seed_value: int) -> void:
		await start_battle(seed_value, true)
		battle.set_process(false)
		while battle.state != "fight":
			battle.step(1.0 / 60.0)
			await get_tree().process_frame
		battle.bot = null
		battle.sukuna.stunned = 99.0
		battle.gojo.invuln = 99.0
		hud.visible = true
		for i in 30:
			battle.test_input = {"move": Vector2.ZERO}
			battle.step(1.0 / 60.0)
	var run:= func (inp: Dictionary, n: int) -> void:
		for i in n:
			battle.test_input = inp
			battle.step(1.0 / 60.0)
			if i % 4 == 0:
				await get_tree().process_frame
	var third:= func (from: Vector3, at: Vector3, fov:= 55.0) -> void:
		cam.fov = fov
		cam.global_position = from
		cam.look_at(at, Vector3.UP)
		battle.vm.visible = false
		battle.gojo.rig.visible = true
		hud.visible = false
	var first:= func () -> void:
		battle.vm.visible = true
		battle.gojo.rig.visible = false
		hud.visible = true
	for v in range(1, 5):
		await fresh.call(300 + v)
		var g: Gojo = battle.gojo
		var s: Sukuna = battle.sukuna
		g.position = s.position + s.forward() * 18.0
		s.stunned = 0.0
		s.hitstun = 0.0
		for k in ["dismantle", "dis2", "dis3", "dis4"]:
			s.cd[k] = 0.0
		s.end_action()
		s.dis_ver = v
		s._start("dismantle")
		var wind: float = Sukuna.DIS[v - 1][0]
		await run.call({"move": Vector2.ZERO}, int(wind * 60.0) + 3)
		var side:= s.forward().cross(Vector3.UP).normalized()
		third.call(s.position + side * 5.5 + s.forward() * 2.0 + Vector3(0, 1.8, 0), s.center() + s.forward() * 2.0)
		await snap.call("v10_0%d_dismantle_v%d" % [v, v])
	await fresh.call(310)
	var g5: Gojo = battle.gojo
	var s5: Sukuna = battle.sukuna
	var gb: int = a.find_building_near(s5.position, 120.0)
	if gb >= 0:
		var gc: Vector3 = a._b_xf[gb].origin
		s5.position = gc + Vector3(30, 0, 0)
		s5.face_toward(gc, 1.0, 1000.0)
		battle.grid_tell(s5, gc)
		battle.grid_slash(s5, gc + Vector3(0, 1, 0))
		await run.call({"move": Vector2.ZERO}, 6)
		third.call(gc + Vector3(-10, 30, 42), gc + Vector3(0, 6, 0), 62.0)
		await snap.call("v10_05_grid_dismantle")
	await fresh.call(311)
	var g6: Gojo = battle.gojo
	var s6: Sukuna = battle.sukuna
	var bi6: int = -1
	for i in a.active_slots():
		if a._b_t[i] >= 0.0 or a._b_xf[i].basis.get_scale().y < 12.0:
			continue
		var xf: Transform3D = a._b_xf[i]
		var lp:= Vector3(0, 0, 0.5)
		var w:= xf * lp
		var n:= Vector3((xf.basis * lp).x, 0, (xf.basis * lp).z).normalized()
		var p:= Vector3(w.x, 0, w.z) + n * 4.0
		if a.building_at(p, 1.0) >= 0:
			continue
		g6.position = p
		g6.look_yaw = atan2(- n.x, - n.z)
		g6.look_pitch = 0.15
		if a.find_building(g6.eye(), g6.aim_dir(), Battle.BLD_REACH) == i and a.find_throwable(g6.eye(), g6.aim_dir(), 4.5).is_empty():
			bi6 = i
			break
	if bi6 >= 0:
		first.call()
		await run.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
		await run.call({"move": Vector2.ZERO, "atk_held": true}, 60)
		if not battle._carry_bld.is_empty():
			var c: Vector3 = battle._carry_bld["c"]
			s6.position = Vector3(c.x, 0, c.z) + g6.forward().rotated(Vector3.UP, 1.0) * 26.0
			battle.spawn_dismantle(s6, 1, (c - s6.rig.hand_r.global_position).normalized())
			for i in 40:
				battle.test_input = {"move": Vector2.ZERO, "atk_held": true}
				battle.step(1.0 / 60.0)
				if battle._carry_bld.is_empty():
					break
			await run.call({"move": Vector2.ZERO}, 3)
			await snap.call("v10_06_carried_building_cut")
	await fresh.call(312)
	var g7: Gojo = battle.gojo
	var s7: Sukuna = battle.sukuna
	g7.position = s7.position + s7.forward() * 25.0
	battle._start_shrine(s7, 1.0)
	battle.enemy_domain_cast(s7)
	g7.position = s7.position + s7.forward() * 52.0
	await run.call({"move": Vector2.ZERO}, 30)
	third.call(s7.position + s7.forward() * 25.0 + Vector3(-70, 85, -40), s7.position + s7.forward() * 25.0, 62.0)
	await snap.call("v10_07_open_shrine_edge")
	first.call()
	g7.look_yaw = atan2(- s7.forward().x, - s7.forward().z)
	g7.look_pitch = -0.05
	await run.call({"move": Vector2.ZERO, "sdomain": true}, 1)
	await run.call({"move": Vector2.ZERO}, 20)
	await snap.call("v10_08_simple_domain_in_shrine")
	battle._end_domain()
	g7.burnout = 0.0
	g7.sd = 0.0
	battle.on_simple_domain(false)
	g7.dom = 100.0
	g7.position = s7.position + s7.forward() * 12.0
	g7.look_yaw = atan2(- s7.forward().x, - s7.forward().z)
	g7.look_pitch = 0.0
	battle._start_shrine(s7, 1.0)
	await run.call({"move": Vector2.ZERO, "domain": true, "domain_held": true}, 1)
	await run.call({"move": Vector2.ZERO, "domain_held": true, "atk_held": true}, 50)
	await snap.call("v10_09_clash_ball")
	battle._end_domain()
	g7.burnout = 0.0
	await fresh.call(313)
	var g10: Gojo = battle.gojo
	first.call()
	g10.arm_hp = {"l": 0.0, "r": Gojo.ARM_MAX * 0.4}
	battle.vm.wound("l", 1.0)
	battle.vm.wound("r", 0.6)
	g10.cd["blue"] = 0.0
	await run.call({"move": Vector2.ZERO, "blue": true, "blue_held": true}, 1)
	await run.call({"move": Vector2.ZERO, "blue_held": true}, 12)
	await snap.call("v10_10_wounded_hands")
	await run.call({"move": Vector2.ZERO}, 30)
	g10.tech = 100.0
	g10.invuln = 0.0
	var s10: Sukuna = battle.sukuna
	g10.max_hp = 99999.0
	g10.hp = 99999.0
	await run.call({"move": Vector2.ZERO, "purple": true, "purple_held": true}, 1)
	await run.call({"move": Vector2.ZERO, "purple_held": true}, 30)
	s10.position = g10.position + g10.forward() * 2.5
	s10.face_toward(g10.position, 1.0, 1000.0)
	battle._hit_player(s10, {"dmg": 5.0, "kind": "melee", "knock": 0.0, "stun": 0.0}, - g10.forward())
	await run.call({"move": Vector2.ZERO}, 4)
	await snap.call("v10_11_sign_broken")
	await fresh.call(314)
	var g12: Gojo = battle.gojo
	var ri:= -1
	for i in a.active_slots():
		if a._b_t[i] < 0.0 and a._b_xf[i].basis.get_scale().y > 30.0:
			ri = i
			break
	if ri >= 0:
		var o: Vector3 = a._b_xf[ri].origin
		a.collapse(ri, Vector3.RIGHT)
		for i in 200:
			a.tick_destruction(1.0 / 60.0)
		g12.position = Vector3(o.x, 8.0, o.z)
		g12.invuln = 99.0
		await run.call({"move": Vector2.ZERO}, 40)
		third.call(g12.position + Vector3(14, 6, 18), g12.position + Vector3(0, 1, 0), 60.0)
		await snap.call("v10_12_standing_on_a_ruin")
	print("V10SHOTS DONE")
	get_tree().quit()
func _selftests_v10_audit(check: Callable) -> bool:
	var ok:= true
	var fresh:= func (seed_value: int) -> void:
		await start_battle(seed_value, true)
		battle.set_process(false)
		while battle.state != "fight":
			battle.step(1.0 / 60.0)
		battle.bot = null
		battle.sukuna.stunned = 99.0
		battle.gojo.max_hp = 99999.0
		battle.gojo.hp = 99999.0
	var run:= func (inp: Dictionary, n: int) -> void:
		for i in n:
			battle.test_input = inp
			battle.step(1.0 / 60.0)
	await fresh.call(220)
	var g: Gojo = battle.gojo
	var s: Sukuna = battle.sukuna
	g.position = s.position + s.forward() * 15.0
	g.dom = 100.0
	battle._start_shrine(s, 1.0)
	run.call({"move": Vector2.ZERO, "domain": true, "domain_held": true}, 1)
	run.call({"move": Vector2.ZERO, "domain_held": true}, 40)
	var in_clash: bool = battle.domain == "clash"
	g.dom = 100.0
	var cannot: bool = not g.ready_for("domain")
	battle.player_domain_cast()
	var modes:= {}
	for i in 30:
		run.call({"move": Vector2.ZERO, "domain_held": true}, 1)
		modes[battle.arena.mode] = true
	var recast_ok: bool = in_clash and cannot and battle.domain == "clash" and modes.keys() == ["shrine"]
	check.call("no second domain over a clash (ready %s, still %s); the clash flicker keeps the city solid (modes %s)" % [not cannot, battle.domain, str(modes.keys())], recast_ok)
	ok = ok and recast_ok
	battle._end_domain()
	g.burnout = 0.0
	var ws:= []
	for p: Vector3 in [Vector3(0, 0, 150), Vector3(0, 80, 40), Vector3(0, 0, 40)]:
		await fresh.call(221)
		g = battle.gojo
		s = battle.sukuna
		var f:= s.forward()
		g.position = s.position + f * p.z + Vector3(0, p.y, 0)
		g.invuln = 0.0
		battle.world_slash(s, f, false)
		ws.append(g.alive)
	var ws_ok: bool = ws[0] and ws[1] and not ws[2]
	check.call("世界斩 kills on its line (40 m: alive %s) but not 150 m down it (%s) or 80 m above (%s)" % [ws[2], ws[0], ws[1]], ws_ok)
	ok = ok and ws_ok
	await fresh.call(222)
	g = battle.gojo
	s = battle.sukuna
	g.tech = 100.0
	run.call({"move": Vector2.ZERO, "purple": true, "purple_held": true}, 1)
	run.call({"move": Vector2.ZERO, "purple_held": true}, 10)
	g.position.y = 20.0
	s.position = Vector3(g.position.x + 1.0, 0.0, g.position.z)
	g.invuln = 0.0
	battle._hit_player(s, {"dmg": 5.0, "kind": "melee", "knock": 0.0, "stun": 0.0}, Vector3(0, 0, 1))
	var high_ok: bool = g.action == "purple"
	check.call("a hit from 20 m below breaks no sign (action %s)" % g.action, high_ok)
	ok = ok and high_ok
	await fresh.call(223)
	g = battle.gojo
	s = battle.sukuna
	g.position = s.position + s.forward() * 150.0
	battle._start_shrine(s, 0.6)
	battle._start_clash()
	var rmax_seen:= 0.0
	for i in 90:
		run.call({"move": Vector2.ZERO, "domain_held": true}, 1)
		if not battle.shrine.is_empty():
			rmax_seen = maxf(rmax_seen, float(battle.shrine["R"]))
	var r_ok: bool = rmax_seen <= 100.0 + 0.01
	check.call("a one-handed shrine never passes 100 m, even in a clash (max %.1f m)" % rmax_seen, r_ok)
	ok = ok and r_ok
	battle._end_domain()
	g.burnout = 0.0
	await fresh.call(224)
	g = battle.gojo
	s = battle.sukuna
	g.position = s.position + s.forward() * 10.0
	run.call({"move": Vector2.ZERO, "sdomain": true}, 1)
	g.sd = 3.0
	battle._start_shrine(s, 1.0)
	run.call({"move": Vector2.ZERO}, 30)
	var cd_left: float = g.cd["sdomain"]
	var cd_ok: bool = g.sd == 0.0 and cd_left > 2.0
	battle._end_domain()
	g.cd["sdomain"] = 0.0
	run.call({"move": Vector2.ZERO, "sdomain": true}, 1)
	var had_ring: bool = not battle._sd_ring.is_empty()
	battle._finish(true)
	var fin_ok: bool = had_ring and battle._sd_ring.is_empty() and g.sd == 0.0
	check.call("简易领域 worn out by sure-hits → %.1f s cooldown (%s); the end of the fight takes it away (%s)" % [cd_left, cd_ok, fin_ok], cd_ok and fin_ok)
	ok = ok and cd_ok and fin_ok
	await fresh.call(225)
	g = battle.gojo
	s = battle.sukuna
	var sc:= Vector3(20, 60, 20)
	var node:= Node3D.new()
	battle.add_child(node)
	var q:= Quaternion(Vector3.FORWARD, PI * 0.5)
	var c:= g.position + Vector3(0, 30, -40)
	battle._thrown.append({"node": node, "bld": true, "sc": sc, "c": c, "q": q, "vel": Vector3.ZERO, "team": 0, "src": g,
		"dmg": 0.0, "r": battle._bld_r(sc), "size": 3.0, "t": 0.0, "hit": [], "roll": 0.0})
	var half:= battle._bld_half(q, sc)
	var end_p:= c + half * 0.9
	battle._dismantle_cuts(end_p + Vector3(0, 0, -3), end_p + Vector3(0, 0, 3), 0.5, 1)
	var end_ok: bool = battle._thrown.is_empty()
	check.call("a 解 across the far end (%.0f m from its middle) of a thrown building cuts it (%s)" % [half.length() * 0.9, end_ok], end_ok)
	ok = ok and end_ok
	await fresh.call(226)
	s = battle.sukuna
	s.stunned = 0.0
	s.hitstun = 0.0
	s.cd["grid"] = 0.0
	s.end_action()
	s._start("grid")
	run.call({"move": Vector2.ZERO}, 6)
	var g0: int = int(battle.stats.get("grid", 0))
	s.start_burnout(5.0)
	run.call({"move": Vector2.ZERO}, 40)
	var grid_ok: bool = int(battle.stats.get("grid", 0)) == g0 and s.action != "grid"
	check.call("术式熔断 during the grid's wind-up cancels it (%s)" % grid_ok, grid_ok)
	ok = ok and grid_ok
	return ok
static func _basis_err(a: Basis, b: Basis) -> float:
	return (a.x - b.x).length() + (a.y - b.y).length() + (a.z - b.z).length()
func _selftests_v11(check: Callable) -> bool:
	var ok:= true
	Settings.difficulty = 0
	await start_battle(230, true)
	battle.set_process(false)
	battle.bot.skill = 0.9
	var a: Arena = arena
	var steps:= 0
	var forced_key:= Vector2i.ZERO
	var forced_j:= -1
	var forced_t:= -1.0
	var snap_us:= 0
	var snaps:= 0
	while battle.state != "end" or not battle.book.result_sent:
		var n0:= battle.rec.frames.size()
		var t_us:= Time.get_ticks_usec()
		battle.step(1.0 / 60.0)
		if battle.rec.frames.size() > n0:
			snaps += 1
		steps += 1
		if forced_j < 0 and battle.state == "fight":
			var bi:= a.find_building_near(battle.gojo.position, 90.0)
			if bi >= 0:
				forced_key = a._b_key[bi]
				forced_j = bi % Arena.K_B
				forced_t = battle.rec.clock
				a.collapse(bi, Vector3.RIGHT)
		if steps % 600 == 0:
			await get_tree().process_frame
		if steps > 60 * 300:
			break
	var r: Recorder = battle.rec
	var secs:= r.length()
	var per_s:= float(r.frames.size() - 1) / maxf(secs, 0.1)
	var bytes:= 0
	for f in r.frames:
		bytes += f.size() * 4
	var kinds:= {}
	for e: Array in r.events:
		kinds[e[1]] = int(kinds.get(e[1], 0)) + 1
	var vm_frames:= 0
	for f in r.frames:
		if bool((Recorder.decode(f)["vm"] as Dictionary)["vis"]):
			vm_frames += 1
	var n_keep:= r.frames.size()
	r.active = true
	var us0:= Time.get_ticks_usec()
	for i in 20:
		r.snap(battle, true)
	snap_us = (Time.get_ticks_usec() - us0) / 20
	r.frames.resize(n_keep)
	r.times.resize(n_keep)
	r.gtimes.resize(n_keep)
	r.active = false
	var rec_ok: bool = not r.active and secs > 3.0 and absf(per_s - Recorder.RATE) < 1.0 and kinds.has("collapse") and kinds.has("sfx") and kinds.has("ann") and forced_j >= 0
	check.call("recording: %.1f s at %.1f snapshots/s, %.0f KB (%.1f KB/s); his hands in %d of %d; events %s; stopped with the result (%s)" % [
		secs, per_s, bytes / 1024.0, bytes / 1024.0 / maxf(secs, 0.1), vm_frames, r.frames.size(), str(kinds), not r.active], rec_ok)
	ok = ok and rec_ok
	var cam_before:= cam.global_transform
	var vis_before: bool = battle.sukuna.visible
	var nodes_before:= get_tree().get_node_count()
	start_replay()
	var rp: Replay = replay
	if rp == null:
		check.call("replay starts", false)
		return false
	rp.playing = false
	var mid_i:= r.frames.size() / 2
	rp.seek(r.times[mid_i])
	rp._process(0.0)
	var dec:= Recorder.decode(r.frames[mid_i])
	var err:= 0.0
	var slots:= 0
	for s in Recorder.SLOTS:
		var d: Dictionary = (dec["f"] as Array)[s]
		if d.is_empty():
			continue
		slots += 1
		var pr: Rig = rp._rig(s)
		err = maxf(err, pr.global_transform.origin.distance_to((d["xf"] as Transform3D).origin))
		for j in Rig.JOINTS.size():
			err = maxf(err, _basis_err((pr.joints[Rig.JOINTS[j]] as Node3D).transform.basis, Basis.from_euler((d["j"] as Array)[j])))
	var pose_ok: bool = slots >= 2 and err < 0.002 and not battle.gojo.visible and not battle.sukuna.visible
	check.call("replay: %d characters posed exactly as recorded at %.1f s (max error %.4f); the fight's own are hidden (%s)" % [slots, r.times[mid_i], err, not battle.sukuna.visible], pose_ok)
	ok = ok and pose_ok
	var busy:= -1
	var want:= 0
	for i in r.frames.size():
		var n:= (Recorder.decode(r.frames[i])["fx"] as Dictionary).size()
		if n > want:
			want = n
			busy = i
	rp.seek(r.times[busy])
	rp._process(0.0)
	var drawn:= 0
	for mi in rp._fx_add + rp._fx_mix:
		if mi.visible:
			drawn += 1
	var fx_ok: bool = want > 0 and drawn == want
	check.call("replay: the busiest frame's %d effects all drawn (%d)" % [want, drawn], fx_ok)
	ok = ok and fx_ok
	var states:= []
	for dt2: float in [-0.5, 1.0, 3.2]:
		rp.seek(forced_t + dt2)
		rp._process(0.0)
		var st:= -2.0
		if a._chunks.has(forced_key):
			st = a._b_t[int(a._chunks[forced_key]) * Arena.K_B + forced_j]
		states.append(st)
	var seek_ok: bool = states[0] < 0.0 and states[1] > 0.5 and states[1] < 2.0 and states[2] >= 99.0
	check.call("seeking rebuilds the city: the building before / 1 s into / after its fall: %s" % str(states), seek_ok)
	ok = ok and seek_ok
	rp.seek(r.times[mid_i])
	rp.set_mode(Replay.Cam.FOLLOW)
	for i in 40:
		rp._process(1.0 / 60.0)
	var fa: Array = rp._fa["f"]
	var mid:= (rp._rig(0).global_position + rp._rig(1).global_position) * 0.5 + Vector3(0, 1.35, 0)
	var to_mid:= mid - cam.global_position
	var follow_ok: bool = to_mid.length() >= 6.0 and to_mid.normalized().dot(- cam.global_transform.basis.z) > 0.99 and a.building_at(cam.global_position, 0.3) < 0
	rp.set_mode(Replay.Cam.FREE)
	var p0:= cam.global_position
	rp._stick_v = Vector2(0, -1)
	for i in 60:
		rp._process(1.0 / 60.0)
	rp._stick_v = Vector2.ZERO
	var flown:= cam.global_position.distance_to(p0)
	var free_ok:= flown > 10.0
	rp.set_mode(Replay.Cam.FIRST)
	rp._process(0.0)
	var fp_err:= _basis_err(cam.global_transform.basis, (rp._fa["cam"] as Transform3D).basis) + cam.global_position.distance_to((rp._fa["cam"] as Transform3D).origin)
	var hands_fp: bool = battle.vm.visible
	var fp_ok: bool = rp.fp_target == 0 and fp_err < 0.01 and hands_fp == bool(rp._fa["vm"]["vis"]) and not rp._rig(0).visible
	rp.set_mode(Replay.Cam.FIRST)
	for i in 30:
		rp._process(1.0 / 60.0)
	var head:= (rp._rig(1).joints["head"] as Node3D).global_position
	var sk_ok: bool = rp.fp_target == 1 and cam.global_position.distance_to(head) < 0.6 and not rp._rig(1).visible and not battle.vm.visible
	var cams_ok: bool = follow_ok and free_ok and fp_ok and sk_ok
	check.call("cameras: follow frames both from %.1f m (%s); free flies %.1f m in 1 s (%s); first person = his recorded view (err %.4f, hands %s); 宿傩's eyes (%s)" % [
		to_mid.length(), follow_ok, flown, free_ok, fp_err, hands_fp, sk_ok], cams_ok)
	ok = ok and cams_ok
	rp.set_mode(Replay.Cam.FOLLOW)
	rp.seek(r.times[0])
	rp.playing = true
	var us:= Time.get_ticks_usec()
	for i in 60:
		rp._process(1.0 / 60.0)
	var per_frame_ms:= (Time.get_ticks_usec() - us) / 60000.0
	var t1:= rp.t - r.times[0]
	rp._cycle_speed()
	var t_a:= rp.t
	for i in 60:
		rp._process(1.0 / 60.0)
	var t2:= rp.t - t_a
	var play_ok: bool = absf(t1 - 1.0) < 0.02 and absf(t2 - 2.0) < 0.04
	check.call("playing: 1 s at 1× (%.2f s), 2 s at 2× (%.2f s); a replayed frame costs %.2f ms; recording one costs %.2f ms (%d snapshots)" % [
		t1, t2, per_frame_ms, snap_us / 1000.0, snaps], play_ok)
	ok = ok and play_ok
	rp.seek(forced_t + 1.0)
	rp.close()
	await get_tree().process_frame
	await get_tree().process_frame
	var st_end:= -2.0
	if a._chunks.has(forced_key):
		st_end = a._b_t[int(a._chunks[forced_key]) * Arena.K_B + forced_j]
	var close_ok: bool = replay == null and battle.sukuna.visible == vis_before and cam.global_transform.is_equal_approx(cam_before) and (st_end >= 99.0 or st_end == -2.0) and absi(get_tree().get_node_count() - nodes_before) <= 2 and not a.quiet
	check.call("leaving the replay: back as it was (camera %s, 宿傩 shown %s, the building still down %s, nodes %d → %d)" % [
		cam.global_transform.is_equal_approx(cam_before), battle.sukuna.visible, st_end, nodes_before, get_tree().get_node_count()], close_ok)
	ok = ok and close_ok
	start_replay()
	var had: bool = replay != null
	await start_battle(231, true)
	battle.set_process(false)
	var restart_ok: bool = had and replay == null and battle.rec != null and battle.rec.active
	check.call("a new fight from inside the replay closes it and records afresh (%s)" % restart_ok, restart_ok)
	ok = ok and restart_ok
	return ok
func _replay_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var snap:= func (name: String) -> void:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
		print("REPLAYSHOT ", name)
	Settings.difficulty = 1
	await start_battle(1001, true)
	battle.set_process(false)
	var steps:= 0
	while battle.state != "end" or not battle.book.result_sent:
		battle.step(1.0 / 60.0)
		steps += 1
		if steps % 300 == 0:
			await get_tree().process_frame
		if steps > 60 * 300:
			break
	start_replay()
	var rp: Replay = replay
	rp.playing = false
	var r: Recorder = battle.rec
	var best:= 0
	var best_n:= -1
	for i in r.frames.size():
		var d:= Recorder.decode(r.frames[i])
		var fs: Array = d["f"]
		if (fs[0] as Dictionary).is_empty() or (fs[1] as Dictionary).is_empty():
			continue
		var sep:= ((fs[0]["xf"] as Transform3D).origin).distance_to((fs[1]["xf"] as Transform3D).origin)
		var n:= (d["fx"] as Dictionary).size()
		if sep < 12.0 and n > best_n and r.times[i] > r.times[0] + 8.0:
			best_n = n
			best = i
	var at: float = r.times[best]
	var settle:= func (m: int) -> void:
		rp.set_mode(m)
		rp.seek(at)
		for i in 40:
			await get_tree().process_frame
	await settle.call(Replay.Cam.FOLLOW)
	await snap.call("r1_follow")
	rp.set_mode(Replay.Cam.FREE)
	var c:= (rp._rig(0).global_position + rp._rig(1).global_position) * 0.5
	rp._free_pos = c + Vector3(-14, 10, 14)
	var to:= (c + Vector3(0, 1, 0)) - rp._free_pos
	rp._free_yaw = atan2(to.x, to.z)
	rp._free_pitch = asin(clampf(to.normalized().y, -1.0, 1.0))
	for i in 20:
		await get_tree().process_frame
	await snap.call("r2_free")
	await settle.call(Replay.Cam.FIRST)
	await snap.call("r3_first_person_gojo")
	rp.set_mode(Replay.Cam.FIRST)
	for i in 40:
		await get_tree().process_frame
	await snap.call("r4_first_person_sukuna")
	rp.fp_target = 0
	rp.set_mode(Replay.Cam.FOLLOW)
	rp.seek(r.times[0] + 4.6)
	for i in 40:
		await get_tree().process_frame
	await snap.call("r5_follow_opening")
	rp._set_ui_hidden(true)
	rp.set_mode(Replay.Cam.FOLLOW)
	rp.seek(at + 1.0)
	for i in 40:
		await get_tree().process_frame
	await snap.call("r6_follow_no_ui")
	print("REPLAYSHOTS DONE at=%.1f fx=%d" % [at, best_n])
	get_tree().quit()
func _selftests_v11_audit(check: Callable) -> bool:
	var ok:= true
	Settings.difficulty = 0
	await start_battle(232, true)
	battle.set_process(false)
	battle.bot.skill = 0.9
	var a: Arena = arena
	var steps:= 0
	var fk:= Vector2i.ZERO
	var fj:= -1
	var ft:= -1.0
	while battle.state != "end" or not battle.book.result_sent:
		battle.step(1.0 / 60.0)
		steps += 1
		if fj < 0 and battle.state == "fight":
			var bi:= a.find_building_near(battle.gojo.position, 90.0)
			if bi >= 0:
				fk = a._b_key[bi]
				fj = bi % Arena.K_B
				ft = battle.rec.clock
				a.collapse(bi, Vector3.RIGHT)
		if steps % 600 == 0:
			await get_tree().process_frame
		if steps > 60 * 300:
			break
	var r: Recorder = battle.rec
	var rates:= []
	for fps: float in [24.0, 30.0, 60.0, 90.0]:
		var rr:= Recorder.new()
		rr.start()
		for i in int(fps * 3.0):
			rr.advance(1.0 / fps)
			rr.snap(battle)
		rates.append(snappedf(float(rr.frames.size()) / 3.0, 0.1))
	var rate_ok:= true
	for x: float in rates:
		rate_ok = rate_ok and absf(x - Recorder.RATE) <= 0.7
	check.call("snapshots per second at 24 / 30 / 60 / 90 FPS: %s" % str(rates), rate_ok)
	ok = ok and rate_ok
	# Pick a normal-sky interval. An accelerated domain may already be active at mid-fight.
	var t_mid: float = r.times[0] + 1.0
	var original_mode:= "normal"
	for evt: Array in r.events:
		if evt[1] != "mode":
			continue
		if float(evt[0]) > t_mid + 0.55 and original_mode == "normal":
			break
		original_mode = str(evt[2])
		if original_mode == "normal":
			t_mid = float(evt[0])+1.0
	var ins:= 0
	while ins < r.events.size() and float(r.events[ins][0]) <= t_mid:
		ins += 1
	r.events.insert(ins, [t_mid, "mode", "shrine", Vector3.ZERO, Vector3.FORWARD, true])
	var stats_before: Dictionary = battle.stats.duplicate(true)
	var destroyed_before:= a.destroyed
	var fade_before: Color = hud._fade_rect.color
	start_replay()
	var rp: Replay = replay
	rp.playing = false
	rp.seek(r.times[mini(100, r.times.size() - 1)])
	rp.seek(r.times[0])
	var f0:= Recorder.decode(r.frames[0])
	var start_ok: bool = (rp._fa["cam"] as Transform3D).is_equal_approx(f0["cam"]) and rp._fi == 0
	check.call("seeking back to the start uses the first snapshot (%s)" % start_ok, start_ok)
	ok = ok and start_ok
	rp.seek(t_mid + 0.5)
	var m1:= a.mode
	rp.seek(t_mid - 0.5)
	var sky_ok: bool = m1 == "shrine" and a.mode == "normal"
	check.call("seeking back before a domain clears its sky (%s → %s)" % [m1, a.mode], sky_ok)
	ok = ok and sky_ok
	var mono:= r.gtimes.size() == r.times.size()
	for i in range(1, r.gtimes.size()):
		mono = mono and r.gtimes[i] >= r.gtimes[i - 1] - 0.0001 and r.gtimes[i] - r.gtimes[i - 1] <= r.times[i] - r.times[i - 1] + 0.001
	var gt_ok: bool = mono and absf(rp._game_at(r.times[5]) - r.gtimes[5]) < 0.0001
	check.call("the game clock is recorded beside real time (never faster than it: %s)" % gt_ok, gt_ok)
	ok = ok and gt_ok
	var s2:= -1
	for i in a.active_slots():
		if a._b_t[i] < 0.0:
			s2 = i
			break
	var resume_ok:= false
	if s2 >= 0:
		a.collapse(s2, Vector3.RIGHT)
		a._b_t[s2] = 99.0
		a._falling.erase(s2)
		a.resume_collapse(s2, 1.0)
		resume_ok = absf(a._b_t[s2] - 1.0) < 0.0001 and s2 in a._falling
	check.call("a fall that began out of view goes on from 1 s in (%s)" % resume_ok, resume_ok)
	ok = ok and resume_ok
	var kids0:= rp._ui.get_child_count()
	for i in 10:
		rp._number(Vector3.ZERO, 10.0, Color.WHITE)
		rp.seek(r.times[0] + 1.0)
	await get_tree().process_frame
	var kids_ok: bool = rp._ui.get_child_count() <= kids0
	check.call("damage numbers are freed by a seek (%d → %d children)" % [kids0, rp._ui.get_child_count()], kids_ok)
	ok = ok and kids_ok
	rp.set_mode(Replay.Cam.FREE)
	rp._process(0.0)
	var p0:= cam.global_position
	var right:= cam.global_transform.basis.x
	rp._stick_v = Vector2(1, 0)
	for i in 30:
		rp._process(1.0 / 60.0)
	rp._stick_v = Vector2.ZERO
	var strafe:= (cam.global_position - p0).dot(right)
	check.call("free camera: stick right moves right (%.1f m)" % strafe, strafe > 3.0)
	ok = ok and strafe > 3.0
	rp.set_mode(Replay.Cam.FIRST)
	rp.seek(ft + 1.0)
	rp._process(0.0)
	rp.close()
	await get_tree().process_frame
	var st:= -2.0
	if a._chunks.has(fk):
		st = a._b_t[int(a._chunks[fk]) * Arena.K_B + fj]
	battle.step(1.0 / 60.0)
	var same: bool = battle.stats.get("buildings") == stats_before.get("buildings") and a.destroyed == destroyed_before and battle.stats.get("dealt") == stats_before.get("dealt") and str(battle.stats.get("rank")) == str(stats_before.get("rank"))
	var close_ok: bool = (st >= 99.0 or st == -2.0) and same and hud._fade_rect.color.is_equal_approx(fade_before) and not a.quiet
	check.call("leaving mid-fall: that building is down again (%s), the result is untouched (buildings %s = %s), fade restored" % [
		st, battle.stats.get("buildings"), stats_before.get("buildings")], close_ok)
	ok = ok and close_ok
	return ok
func _selftests_v11_1(check: Callable) -> bool:
	var ok:= true
	Settings.difficulty = 0
	await start_battle(240, true)
	battle.set_process(false)
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	battle.bot = null
	var g: Gojo = battle.gojo
	var s: Sukuna = battle.sukuna
	var a: Arena = arena
	s.stunned = 99.0
	s.position = g.position + Vector3(0, 0, -30)
	g.max_hp = 99999.0
	g.hp = 99999.0
	var run:= func (inp: Dictionary, n: int) -> void:
		for i in n:
			battle.test_input = inp
			battle.step(1.0 / 60.0)
	var rx:= func (j: String) -> float:
		return (g.rig.joints[j] as Node3D).rotation.x
	var got:= {}
	run.call({"move": Vector2(0, -1)}, 40)
	got["running"] = g.rig.run_amt
	run.call({"move": Vector2.ZERO}, 40)
	got["stopped"] = g.rig.run_amt
	run.call({"move": Vector2.ZERO, "atk": true}, 1)
	run.call({"move": Vector2.ZERO}, 7)
	got["punch_sh_r"] = rx.call("sh_r")
	run.call({"move": Vector2.ZERO}, 40)
	g.cd["blue"] = 0.0
	run.call({"move": Vector2.ZERO, "blue": true, "blue_held": true}, 1)
	run.call({"move": Vector2.ZERO, "blue_held": true}, 10)
	got["blue_sh_l"] = rx.call("sh_l")
	var blue_t: float = battle.rec.clock
	run.call({"move": Vector2.ZERO}, 30)
	g.cd["red"] = 0.0
	run.call({"move": Vector2.ZERO, "red": true}, 1)
	run.call({"move": Vector2.ZERO}, 8)
	got["red_sh_r"] = rx.call("sh_r")
	run.call({"move": Vector2.ZERO}, 40)
	g.tech = 100.0
	run.call({"move": Vector2.ZERO, "purple": true, "purple_held": true}, 1)
	run.call({"move": Vector2.ZERO, "purple_held": true}, 30)
	got["purple_hands"] = [rx.call("sh_l"), rx.call("sh_r")]
	run.call({"move": Vector2.ZERO}, 70)
	g.dom = 100.0
	run.call({"move": Vector2.ZERO, "domain": true}, 1)
	run.call({"move": Vector2.ZERO}, 14)
	got["sign_el_r"] = rx.call("el_r")
	if battle.domain != "":
		battle._end_domain()
	g.burnout = 0.0
	s.stunned = 99.0
	run.call({"move": Vector2.ZERO, "jump_held": true}, 40)
	got["air_kn_l"] = rx.call("kn_l")
	run.call({"move": Vector2.ZERO}, 90)
	var inf:= a.find_throwable_near(g.position, 150.0)
	var carry_t:= -1.0
	var throw_t:= -1.0
	if not inf.is_empty():
		var oc: Vector3 = inf["centre"]
		g.position = Vector3(oc.x, 0, oc.z + 3.0)
		g.look_yaw = PI
		g.look_pitch = atan2(oc.y - g.eye().y, 3.0)
		run.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
		run.call({"move": Vector2.ZERO, "atk_held": true}, 40)
		got["lift_sh_l"] = rx.call("sh_l")
		carry_t = battle.rec.clock
		run.call({"move": Vector2.ZERO}, 1)
		throw_t = battle.rec.clock
		run.call({"move": Vector2.ZERO}, 29)
	var body_ok: bool = float(got["running"]) > 0.6 and float(got["stopped"]) < 0.15 and float(got["punch_sh_r"]) < -1.1 and float(got["blue_sh_l"]) < -1.1 and float(got["red_sh_r"]) < -1.1 and float(got["purple_hands"][0]) < -0.8 and float(got["purple_hands"][1]) < -0.8 and float(got["sign_el_r"]) < -1.3 and float(got["air_kn_l"]) > 0.5 and float(got.get("lift_sh_l", 0.0)) < -2.4
	var shown:= {}
	for k: String in got:
		shown[k] = str(got[k]).left(28)
	check.call("五条悟's body acts as he does (radians): %s" % str(shown), body_ok)
	ok = ok and body_ok
	g.rig._flinch_v = Vector3.ZERO
	g.apply_damage(5.0, Vector3.ZERO, 0.0)
	var recoil: bool = g.rig._flinch_v.length() > 0.1
	check.call("a hit with no push (a sure-hit slash) still makes his body recoil (%s)" % recoil, recoil)
	ok = ok and recoil
	s.stunned = 0.0
	s.hp = 1.0
	battle._deal(s, 99999.0, "melee", Vector3.ZERO, 0.0)
	var steps:= 0
	while (battle.state != "end" or not battle.book.result_sent) and steps < 60 * 30:
		battle.step(1.0 / 60.0)
		steps += 1
	start_replay()
	var rp: Replay = replay
	var rep_ok:= false
	if rp != null:
		rp.playing = false
		rp.set_mode(Replay.Cam.FOLLOW)
		rp.seek(blue_t)
		rp._process(0.0)
		var glow_on: bool = rp._glows.size() == 2 and rp._glows[0].visible and (rp._glows[0].material_override as StandardMaterial3D).albedo_color.b > 0.6
		var held_ok:= true
		var held_d:= -1.0
		if carry_t > 0.0:
			rp.seek(carry_t)
			rp._process(0.0)
			held_ok = false
			var r0: Rig = rp._rig(0)
			for id: int in rp._props:
				var n: Node3D = rp._props[id]
				if n.visible:
					held_d = n.global_position.distance_to((r0.hand_l.global_position + r0.hand_r.global_position) * 0.5)
					held_ok = held_d < 0.5 and n.global_position.y > r0.global_position.y + 1.8
		var max_jump:= 0.0
		if throw_t > 0.0:
			rp.seek(throw_t - 0.2)
			rp.playing = true
			var last:= Vector3.INF
			for i in 30:
				rp._process(1.0 / 60.0)
				for id: int in rp._props:
					var pn: Node3D = rp._props[id]
					if pn.visible:
						if last != Vector3.INF:
							max_jump = maxf(max_jump, pn.global_position.distance_to(last))
						last = pn.global_position
			rp.playing = false
			held_ok = held_ok and max_jump < 2.5
		rp.set_mode(Replay.Cam.FIRST)
		rp._process(0.0)
		var fp_hidden: bool = not rp._glows[0].visible if rp._glows.size() == 2 else true
		rep_ok = glow_on and held_ok and fp_hidden
		check.call("replay from outside: 苍 glows in his left hand (%s); the car he held rests on his raised hands (%.2f m from them), thrown with no jump (largest step %.2f m at 60 FPS): %s; in his own view neither is on his body (%s)" % [
			glow_on, held_d, max_jump, held_ok, fp_hidden], rep_ok)
		rp.close()
	else:
		check.call("replay from outside: the replay starts", false)
	ok = ok and rep_ok
	return ok
func _gojo_replay_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var snap:= func (name: String) -> void:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, name])
		print("GOJOSHOT ", name)
	Settings.difficulty = 0
	await start_battle(241, true)
	battle.set_process(false)
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	battle.bot = null
	var g: Gojo = battle.gojo
	var s: Sukuna = battle.sukuna
	s.stunned = 99.0
	s.max_hp = 10000000.0
	s.hp = 10000000.0
	g.max_hp = 99999.0
	g.hp = 99999.0
	g.invuln = 99.0
	var a: Arena = arena
	var inf:= a.find_throwable_near(g.position, 150.0)
	if not inf.is_empty():
		var oc: Vector3 = inf["centre"]
		g.position = Vector3(oc.x, 0, oc.z + 3.0)
	g.look_yaw = PI
	g.look_pitch = 0.0
	s.position = g.position + Vector3(0, 0, -7)
	var marks:= []
	var run:= func (inp: Dictionary, n: int) -> void:
		for i in n:
			battle.test_input = inp
			battle.step(1.0 / 60.0)
	var mark:= func (name: String) -> void:
		marks.append([name, battle.rec.clock])
	run.call({"move": Vector2(1, 0)}, 20)
	mark.call("g1_running")
	run.call({"move": Vector2(-1, 0)}, 20)
	run.call({"move": Vector2.ZERO}, 20)
	for i in 4:
		run.call({"move": Vector2.ZERO, "atk": true}, 1)
		run.call({"move": Vector2.ZERO}, [7, 7, 9, 12][i])
		mark.call("g%d_combo_%d" % [2 + i, i + 1])
		run.call({"move": Vector2.ZERO}, 6)
	run.call({"move": Vector2.ZERO}, 30)
	g.cd["red"] = 0.0
	run.call({"move": Vector2.ZERO, "red": true}, 1)
	run.call({"move": Vector2.ZERO}, 5)
	mark.call("g6_red_right_hand")
	run.call({"move": Vector2.ZERO}, 60)
	g.cd["blue"] = 0.0
	run.call({"move": Vector2.ZERO, "blue": true, "blue_held": true}, 1)
	run.call({"move": Vector2.ZERO, "blue_held": true}, 40)
	mark.call("g7_blue_max_left_hand")
	run.call({"move": Vector2.ZERO}, 60 * 6)
	g.tech = 100.0
	run.call({"move": Vector2.ZERO, "purple": true, "purple_held": true}, 1)
	run.call({"move": Vector2.ZERO, "purple_held": true}, 40)
	mark.call("g8_purple_hands_meet")
	run.call({"move": Vector2.ZERO}, 35)
	mark.call("g9_purple_pushed_out")
	run.call({"move": Vector2.ZERO}, 60)
	g.dom = 100.0
	run.call({"move": Vector2.ZERO, "domain": true}, 1)
	run.call({"move": Vector2.ZERO}, 20)
	mark.call("g10_domain_hand_sign")
	run.call({"move": Vector2.ZERO}, 30)
	if battle.domain != "":
		battle._end_domain()
	g.burnout = 0.0
	s.stunned = 99.0
	s.position = g.position + Vector3(0, 0, -7)
	run.call({"move": Vector2.ZERO, "jump_held": true}, 35)
	mark.call("g11_flying")
	run.call({"move": Vector2.ZERO}, 90)
	if not inf.is_empty():
		var oc2: Vector3 = inf["centre"]
		g.position = Vector3(oc2.x, 0, oc2.z + 3.0)
		g.look_yaw = PI
		g.look_pitch = atan2(oc2.y - g.eye().y, 3.0)
		run.call({"move": Vector2.ZERO, "atk": true, "atk_held": true}, 1)
		run.call({"move": Vector2.ZERO, "atk_held": true}, 45)
		mark.call("g12_car_overhead")
		g.look_pitch = 0.0
		run.call({"move": Vector2.ZERO}, 4)
		mark.call("g13_throw")
		run.call({"move": Vector2.ZERO}, 30)
	s.stunned = 0.0
	s.hp = 1.0
	battle._deal(s, 99999.0, "melee", Vector3.ZERO, 0.0)
	var steps:= 0
	while (battle.state != "end" or not battle.book.result_sent) and steps < 60 * 30:
		battle.step(1.0 / 60.0)
		steps += 1
	start_replay()
	var rp: Replay = replay
	rp.playing = false
	rp._set_ui_hidden(true)
	rp.set_mode(Replay.Cam.FREE)
	for m: Array in marks:
		rp.seek(float(m[1]))
		rp._process(0.0)
		var r0: Rig = rp._rig(0)
		var c:= r0.global_position + Vector3(0, 1.1, 0)
		var right:= Vector3(cos(r0.global_rotation.y), 0, - sin(r0.global_rotation.y))
		var fwd:= Vector3(sin(r0.global_rotation.y), 0, cos(r0.global_rotation.y))
		rp._free_pos = c + right * 4.2 + fwd * 1.6 + Vector3(0, 0.6, 0)
		var to:= c - rp._free_pos
		rp._free_yaw = atan2(to.x, to.z)
		rp._free_pitch = asin(clampf(to.normalized().y, -1.0, 1.0))
		for i in 6:
			await get_tree().process_frame
		await snap.call(m[0])
	print("GOJOSHOTS DONE ", marks.size())
	get_tree().quit()
func _selftests_v11_1_audit(check: Callable) -> bool:
	Settings.difficulty = 0
	await start_battle(242, true)
	battle.set_process(false)
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	battle.bot = null
	var g: Gojo = battle.gojo
	battle.sukuna.stunned = 99.0
	for i in 30:
		battle.test_input = {"move": Vector2(0, -1)}
		battle.step(1.0 / 60.0)
	var was_running: bool = g.rig.run_amt > 0.5
	g.invuln = 0.0
	battle._hit_player(battle.sukuna, {"dmg": g.max_hp * 5.0, "kind": "world", "pierce": true, "raw": true, "knock": 0.0, "stun": 0.0}, Vector3.FORWARD)
	for i in 30:
		battle.test_input = {}
		battle.step(1.0 / 60.0)
	var ok: bool = was_running and not g.alive and g.rig.run_amt == 0.0 and g.rig.look_w == 0.0
	check.call("killed while running: the run cycle and aim stop at once (was running %s, run %.2f, look %.2f)" % [was_running, g.rig.run_amt, g.rig.look_w], ok)
	return ok
func _v12_fresh(kit: String, seed_value:= 300, d:= 1) -> void:
	Settings.difficulty = d
	await start_battle(seed_value, true, kit)
	battle.set_process(false)
	while battle.state != "fight":
		battle.step(1.0 / 60.0)
	battle.bot = null
	battle.sukuna.stunned = 99.0
func _v12_run(inp: Dictionary, n: int) -> void:
	for i in n:
		battle.test_input = inp
		battle.step(1.0 / 60.0)
func _v12_face(dist: float) -> void:
	var g: Gojo = battle.gojo
	var sk: Sukuna = battle.sukuna
	var to:= g.position - sk.position
	to.y = 0.0
	if to.length() < 0.1:
		to = Vector3.BACK
	g.position = sk.position + to.normalized() * dist
	g.position.y = 0.0
	var t2:= sk.center() - g.eye()
	g.look_yaw = atan2(t2.x, t2.z)
	g.look_pitch = atan2(t2.y, Vector2(t2.x, t2.z).length())
	g.yaw = g.look_yaw
func _selftests_v12(check: Callable) -> bool:
	var ok:= true
	var chk:= func (name: String, cond: bool) -> bool:
		check.call(name, cond)
		return cond
	var near:= func (a: float, b: float, tol: float) -> bool: return absf(a - b) <= tol
	await _v12_fresh("gojo")
	var g: Gojo = battle.gojo
	var sk: Sukuna = battle.sukuna
	var m0: Dictionary = g.melee_hit(0)
	_v12_face(2.0)
	sk.hp = sk.max_hp
	var hp0:= sk.hp
	battle.player_melee(g, m0, false)
	var plain:= hp0 - sk.hp
	sk.hp = sk.max_hp
	g.zone = 0.0
	g.bf_chain = 0
	sk.invuln = 0.0
	battle.player_melee(g, m0, true)
	var bf1:= sk.max_hp - sk.hp
	var want1:= (16.0 * 2.5 + Battle.BF_BASE) * Battle.DMG_OUT
	ok = chk.call("v12 黑闪 hits for 2.5 × the blow + %d (×1.6 out, ×1.5 on a stunned 宿傩): %.0f (a plain jab %.0f; v11.1 gave %.0f)" % [int(Battle.BF_BASE), bf1, plain, 16.0 * 2.5 * 1.6 * 1.5],
		near.call(bf1, want1 * 1.5, 1.0) and bf1 > plain * 8.0) and ok
	ok = chk.call("v12 after a 黑闪: the zone (10 s), chain 1, window ×1.6 (%.3f → %.3f s)" % [[0.16, 0.12, 0.09][1], g.bf_timing_window()],
		near.call(g.zone, 10.0, 0.01) and g.bf_chain == 1 and near.call(g.bf_timing_window(), 0.12 * 1.6, 0.001)) and ok
	ok = chk.call("v12 in the zone everything he deals ×1.2 (out_mult %.2f)" % battle.roster.out_mult("purple"), near.call(battle.roster.out_mult("purple"), 1.2, 0.001)) and ok
	sk.stunned = 0.0
	sk.hitstun = 0.0
	sk.hp = sk.max_hp
	sk.invuln = 0.0
	sk._heavy_hits = 2
	battle.player_melee(g, m0, true)
	var bf2:= sk.max_hp - sk.hp
	ok = chk.call("v12 a second 黑闪 in a row hits 25%% harder (%.0f vs %.0f ×1.2 zone) and still staggers him (hitstun %.2f)" % [bf2, bf1, sk.hitstun],
		near.call(bf2, want1 * 1.25 * 1.2, 1.5) and sk.hitstun > 0.3) and ok
	g.bf_chain = 3
	sk.hitstun = 0.0
	sk.invuln = 0.0
	battle.player_melee(g, m0, true)
	ok = chk.call("v12 at the chain limit (4) he breaks out with a counter (no stagger, chain reset): hitstun %.2f, chain %d" % [sk.hitstun, g.bf_chain],
		sk.hitstun <= 0.0 and g.bf_chain == 0) and ok
	g.zone = 0.0
	g.bf_chain = 0
	sk.stunned = 99.0
	sk.hp = sk.max_hp
	sk.invuln = 0.0
	var hand:= sk.rig.hand_r.global_position
	var th:= hand - g.eye()
	g.look_yaw = atan2(th.x, th.z)
	g.look_pitch = atan2(th.y, Vector2(th.x, th.z).length())
	var arm0: float = sk.arm_hp["r"] + sk.arm_hp["l"]
	battle.player_melee(g, m0, true)
	var on_hand:= sk.max_hp - sk.hp
	ok = chk.call("v12 a 黑闪 on 宿傩's hand: full damage to the body (%.0f) and the hand is wounded (arms %.0f → %.0f)" % [on_hand, arm0, sk.arm_hp["r"] + sk.arm_hp["l"]],
		near.call(on_hand, want1 * 1.5, 1.0) and sk.arm_hp["r"] + sk.arm_hp["l"] < arm0) and ok
	ok = chk.call("v12 五条悟 keeps 无下限, flight, the 1-咒力 costs", g.infinity_on() and g.is_gojo() and g.cost_of("blue") == 1.0) and ok
	await _v12_fresh("yuji")
	g = battle.gojo
	sk = battle.sukuna
	_v12_face(2.0)
	sk.hp = sk.max_hp * 0.5
	sk.soul = 0.0
	var h0:= sk.hp
	battle.player_melee(g, g.melee_hit(0), false)
	var dealt:= h0 - sk.hp
	ok = chk.call("v12 虎杖's fist: 35%% of it is soul damage (%.1f of %.1f)" % [sk.soul, dealt], near.call(sk.soul, dealt * 0.35, 0.5) and sk.soul > 0.0) and ok
	sk.soul = sk.max_hp * 0.3
	sk.hp = sk.max_hp * 0.6
	sk.stunned = 0.0
	sk.hitstun = 0.0
	sk.cd["rct"] = 0.0
	sk._cancel()
	sk.start_action("rct")
	for i in 20:
		sk.tick(1.0 / 60.0)
	ok = chk.call("v12 宿傩's 反转术式 stops at max − soul (%.0f / cap %.0f)" % [sk.hp, sk.max_hp - sk.soul], near.call(sk.hp, sk.max_hp * 0.7, 1.0)) and ok
	ok = chk.call("v12 虎杖 has no 无下限 and no flight; 简易领域 and 反转 he has", not g.infinity_on() and g.K["sd"] and g.has_slot("heal") and float(g.K["jump"]) > 0.0) and ok
	g.dom = 100.0
	g.ce = g.max_ce
	sk.stunned = 99.0
	sk.dom = 0.0
	_v12_run({"domain": true}, 1)
	_v12_run({}, 50)
	ok = chk.call("v12 虎杖's domain opens (%s) and blocks 宿傩's 反转术式 (block %.2f)" % [battle.domain, battle.roster.rct_block], battle.domain == "kdomain" and battle.roster.rct_block > 0.0) and ok
	var soul0:= sk.soul
	_v12_run({}, 60)
	ok = chk.call("v12 its sure-hit is soul damage (soul %.0f → %.0f)" % [soul0, sk.soul], sk.soul > soul0) and ok
	_v12_run({}, 360)
	ok = chk.call("v12 after his domain: 术式熔断 10 s, no 解 / 穿血 (burnout %.1f)" % g.burnout, battle.domain == "" and g.burnout > 0.0 and g.burnout <= 10.0 and not g.ready_for("red")) and ok
	g.position.y = 0.0
	g.vel = Vector3.ZERO
	var top:= 0.0
	_v12_run({"jump": true, "jump_held": true}, 1)
	for i in 120:
		battle.test_input = {"jump_held": true}
		battle.step(1.0 / 60.0)
		top = maxf(top, g.position.y)
	ok = chk.call("v12 the others jump (apex %.1f m) and come back down even holding 跳跃 (now %.2f m)" % [top, g.position.y], top > 3.0 and top < 8.0 and g.position.y < 0.5) and ok
	var p0:= g.position
	g.cd["blink"] = 0.0
	_v12_run({"blink": true, "move": Vector2(1, 0)}, 1)
	var iv:= g.invuln
	_v12_run({}, 12)
	ok = chk.call("v12 冲刺: %.1f m with i-frames (%.2f s)" % [Vector2(g.position.x - p0.x, g.position.z - p0.z).length(), iv], Vector2(g.position.x - p0.x, g.position.z - p0.z).length() > 6.0 and iv > 0.1) and ok
	await _v12_fresh("yuta")
	g = battle.gojo
	sk = battle.sukuna
	sk.stunned = 0.0
	_v12_face(10.0)
	var ghp:= g.hp
	ok = chk.call("v12 纯爱炮 needs 里香 on the field", not g.ready_for("purple") or g.tech < 100.0) and ok
	g.tech = 100.0
	ok = chk.call("v12 纯爱炮 with a full gauge but no 里香: not ready", not g.ready_for("purple")) and ok
	_v12_run({"blue": true}, 1)
	_v12_run({}, 12)
	ok = chk.call("v12 咒言「别动」: 宿傩 stunned (%.2f s), the throat pays 4%% (%.0f → %.0f)" % [sk.stunned, ghp, g.hp], sk.stunned > 0.3 and near.call(ghp - g.hp, g.max_hp * 0.04, 1.0)) and ok
	_v12_run({"red": true}, 1)
	_v12_run({}, 30)
	var rk: Rika = battle.roster.rika
	ok = chk.call("v12 里香 manifests for 20 s (%.1f) and 纯爱炮 is ready" % g.rika_t, rk != null and g.rika_t > 18.0 and g.ready_for("purple")) and ok
	var incoming: float = battle.roster.incoming(100.0, {"kind": "dismantle"}, sk)
	ok = chk.call("v12 with 里香 out, a 100-point blow costs him %.1f (×0.9 kit × 0.65 里香)" % incoming, near.call(incoming, 100.0 * 0.9 * 0.65, 0.01)) and ok
	sk.hp = sk.max_hp
	sk.stunned = 99.0
	sk.invuln = 0.0
	_v12_face(12.0)
	_v12_run({"purple": true, "purple_held": true}, 1)
	_v12_run({"purple_held": true}, 60)
	ok = chk.call("v12 纯爱炮 lands (宿傩 %.0f / %.0f)" % [sk.hp, sk.max_hp], sk.max_hp - sk.hp > 900.0) and ok
	var rec_slot:= battle.rec.frames.size() > 0 and Recorder.SLOTS == 6 and battle.roster.allies.size() > 0 and battle.roster.allies[0] == rk
	ok = chk.call("v12 the replay records 里香 as a companion figure (slots %d, v13: two companion slots)" % Recorder.SLOTS, rec_slot) and ok
	g.rika_t = 0.05
	_v12_run({}, 80)
	ok = chk.call("v12 里香 leaves when her time is up (node gone %s, 里香 cooldown %.0f s)" % [str(battle.roster.rika == null), g.cd["red"]], battle.roster.rika == null and g.cd["red"] > 25.0) and ok
	await _v12_fresh("kashimo")
	g = battle.gojo
	sk = battle.sukuna
	_v12_face(2.4)
	for i in 3:
		sk.invuln = 0.0
		battle.player_melee(g, g.melee_hit(0), false)
	var ch: float = battle.roster.charge_of(sk)
	ok = chk.call("v12 鹿紫云's blows charge 宿傩: 3 × 15 = %.0f%%" % ch, near.call(ch, 45.0, 0.01)) and ok
	_v12_face(30.0)
	sk.hp = sk.max_hp
	sk.invuln = 1.0
	g.cd["blue"] = 0.0
	_v12_run({"blue": true}, 1)
	_v12_run({}, 10)
	var zap:= sk.max_hp - sk.hp
	ok = chk.call("v12 放电 at 30 m always lands (%.0f = (40 + 2.6×45)×1.6 ×1.5 stunned) and spends the charge (%.0f)" % [zap, battle.roster.charge_of(sk)],
		near.call(zap, (40.0 + 2.6 * 45.0) * 1.6 * 1.5, 2.0) and battle.roster.charge_of(sk) == 0.0) and ok
	g.tech = 100.0
	_v12_run({"purple": true}, 1)
	_v12_run({}, 70)
	ok = chk.call("v12 幻兽琥珀: transformed (%.1f s left), the button is now 电磁炮" % g.amber_t, g.amber_t > 20.0 and g.ready_for("purple") and g.action == "") and ok
	var spd0:= g.speed
	ok = chk.call("v12 in 琥珀 he takes 30%% less (100 → %.1f)" % battle.roster.incoming(100.0, {"kind": "dismantle"}, sk), near.call(battle.roster.incoming(100.0, {"kind": "dismantle"}, sk), 100.0 * 0.9 * 0.7, 0.01) and spd0 > 0.0) and ok
	g.max_hp = 99999.0
	g.hp = 99999.0
	g.amber_t = 0.05
	_v12_run({}, 30)
	ok = chk.call("v12 when 幻兽琥珀 ends his body gives out: dead, cause %s" % str(battle.stats.get("death_cause", "-")), not g.alive and battle.stats.get("death_cause", "") == "amber") and ok
	await _v12_fresh("higuruma")
	g = battle.gojo
	sk = battle.sukuna
	sk.stunned = 0.0
	_v12_face(6.0)
	g.dom = 100.0
	g.ce = g.max_ce
	battle.rule_rng.seed = 1
	_v12_run({"domain": true}, 1)
	_v12_run({}, 40)
	ok = chk.call("v12 诛伏赐死 opens a court (%s), 宿傩 stands trial (stunned %.1f)" % [battle.domain, sk.stunned], battle.domain == "court" and sk.stunned > 1.0) and ok
	var shp:= sk.hp
	sk.invuln = 0.0
	battle._deal(sk, 500.0, "melee", Vector3.ZERO, 0.5)
	var php:= g.hp
	battle._hit_player(sk, {"dmg": 300.0, "kind": "dismantle", "knock": 0.0}, Vector3.FORWARD)
	ok = chk.call("v12 no violence in the court: neither can be hurt (宿傩 %.0f → %.0f, 日车 %.0f → %.0f)" % [shp, sk.hp, php, g.hp], sk.hp == shp and g.hp == php) and ok
	_v12_run({}, 240)
	var v: String = str(battle.stats.get("verdict", ""))
	ok = chk.call("v12 a verdict is handed down (%s) and the court closes (domain '%s')" % [v, battle.domain], v in ["死刑", "没收"] and battle.domain == "") and ok
	g.sword_t = 5.0
	sk.stunned = 99.0
	sk.hp = sk.max_hp
	sk.invuln = 0.0
	_v12_face(2.0)
	battle.player_melee(g, g.melee_hit(0), false)
	ok = chk.call("v12 处刑人之剑: one touch and 宿傩 is dead (hp %.0f, alive %s)" % [sk.hp, str(sk.alive)], not sk.alive and sk.hp <= 0.0) and ok
	await _v12_fresh("higuruma", 301)
	g = battle.gojo
	sk = battle.sukuna
	battle.roster.confiscated = 20.0
	sk.stunned = 0.0
	sk.cd["dismantle"] = 0.0
	var picks:= {}
	for i in 60:
		sk._cancel()
		sk.think_t = 0.0
		sk._think(12.0)
		picks[sk.action] = true
	ok = chk.call("v12 没收: 宿傩 picks no technique for 20 s (picked %s)" % str(picks.keys()), not (picks.has("dismantle") or picks.has("fuga") or picks.has("grid") or picks.has("domain") or picks.has("world"))) and ok
	await _v12_fresh("maki")
	g = battle.gojo
	sk = battle.sukuna
	ok = chk.call("v12 真希: no 咒力 (max %.0f), no 黑闪 window, no domain / 反转 / 简易" % g.max_ce, g.max_ce == 0.0 and float(g.K["bf"]) == 0.0 and not g.has_slot("domain") and not g.has_slot("heal") and not g.K["sd"]) and ok
	ok = chk.call("v12 伏魔御厨子's sure-hit only reaches her at 40%% (100 → %.0f)" % battle.roster.incoming(100.0, {"kind": "shrine"}, sk), near.call(battle.roster.incoming(100.0, {"kind": "shrine"}, sk), 100.0 * 0.7 * 0.4, 0.01)) and ok
	_v12_face(2.5)
	sk.hp = sk.max_hp * 0.5
	sk.soul = 0.0
	var mh:= sk.hp
	sk.invuln = 0.0
	battle.player_melee(g, g.melee_hit(0), false)
	ok = chk.call("v12 释魂刀: half of each cut is soul damage (%.1f of %.1f)" % [sk.soul, mh - sk.hp], near.call(sk.soul, (mh - sk.hp) * 0.5, 0.5)) and ok
	g.cd["red"] = 0.0
	_v12_run({"red": true, "red_held": true}, 1)
	var took:= g.hp
	battle._hit_player(sk, {"dmg": 100.0, "kind": "melee", "knock": 0.0}, - g.forward())
	var guard_taken:= took - g.hp
	ok = chk.call("v12 龙骨: a blow from the front costs her %.1f (×0.25) and %.1f is stored" % [guard_taken, g.guard_store], guard_taken < 20.0 and g.guard_store > 30.0) and ok
	var stored:= g.guard_store
	sk.hp = sk.max_hp
	sk.invuln = 0.0
	_v12_run({}, 2)
	ok = chk.call("v12 letting go of 龙骨 returns it: %.0f damage (≥ (60 + 2 × %.0f) × 1.6)" % [sk.max_hp - sk.hp, stored], sk.max_hp - sk.hp >= (60.0 + 2.0 * stored) * 1.6 - 1.0) and ok
	g.tech = 100.0
	g.position = sk.position + Vector3(0, 0, 9)
	_v12_run({"purple": true}, 1)
	_v12_run({}, 15)
	var lp: Vector3 = battle.roster.lost_pos
	g.position += Vector3(6, 0, 0)
	ok = chk.call("v12 奇袭: hidden (%.1f s), 宿傩 aims at where he last saw her (%s)" % [g.hidden_t, str(sk._tp() == lp)], g.hidden_t > 4.0 and sk._tp() == lp and sk._tp() != g.position) and ok
	_v12_face(2.5)
	sk.hp = sk.max_hp
	sk.invuln = 0.0
	sk.stunned = 99.0
	battle.player_melee(g, g.melee_hit(0), false)
	ok = chk.call("v12 the first cut out of hiding is ×2.5 (%.0f) and ends it (hidden %.1f)" % [sk.max_hp - sk.hp, g.hidden_t], near.call(sk.max_hp - sk.hp, 26.0 * 2.5 * 1.6 * 1.5, 1.0) and g.hidden_t == 0.0) and ok
	await _v12_fresh("todo")
	g = battle.gojo
	sk = battle.sukuna
	sk.stunned = 0.0
	_v12_face(12.0)
	sk.cd["dismantle"] = 0.0
	sk.dis_ver = 2
	sk._start("dismantle")
	var gp:= g.position
	var sp:= sk.position
	_v12_run({"blue": true}, 1)
	ok = chk.call("v12 不义游戏: 东堂 and 宿傩 trade places (%.2f / %.2f m off) and his 解 is gone (%s)" % [Vector2(g.position.x - sp.x, g.position.z - sp.z).length(), Vector2(sk.position.x - gp.x, sk.position.z - gp.z).length(), sk.action],
		Vector2(g.position.x - sp.x, g.position.z - sp.z).length() < 0.1 and Vector2(sk.position.x - gp.x, sk.position.z - gp.z).length() < 0.1 and sk.action != "dismantle") and ok
	_v12_run({}, 30)
	sk.stunned = 0.0
	g.feints = 0
	g.cd["red"] = 0.0
	battle.hit_rng.seed = 5
	var y0:= sk.yaw
	_v12_run({"red": true}, 1)
	ok = chk.call("v12 假拍: the first feint fools him — he turns (%.2f rad) and is open (%.2f s)" % [absf(wrapf(sk.yaw - y0, - PI, PI)), sk.stunned], sk.stunned > 0.5 and absf(wrapf(sk.yaw - y0, - PI, PI)) > 2.5) and ok
	ok = chk.call("v12 each feint after that works less often (now %d%%)" % int(100.0 * maxf(0.25, 0.95 - 0.2 * float(g.feints))), maxf(0.25, 0.95 - 0.2 * float(g.feints)) < 0.95) and ok
	await _v12_fresh("higuruma", 302)
	g = battle.gojo
	sk = battle.sukuna
	_v12_face(6.0)
	g.dom = 100.0
	g.ce = g.max_ce
	_v12_run({"domain": true}, 1)
	_v12_run({}, 40)
	g.sword_t = 5.0
	_v12_face(2.0)
	var arms0: float = sk.arm_hp["l"] + sk.arm_hp["r"]
	var landed: bool = battle.player_melee(g, g.melee_hit(0), false)
	battle.roster.sword_kill(sk)
	ok = chk.call("v12 audit: in the court even the sword and a blow on the hand do nothing (landed %s, alive %s, arms %.0f → %.0f)" % [str(landed), str(sk.alive), arms0, sk.arm_hp["l"] + sk.arm_hp["r"]],
		not landed and sk.alive and sk.arm_hp["l"] + sk.arm_hp["r"] == arms0) and ok
	g.sword_t = 0.0
	_v12_run({}, 260)
	battle.roster.confiscated = 10.0
	sk.stunned = 0.0
	sk.phase = 2
	battle._summon_t = -1.0
	sk.hp = sk.max_hp * 0.03
	battle._phases()
	var held_back: bool = sk.phase == 2
	battle.roster.confiscated = 0.0
	battle._phases()
	ok = chk.call("v12 audit: while his technique is confiscated the first 世界斩 waits (phase stayed %s, then %d)" % [str(held_back), sk.phase], held_back and sk.phase == 3) and ok
	await _v12_fresh("yuta", 303)
	g = battle.gojo
	_v12_run({"red": true}, 1)
	_v12_run({}, 30)
	g.tech = 100.0
	_v12_run({"purple": true, "purple_held": true}, 1)
	_v12_run({"purple_held": true}, 20)
	var was_beam: String = battle.roster.rika.mode
	g.break_sign()
	_v12_run({}, 2)
	ok = chk.call("v12 audit: a 纯爱炮 broken off mid-charge sends 里香 back to her post (%s → %s)" % [was_beam, battle.roster.rika.mode], was_beam == "beam" and battle.roster.rika.mode == "follow") and ok
	battle._finish(true)
	ok = chk.call("v12 audit: at the end of the fight 里香 is gone at once (%s)" % str(battle.roster.rika == null), battle.roster.rika == null) and ok
	await _v12_fresh("maki", 304)
	g = battle.gojo
	sk = battle.sukuna
	sk.stunned = 0.0
	_v12_face(14.0)
	g.tech = 100.0
	_v12_run({"purple": true}, 1)
	_v12_run({}, 15)
	var lost: Vector3 = battle.roster.lost_pos
	g.position = lost + Vector3(10, 0, 0)
	sk.dis_ver = 3
	sk._cancel()
	sk._start("dismantle")
	sk.action_t = 0.0
	sk.tick(1.0 / 60.0)
	var to_lost:= (lost + Vector3(0, 1.0, 0) - sk.rig.hand_r.global_position).normalized()
	ok = chk.call("v12 audit: a signed 解 at the hidden 真希 goes where he last saw her (off by %.2f rad)" % sk._dis_dir.angle_to(to_lost), sk._dis_dir.angle_to(to_lost) < 0.15) and ok
	await _v12_fresh("yuji", 305)
	g = battle.gojo
	ok = chk.call("v12 audit: 虎杖's 简易领域 costs him 10 咒力 (no Six Eyes): %.0f" % g.cost_of("sdomain"), g.cost_of("sdomain") == 10.0) and ok
	var slot:= -1
	for i in arena.active_slots():
		var sc: Vector3 = (arena._b_xf[i] as Transform3D).basis.get_scale()
		if arena._b_t[i] < 0.0 and sc.x < 18.0 and sc.z < 18.0 and sc.y > 10.0:
			slot = i
			break
	if slot >= 0:
		sk = battle.sukuna
		var bc: Vector3 = (arena._b_xf[slot] as Transform3D).origin
		var half: float = maxf((arena._b_xf[slot] as Transform3D).basis.get_scale().x, (arena._b_xf[slot] as Transform3D).basis.get_scale().z) * 0.75 + 3.0
		g.position = Vector3(bc.x, 0, bc.z + half)
		sk.position = Vector3(bc.x, 0, bc.z - half)
		sk.stunned = 99.0
		sk.hp = sk.max_hp
		var tb:= sk.center() - g.eye()
		g.look_yaw = atan2(tb.x, tb.z)
		g.look_pitch = atan2(tb.y, Vector2(tb.x, tb.z).length())
		g.aim_target = null
		battle.roster.piercing_blood(g)
		for i in 30:
			battle.roster._tick_shots(1.0 / 30.0)
		ok = chk.call("v12 audit: 穿血 stops at a building in the way (宿傩 untouched: %s)" % str(sk.hp == sk.max_hp), sk.hp == sk.max_hp) and ok
	await _v12_fresh("kashimo")
	_v12_run({}, 2)
	ok = chk.call("v12 HUD: 鹿紫云 has no 领域 / 反转 / 简易 buttons, his own captions (%s, %s)" % [(hud._captions["blue"] as Label).text, (hud._captions["purple"] as Label).text],
		hud._hidden.has("domain") and hud._hidden.has("heal") and hud._hidden.has("sdomain") and (hud._captions["blue"] as Label).text == "放电") and ok
	battle.gojo.hp = 0.0
	battle.gojo.die()
	battle._on_player_killed("dismantle", battle.sukuna)
	while battle.state != "end" or not battle.book.result_sent:
		battle.step(1.0 / 60.0)
	start_replay()
	await get_tree().process_frame
	var r0: Rig = replay._rig(0)
	ok = chk.call("v12 the replay rebuilds 鹿紫云's own body (grip %s, %s)" % [str(r0.grip_r), replay._names[0]], r0.grip_r and replay._names[0] == "鹿紫云一") and ok
	replay.close()
	return ok
func _v12_only() -> void:
	var check:= func (name: String, cond: bool) -> bool:
		print("SELFTEST %s %s" % ["PASS" if cond else "FAIL", name])
		return cond
	var ok: bool = await _selftests_v12(check)
	if battle:
		hud.unbind()
		battle.queue_free()
		battle = null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.2).timeout
	print("V12TEST DONE ok=%s" % str(ok))
	get_tree().quit(0 if ok else 1)
func _selftests_v13(check: Callable) -> bool:
	var ok:= true
	var chk:= func (name: String, cond: bool) -> bool:
		check.call(name, cond)
		return cond
	var near:= func (a: float, b: float, tol: float) -> bool: return absf(a - b) <= tol
	for k: String in ["sukuna_yuji", "sukuna_megumi", "sukuna_true", "megumi", "angel", "toji"]:
		await _v12_fresh(k)
		_v12_run({}, 2)
		var g0: Gojo = battle.gojo
		var cap: String = (hud._captions["purple"] as Label).text
		var x4: bool = Kits.DEF[k].get("x4", false)
		var sd_ok: bool = (not x4) or ((hud._captions["sdomain"] as Label).text == str(Kits.BTN[k]["sdomain"][0]) and not hud._hidden.has("sdomain"))
		ok = chk.call("v13 %s: %.0f HP, 「%s」 on the gauge button, a fourth technique button: %s" % [k, g0.max_hp, cap, str(x4)],
			near.call(g0.max_hp, float(Kits.DEF[k]["hp"]), 0.5) and cap == str(Kits.BTN[k]["purple"][0]) and sd_ok) and ok
	var cleave:= {}
	for k: String in ["sukuna_yuji", "sukuna_true"]:
		await _v12_fresh(k)
		var g1: Gojo = battle.gojo
		var s1: Sukuna = battle.sukuna
		_v12_face(2.4)
		s1.hp = s1.max_hp
		s1.invuln = 0.0
		battle.roster.player_cleave(g1)
		cleave[k] = s1.max_hp - s1.hp
	var c_y: float = cleave["sukuna_yuji"]
	var c_t: float = cleave["sukuna_true"]
	var mhp: float = battle.sukuna.max_hp
	var want_ratio:= 2.0 * (50.0 + mhp * 0.02 * 1.25) / (50.0 + mhp * 0.02 * 0.75) * float(Kits.DEF["sukuna_true"].get("out", 1.0))
	ok = chk.call("v13 捌 grows with his health; 原身 cuts twice at 1.25 power (%.0f vs %.0f: ×%.2f, want ×%.2f)" % [c_t, c_y, c_t / maxf(1.0, c_y), want_ratio],
		c_y > 60.0 and near.call(c_t / maxf(1.0, c_y), want_ratio, 0.05)) and ok
	await _v12_fresh("sukuna_yuji")
	var g2: Gojo = battle.gojo
	var s2: Sukuna = battle.sukuna
	_v12_face(14.0)
	g2.tech = 100.0
	g2.ce = g2.max_ce
	s2.hp = s2.max_hp
	_v12_run({"purple": true}, 1)
	_v12_run({}, 80)
	var fuga_dmg:= s2.max_hp - s2.hp
	ok = chk.call("v13 「开」 (虎杖之躯): the arrow bursts on him and the ground burns (%.0f; fired %d)" % [fuga_dmg, int(battle.stats.get("p_fuga", 0))],
		fuga_dmg > 380.0 and int(battle.stats.get("p_fuga", 0)) == 1) and ok
	var want_dom:= {"sukuna_yuji": "shrine", "sukuna_megumi": "", "sukuna_true": "pshrine"}
	for k: String in ["sukuna_yuji", "sukuna_megumi", "sukuna_true"]:
		await _v12_fresh(k)
		var g3: Gojo = battle.gojo
		var s3: Sukuna = battle.sukuna
		_v12_face(10.0)
		g3.dom = 100.0
		g3.ce = g3.max_ce
		s3.hp = s3.max_hp
		battle.player_domain_cast()
		var opened: bool = battle.domain == "pshrine"
		_v12_run({}, 40)
		var cut:= s3.max_hp - s3.hp
		battle.enemy_domain_cast(s3)
		var dm: String = battle.domain
		var res:= false
		match k:
			"sukuna_yuji":
				res = dm == "shrine" and g3.burnout > 0.0 and battle.roster.ps.is_empty()
			"sukuna_megumi":
				res = dm == "" and g3.burnout > 0.0 and s3.burnout > 0.0
			"sukuna_true":
				res = dm == "pshrine" and s3.burnout > 0.0 and g3.burnout <= 0.0
		ok = chk.call("v13 %s's 伏魔御厨子 opens (%s), cuts him inside (%.0f); his opens on it → '%s' (burnout: him %.1f, you %.1f)" % [k, str(opened), cut, dm, s3.burnout, g3.burnout],
			opened and cut > 0.0 and res) and ok
	await _v12_fresh("sukuna_megumi")
	var g4: Gojo = battle.gojo
	_v12_face(8.0)
	g4.ce = g4.max_ce
	_v12_run({"sdomain": true}, 1)
	_v12_run({}, 60)
	var mh4: Rika = battle.roster.ally_of("maho")
	ok = chk.call("v13 宿傩 (伏黑惠之躯) calls a tamed 魔虚罗 to his side (%s, untamed %s) and no second one (ready %s)" % [str(mh4 != null), str(mh4 != null and mh4.untamed), str(g4.ready_for("sdomain"))],
		mh4 != null and not mh4.untamed and not g4.ready_for("sdomain")) and ok
	await _v12_fresh("sukuna_true")
	var g5: Gojo = battle.gojo
	var s5: Sukuna = battle.sukuna
	_v12_face(20.0)
	g5.ce = g5.max_ce
	g5.burnout = 5.0
	var rdy:= g5.ready_for("sdomain")
	s5.hp = s5.max_hp
	_v12_run({"sdomain": true}, 1)
	_v12_run({}, 40)
	var ws:= s5.max_hp - s5.hp
	ok = chk.call("v13 原身: 世界斩 even in 术式熔断 (ready %s), the belly mouth chants (0.3 s): %.0f of %.0f (12%% × out)" % [str(rdy), ws, s5.max_hp],
		rdy and ws > s5.max_hp * 0.12 and int(battle.stats.get("p_world", 0)) == 1) and ok
	ok = chk.call("v13 原身's body: a lower pair of arms in third and first person (%d, %s), eyes higher (%.2f m)" % [g5.rig.mirrors.size(), str(battle.vm.lower_l != null), g5.eye().y - g5.position.y],
		g5.rig.mirrors.size() == 2 and battle.vm.lower_l != null and near.call(g5.eye().y - g5.position.y, 2.04, 0.01)) and ok
	await _v12_fresh("megumi")
	var g6: Gojo = battle.gojo
	var s6: Sukuna = battle.sukuna
	_v12_face(8.0)
	_v12_run({"blue": true}, 1)
	_v12_run({}, 30)
	g6.cd["blue"] = 0.0
	g6.ce = g6.max_ce
	_v12_run({"blue": true}, 1)
	_v12_run({}, 30)
	var kinds: Array = battle.roster.allies.map(func (a: Rika) -> String: return a.kind)
	ok = chk.call("v13 伏黑惠: 玉犬 white, then black (%s)" % str(kinds), kinds == ["dog", "dogb"]) and ok
	s6.hp = s6.max_hp
	_v12_run({}, 150)
	var bites:= s6.max_hp - s6.hp
	ok = chk.call("v13 the dogs run in and bite him (%.0f in 2.5 s)" % bites, bites > 50.0) and ok
	g6.ce = g6.max_ce
	_v12_run({"red": true}, 1)
	_v12_run({}, 20)
	kinds = battle.roster.allies.map(func (a: Rika) -> String: return a.kind)
	ok = chk.call("v13 a third shikigami (鵺) takes the oldest one's place: two at most (%s)" % str(kinds), kinds.size() == 2 and kinds.has("nue") and kinds.has("dogb")) and ok
	battle.roster.dismiss_rika()
	s6.hp = s6.max_hp
	g6.ce = g6.max_ce
	_v12_face(8.0)
	_v12_run({"sdomain": true}, 1)
	_v12_run({}, 40)
	var ele:= s6.max_hp - s6.hp
	ok = chk.call("v13 满象 drops on him (%.0f)" % ele, ele >= 150.0) and ok
	g6.tech = 100.0
	_v12_run({"purple": true}, 1)
	_v12_run({}, 80)
	var mm: Rika = battle.roster.ally_of("maho")
	var got_maho:= mm != null and mm.untamed
	g6.hp = g6.max_hp
	g6.invuln = 0.0
	if mm != null:
		mm.life = 0.02
	_v12_run({}, 4)
	var lost:= g6.max_hp - g6.hp
	ok = chk.call("v13 伏黑惠's 魔虚罗 is untamed (%s): when its time is up it turns on him (%.0f of %.0f), once" % [str(got_maho), lost, g6.max_hp],
		got_maho and lost >= g6.max_hp * 0.4 and lost <= g6.max_hp * 0.6 and int(battle.stats.get("maho_backlash", 0)) == 1) and ok
	battle.roster.dismiss_rika()
	g6.hp = g6.max_hp
	g6.dom = 100.0
	g6.ce = g6.max_ce
	g6.burnout = 0.0
	s6.hp = s6.max_hp
	battle.player_domain_cast()
	_v12_run({}, 60)
	var sh:= s6.max_hp - s6.hp
	g6._dash()
	var dash_len: float = g6._dash_v * Gojo.DASH_T
	ok = chk.call("v13 嵌合暗翳庭: the shadows cut him (%.0f), drag at him (slow %.2f s), 影 goes ×1.8 (%.1f m)" % [sh, battle.roster.slow_t, dash_len],
		battle.domain == "kdomain" and sh > 0.0 and battle.roster.slow_t > 0.0 and near.call(dash_len, float(g6.K["dash"][0]) * 1.8, 0.01)) and ok
	await _v12_fresh("angel")
	var g7: Gojo = battle.gojo
	var s7: Sukuna = battle.sukuna
	var y0:= g7.position.y
	_v12_run({"jump": true, "jump_held": true}, 1)
	_v12_run({"jump_held": true}, 60)
	ok = chk.call("v13 天使 flies: holding 飞翔 lifts her (%.1f m)" % (g7.position.y - y0), g7.position.y - y0 > 2.0) and ok
	_v12_run({}, 200)
	g7.position.y = 0.0
	g7.vel = Vector3.ZERO
	_v12_face(6.0)
	s7.start_action("dismantle")
	battle.roster.dispel(g7)
	var put_out:= s7.action == ""
	var inc7: float = battle.roster.incoming(100.0, {"kind": "shrine"}, s7)
	ok = chk.call("v13 消除: his 解 is put out (action '%s') and the sure-hit cannot touch her (%.0f)" % [s7.action, inc7], put_out and inc7 == 0.0) and ok
	_v12_face(2.0)
	s7.start_action("fuga")
	battle.player_melee(g7, g7.melee_hit(0), false)
	ok = chk.call("v13 her blow puts out the 「开」 he was forming (action '%s')" % s7.action, s7.action == "") and ok
	g7.dispel_t = 0.0
	battle._start_shrine(s7, 1.0)
	s7.hp = s7.max_hp
	g7.tech = 100.0
	g7.ce = g7.max_ce
	_v12_face(12.0)
	_v12_run({"purple": true}, 1)
	_v12_run({}, 70)
	var lad:= s7.max_hp - s7.hp
	ok = chk.call("v13 雅各布的天梯: %.0f on him, his 伏魔御厨子 gone ('%s'), his technique sealed (%.1f s)" % [lad, battle.domain, battle.roster.confiscated],
		lad >= 460.0 and battle.domain != "shrine" and battle.roster.confiscated > 3.0) and ok
	await _v12_fresh("toji")
	var g8: Gojo = battle.gojo
	var s8: Sukuna = battle.sukuna
	var inc8: float = battle.roster.incoming(100.0, {"kind": "shrine"}, s8)
	ok = chk.call("v13 甚尔: no 咒力 (%.0f), no 黑闪, the sure-hit only finds 30%% (100 → %.1f = ×0.65 × 0.3)" % [g8.max_ce, inc8],
		g8.max_ce == 0.0 and float(g8.K["bf"]) == 0.0 and near.call(inc8, 19.5, 0.01)) and ok
	_v12_face(2.5)
	battle._start_shrine(s8, 1.0)
	s8.start_action("dismantle")
	battle.roster.inverted_spear(g8)
	ok = chk.call("v13 天逆鉾: his technique undone (action '%s'), his domain with it ('%s'), no 反转 for 4 s (%.1f)" % [s8.action, battle.domain, battle.roster.rct_block],
		s8.action == "" and battle.domain != "shrine" and battle.roster.rct_block >= 3.9) and ok
	_v12_face(15.0)
	battle.roster.chain(g8)
	ok = chk.call("v13 万里锁 drags him from 15 m to %.1f m" % g8.dist_to(s8), g8.dist_to(s8) < 4.5) and ok
	g8.tech = 100.0
	_v12_run({"purple": true}, 1)
	_v12_run({}, 12)
	ok = chk.call("v13 游云 · 全力: %.1f s, blows ×%.2f" % [g8.berserk_t, battle.roster.out_mult("melee")],
		g8.berserk_t > 7.0 and near.call(battle.roster.out_mult("melee"), 1.6, 0.001)) and ok
	await _v12_fresh("megumi")
	_v12_face(8.0)
	_v12_run({"blue": true}, 1)
	_v12_run({}, 40)
	battle.gojo.cd["blue"] = 0.0
	battle.gojo.ce = battle.gojo.max_ce
	_v12_run({"blue": true}, 1)
	_v12_run({}, 40)
	battle.gojo.hp = 0.0
	battle.gojo.die()
	battle._on_player_killed("dismantle", battle.sukuna)
	while battle.state != "end" or not battle.book.result_sent:
		battle.step(1.0 / 60.0)
	start_replay()
	await get_tree().process_frame
	var at:= -1.0
	for i in replay.rec.frames.size():
		var fr: Dictionary = Recorder.decode(replay.rec.frames[i])
		if fr.get("ally", [-1, -1]) == [1, 4, -1]:
			at = replay.rec.times[i]
			break
	if at >= 0.0:
		replay.seek(at + 0.01)
		replay._apply_frame()
	var built: Array = replay._ally_built
	ok = chk.call("v13 the replay finds both dogs (at %.1f s) and builds them in slots 3 / 4 (%s)" % [at, str(built)],
		at >= 0.0 and built == [1, 4, -1] and replay._rigs[3] != null and replay._rigs[4] != null) and ok
	replay.close()
	await get_tree().process_frame
	await _v12_fresh("angel")
	var g9: Gojo = battle.gojo
	var s9: Sukuna = battle.sukuna
	_v12_face(16.0)
	battle.spawn_fuga(s9, g9.center())
	var n_before: int = battle.projectiles.size()
	battle.roster.light_lance(g9)
	g9.hp = g9.max_hp
	_v12_run({}, 40)
	ok = chk.call("v13 audit: 光枪 puts out his 「开」 in flight — gone, no burst (shots %d → %d, her HP %.0f / %.0f)" % [n_before, battle.projectiles.size(), g9.hp, g9.max_hp],
		n_before >= 1 and battle.projectiles.size() == 0 and g9.hp == g9.max_hp) and ok
	_v12_face(2.0)
	s9.start_action("cleave")
	battle.player_melee(g9, g9.melee_hit(0), false)
	ok = chk.call("v13 audit: her blow puts out a 捌 too (action '%s')" % s9.action, s9.action == "") and ok
	await _v12_fresh("megumi")
	var ga: Gojo = battle.gojo
	_v12_face(8.0)
	ga.tech = 100.0
	_v12_run({"purple": true}, 1)
	_v12_run({}, 80)
	ga.cd["blue"] = 0.0
	ga.ce = ga.max_ce
	_v12_run({"blue": true}, 1)
	_v12_run({}, 30)
	ga.ce = ga.max_ce
	_v12_run({"red": true}, 1)
	_v12_run({}, 20)
	var ka: Array = battle.roster.allies.map(func (a: Rika) -> String: return a.kind)
	ok = chk.call("v13 audit: a new shikigami never pushes out the untamed 魔虚罗 (%s)" % str(ka), ka.has("maho") and ka.size() == 2) and ok
	var ma: Rika = battle.roster.ally_of("maho")
	ga.hp = ga.max_hp
	ga.invuln = 5.0
	if ma != null:
		ma.life = 0.02
	_v12_run({}, 4)
	ok = chk.call("v13 audit: the ritual's price cannot be dashed through (%.0f of %.0f)" % [ga.max_hp - ga.hp, ga.max_hp], ga.max_hp - ga.hp >= ga.max_hp * 0.4) and ok
	await _v12_fresh("sukuna_yuji")
	var gb: Gojo = battle.gojo
	var sb: Sukuna = battle.sukuna
	_v12_face(10.0)
	battle._start_shrine(sb, 1.0)
	sb.arm_hp["l"] = 0.0
	gb.dom = 100.0
	gb.ce = gb.max_ce
	battle.player_domain_cast()
	ok = chk.call("v13 audit: meeting a shrine cast at full power, the 15-finger one still loses (domain '%s', burnout %.1f)" % [battle.domain, gb.burnout],
		battle.domain == "shrine" and gb.burnout > 0.0) and ok
	await _v12_fresh("sukuna_yuji")
	var gc: Gojo = battle.gojo
	var sc: Sukuna = battle.sukuna
	_v12_face(12.0)
	gc.dom = 100.0
	gc.ce = gc.max_ce
	gc.invuln = 99.0
	battle.player_domain_cast()
	sc.stunned = 0.0
	sc.hitstun = 0.0
	sc.dom = 100.0
	var answered:= false
	for i in 420:
		battle.test_input = {}
		battle.step(1.0 / 60.0)
		if int(battle.stats.get("clash", 0)) > 0:
			answered = true
			break
	ok = chk.call("v13 audit: with his gauge full he answers the player's 伏魔御厨子 with his own (clash %s, domain '%s')" % [str(answered), battle.domain], answered) and ok
	await _v12_fresh("yuta")
	_v12_face(8.0)
	_v12_run({"red": true}, 1)
	_v12_run({}, 40)
	var had_rika: bool = battle.roster.rika != null
	battle.gojo.hp = 0.0
	battle.gojo.die()
	battle._on_player_killed("dismantle", battle.sukuna)
	while battle.state != "end" or not battle.book.result_sent:
		battle.step(1.0 / 60.0)
	start_replay()
	await get_tree().process_frame
	var rp:= replay
	replay.close()
	await get_tree().process_frame
	ok = chk.call("v13 audit: a replay with 里香 in it closes cleanly (had 里香 %s, replay gone %s, the fight's view back %s)" % [str(had_rika), str(not is_instance_valid(rp)), str(battle.vm.visible or battle.state == "end")],
		had_rika and not is_instance_valid(rp)) and ok
	ok = (await _selftests_v13_1(chk)) and ok
	return ok
func _selftests_v13_1(chk: Callable) -> bool:
	var ok:= true
	var near:= func (a: float, b: float, tol: float) -> bool: return absf(a - b) <= tol
	var dist:= {}
	for k: String in ["toji", "higuruma"]:
		await _v12_fresh(k)
		var gs: Gojo = battle.gojo
		var p0:= gs.position
		_v12_run({"move": Vector2(0, -1)}, 20)
		dist[k] = Vector2(gs.position.x - p0.x, gs.position.z - p0.z).length()
	var spd: Array = []
	for k: String in Kits.ORDER:
		spd.append(float(Kits.DEF[k]["speed"]))
	ok = chk.call("v13.1 speeds by physique: %s m/s; in 0.33 s 甚尔 covers %.1f m, 日车 %.1f m" % [str(spd), float(dist["toji"]), float(dist["higuruma"])],
		float(dist["toji"]) > float(dist["higuruma"]) * 1.7 and spd.max() >= 22.0 and spd.min() <= 11.0) and ok
	var ready_ok:= true
	var names: Array[String] = []
	for k: String in Kits.ORDER:
		await _v12_fresh(k)
		var gk: Gojo = battle.gojo
		var want: Array = Kits.DEF[k].get("ready", [])
		var got_p:= gk.ready_for("purple")
		var got_d:= gk.ready_for("domain")
		if ("purple" in want) != got_p or (("domain" in want) and not got_d):
			ready_ok = false
		if got_p or got_d:
			names.append(k)
	ok = chk.call("v13.1 ready from the first second: %s (五条悟 and the rest still build their gauges)" % str(names), ready_ok and not names.has("gojo")) and ok
	await _v12_fresh("kashimo")
	_v12_run({"purple": true}, 1)
	_v12_run({}, 60)
	ok = chk.call("v13.1 鹿紫云 opens 幻兽琥珀 at the start of the fight (%.1f s left)" % battle.gojo.amber_t, battle.gojo.amber_t > 10.0) and ok
	await _v12_fresh("higuruma")
	var ev0: float = battle.roster.evidence()
	battle.stats["time"] = 45.0
	var ev1: float = battle.roster.evidence()
	ok = chk.call("v13.1 the court weighs the evidence: at the start %.2f (death %.0f%% on normal), after 45 s %.2f (death 70%%)" % [ev0, 70.0 * ev0, ev1],
		ev0 < 0.2 and near.call(ev1, 1.0, 0.001)) and ok
	await _v12_fresh("kashimo")
	battle.sukuna.phase = 2
	battle._spawn_mahoraga()
	var mh: Mahoraga = battle.mahoraga
	mh._rising = 0.0
	mh.position.y = 0.0
	for i in 3:
		mh.invuln = 0.0
		battle.roster.deal(mh, 10.0, "blue", Vector3.ZERO, 0.0, -1.0, Vector3.INF, "放电")
	mh.invuln = 0.0
	battle.roster.deal(mh, 10.0, "purple", Vector3.ZERO, 0.0, -1.0, Vector3.INF, "电磁炮")
	_v12_run({}, 2)
	var lbl: String = hud._adapt_lbl.text
	ok = chk.call("v14 放电 / 电磁炮 have independent clocks: " + lbl,
		mh.adapt.has("放电") and mh.adapt.has("电磁炮") and not mh.adapt.has("purple")
		and near.call(mh.adapt_mult("放电"), 1.0, 0.001) and lbl.contains("放电") and lbl.contains("电磁炮") and not lbl.contains("茈")) and ok
	await _v12_fresh("toji")
	ok = chk.call("v13.1 甚尔's blows are 「%s」 to the wheel, 天逆鉾 its own" % battle.roster.tech_label("melee", ""), battle.roster.tech_label("melee", "") == "游云") and ok
	await _v12_fresh("gojo")
	battle.sukuna.phase = 2
	battle._spawn_mahoraga()
	var mg: Mahoraga = battle.mahoraga
	mg._rising = 0.0
	mg.position.y = 0.0
	mg.invuln = 0.0
	battle._deal(mg, 10.0, "purple", Vector3.ZERO, 0.0)
	ok = chk.call("v14 茈 starts analysis at first contact", mg.adapt_label("purple") == "茈" and mg.adapt.has("purple") and int(mg.adapt_lv.get("purple", 0)) == 0) and ok
	ok = chk.call("v13.1 五条悟's gauge does not fill by itself (%.1f after the start)" % mg.player.tech, battle.gojo.tech < 1.0) and ok
	await _v12_fresh("toji")
	var gt: Gojo = battle.gojo
	_v12_run({"purple": true}, 1)
	_v12_run({}, 30)
	var after_use:= gt.tech
	_v12_run({}, 240)
	ok = chk.call("v13.1 the 紫槽 fills by itself after 游云·全力 (%.0f → %.0f in 4 s; full in ~60 s)" % [after_use, gt.tech],
		after_use < 5.0 and near.call(gt.tech - after_use, 4.0 * Gojo.TECH_PASSIVE, 1.5)) and ok
	_v12_run({"purple": true}, 1)
	var pr: String = hud._prompt.text
	ok = chk.call("v13.1 pressing it too early says why on screen: 「%s」" % pr, pr.begins_with("游云：紫槽未满")) and ok
	await _v12_fresh("kashimo")
	var gk2: Gojo = battle.gojo
	gk2.amber_t = -2.0
	ok = chk.call("v13.1 after 幻兽琥珀: 「%s」" % gk2.why_not("purple"), gk2.why_not("purple") == "一生只能用一次，已经用过了") and ok
	return ok
func _v13_only() -> void:
	var check:= func (name: String, cond: bool) -> bool:
		print("SELFTEST %s %s" % ["PASS" if cond else "FAIL", name])
		return cond
	var ok: bool = await _selftests_v13(check)
	if battle:
		hud.unbind()
		battle.queue_free()
		battle = null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.2).timeout
	print("V13TEST DONE ok=%s" % str(ok))
	get_tree().quit(0 if ok else 1)

func _test_maho(kit: String, d:= 1) -> Mahoraga:
	await _v12_fresh(kit, 300, d)
	battle.sukuna.phase = 2
	battle.sukuna.stunned = 99.0
	battle._spawn_mahoraga()
	var m:= battle.mahoraga
	m._rising = 0.0
	m.think_t = 60.0
	var g:= battle.gojo
	g.position = Vector3(0,0,7)
	g.yaw = PI
	g.look_yaw = PI
	g.look_pitch = 0.0
	m.position = Vector3(0,0,0)
	g.aim_target = m
	m.invuln = 0.0
	return m

func _v14_suite() -> void:
	Settings.sfx_volume = 0.0
	var results:= [0,0]
	var check:= func (title: String, ok: bool):
		results[0 if ok else 1] += 1
		print("V14 ", "PASS " if ok else "FAIL ",title)
	for entry in [["sukuna_megumi", "世界斩"], ["angel", "雅各布的天梯"], ["yuta", "纯爱炮"], ["kashimo","电磁炮"], ["sukuna_true","开"],["sukuna_yuji","开 · 火海"],["megumi","满象"],["higuruma","处刑人之剑"],["gojo","虚式「茈」"],["gojo","无限制「茈」"],["gojo","120%「茈」"],["yutajo","赫"],["toji","游云"],["yuji","黑闪"],["sukuna_yuji","伏魔御厨子"],["sukuna_true","解"],["sukuna_true","捌"],["gojo","最大输出「苍」"]]:
		var target:= await _test_maho(entry[0])
		var p:= battle.gojo
		var sys:= battle.roster
		target.hp = 1.0
		match entry[1]:
			"世界斩": sys.player_world(p)
			"雅各布的天梯":
				battle.sukuna.position = target.position + Vector3(1.8,0,0)
				sys.jacobs_ladder(p)
			"纯爱炮":
				p.rika_t = 10.0
				sys.pure_love(p)
			"电磁炮": sys.railgun(p)
			"开": sys._fuga_burst(target.position)
			"开 · 火海": sys._dot(target,20,"purple","开 · 火海","开")
			"满象": sys._elephant_land(target.position)
			"处刑人之剑": sys.sword_kill(target)
			"虚式「茈」", "120%「茈」":
				battle.spawn_purple(p,false,entry[1].begins_with("120"))
				_v12_run({},18)
			"无限制「茈」": battle.spawn_purple_unlimited_at(target.center(),Vector3.FORWARD)
			"赫": battle.spawn_red(p); _v12_run({},20)
			"游云","黑闪":
				target.position = p.position + p.forward()*1.8
				battle.player_melee(p,p.melee_hit(0),entry[1] == "黑闪")
			"伏魔御厨子": sys._pshrine_open(); sys._pshrine_tick(0.23)
			"解": sys.player_dismantle(p); _v12_run({},7)
			"捌":
				target.position = p.position + p.forward()*1.8
				sys.player_cleave(p)
			"最大输出「苍」": battle._blue_max_collapse({"r":2.5,"pos":target.center(),"pow":1.0})
		hud.update_battle(battle,0.04)
		check.call("%s / %s => %s" % [entry[0], entry[1], hud._adapt_lbl.text], not target.alive and battle.stats.get("maho_finish","") == entry[1] and hud._adapt_lbl.text.contains(entry[1]))
	var m:= await _test_maho("sukuna_true")
	m.hp = 180.0
	battle.roster.deal(m,1.0,"purple",Vector3.ZERO,0.0,-1.0,Vector3.INF,"世界斩")
	m.invuln = 0
	battle.roster._dot(m,1000,"purple","开 · 火海","开")
	_v12_run({},1)
	check.call("shared slot, independent phenomenon, lethal tick",m.adapt.has("开") and m.adapt.has("世界斩") and not m.adapt.has("purple") and battle.maho_finish == "开 · 火海" and hud._announce.text.contains("开 · 火海"))
	m = await _test_maho("gojo")
	battle._deal(m,1.0,"blue",Vector3.ZERO,0.0,Vector3.INF,-1.0,"最大输出「苍」")
	battle._deal(m,1.0,"blue",Vector3.ZERO,0.0,Vector3.INF,-1.0,"苍")
	check.call("Blue variants share the attraction clock",m.adapt.size()==1 and m.adapt.has("blue"))
	var sample_work:= []
	for rate in [30,60,120]:
		m = await _test_maho("gojo")
		m.contact("purple")
		for frame in 2*rate:
			m._analyse(1.0/rate)
		sample_work.append(m.adapt.purple.work)
	check.call("stable timing at 30, 60 and 120 Hz",absf(sample_work[0]-sample_work[2]) < 0.002)
	m = await _test_maho("gojo")
	for i in 600:
		m._analyse(1.0/60.0)
	check.call("idle yields no progress",m.wheel_turns == 0 and m.adapt.is_empty())
	m.hp = 100.0
	for i in 100:
		m.contact("melee")
	m.contact("purple")
	check.call("same-frame hits cannot turn the wheel",m.wheel_turns == 0 and m.hp == 100.0)
	for i in 120:
		m._analyse(1.0/60.0)
	check.call("complexity, first turn, regeneration",m.adapt_lv.melee == 1 and m.adapt_lv.purple == 0 and absf(m.hp - (100.0 + m.max_hp*0.085)) < 0.1)
	for i in 540:
		m._analyse(1.0/60.0)
	var protected_hp:= m.hp
	var prior_v:= m.vel
	var blocked:= battle._deal(m,5000.0,"melee",Vector3(6,3,4),1.0)
	check.call("full adaptation stops damage and knockback",m.alive and m.hp == protected_hp and m.vel == prior_v and blocked == 0.0 and m.adapt_mult("melee") == 0)
	var unadapted:= battle._deal(m,10.0,"red",Vector3.ZERO,0.0)
	check.call("new phenomenon still lands",unadapted > 0.0 and m.hp < protected_hp)
	for i in 190:
		m.contact("melee","",true)
		m._analyse(1.0/60.0)
	check.call("renewed contact beyond immunity",m.adapt_lv.melee > 4 and m.hp > protected_hp)
	m = await _test_maho("yuji")
	m.contact("A","",false,6.0)
	m.contact("B","",false,6.0)
	m.contact("C","",false,6.0)
	for i in 102:
		if i%12 == 0:
			m.contact("B")
		m.contact("C","",true)
		m._analyse(1.0/60.0)
	var a1:= float(m.adapt.A.work) + int(m.adapt_lv.A)
	var a2:= float(m.adapt.B.work) + int(m.adapt_lv.B)
	var a3:= float(m.adapt.C.work) + int(m.adapt_lv.C)
	check.call("frequency / duration %.3f %.3f %.3f" % [a1,a2,a3],a2 > a1 and a3 > a1)
	for k in ["gojo","toji"]:
		m = await _test_maho(k)
		for i in 120:
			m._track_pursuit(1.0/60)
			m._analyse(1.0/60)
		check.call("stationary target "+k,not m.adapt.has("speed"))
		for i in 240:
			m.player.position.z += 0.33
			m.tick(1.0/60)
		check.call("real chase "+k+" speed "+str(m.speed),m.speed > 5.4 and m.position.z > 22.0 and not m.inf_adapted)
	m = await _test_maho("gojo")
	m.player.invuln = 0.0
	m.position = m.player.position + Vector3(0,0,-2)
	m.face_now(m.player.position)
	battle.enemy_melee(m,{"dmg":50.0,"range":4.0,"angle":130.0,"kind":"blade","knock":2.0,"stun":0.6,"pierce":false})
	check.call("infinity starts only on actual block",m.adapt.has("infinity") and not m.inf_adapted)
	for i in 1500:
		m._analyse(1.0/60.0)
	check.call("infinity unlock",m.inf_adapted)
	battle._start_void()
	_v12_run({},160)
	check.call("no automatic void break at 2.5s",battle.domain == "void" and m.adapt.has("无量空处"))
	var rc:= Recorder.new()
	rc.start()
	var prop:= Node3D.new()
	battle.add_child(prop)
	rc.track(prop,"car",{})
	prop.free()
	rc.snap(battle,true)
	var data:= Recorder.decode(rc.frames[0])
	check.call("freed prop removed before snapshot",rc._live.is_empty())
	check.call("replay wheel and HP", data.f[2].wheel.z > 0 and absf(data.f[2].hp-m.hp) < 0.1)
	await _v12_fresh("yutajo")
	_v12_face(8.0)
	var body:= battle.gojo
	battle.sukuna.stunned = 0.0
	var life:= body.hp
	_v12_run({"sdomain":true,"purple":true},1)
	check.call("recording + Purple",body.infinity_on() and body.action == "purple" and body.hp == life and body.cd.sdomain > 20 and battle.sukuna.stunned > 1.5)
	_v12_run({},97)
	check.call("Purple cast",battle.stats.purple == 1 and body.tech < 20)
	body.dom = 100
	battle.sukuna.stunned = 5
	body.end_action()
	_v12_run({"domain":true},1)
	_v12_run({},40)
	check.call("Yuta void", battle.domain == "void")
	for k in ["sukuna_true","sukuna_yuji","sukuna_megumi"]:
		await _v12_fresh(k)
		var pl:= battle.gojo
		pl.start_burnout()
		_v12_run({"atk_held":true},12)
		_v12_run({"atk_held":true,"heal":true},1)
		_v12_run({},16)
		pl.dom = 100
		var fixed: bool = pl.ready_for("domain") and pl.burnout <= 0.0 and battle.stats.repairs == 1
		_v12_run({"domain":true},1)
		_v12_run({},70)
		check.call("player repair and re-open "+k,fixed and battle.domain == "pshrine")
	await _v12_fresh("gojo")
	var boss:= battle.sukuna
	boss.stunned = 0
	boss.knows_repair = true
	for i in 2:
		boss.start_burnout(10.0)
		boss.think_t = 0.0
		boss.end_action()
		for frame in 550:
			_v12_run({},1)
			if boss.repair_count == i+1 and boss.action != "repair":
				break
		var fixed: bool = boss.burnout == 0 and boss.repair_count == i+1
		boss.dom = 100
		boss._start("domain")
		_v12_run({},82)
		check.call("boss repair + shrine %d" % (i+1),fixed and battle.domain == "shrine")
		battle._end_domain()
	hud.unbind()
	battle.queue_free()
	battle = null
	await get_tree().process_frame
	Sfx.shutdown()
	rc = null
	await get_tree().create_timer(0.48).timeout
	print("V14 DONE ",results)
	get_tree().quit(0 if results[1] == 0 else 1)

func _v15_tap(k: String, n:= 40) -> void:
	var inp:= {"move":Vector2.ZERO}
	inp[k] = true
	_v12_run(inp,1)
	_v12_run({"move":Vector2.ZERO},n)

func _v15_suite() -> void:
	Settings.sfx_volume = 0
	var results:= [0,0]
	var check:= func (title: String, ok: bool):
		results[0 if ok else 1] += 1
		print("V15 ","PASS " if ok else "FAIL ",title)
	check.call("28 playable fighters",Kits.ORDER.size()==28)
	for name_k in ["shoko","inumaki"]:
		await _v12_fresh(name_k)
		_v12_face(6.0)
		var g:= battle.gojo
		var sk:= battle.sukuna
		var h:= sk.hp
		g.hp = 450
		sk.stunned = 0.91
		_v15_tap("blue",24)
		check.call(name_k+" first skill", sk.hp<h if name_k=="shoko" else sk.stunned>1)
		sk.stunned = 99
		h = sk.hp
		_v15_tap("red")
		check.call(name_k+" second skill", (g.hp>450 and g.recovery>0) if name_k=="shoko" else (sk.hp<h and g.strain>39))
		_v12_face(6.0)
		h = sk.hp
		if name_k=="inumaki":
			g.strain = 65
		_v15_tap("purple",50)
		check.call(name_k+" finisher "+str(h-sk.hp),sk.hp<h and (g.hp>920 if name_k=="shoko" else g.silenced>0 and not g.ready_for("blue")))
		if name_k=="inumaki":
			_v15_tap("sdomain")
			check.call("throat recovery",g.strain==0 and g.silenced==0)
	for k in ["sukuna_megumi","megumi"]:
		await _v12_fresh(k)
		var g:= battle.gojo
		var sk:= battle.sukuna
		sk.position = Vector3.ZERO
		g.position = Vector3(0,0,26)
		g.yaw = PI
		g.look_yaw = PI
		battle.roster.summon_ally(g,"maho")
		var a:= battle.roster.ally_of("maho")
		check.call(k+" wheel + world-space model",a.rig.extras.has("wheel") and a.get_parent()==battle)
		_v12_run({"move":Vector2.ZERO},65)
		var before:= a.position
		g.position = Vector3(2,0,58)
		g.look_yaw = -1.57
		_v12_run({"move":Vector2.ZERO},1)
		check.call(k+" independent movement",a.position.distance_to(before)<=0.26 and a.dist_to(sk)<14)
		_v12_run({"move":Vector2.ZERO},150)
		check.call(k+" attack without returning "+str(a.dist_to(sk)),sk.hp<sk.max_hp and a.dist_to(sk)<7 and a.dist_to(g)>25)
	for k in ["sukuna_yuji","sukuna_megumi","sukuna_true","yuji"]:
		await _v12_fresh(k)
		var g:= battle.gojo
		Voice._on_phrase("龙鳞")
		Voice._on_phrase("龙鳞")
		check.call(k+" distinct phrases",not g.chant.has("slash"))
		Voice._on_phrase("反发")
		check.call(k+" two phrases",g.chant.get("slash",{}).get("lv",0)==1)
		Voice._on_phrase("成双之流星")
		check.call(k+" full chant",g.chant.get("slash",{}).get("lv",0)==2)
		if k=="yuji":
			battle.roster.yuji_dismantle(g)
		else:
			battle.roster.player_dismantle(g)
			check.call(k+" cd "+str(g.cd_max("blue")),g.cd_max("blue")<0.75)
		check.call(k+" buff spent",not g.chant.has("slash") and battle.stats.get("chants_used",0)==1)
		if k in ["sukuna_yuji","sukuna_megumi"]:
			var saved:= g.rig
			g.arm_hp.l = 0
			g.hp = 42
			g.burnout = 8
			check.call(k+" button",battle.hud._btn_centers.has("reform"))
			_v15_tap("reform",2)
			check.call(k+" full restoration",g.hp==2100.0 and g.arm_hp.l==Gojo.ARM_MAX and g.burnout==0 and g.kit=="sukuna_true" and g.rig!=saved)
			check.call(k+" once",not battle.restart_body(true) and not battle.hud._btn_centers.has("reform"))
	await _v12_fresh("yutajo")
	var y:= battle.gojo
	battle.stats.time = 299.97
	_v12_run({"move":Vector2.ZERO},1)
	check.call("299.986s active",not y.immobile)
	_v12_run({"move":Vector2.ZERO},1)
	var mark:= y.position
	y.vel = Vector3(8,0,-21)
	_v12_run({"move":Vector2.ONE,"blink":true,"atk":true,"red":true,"jump":true},45)
	check.call("300s immobilized",y.immobile and y.position==mark and y.vel==Vector3.ZERO and y.action=="" and not y.infinity_on())
	for k in ["megumi","inumaki","toji","maki","shoko"]:
		await _v12_fresh(k)
		var g:= battle.gojo
		g.bf_chain = 1
		check.call(k+" one black flash",g.awaken_chance()==0)
		g.bf_chain = 2
		g.try_awaken(0.0)
		var eligible: bool = k in ["megumi","inumaki"]
		check.call(k+" CE and native RCT gate",g.awakened==eligible and (not eligible or Kits.DEF[k].heal.is_empty()))
		if eligible:
			g.hp = 250
			_v15_tap("heal",60)
			check.call(k+" awakened heal",g.hp>250 and g.has_slot("heal") and battle.hud._btn_centers.has("heal"))
	for k in ["sukuna_yuji","sukuna_true"]:
		await _v12_fresh(k)
		var sk:= battle.sukuna
		var r:= 38.0 if k=="sukuna_true" else 32.0
		battle.roster._fuga_burst(sk.position+Vector3.RIGHT*(r+2))
		check.call(k+" outside fire radius",sk.hp==sk.max_hp)
		battle.roster._fuga_burst(sk.position+Vector3.RIGHT*(r-1))
		check.call(k+" blast "+str(sk.max_hp-sk.hp),sk.max_hp-sk.hp>=700)
	await _v12_fresh("yuji")
	var victim:= battle.gojo
	battle._fuga_explode(victim.position+Vector3.RIGHT*28)
	check.call("enemy blast at 28m "+str(victim.max_hp-victim.hp),victim.hp<victim.max_hp)
	await _v12_fresh("megumi")
	_v12_face(1.85)
	var trainee:= battle.gojo
	var trainer:= battle.sukuna
	battle.player_melee(trainee,trainee.melee_hit(0),true)
	check.call("opening black flash",trainee.bf_chain==1 and not trainee.awakened)
	trainer.invuln = 0
	battle.player_melee(trainee,trainee.melee_hit(1),true)
	check.call("second black flash",trainee.bf_chain==2 and (trainee.awakened or is_equal_approx(trainee.awaken_chance(),0.36)))
	trainer.invuln = 0
	battle.player_melee(trainee,trainee.melee_hit(2),false)
	check.call("ordinary hit ends chain",trainee.bf_chain==0)
	await _v12_fresh("sukuna_yuji")
	_v12_face(31)
	var actor:= battle.gojo
	battle.roster.player_fuga(actor)
	_v12_run({"move":Vector2.ZERO},85)
	check.call("fire projectile and impact",battle.roster.fires.size()==1 and battle.roster.shots.is_empty())
	await _v12_fresh("gojo")
	for color in ["blue","red","purple"]:
		battle.fx.vortex(Vector3.UP,color,1.5,0.5,Vector3.FORWARD)
		_v12_run({"move":Vector2.ZERO},20)
	check.call("mesh pool",battle.fx.whirl.get_surface_count()==1 and battle.fx.flare.get_surface_count()==1)
	var maho:= await _test_maho("gojo")
	var foe:= battle.sukuna
	var hero:= battle.gojo
	foe.hp = foe.max_hp*0.13
	var guarded:= battle.restart_chance()
	maho.alive = false
	var urgent:= battle.restart_chance()
	hero.burnout = 2.0
	var burnt:= battle.restart_chance()
	for slot in hero.cd:
		hero.cd[slot] = 5
	var cooling:= battle.restart_chance()
	hero.hp *= 0.1
	var tired:= battle.restart_chance()
	foe.hp = foe.max_hp*0.28
	check.call("risk "+str([urgent,guarded,burnt,cooling,tired,battle.restart_chance()]),urgent>0.8 and urgent>guarded and urgent>burnt and burnt>cooling and cooling>tired and tired>battle.restart_chance())
	foe.hp = foe.max_hp*0.08
	foe.soul = 125
	foe.arm_hp.r = 0
	hero.burnout = 0
	hero.hp = hero.max_hp
	for slot in hero.cd:
		hero.cd[slot] = 0
	for i in 8:
		battle._consider_restart(4.0)
	check.call("AI emergency restart",foe.reformed and foe.hp==foe.max_hp and foe.soul==0 and foe.arm_hp.r==Sukuna.ARM_MAX and not battle.restart_body(false))
	await _v12_fresh("sukuna_megumi")
	battle.roster.summon_ally(battle.gojo,"maho")
	_v12_run({"move":Vector2.ZERO},45)
	var before_t:= battle.rec.clock
	_v12_run({"move":Vector2.ZERO},20)
	battle.restart_body(true)
	battle.restart_body(false)
	_v12_run({"move":Vector2.ZERO},35)
	var after_t:= battle.rec.clock
	_v12_run({"move":Vector2.ZERO},16)
	battle._finish(false)
	_v12_run({"move":Vector2.ZERO},320)
	start_replay()
	await get_tree().process_frame
	for stamp in [before_t,after_t,before_t,after_t]:
		replay.seek(stamp)
		replay._apply_frame()
		var mode_flag: bool = stamp==after_t
		check.call("replay at "+str(stamp)+" "+str(replay._forms),replay._forms==[mode_flag,mode_flag] and replay._rigs[3]!=null and replay._rigs[3].extras.has("wheel"))
	replay.close()
	await get_tree().process_frame
	hud.unbind()
	battle.queue_free()
	battle = null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.48).timeout
	print("V15 DONE ", results)
	get_tree().quit(0 if results[1]==0 else 1)


const KingAPI:= preload("res://scripts/king.gd")
var ai_entry: Button
var keybox: LineEdit
var models: OptionButton
var efforts: OptionButton
var api_info: Label
var model_request: HTTPRequest
var ask_key:= ""
func _ai_menu() -> void:
	var p:= _panel("模型设置    /    新宿决战",[])
	panels["ai"] = p
	var outer:VBoxContainer=p.get_node("VBoxContainer/Body")
	p.get_node("VBoxContainer/Title").add_theme_font_size_override("font_size",30)
	page=_stack(outer,828,clampf(menu_root.size.y-290,285,450))
	var v:=page.get_child(0) as VBoxContainer
	_source_controls(v)
	var note:= Label.new()
	note.add_theme_font_size_override("font_size",19)
	note.add_theme_color_override("font_color",Color("a9cedf"))
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	note.text="下滑分别设置战术、对白、裁判、终幕与评价。只发送文字战况、发言和条款。提示词保存在手机，密钥与配对码只存本次会话。"
	v.add_child(note)
	var input:= HBoxContainer.new()
	input.add_theme_constant_override("separation",10)
	v.add_child(input)
	keybox = LineEdit.new()
	keybox.secret = true
	keybox.max_length = 256
	keybox.placeholder_text = "粘贴 DeepSeek API Key"
	keybox.custom_minimum_size = Vector2(554,58)
	keybox.add_theme_font_size_override("font_size",22)
	keybox.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	input.add_child(keybox)
	var refresh:= _button("获取模型",_load_models)
	refresh.custom_minimum_size = Vector2(212,56)
	input.add_child(refresh)
	model_request = HTTPRequest.new()
	model_request.max_redirects = 0
	model_request.timeout = 9
	model_request.body_size_limit = 65536
	model_request.request_completed.connect(_models_received)
	add_child(model_request)
	for title in ["DeepSeek 默认","默认思考强度"]:
		var row:= HBoxContainer.new()
		v.add_child(row)
		var lbl:= Label.new()
		lbl.text = title
		lbl.custom_minimum_size.x = 170
		lbl.add_theme_font_size_override("font_size",23)
		row.add_child(lbl)
		var picker:= OptionButton.new()
		picker.add_theme_font_size_override("font_size",22)
		picker.custom_minimum_size = Vector2(594,54)
		row.add_child(picker)
		if title=="DeepSeek 默认":
			models = picker
			for id in KingAPI.MODELS:
				picker.add_item(id)
		else:
			efforts = picker
			for caption in ["低   /   low      默认","高   /   high","最高   /   max"]:
				picker.add_item(caption)
	api_info = Label.new()
	api_info.add_theme_font_size_override("font_size",19)
	api_info.add_theme_color_override("font_color",Color("f5d392"))
	api_info.custom_minimum_size = Vector2(770,58)
	api_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_role_controls(v)
	outer.add_child(api_info)
	var btns:= HBoxContainer.new()
	btns.add_theme_constant_override("separation",13)
	outer.add_child(btns)
	for item in [["启用并返回",_enable_ai],["离线并清除",_disable_ai],["取消",_cancel_ai]]:
		var bt:= _button(item[0],item[1])
		bt.custom_minimum_size = Vector2(250,58)
		bt.add_theme_font_size_override("font_size",23)
		btns.add_child(bt)
func _open_ai() -> void:
	draft=Settings.profiles.duplicate(true)
	current_slot=-1
	_load_slot(0)
	source_pick.select(Settings.ai_base-1)
	codex_mode_pick.select(Settings.codex_via)
	pair_box.text=Settings.pairing
	page.scroll_vertical=0
	keybox.text = Settings.ai_key
	var idx:= -1
	for i in models.item_count:
		if models.get_item_text(i)==Settings.ai_model:
			idx = i
	if idx<0:
		models.add_item(Settings.ai_model)
		idx = models.item_count-1
	models.select(idx)
	efforts.select(maxi(0,KingAPI.EFFORT.find(Settings.ai_effort)))
	if Settings.codex_via==0:
		Settings.codex.ensure_ready()
	_refresh_codex_ui()
	if Settings.codex_via==0 and Settings.codex.available() and Settings.codex.login=="unknown":
		Settings.codex.check()
	api_info.text="默认每 5 秒更新战术。下滑可选独立模型及提示词。内置 Codex 可在软件内直接登录 ChatGPT，模型名留空时使用 CLI 默认值。"
	_show_panel("ai")
func _valid_key() -> bool:
	var k:= keybox.text.strip_edges()
	if k.length()<8 or not k.is_valid_ascii_identifier() and (" " in k or "\n" in k or "\r" in k or "\t" in k):
		api_info.text = "请填写完整的 DeepSeek API Key。"
		return false
	return true
func _load_models() -> void:
	if not _valid_key():
		return
	model_request.cancel_request()
	ask_key = keybox.text.strip_edges()
	api_info.text = "正在读取账户可用模型…"
	var err:= model_request.request("https://api.deepseek.com/models",PackedStringArray(["Authorization: Bearer "+ask_key]))
	if err!=OK:
		ask_key = ""
		api_info.text = "连接失败，可检查网络后重试。"
func _models_received(result: int,code: int,_h: PackedStringArray,data: PackedByteArray) -> void:
	if not panels.ai.visible or ask_key!=keybox.text.strip_edges():
		ask_key = ""
		return
	ask_key = ""
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200:
		api_info.text = "读取失败（%d）。请检查网络、API Key 和账户状态。"%code
		return
	var obj = JSON.parse_string(data.get_string_from_utf8())
	var ids:= []
	if obj is Dictionary and obj.get("data") is Array:
		for row in obj.data:
			if row is Dictionary and row.get("id") is String and row.id.begins_with("deepseek-") and row.id.length()<=54 and row.id not in ids:
				ids.append(row.id)
	if ids.is_empty():
		api_info.text = "账户暂未返回可用模型。"
		return
	var previous:= models.get_item_text(models.selected)
	models.clear()
	for id in ids:
		models.add_item(id)
	models.select(maxi(0,ids.find(previous)))
	api_info.text = "连接成功 · 已读取 %d 个可用模型。"%ids.size()
func _enable_ai() -> void:
	_stash()
	var base:=source_pick.selected+1
	var via:=[]
	for job in Settings.ROLES:
		var src:=int(draft.get(job,{}).get("source",0))
		via.append(base if src==0 else src)
	if 1 in via and not _valid_key():
		return
	var cvia:=codex_mode_pick.selected
	if 2 in via:
		if cvia==0:
			if not Settings.codex.available():
				api_info.text=Settings.codex.status_text()+"。可切到 Termux 备用方式或改用 DeepSeek。"
				return
			if not Settings.codex.usable():
				api_info.text=Settings.codex.status_text() if Settings.codex.login=="apikey" else "请先在上方登录 ChatGPT 账号，完成后再点「启用并返回」。"
				return
		elif pair_box.text.strip_edges().length()!=12 or not pair_box.text.strip_edges().is_valid_hex_number():
			api_info.text="请填写手机端脚本给出的 12 位配对码。"
			return
	Settings.ai_base=base
	Settings.codex_via=cvia
	Settings.profiles=draft.duplicate(true)
	Settings.pairing=pair_box.text.strip_edges() if (2 in via and cvia==1) else ""
	Settings.ai_key = keybox.text.strip_edges() if 1 in via else ""
	Settings.ai_model = models.get_item_text(models.selected)
	Settings.ai_effort = KingAPI.EFFORT[efforts.selected]
	Settings.ai_on = true
	Settings.save()
	_cancel_ai()
func _disable_ai() -> void:
	Settings.ai_on = false
	Settings.ai_key = ""
	Settings.pairing=""
	_cancel_ai()
func _cancel_ai() -> void:
	model_request.cancel_request()
	Settings.codex.cancel_login()
	ask_key = ""
	keybox.release_focus()
	keybox.clear()
	pair_box.clear()
	test_link.cancel_request()
	ai_entry.text = "模型 · "+("Codex CLI" if Settings.ai_base==2 else "DeepSeek") if Settings.ai_on else "模型设置 · 离线"
	_show_panel("select")


func _v16_suite() -> void:
	Settings.sfx_volume = 0
	var score:= [0,0]
	var ck:= func (title: String, ok: bool):
		score[0 if ok else 1]+=1
		print("V16 ","PASS " if ok else "FAIL ",title)
	_open_select()
	_open_ai()
	await get_tree().process_frame
	ck.call("credentials and low effort",keybox.secret and not Settings.ai_on and efforts.selected==0 and Settings.ai_effort=="low")
	ck.call("panel fits "+str(panels.ai.size),panels.ai.size.y<menu_root.size.y and panels.ai.size.x<=menu_root.size.x)
	keybox.text = "local-unit-test"
	ask_key = keybox.text
	_models_received(0,200,PackedStringArray(),JSON.stringify({"data":[{"id":"deepseek-flash"},{"id":"deepseek-v4-pro"}]}).to_utf8_buffer())
	models.select(1)
	efforts.select(2)
	_enable_ai()
	ck.call("session choice",Settings.ai_on and Settings.ai_effort=="max" and Settings.ai_model=="deepseek-v4-pro")
	_open_ai()
	_disable_ai()
	ck.call("cleared",keybox.text=="" and Settings.ai_key=="" and not Settings.ai_on)
	Settings.ai_model = "deepseek-flash"
	Settings.ai_effort = "low"
	var empty:= {"move":Vector2.ZERO}
	await _v12_fresh("gojo")
	var g:= battle.gojo
	var sk:= battle.sukuna
	_v12_face(17.0)
	var touch:= InputEventScreenTouch.new()
	touch.index = 6
	touch.position = hud._btn_centers.blue
	touch.pressed = true
	hud._input(touch)
	var drag:= InputEventScreenDrag.new()
	drag.index = 6
	drag.position = touch.position + Vector2(-90,-80)
	drag.relative = Vector2(-90,-80)
	hud._input(drag)
	var inp:= hud.read_input()
	ck.call("joystick is independent",inp.blue and inp.blue_held and inp.blue_axis.x<0 and inp.blue_axis.y<0 and inp.look==Vector2.ZERO)
	touch.pressed = false
	hud._input(touch)
	ck.call("touch release",hud.blue_finger<0)
	_v12_run({"blue":true,"blue_held":true},1)
	_v12_run({"blue_held":true},35)
	var z:= battle.blue_zone()
	var p: Vector3 = z.pos
	_v12_run({"blue_held":true,"blue_axis":Vector2.UP},15)
	ck.call("vertical steering",z.pos.y>p.y+2.0)
	p = z.pos
	_v12_run({"blue_held":true,"blue_axis":Vector2.LEFT},15)
	ck.call("horizontal steering",((z.pos as Vector3)-p).dot(Vector3(-cos(g.look_yaw),0,sin(g.look_yaw)))< -2)
	_v12_run(empty,1)
	p = z.pos
	var fuel:= g.ce
	_v12_run(empty,176)
	ck.call("sustain beyond 2.4s",z.pos==p and battle.blue_active() and g.ce<fuel-4)
	_v12_run({"blue":true},1)
	ck.call("tap dismiss",battle.blue_zone().is_empty())
	g.cd.blue = 0
	_v12_run({"blue":true,"blue_held":true},1)
	_v12_run({"blue_held":true},35)
	_v12_run(empty,2)
	_v12_run({"blue":true,"blue_held":true},1)
	_v12_run({"blue_held":true},24)
	ck.call("traction",battle.blue_zone().has("orbit"))
	_v12_run(empty,110)
	ck.call("one full circle",battle.stats.get("orbits")==1 and battle.blue_zone().is_empty())
	battle.max_begin(g,"blue")
	battle.max_release(g)
	g.ce = 0.01
	g.ce_delay = 1
	_v12_run(empty,2)
	ck.call("orb runs out",battle.blue_zone().is_empty() and g.ce>0 and g.ce<0.2)
	g.ce = 100
	battle.max_begin(g,"blue")
	battle.max_release(g)
	z = battle.blue_zone()
	sk.stunned = 0
	sk.hitstun = 0
	sk.think_t = 2.0
	battle._fuse_unlimited(z,{"vel":g.forward()})
	_v12_run(empty,3)
	ck.call("fusion + unique geometry",battle.stats.purple_unl==1 and battle.blue_zone().is_empty() and battle.projectiles.any(func(pr): return pr.get("unl",false) and pr.halo.mi.mesh==battle.fx.eclipse))
	await _v12_fresh("gojo")
	g = battle.gojo
	sk = battle.sukuna
	g.dom = 100
	sk.dom = 0
	_v12_run({"seal":true},1)
	ck.call("seal",g.seal and hud._btn_centers.has("seal"))
	_v12_run({"seal":true},1)
	ck.call("cancel seal",not g.seal)
	_v12_run({"seal":true},1)
	_v12_run({"domain":true},1)
	ck.call("zero cast",battle.domain=="void" and not g.seal and g.dom==0)
	ck.call("brain lock",sk.brain>=8.9 and sk.stunned>0.93 and sk.stunned<=1 and battle.sukuna_domain_power()==0)
	_v12_run(empty,66)
	ck.call("body unlocked, technique locked",sk.stunned<=0 and sk.brain>7.7)
	sk.dom = 100
	battle.enemy_domain_cast(sk)
	ck.call("void cannot be countercast after hit",battle.domain=="void")
	battle._end_domain()
	sk.brain = 0.01
	sk.stunned = 99
	_v12_run(empty,2)
	ck.call("brain recovers",battle.sukuna_domain_power()>0)
	for sealed in [false,true]:
		for first in [false,true]:
			await _v12_fresh("gojo")
			g = battle.gojo
			sk = battle.sukuna
			_v12_face(1.72)
			sk.face_now(g.position)
			var hp0:= sk.hp
			g.seal = sealed
			sk.start_action("rush")
			g.start_action("atk")
			var h:= {"dmg":50.0,"kind":"melee","range":2.4,"angle":90.0}
			for turn in 2:
				if (turn==0)==first:
					battle.punch(g,g.melee_hit(0),false)
				else:
					battle.enemy_melee(sk,h)
				battle.stats.time += 0.099
			ck.call("parry "+str([sealed,first]),sk.hp==hp0 and (g.hp<g.max_hp if sealed else g.hp==g.max_hp) and battle.pending_hits.is_empty() and not g.seal)
			ck.call("pay on punch",sk.ce<sk.max_ce and g.ce<g.max_ce)
	await _v12_fresh("gojo")
	g = battle.gojo
	sk = battle.sukuna
	_v12_face(1.72)
	sk.face_now(g.position)
	var before_strike:= sk.hp
	sk.start_action("rush")
	g.start_action("atk")
	battle.punch(g,g.melee_hit(0),false)
	battle.stats.time += 0.1
	battle.enemy_melee(sk,{"kind":"melee","dmg":44,"range":2.4,"angle":100})
	battle.stats.time += 0.105
	battle.flush_hits()
	ck.call("strict 100ms",g.hp<g.max_hp and sk.hp<before_strike and not battle.stats.has("parries"))
	g.ce = 0
	ck.call("empty CE falloff",battle._imbue(g,40)<0.55)
	g.ce = 100
	g.cd.heal = 5.0
	battle._black_flash(g,sk,sk.center())
	ck.call("RCT cooldown",g.cd.heal<3.5 and g.rct_focus==12)
	g.hp = 300
	g.cd.heal = 0
	g.end_action()
	sk.end_action()
	_v15_tap("heal",48)
	ck.call("RCT gain %.1f"%g.hp,g.hp>=300+0.28*g.max_hp)
	await _v12_fresh("gojo")
	g = battle.gojo
	sk = battle.sukuna
	_v12_face(2.0)
	Voice._on_phrase("位相")
	ck.call("chant begins",battle.is_chanting())
	battle._hit_player(sk,{"kind":"melee","mouth":true,"dmg":4},Vector3.ZERO)
	ck.call("interrupt via amplification",g.mute_time>0 and Voice._heard.is_empty() and not battle.is_chanting())
	_v12_run(empty,58)
	g.burnout = 5
	Voice._on_phrase("束缚")
	Voice._on_phrase("献出体力")
	battle._hit_player(sk,{"kind":"melee","mouth":true,"dmg":4},Vector3.ZERO)
	Voice._on_phrase("强化输出")
	ck.call("burnout normal mouth hit",battle.vow_step=="" and g.pact.is_empty() and battle.stats.chant_breaks==2)
	g.ce = 5
	ck.call("disadvantage threshold %.2f"%battle.risk_value(),battle.risk_value()>=62)
	sk.stunned = 0
	sk.hitstun = 0
	sk.end_action()
	battle.duel_tick(0.02)
	sk._free(0.02)
	ck.call("near taunt",battle.taunt_spoke and battle.taunt_t>1)
	sk.stunned = 99
	g.burnout = 0
	g.mute_time = 0
	var oldhp:= g.hp
	for w in ["束缚","献出体力","强化输出"]:
		Voice._on_phrase(w)
	ck.call("vow heard",g.power_ratio>1.2 and g.hp<oldhp and battle.overheard and sk.pact.is_empty())
	battle.pact_tick(16)
	ck.call("vow expiry",g.power_ratio==1 and g.pact.is_empty())
	_v12_face(21)
	for w in ["束缚","舍弃领域","提升速度"]:
		Voice._on_phrase(w)
	g.dom = 100
	ck.call("distant vow",not battle.overheard and g.pace_ratio>1.2 and not g.ready_for("domain"))
	await _v12_fresh("sukuna_true")
	g = battle.gojo
	sk = battle.sukuna
	g.ce = 100
	battle.roster._pshrine_open()
	_v12_run(empty,510)
	ck.call("player shrine beyond 8s",battle.domain=="pshrine" and absf(g.ce-(100.0-8.5*(6.5-3.75)))<0.2)
	g.ce = 0.01
	_v12_run(empty,1)
	ck.call("player shrine exhausts",battle.domain=="" and g.burnout>0)
	sk.ce = 150
	battle._start_shrine(sk,1)
	g.invuln = 60
	_v12_run(empty,525)
	ck.call("enemy shrine beyond 8s",battle.domain=="shrine" and absf(sk.ce-(150.0-8.75*(9.0-1.625)))<0.2)
	sk.ce = 0.01
	_v12_run(empty,1)
	ck.call("enemy shrine exhausts",battle.domain=="" and sk.burnout>0)
	var m:= await _test_maho("gojo")
	g = battle.gojo
	sk = battle.sukuna
	g.position.y = 2
	m.position.y = 0.2
	m.contact("blue")
	battle._hit_player(m,{"kind":"melee","dmg":31,"pierce":true},Vector3.ZERO)
	battle._deal(sk,15,"blue",Vector3.ZERO,0)
	var api:= KingAPI.new()
	battle.add_child(api)
	api.setup(battle)
	var snap:= api.snapshot()
	var data:= api.payload(snap)
	ck.call("telemetry aerial",snap["玩家"]["空中"] and snap["宿傩的魔虚罗"]["空中"])
	ck.call("maho damage adaptation",battle.maho_damage>0 and snap["宿傩的魔虚罗"]["适应"].size()==1 and snap["玩家"]["已对宿傩造成"]>0)
	ck.call("payload only text + tools",data.messages[1].content is String and data.tools.size()==6 and data.tools[0].type=="deepseek_web_search" and data.reasoning_effort=="low" and not "image_url" in JSON.stringify(data) and not "local-unit-test" in JSON.stringify(data))
	ck.call("speech allowlist",api.quote_only("禁止外泄[“宿傩说”：还敢来？]其他")=="还敢来？" and api.quote_only("宿傩说：不显示")=="" and api.quote_only("[“宿傩说”：截断")=="")
	var calls:= []
	for op in [["choose_action",{"action":"rush","speech":"[“宿傩说”：再来。]"}],["change_stat",{"stat":"power","delta":500}],["make_vow",{"cost":"hp","price":10,"gift":"speed","benefit":20,"seconds":12}]]:
		calls.append({"type":"function","function":{"name":op[0],"arguments":JSON.stringify(op[1])}})
	api.issued_ms = Time.get_ticks_msec()
	api.sent_t = battle.stats.time
	var response:= {"choices":[{"message":{"content":null,"tool_calls":calls}}]}
	api._response(0,200,PackedStringArray(),JSON.stringify(response).to_utf8_buffer())
	ck.call("tool output",api.last_spoken=="再来。" and battle.tactic=="rush" and battle.ai_boost==0.2 and sk.pace_ratio>1.15 and sk.pact_time==12)
	ck.call("stat cooldown",not api.adjust("hp",4))
	sk.stunned = 0
	sk.cd.rush = 0
	sk._think(6)
	ck.call("AI action",sk.action=="rush")
	api.issued_ms -= 13000
	api._response(0,200,PackedStringArray(),JSON.stringify(response).to_utf8_buffer())
	ck.call("stale response ignored",battle.tactic=="")
	api._response(0,401,PackedStringArray(),PackedByteArray())
	ck.call("error fallback",api.disabled and not api.busy and battle.state=="fight")
	hud.unbind()
	battle.queue_free()
	battle = null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.5).timeout
	print("V16 DONE ",score)
	get_tree().quit(0 if score[1]==0 else 1)


var agito_entry: Button
var say_entry: Button
var say_box: LineEdit
var say_note: Label
var say_mood: Label
var say_send: Button
var life_check:= ""
func _say_menu() -> void:
	say_entry = _button("发言",_say_open)
	say_entry.custom_minimum_size = Vector2(100,50)
	say_entry.add_theme_font_size_override("font_size",21)
	say_entry.add_theme_color_override("font_color",Color("bceaff"))
	say_entry.visible = false
	menu_root.add_child(say_entry)
	agito_entry = _button("颚吐",_call_agito)
	agito_entry.custom_minimum_size = Vector2(100,50)
	agito_entry.add_theme_font_size_override("font_size",19)
	agito_entry.add_theme_color_override("font_color",Color("dbb6ff"))
	agito_entry.hide()
	menu_root.add_child(agito_entry)
	for entry: Button in [say_entry,agito_entry]:
		for state in ["normal","hover","pressed"]:
			var style:=entry.get_theme_stylebox(state).duplicate() as StyleBoxFlat
			style.set_content_margin_all(4)
			entry.add_theme_stylebox_override(state,style)
	var pane:= _panel("战斗暂停   /   发言与束缚",[])
	panels.speech = pane
	pane.get_node("VBoxContainer/Title").add_theme_font_size_override("font_size",27)
	var style:= pane.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	style.bg_color = Color("0c1020f9")
	style.border_color = Color("91bdd4")
	pane.add_theme_stylebox_override("panel",style)
	var body:= pane.get_node("VBoxContainer/Body") as VBoxContainer
	body.add_theme_constant_override("separation",8)
	say_mood = Label.new()
	say_mood.add_theme_font_size_override("font_size",18)
	say_mood.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	say_mood.add_theme_color_override("font_color",Color("acdeea"))
	body.add_child(say_mood)
	say_mood.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	say_mood.custom_minimum_size.x=800
	var code_line:=Label.new()
	code_line.name="VowSource"
	code_line.custom_minimum_size.x=800
	code_line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	code_line.max_lines_visible=2
	code_line.add_theme_color_override("font_color",Color("b4c4f7"))
	code_line.add_theme_font_size_override("font_size",16)
	body.add_child(code_line)
	say_box = LineEdit.new()
	say_box.custom_minimum_size = Vector2(800,52)
	say_box.add_theme_font_size_override("font_size",24)
	say_box.max_length = 240
	say_box.clear_button_enabled = true
	say_box.placeholder_text = "直接说话，或输入 [束缚：重置领域冷却，换输出提升40%]"
	say_box.text_submitted.connect(func(_line): _say_submit())
	say_box.text_changed.connect(func(_line): _say_reset())
	body.add_child(say_box)
	say_note = Label.new()
	say_note.custom_minimum_size.x = 800
	say_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	say_note.add_theme_font_size_override("font_size",18)
	say_note.add_theme_color_override("font_color",Color("ffd19a"))
	body.add_child(say_note)
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation",14)
	body.add_child(row)
	for entry in [["插入束缚",_say_template],["取消",_say_cancel],["发送",_say_submit]]:
		var btn:= _button(entry[0],entry[1])
		btn.custom_minimum_size = Vector2(257,48)
		btn.add_theme_font_size_override("font_size",22)
		row.add_child(btn)
		say_send = btn
func _say_reset() -> void:
	life_check = ""
	say_send.text = "发送"
	if battle and battle.can_propose():
		say_note.text = "括号外的话宿傩能听见。可写代价、触发条件和收益，数字可交给模型补全。"
	else:
		say_note.text = "离线对战 · 发言影响宿傩心境。可在模型设置里启用束缚裁判。"
func _say_template() -> void:
	if "[束缚" not in say_box.text:
		say_box.text = say_box.text.left(234)+"[束缚：]"
	_say_reset()
	say_box.grab_focus()
	say_box.caret_column = maxi(0,say_box.text.length()-1)
func _say_open() -> void:
	if not battle or get_tree().paused or battle.state!="fight" or battle.gojo.kit=="mahoraga" or replay or hud.editing:
		return
	get_tree().paused = true
	Voice.stop()
	hud.reset_input()
	say_entry.hide()
	say_box.clear()
	_say_reset()
	var b:= battle
	say_mood.text = "宿傩   愤怒 %d     欣赏 %d     玩心 %d     /     %s"%[roundi(b.anger),roundi(b.respect),roundi(b.playfulness),b.vow_report if b.vow_report!="" else "对话中"]
	var visible_rule:=say_mood.get_parent().get_node("VowSource") as Label
	visible_rule.visible=b.vow_source!=""
	visible_rule.text="上次生效代码  "+b.vow_source.left(160)
	_show_panel("speech")
	say_box.grab_focus()
func _say_submit() -> void:
	if not battle or not panels.speech.visible:
		return
	var words:= say_box.text.strip_edges()
	var parts:= battle.parse_line(words)
	if parts.has("terms") and battle.asks_life(parts.terms) and life_check!=words:
		life_check = words
		say_note.text = "本局角色将在约定时间到期时阵亡。仅在明确以生命为代价时确认。"
		say_send.text = "确认押上生命"
		return
	var err:= battle.submit_words(words,words==life_check and life_check!="")
	if err!="":
		say_note.text = err
		return
	_say_cancel()
func _say_cancel() -> void:
	say_box.release_focus()
	DisplayServer.virtual_keyboard_hide()
	say_box.clear()
	life_check = ""
	hud.reset_input()
	_resume()
func _say_frame() -> void:
	if not say_entry:
		return
	var allow: bool = battle and not (battle.lab and battle.lab.piloting) and not battle.summer and battle.state=="fight" and not get_tree().paused and not replay and not hud.editing and battle.gojo.kit!="mahoraga"
	say_entry.visible = allow
	agito_entry.visible = allow and battle.gojo.kit=="sukuna_megumi"
	if agito_entry.visible:
		var pet:= battle.roster.ally_of("agito")
		agito_entry.scale = Vector2.ONE*hud._scale
		agito_entry.position = hud.top_slots.agito.position
		agito_entry.size = hud.top_slots.agito.size/hud._scale
		agito_entry.text = "在场 %d"%ceili(pet.life) if pet else ("冷却 %d"%ceili(battle.agito_cool) if battle.agito_cool>0 else "颚吐")
	if allow:
		var sc:= hud._scale
		say_entry.scale = Vector2.ONE*sc
		say_entry.position = hud.top_slots.say.position
		say_entry.size = hud.top_slots.say.size/sc
	if panels.speech.visible:
		panels.speech.position = Vector2((menu_root.size.x-panels.speech.size.x)*0.5,10)
func _call_agito() -> void:
	if battle and not get_tree().paused and not battle.call_agito(true):
		hud.prompt("颚吐 · 需20咒力，在领域外、术式可用且收招后召唤",1.8)
func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_G and agito_entry and agito_entry.visible:
		get_viewport().set_input_as_handled()
		_call_agito()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_T and say_entry and say_entry.visible:
		get_viewport().set_input_as_handled()
		_say_open()


func _v17_suite() -> void:
	Settings.sfx_volume = 0
	Settings.ai_on = false
	Settings.ai_key = ""
	Settings.ai_model = "deepseek-flash"
	var score:= [0,0]
	var ck:= func(title: String,ok: bool):
		score[0 if ok else 1]+=1
		print("V17 ","PASS " if ok else "FAIL ",title)
	var message:= func(name_: String, args: Dictionary):
		return {"content":"解释文字","tool_calls":[{"type":"function","function":{"name":name_,"arguments":JSON.stringify(args)}}]}
	_open_select()
	_select_kit("mahoraga")
	await get_tree().process_frame
	await get_tree().process_frame
	ck.call("28 kits and select bounds "+str(panels.select.size),Kits.ORDER.size()==28 and panels.select.size.y<=menu_root.size.y and _sel_kit=="mahoraga")
	await _v12_fresh("mahoraga")
	_say_frame()
	_say_open()
	var g:= battle.gojo
	var s:= battle.sukuna
	var m:= battle.wheel_actor
	ck.call("summoner in suspended death",m!=null and battle.summoner.lying>0.98 and g.rig.extras.has("wheel") and g.eye().y>2.5)
	ck.call("no text",not get_tree().paused and not say_entry.visible and battle.submit_words("试试")!="" and battle.conversation.is_empty())
	battle._on_phrase("束缚")
	battle._on_chant("slash",2)
	battle.voiced_vow("束缚")
	ck.call("no voice or vows",g.chant.is_empty() and g.chant_time==0 and battle.vow_window==0 and not battle.bind_pact(true,"hp","power",8,10,10))
	battle._phase2()
	ck.call("only one ritual wheel",battle._summon_t<0 and battle.mahoraga==null and s.phase==2)
	var hit:= {"kind":"dismantle","dmg":120.0,"raw":true,"knock":0.0,"stun":0.0}
	battle._hit_player(s,hit,Vector3.ZERO)
	var hp:= g.hp
	ck.call("actual contact",m.adapt.has("解") and m.adapt_lv["解"]==0 and g.hp<g.max_hp)
	for i in 180:
		battle.wheel_tick(1.0/60)
	ck.call("delayed turn heals",g.hp>hp and m.wheel_turns>0 and m.adapt_mult("解")<1)
	for i in 825:
		battle.wheel_tick(1.0/60)
	hp = g.hp
	battle._hit_player(s,hit,Vector3.ZERO)
	ck.call("full adaptation",g.hp==hp and m.adapt_mult("解")==0)
	battle._hit_player(s,{"kind":"fuga","dmg":90.0,"raw":true},Vector3.ZERO)
	ck.call("furnace separate",g.hp<hp and m.adapt.has("灶·开"))
	for key in ["blue","red","purple"]:
		_v12_face(3.1)
		var hp0:= s.hp
		_v15_tap(key,50)
		ck.call("wheel "+key,s.hp<hp0)
	await _v12_fresh("gojo")
	g = battle.gojo
	s = battle.sukuna
	_say_frame()
	ck.call("speech available",say_entry.visible)
	battle.set_process(true)
	_say_open()
	var t0: float = battle.stats.time
	g.cd.blue = 4
	await get_tree().process_frame
	await get_tree().process_frame
	ck.call("pause freezes clock and cooldown "+str(panels.speech.size),get_tree().paused and battle.stats.time==t0 and g.cd.blue==4 and panels.speech.visible and panels.speech.size.x<=menu_root.size.x)
	say_box.text = "你的领域能开多久？"
	_say_submit()
	battle.set_process(false)
	ck.call("send resumes and changes mood",not get_tree().paused and battle.respect>12 and battle.conversation.size()==1)
	_say_open()
	_say_template()
	ck.call("template",say_box.text=="[束缚：]")
	_say_cancel()
	ck.call("cancel",not get_tree().paused and battle.conversation.size()==1)
	ck.call("both delimiters",battle.parse_line("甲[束缚:乙]丙").say=="甲丙" and battle.parse_line("[束缚：乙]").terms=="乙")
	ck.call("empty, incomplete, multi",battle.parse_line("[束缚：]").has("error") and battle.parse_line("[束缚：代价").has("error") and battle.parse_line("[束缚:甲][束缚:乙]").has("error"))
	ck.call("offline never grants",battle.submit_words("[束缚:随意]")!="" and g.pact.is_empty())
	var api:= KingAPI.new()
	battle.add_child(api)
	battle.director = api
	api.setup(battle)
	var p:= api.payload(api.snapshot())
	ck.call("flash server search and cases",p.tools[0]=={"type":"deepseek_web_search"} and p.tools.size()==6 and "钉崎" in p.messages[0].content and "世界斩" in p.messages[0].content and "42 " in p.messages[0].content)
	ck.call("mood and heard words","你的领域能开多久" in p.messages[1].content and "欣赏值" in p.messages[1].content)
	api.apply_message(message.call("update_mood",{"anger":800,"appreciation":-2,"playfulness":12}))
	ck.call("mood clamp",battle.anger==32 and battle.playfulness==54)
	api.apply_message(message.call("choose_action",{"action":"wait","seconds":5}))
	ck.call("observe",battle.tactic=="wait" and battle.tactic_left==5)
	var args:= {"id":1,"accept":true,"cost":"hp","price":16,"gift":"break","benefit":4,"seconds":12,"reason":"对等"}
	hp = g.hp
	ck.call("escrow",battle.submit_words("接招[束缚:封招秘密]")=="" and g.hp==hp)
	api.judging = 1
	var judge:= api.payload(api.snapshot())
	api.judging = -1
	ck.call("referee isolation",judge.tools.size()==2 and judge.tools[1].function.name=="judge_vow" and "封招秘密" in judge.messages[1].content and not "封招秘密" in api.payload(api.snapshot()).messages[1].content)
	api.apply_message(message.call("judge_vow",args))
	api.resolve_request(message.call("judge_vow",args),9)
	ck.call("wrong channel, mismatched id",g.hp==hp and not battle.vow_request.is_empty())
	api.resolve_request(message.call("judge_vow",{"id":1,"accept":false,"reason":"信息不足"}),1)
	ck.call("reject no cost",g.hp==hp and battle.vow_request.is_empty() and "驳回" in battle.vow_report)
	_v12_face(4)
	battle.submit_words("[束缚：献出16%体力换对方熔断4秒]")
	args.id = 2
	api.resolve_request(message.call("judge_vow",args),2)
	ck.call("approved break",is_equal_approx(g.hp,hp*0.84) and s.burnout==4 and battle.overheard and "献出16%" in JSON.stringify(api.snapshot()))
	var paid:= g.hp
	api.resolve_request(message.call("judge_vow",args),2)
	ck.call("single charge",g.hp==paid)
	api.apply_message(message.call("change_stat",{"stat":"burnout","delta":99}))
	ck.call("no naked burnout",g.burnout==0)
	api.apply_message(message.call("make_vow",{"cost":"ce","price":40,"gift":"break","benefit":5,"seconds":9}))
	ck.call("king vow breaks player",g.burnout==5 and not g.ready_for("blue"))
	battle.pact_tick(15)
	battle.submit_words("[束缚：只换速度]")
	args.merge({"id":3,"cost":"life","price":0,"gift":"speed","benefit":70,"seconds":5},true)
	api.resolve_request(message.call("judge_vow",args),3)
	ck.call("unsolicited life refused",g.alive and g.pact.is_empty())
	_say_open()
	say_box.text = "[束缚：以生命为代价换5秒速度提升70%]"
	_say_submit()
	ck.call("explicit life confirmation",get_tree().paused and battle.vow_request.is_empty())
	_say_submit()
	args.id = 4
	api.resolve_request(message.call("judge_vow",args),4)
	ck.call("life benefit",not get_tree().paused and g.pace_ratio>1.69 and g.alive)
	battle.pact_tick(4.9)
	ck.call("before terminal cost",g.alive)
	battle.pact_tick(0.2)
	battle._check_end()
	_v12_run({"move":Vector2.ZERO},30)
	ck.call("life expiry",not g.alive and battle.state=="end" and battle.stats.death_cause=="life")
	var npc:= await _test_maho("gojo")
	api = KingAPI.new()
	battle.add_child(api)
	api.setup(battle)
	npc.start_action("slam")
	api.apply_message(message.call("command_mahoraga",{"order":"pause","seconds":6}))
	var pos:= npc.position
	_v12_run({"move":Vector2.ZERO},60)
	ck.call("stop active maho",npc.order=="pause" and npc.action=="" and npc.position.distance_to(pos)<0.05 and npc.order_left>4)
	api.apply_message(message.call("command_mahoraga",{"order":"charge","seconds":5}))
	npc.cd.charge = 0
	npc.tick(0.01)
	ck.call("charge order",npc.action=="charge")
	npc.command("pause",0.6)
	npc.tick(0.7)
	ck.call("timed resumption",npc.order=="")
	npc.command("pause",5)
	npc.command("resume",1)
	ck.call("explicit resume",npc.order=="")
	battle.sukuna.stunned = 0
	battle.sukuna.end_action()
	battle.sukuna.hitstun = 0
	_v12_face(2.5)
	api.apply_message(message.call("choose_action",{"action":"taunt","speech":"[“宿傩说”：刚才那次换位，再来一次。]"}))
	ck.call("contextual taunt",battle.mock_move(0.01) and battle.taunt_spoke and "换位" in str(battle.conversation))
	await _v12_fresh("megumi")
	g = battle.gojo
	s = battle.sukuna
	api = KingAPI.new()
	battle.add_child(api)
	api.setup(battle)
	battle.director = api
	_say_open()
	api.sent_t = battle.stats.time
	api.issued_ms = Time.get_ticks_msec()
	var msg:= {"choices":[{"message":message.call("choose_action",{"action":"wait","seconds":2.8})}]}
	api._response(0,200,PackedStringArray(),JSON.stringify(msg).to_utf8_buffer())
	ck.call("pause queues network",api.saved_response.size()==4 and battle.tactic=="")
	_say_cancel()
	api.tick(0.01)
	ck.call("resume dispatches once",api.saved_response.is_empty() and battle.tactic=="wait")
	battle.tactic = ""
	api.issued_ms -= 16000
	api.sent_turn = 1
	msg.choices[0].message = message.call("choose_action",{"action":"rush","speech":"[“宿傩说”：刚才那一手，我记住了。]"})
	api._response(0,200,PackedStringArray(),JSON.stringify(msg).to_utf8_buffer())
	ck.call("delayed speech without old actions",api.last_spoken=="刚才那一手，我记住了。" and battle.tactic=="")
	ck.call("self imposed burnout",battle.bind_pact(true,"burnout","power",0,30,6) and g.burnout==6 and g.power_ratio>1.25 and not g.ready_for("blue"))
	g.burnout = 0
	battle.pact_tick(0.25)
	ck.call("burnout lock",g.burnout>5.7)
	api.apply_message(message.call("make_vow",{"cost":"life","price":0,"gift":"speed","benefit":88,"seconds":6}))
	ck.call("enemy stakes own life",s.pact_time==6 and s.pace_ratio>1.8)
	battle.pact_tick(6)
	battle._check_end()
	ck.call("king pays own life",not s.alive and battle.state=="end" and g.alive)
	await _v12_fresh("mahoraga")
	m = battle.wheel_actor
	g = battle.gojo
	s = battle.sukuna
	g.position = Vector3(0,0,9)
	s.position = Vector3(0,0,-3)
	for i in 100:
		g.position.z -= 0.1
		s.position.z -= 0.09
		battle.wheel_tick(1.0/60)
	ck.call("speed adaptation while pursuing",g.speed>13.5)
	var progress: float = m.adapt.speed.work
	for i in 185:
		battle.wheel_tick(1.0/60)
	var after_stop: float = m.adapt.speed.work
	for i in 120:
		battle.wheel_tick(1.0/60)
	ck.call("no idle pursuit farm",progress>0 and is_equal_approx(after_stop,m.adapt.speed.work))
	hud.unbind()
	battle.queue_free()
	battle = null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.35).timeout
	print("V17 DONE ",score)
	get_tree().quit(0 if score[1]==0 else 1)


func _v18_suite() -> void:
	Settings.sfx_volume = 0
	Settings.ai_on = false
	Settings.ai_key = ""
	Settings.ai_model = "deepseek-flash"
	var score:= [0,0]
	var ck:= func(title: String,ok: bool):
		score[0 if ok else 1]+=1
		print("V18 ","PASS " if ok else "FAIL ",title)
	var empty:= {"move":Vector2.ZERO}
	await _v12_fresh("gojo")
	var g:= battle.gojo
	var sk:= battle.sukuna
	var api:= KingAPI.new()
	battle.add_child(api)
	battle.director = api
	api.setup(battle)
	var line:= "[束缚：以使用苍必须咏唱为束缚，降低苍的消耗]"
	ck.call("real user proposal",battle.submit_words(line)=="" and not battle.vow_request.is_empty())
	api.judging = 1
	var p:= api.payload(api.snapshot())
	var props: Dictionary = p.tools[1].function.parameters.properties
	ck.call("schema and guidance","code" in props and "chant blue" in p.messages[0].content and "clock" in props and "可约束招式表" in p.messages[1].content and "主动估算" in p.messages[0].content)
	var reply:= func(id: int,key: String):
		var args:= {"id":id,"accept":true,"reason":"前摇换效率","cost":"chant","gift":"discount","slot":key}
		api.resolve_request({"tool_calls":[{"function":{"name":"judge_vow","arguments":JSON.stringify(args)}}]},id)
	reply.call(1,"blue")
	api.judging = -1
	ck.call("omitted numbers",g.bound_spell("blue") and is_equal_approx(g.cost_of("blue"),0.6) and g.cost_of("red")==1 and g.pact.wind==1.2)
	battle.pact_tick(65)
	ck.call("lasting pledge",g.bound_spell("blue"))
	_v15_tap("blue",25)
	ck.call("cast delayed and visible",battle.is_chanting() and g.action=="vow_chant" and battle.zones.is_empty() and g.cd.blue==0)
	battle._hit_player(sk,{"dmg":10,"kind":"melee","pierce":true,"mouth":true,"settled":true},Vector3.ZERO)
	ck.call("mouth interrupt",not battle.is_chanting() and g.action=="" and g.cd.blue==0 and g.mute_time>0)
	_v12_run(empty,75)
	g.ce=50
	var saved:= g.recovered_ce
	_v15_tap("blue",74)
	ck.call("tap pays once",g.cd.blue>0 and is_equal_approx(50.0+g.recovered_ce-saved-g.ce,0.6))
	g.cd.blue = 0
	_v12_run({"blue":true,"blue_held":true},1)
	_v12_run({"blue_held":true},31)
	_v12_run(empty,44)
	var z:= battle.blue_zone()
	ck.call("early release sustained",z.get("sustain",false) and z.get("pledged",false))
	if not z.is_empty():
		var before:= g.ce
		saved = g.recovered_ce
		var rate:= (3+1.25*float(z.r))*0.6
		_v12_run(empty,30)
		ck.call("regen while channeling",g.recovered_ce>saved and absf(before-g.ce+g.recovered_ce-saved-rate*0.5)<0.01)
		_v15_tap("blue",2)
		ck.call("dismiss instantly",battle.blue_zone().is_empty() and not battle.is_chanting())
	g.ce = 28
	g.spend(3)
	sk.ce = 35
	sk.ce_rest = 1
	_v12_run(empty,24)
	ck.call("continuous recovery",absf(g.ce-25.9)<0.05 and absf(sk.ce-35.65)<0.05)
	g.pact = {}
	battle.submit_words("[束缚:使用赫必须咏唱，减少赫的消耗]")
	reply.call(2,"red")
	ck.call("other skill",g.bound_spell("red") and g.cost_of("blue")==1)
	_v15_tap("red",75)
	ck.call("red released",g.cd.red>0 and g.action=="")
	await _v12_fresh("sukuna_megumi")
	g = battle.gojo
	sk = battle.sukuna
	_say_frame()
	ck.call("summon control",agito_entry.visible)
	battle.roster.summon_ally(g,"maho")
	g.ce = 85
	ck.call("player summon",battle.call_agito(true) and g.ce==65)
	var a:= battle.roster.ally_of("agito")
	ck.call("dual ally",a!=null and battle.roster.ally_of("maho")!=null and a.rig.extras.has("serpent") and not battle.call_agito(true))
	_v12_run(empty,170)
	ck.call("ally attacks",a.dealt>0)
	g.hp = 700
	a.mend_cd = 0
	_v12_run(empty,200)
	ck.call("owner healing",a.healed>0 and g.hp>700)
	var m:= await _test_maho("yuji")
	sk = battle.sukuna
	g = battle.gojo
	sk.hp = sk.max_hp*0.55
	sk.stunned = 0
	sk.hitstun = 0
	sk.think_t = 50
	_v12_run(empty,145)
	a = battle.agito
	ck.call("enemy summon with wheel",a!=null and a in battle.enemies and m.alive and battle.enemies.size()==3)
	if a:
		a.hp -= 250
		_v12_run(empty,146)
		ck.call("enemy heals and fights",a.hp>a.max_hp-250 and a.strikes>=1)
		var rec:= Recorder.decode(battle.rec.frames.back())
		ck.call("replay slot",rec.f.size()==6 and not rec.f[5].is_empty())
		var director:= KingAPI.new()
		battle.add_child(director)
		director.setup(battle)
		ck.call("telemetry",director.snapshot()["宿傩"].has("颚吐"))
		battle._deal(a,99999,"purple",Vector3.ZERO,0)
		_v12_run(empty,45)
		ck.call("targetable once",not a.alive and not a.visible and not battle.call_agito(false))
	hud.unbind()
	battle.queue_free()
	battle = null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.35).timeout
	print("V18 DONE ",score)
	get_tree().quit(0 if score[1]==0 else 1)


func _v19_suite() -> void:
	Settings.sfx_volume = 0
	Settings.ai_on = false
	Settings.ai_key = ""
	Settings.ai_model = "deepseek-flash"
	var score:= [0,0]
	var ck:= func(title: String,ok: bool):
		score[0 if ok else 1]+=1
		print("V19 ","PASS " if ok else "FAIL ",title)
	var empty:= {"move":Vector2.ZERO}
	await _v12_fresh("gojo")
	var g:= battle.gojo
	var sk:= battle.sukuna
	var api:= KingAPI.new()
	battle.add_child(api)
	battle.director = api
	api.setup(battle)
	var submit:= func(t: String):
		var err:= battle.submit_words("[束缚："+t+"]")
		if err!="":
			print("SUBMIT ERROR ",err)
		return battle.vow_counter
	var reply:= func(id: int, code: String,sec:=15.0,clock:="1"):
		var a:= {"id":id,"accept":code!="reject","code":code,"reason":"领域已不可用，重置无实价","seconds":sec,"clock":clock}
		api.resolve_request({"tool_calls":[{"function":{"name":"judge_vow","arguments":JSON.stringify(a)}}]},id)
		print("CHECK ",battle.vow_report)
	sk.stunned=0
	var reference:=battle._deal(sk,100,"melee",Vector3.ZERO,0)
	g.dom=100
	g.ce=100
	var i: int=submit.call("领域冷却重置回开始的状态，换提升输出")
	api.judging=i
	g.burnout=3
	var msg:=api.payload(api.snapshot())
	api.judging=-1
	var data=JSON.parse_string(msg.messages[1].content)
	ck.call("domain snapshot",data["本次提议"]["提交时领域"]["按钮就绪"] and not data["结算前领域状态"]["按钮就绪"] and data["结算前领域状态"]["玩家领域进度"]==100)
	ck.call("programmable schema","code" in msg.tools[1].function.parameters.properties and "35%" not in JSON.stringify(msg.tools) and "50%" in msg.messages[0].content)
	reply.call(i,"reject")
	ck.call("old rejection corrected",g.dom==0 and is_equal_approx(g.power_ratio,1.4) and battle.vow_request.is_empty() and g.burnout==3)
	g.burnout=0
	sk.stunned=0
	var base:=sk.hp
	var dealt:=battle._deal(sk,100,"melee",Vector3.ZERO,0)
	print("DMG ",base-sk.hp," ",dealt," ",battle.roster.out_mult("melee")," ",sk.stunned," ",sk.recover_t)
	ck.call("damage uses 140%",is_equal_approx(base-sk.hp,reference*1.4) and dealt>0)
	battle.pact_tick(15)
	ck.call("expired",g.power_ratio==1 and g.pact.is_empty())
	g.dom=87
	g.hp=g.max_hp*0.25
	i=submit.call("领域进度归零换50%回血")
	reply.call(i,"pay dom = 0; gain hp += max_hp * 0.5")
	ck.call("instant heal",g.dom==0 and is_equal_approx(g.hp,g.max_hp*0.75) and g.pact.is_empty())
	g.dom=75
	reply.call(i,"pay dom = 0; gain hp += max_hp * 0.5")
	ck.call("no double payment",g.dom==75 and is_equal_approx(g.hp,g.max_hp*0.75))
	i=submit.call("清空领域槽换回血50%")
	reply.call(i,"reject")
	ck.call("legacy missing heal field",g.hp==g.max_hp and g.dom==0)
	i=submit.call("领域冷却重置，换领域内输出提升40%")
	reply.call(i,"reject")
	battle.pact_tick(2)
	ck.call("empty domain future cost",battle.vow_delay==3 and g.dom==0 and g.power_ratio==1 and g.pact_time==15)
	battle.domain="void"
	battle.pact_tick(2)
	ck.call("inside own domain",is_equal_approx(g.power_ratio,1.4) and g.pact_time==13)
	battle.domain="shrine"
	battle.shrine={"c":g.position,"R":20.0}
	battle.pact_tick(1)
	ck.call("inside shrine",is_equal_approx(g.power_ratio,1.4) and g.pact_time==12)
	battle.shrine.c=g.position+Vector3(25,0,0)
	battle.pact_tick(1)
	ck.call("outside pauses",g.power_ratio==1 and g.pact_time==12)
	battle.domain="void"
	battle.pact_tick(12)
	ck.call("only active seconds",g.pact.is_empty() and g.power_ratio==1)
	g.dom=55
	i=submit.call("重置领域换50%输出")
	reply.call(i,"pay dom=0; buff power += 50",10.0)
	ck.call("current domain remains",battle.domain=="void" and g.dom==0 and is_equal_approx(g.power_ratio,1.5))
	battle.domain=""
	battle.shrine={}
	battle.pact_tick(10)
	g.hp=g.max_hp*0.5
	g.ce=100
	i=submit.call("消耗20点咒力，残血增伤，命中回血，黑闪清冷却")
	reply.call(i,"pay ce -= 20; buff power += 100 * (1 - hp / max_hp); hit hp += damage * 0.1 if hits <= 3; flash cd_blue = 0; tick ce += 2 * dt",10.0)
	ck.call("math generated",g.ce==80 and is_equal_approx(g.power_ratio,1.5))
	var pre:=g.hp
	sk.stunned=0
	sk.hitstun=0
	base=sk.hp
	battle._deal(sk,100,"melee",Vector3.ZERO,0)
	ck.call("event lifesteal",g.hp>pre and is_equal_approx(g.hp,pre+(base-sk.hp)*0.1))
	g.cd.blue=6
	battle.rule_event("flash")
	ck.call("event cooldown",g.cd.blue==0)
	battle.pact_tick(0.5)
	ck.call("tick program",g.ce==81 and g.power_ratio<1.5)
	battle.pact_tick(10)
	g.ce=50
	for invalid in ["pay ce -= 5; gain hp += 1/0","pay ce -= 5; gain hp += OS.execute(1)","pay ce -= 5; gain enemy_hp = 0","pay ce -= 500; buff speed += 10","pay life = 1; buff speed += 100","pay ce -= 1; buff power += 1; pay dom = 0","pay ce -= 3; gain hp += 1; buff speed += foo","gain hp += 50"]:
		i=submit.call("测试回滚")
		reply.call(i,invalid)
		ck.call("rollback "+invalid,g.ce==50 and g.pact.is_empty() and g.alive and battle.vow_request.is_empty())
	i=submit.call("支付20点咒力提升速度")
	battle.vow_request.sent=true
	reply.call(i,"pay ce -= 20; buff speed += bad")
	ck.call("repair pending",battle.vow_request.has("retry") and g.ce==50)
	reply.call(i,"pay ce -= 20; buff speed += 50")
	ck.call("repair accepted",g.ce==30 and is_equal_approx(g.pace_ratio,1.5))
	battle.pact_tick(15)
	g.ce=80
	i=submit.call("支付20咒力强化身体")
	reply.call(i,"pay ce -= 20; buff guard += 45; buff regen += 50; buff haste += 100; hurt hp += damage * 0.25",3.0)
	pre=g.hp
	battle.rule_event("hurt",40)
	ck.call("guard and hurt program",g.hp==pre+10 and is_equal_approx(g.rule_factor("guard"),1.45) and g.rule_factor("regen")==1.5 and g.rule_factor("haste")==2)
	battle.pact_tick(3)
	ck.call("guard expires",g.rule_factor("guard")==1)
	i=submit.call("支付10%体力换对方熔断4秒")
	reply.call(i,"pay hp -= max_hp*0.1; gain enemy_burnout = 4")
	ck.call("burnout exchange",sk.burnout==4 and g.pact.is_empty())
	i=submit.call("以使用苍必须咏唱为束缚，降低苍的消耗")
	reply.call(i,"chant blue 1.2 40",0.0)
	ck.call("chant syntax",g.bound_spell("blue") and is_equal_approx(g.cost_of("blue"),0.6))
	hud.unbind()
	battle.queue_free()
	battle = null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.35).timeout
	print("V19 DONE ",score)
	get_tree().quit(0 if score[1]==0 else 1)

const Paper:=preload("res://scripts/match_book.gd")
const SERVICE:=["跟随默认","DeepSeek","Codex CLI","关闭"]
const JOBS:=[
"战斗中分析双方距离、咒力、熔断、结印与技能冷却，选择出招、调整数值、指挥式神，决定宿傩自己的束缚。示例：优先保护魔虚罗，等我结印再贴身进攻。",
"按当前战况和最近对话决定回应及愤怒、欣赏、玩心。保持默认时与战术共用请求。单独指定后，玩家每次说话会触发独立回复。示例：认真回答术式问题，遇到漂亮的配合才称赞。",
"只处理玩家方括号里的提议。核对代价、持续时间和作用目标，生成可执行的束缚代码。示例：优先满足我指定的增幅，缺失时长用缩短收益时间平衡。",
"玩家倒下时请求一次。模型依据本局发言、代价和胜负安排接下来10秒的动作与台词。关闭或超时则保持沉默。示例：先走近我，再说出你记住的那一招。",
"对局结束后，根据双方真实言行、束缚、终幕和战斗数字作长篇复盘，最后从 D 至 SSS 评级。模型回复前显示本地评价。示例：以解说员口吻，重点分析我的束缚是否划算。"]
var source_pick:OptionButton
var codex_mode_pick:OptionButton
var codex_box:VBoxContainer
var bridge_box:VBoxContainer
var codex_state_lbl:Label
var codex_code_box:VBoxContainer
var codex_code_lbl:Label
var codex_copy_btn:Button
var codex_diag_lbl:Label
var codex_dev_btn:Button
var codex_web_btn:Button
var codex_out_btn:Button
var pair_box:LineEdit
var slot_pick:OptionButton
var provider_pick:OptionButton
var effort_pick:OptionButton
var model_box:LineEdit
var role_note:TextEdit
var purpose:Label
var page:ScrollContainer
var draft:={}
var current_slot:=-1
var test_link:HTTPRequest
var log_scroll:ScrollContainer
var review_txt:Label
var review_badge:Label
var review_status:Label
func _small(parent:Control,txt:String,sz:=19,tint:="b6d9ea")->Label:
	var l:=Label.new()
	l.text=txt
	l.add_theme_color_override("font_color",Color(tint))
	l.add_theme_font_size_override("font_size",sz)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l
func _stack(parent:Control,w:float,h:float)->ScrollContainer:
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(w,h)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	scroll.scroll_deadzone=7
	parent.add_child(scroll)
	var col:=VBoxContainer.new()
	col.add_theme_constant_override("separation",11)
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	return scroll
func _choice(v:Control,txt:String,items:Array)->OptionButton:
	var row:=HBoxContainer.new()
	v.add_child(row)
	var l:=Label.new()
	l.text=txt
	l.add_theme_font_size_override("font_size",21)
	l.custom_minimum_size.x=178
	row.add_child(l)
	var p:=OptionButton.new()
	p.add_theme_font_size_override("font_size",21)
	p.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	p.custom_minimum_size.y=50
	for label in items:
		p.add_item(label)
	row.add_child(p)
	return p
func _pair_test() -> void:
	if pair_box.text.strip_edges()=="":
		api_info.text="填写手机 Termux 窗口里的本次配对码。"
		return
	test_link.cancel_request()
	api_info.text="正在连接本机…"
	var err:=test_link.request(Settings.BRIDGE+"ping",PackedStringArray(["Authorization: Bearer "+pair_box.text.strip_edges()]),HTTPClient.METHOD_POST,"{}")
	if err!=OK:
		api_info.text="连接失败 · 请保持手机端脚本运行"
func _refresh_codex_ui() -> void:
	if not is_instance_valid(codex_box):
		return
	var builtin:=codex_mode_pick.selected==0
	codex_box.visible=builtin
	bridge_box.visible=not builtin
	codex_state_lbl.text="Codex 状态 · "+Settings.codex.status_text()
	var ok: bool = Settings.codex.available()
	codex_dev_btn.disabled=not ok
	codex_web_btn.disabled=not ok
	codex_out_btn.disabled=not ok and Settings.codex.login=="none"
	var show_code: bool = Settings.codex.login_running and (Settings.codex.device_url!="" or Settings.codex.device_code!="")
	codex_code_box.visible=show_code
	if show_code:
		var lines:=PackedStringArray()
		if Settings.codex.device_code!="":
			lines.append("一次性代码：  "+Settings.codex.device_code)
		if Settings.codex.device_url!="":
			lines.append("登录链接："+Settings.codex.device_url)
		codex_code_lbl.text="\n".join(lines)
		codex_copy_btn.visible=Settings.codex.device_code!=""
	codex_diag_lbl.visible=not Settings.codex.history.is_empty()
	if codex_diag_lbl.visible:
		codex_diag_lbl.text="最近 Codex 请求记录：\n"+Settings.codex.diagnostics()
func _source_controls(v:Control)->void:
	source_pick=_choice(v,"默认服务",["DeepSeek","Codex CLI"])
	codex_mode_pick=_choice(v,"Codex 方式",["软件内置（无需脚本）","Termux 本机服务（备用）"])
	codex_mode_pick.item_selected.connect(func(i):
		if i==0:
			Settings.codex.ensure_ready()
			if Settings.codex.available() and Settings.codex.login=="unknown":
				Settings.codex.check()
		_refresh_codex_ui())
	codex_box=VBoxContainer.new()
	codex_box.add_theme_constant_override("separation",8)
	v.add_child(codex_box)
	_small(codex_box,"软件内置 Codex CLI，可直接在游戏内用 ChatGPT 账号登录并调用，无需安装 Termux 或运行脚本。使用所登录的 ChatGPT 额度。",18)
	codex_state_lbl=_small(codex_box,"",20,"ffd897")
	var acts:=HBoxContainer.new()
	acts.add_theme_constant_override("separation",8)
	codex_box.add_child(acts)
	codex_dev_btn=_button("设备码登录",func():
		Settings.codex.start_login(true)
		api_info.text="正在获取 ChatGPT 设备登录代码…")
	codex_web_btn=_button("浏览器登录",func():
		Settings.codex.start_login(false)
		api_info.text="正在启动 ChatGPT 浏览器登录…")
	var chk_btn:=_button("刷新状态",func():
		Settings.codex.setup()
		Settings.codex.check())
	codex_out_btn=_button("退出登录",func():
		Settings.codex.logout()
		api_info.text="已清除本机 Codex 登录状态。")
	for bt in [codex_dev_btn,codex_web_btn,chk_btn,codex_out_btn]:
		bt.custom_minimum_size=Vector2(180,48)
		bt.add_theme_font_size_override("font_size",19)
		acts.add_child(bt)
	codex_code_box=VBoxContainer.new()
	codex_code_box.add_theme_constant_override("separation",6)
	codex_code_box.visible=false
	codex_box.add_child(codex_code_box)
	codex_code_lbl=_small(codex_code_box,"",22,"ffe08a")
	var cacts:=HBoxContainer.new()
	cacts.add_theme_constant_override("separation",8)
	codex_code_box.add_child(cacts)
	var open_btn:=_button("打开登录页",func():
		if Settings.codex.device_url!="" and DisplayServer.get_name()!="headless":
			OS.shell_open(Settings.codex.device_url))
	codex_copy_btn=_button("复制代码",func():
		if Settings.codex.device_code!="":
			DisplayServer.clipboard_set(Settings.codex.device_code)
			api_info.text="已复制一次性代码："+Settings.codex.device_code)
	var stop_btn:=_button("取消登录",func():
		Settings.codex.cancel_login()
		_refresh_codex_ui())
	for bt in [open_btn,codex_copy_btn,stop_btn]:
		bt.custom_minimum_size=Vector2(200,46)
		bt.add_theme_font_size_override("font_size",19)
		cacts.add_child(bt)
	codex_diag_lbl=_small(codex_box,"",17,"9ec2d4")
	codex_diag_lbl.visible=false
	Settings.codex.state_changed.connect(_refresh_codex_ui)
	bridge_box=VBoxContainer.new()
	bridge_box.add_theme_constant_override("separation",8)
	bridge_box.visible=false
	v.add_child(bridge_box)
	_small(bridge_box,"备用方式：同一部手机在 Termux 登录 ChatGPT 并运行 shinjuku_codex_phone.py，填入本次配对码。",18)
	var line:=HBoxContainer.new()
	bridge_box.add_child(line)
	pair_box=LineEdit.new()
	pair_box.placeholder_text="本机配对码 · 仅本次运行"
	pair_box.secret=true
	pair_box.max_length=40
	pair_box.custom_minimum_size=Vector2(536,50)
	pair_box.add_theme_font_size_override("font_size",21)
	line.add_child(pair_box)
	var ping:=_button("测试本机",_pair_test)
	ping.custom_minimum_size=Vector2(192,50)
	ping.add_theme_font_size_override("font_size",20)
	line.add_child(ping)
	test_link=HTTPRequest.new()
	add_child(test_link)
	test_link.timeout=4
	test_link.max_redirects=0
	test_link.body_size_limit=2048
	test_link.request_completed.connect(func(result,code,_headers,body):
		api_info.text="本机服务已配对 · 出战时调用 Codex" if result==0 and code==200 and "shinjuku-20" in body.get_string_from_utf8() else ("配对码有误" if code==403 else "请先在本机启动手机端脚本"))
	_refresh_codex_ui()
func _role_controls(v:Control)->void:
	v.add_child(HSeparator.new())
	_small(v,"分工设置   /   五个角色可分别指定服务、模型、思考强度和提示词",21,"ffd897")
	slot_pick=_choice(v,"配置对象",Settings.TITLES)
	purpose=_small(v,"",19)
	provider_pick=_choice(v,"使用服务",SERVICE)
	model_box=LineEdit.new()
	model_box.placeholder_text="模型名 · 留空沿用所选服务的默认模型"
	model_box.add_theme_font_size_override("font_size",20)
	model_box.custom_minimum_size.y=50
	model_box.max_length=79
	v.add_child(model_box)
	effort_pick=_choice(v,"思考强度",["跟随默认","低 · low","高 · high","最高 · max / xhigh"])
	_small(v,"附加提示词   /   仅影响当前分工，最多保存 2000 字",19,"ffd897")
	role_note=TextEdit.new()
	role_note.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	role_note.custom_minimum_size.y=146
	role_note.add_theme_font_size_override("font_size",20)
	role_note.placeholder_text="写下你希望这个角色遵守的风格、侧重点和判断标准…"
	v.add_child(role_note)
	var clear:=_button("恢复当前分工默认值",func():
		draft.erase(Settings.ROLES[current_slot])
		var target:=current_slot
		current_slot=-1
		_load_slot(target))
	clear.custom_minimum_size.y=46
	clear.add_theme_font_size_override("font_size",20)
	v.add_child(clear)
	slot_pick.item_selected.connect(_load_slot)
func _stash() -> void:
	if current_slot>=0:
		draft[Settings.ROLES[current_slot]]={"source":provider_pick.selected,"model":model_box.text.strip_edges(),"effort":effort_pick.selected,"notes":role_note.text.left(2000)}
func _load_slot(i:int)->void:
	_stash()
	current_slot=i
	var d:Dictionary=draft.get(Settings.ROLES[i],{})
	purpose.text=JOBS[i]
	slot_pick.select(i)
	provider_pick.select(clampi(int(d.get("source",0)),0,3))
	model_box.text=str(d.get("model",""))
	effort_pick.select(clampi(int(d.get("effort",0)),0,3))
	role_note.text=str(d.get("notes",""))
func _review_screen(p:Control,body:Control,b:Battle,summary:String)->void:
	var box:=p.get_node("VBoxContainer") as VBoxContainer
	var title:=box.get_node("Title") as Label
	title.text=("胜利" if b._won else "败北")+("    /    仙台战报" if b.arena.map_id=="sendai" else "    /    新宿战报")
	if b.summer:title.text=("胜利" if b._won else "败北")+"    /    苦夏战报"
	title.add_theme_font_size_override("font_size",32)
	if not box.has_node("Navigation"):
		var nav:=HBoxContainer.new()
		nav.name="Navigation"
		nav.add_theme_constant_override("separation",12)
		box.add_child(nav)
		for child in box.get_children():
			if child is Button:
				child.reparent(nav)
				child.custom_minimum_size=Vector2(266,56)
				child.add_theme_font_size_override("font_size",22)
	log_scroll=_stack(body,828,clampf(menu_root.size.y-235,300,490))
	var col:=log_scroll.get_child(0)
	_small(col,"01    对局数据",20,"f7c47e")
	_small(col,summary,20,"e0edf7")
	col.add_child(HSeparator.new())
	_small(col,"02    协战记录" if b.summer else "02    发言与束缚    /    向下滑动查看终评",20,"f7c47e")
	_small(col,b.book.transcript(),20,"a4c8de")
	col.add_child(HSeparator.new())
	review_status=_small(col,"",20,"f7c47e")
	review_txt=_small(col,"",22,"f2f3fc")
	review_txt.add_theme_constant_override("line_spacing",6)
	review_badge=_small(col,"",45,"ffda85")
	review_badge.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_redraw(b)
	b.book.revised.connect(_redraw.bind(b))
func _redraw(b:Battle)->void:
	if battle!=b or not is_instance_valid(review_txt):
		return
	review_status.text="03    "+b.book.note
	review_txt.text=b.book.story
	review_badge.text="综合评级    "+b.book.grade

func _v20_suite() -> void:
	Settings.sfx_volume = 0
	Settings.ai_on = false
	Settings.ai_key = ""
	Settings.ai_model = "deepseek-flash"
	var score:= [0,0]
	var ck:= func(title: String,ok: bool):
		score[0 if ok else 1]+=1
		print("V20 ","PASS " if ok else "FAIL ",title)
	Settings.profiles={}
	Settings.ai_base=1
	_open_select()
	_open_ai()
	await get_tree().process_frame
	ck.call("scrollable roles",slot_pick.item_count==5 and page.get_v_scroll_bar().max_value>page.size.y and panels.ai.size.y<=menu_root.size.y)
	_load_slot(1)
	provider_pick.select(2)
	model_box.text="codex-test"
	role_note.text="高专问答"
	effort_pick.select(2)
	_load_slot(2)
	provider_pick.select(1)
	model_box.text="deepseek-flash"
	role_note.text="自行估算"
	_load_slot(1)
	ck.call("edits independent",model_box.text=="codex-test" and role_note.text=="高专问答" and draft.judge.notes=="自行估算")
	_stash()
	Settings.profiles=draft.duplicate(true)
	_cancel_ai()
	await _v12_fresh("gojo")
	_v12_face(9)
	var b:=battle
	var book=b.book
	var g:=b.gojo
	var sk:=b.sukuna
	var api=b._channel("combat")
	var voice=b._channel("reply")
	var judge=b._channel("judge")
	b.director=api
	b.talker=voice
	b.referee=judge
	ck.call("provider isolation",Settings.route("reply").source==2 and Settings.route("combat").source==1)
	var p:Dictionary=voice.payload(voice.snapshot())
	ck.call("reply filter",p.tools.size()==1 and p.tools[0].function.name=="update_mood" and p.model=="codex-test" and "高专问答" in p.messages[0].content and p.reasoning_effort=="high")
	var fake:={"content":"[“宿傩说”：那你的领域呢？]","tool_calls":[{"function":{"name":"change_stat","arguments":JSON.stringify({"stat":"power","delta":12})}}]}
	b.hear("你觉得我会先开领域？")
	voice.submit_n=1
	voice.sent_turn=1
	voice.apply_message(fake)
	ck.call("reply cannot buff",b.ai_boost==0 and voice.last_spoken=="那你的领域呢？")
	api.apply_message(fake)
	ck.call("combat cannot speak",b.ai_boost>0 and api.last_spoken=="")
	g.dom=100
	b.submit_words("[束缚：清空领域，换输出提升40%]")
	judge.judging=b.vow_counter
	p=judge.payload(judge.snapshot())
	ck.call("judge independent","自行估算" in p.messages[0].content and p.tools.back().function.name=="judge_vow")
	judge.program({"code":"pay dom = 0; buff power += 40","seconds":10})
	b.bind_pact(false,"ce","speed",20,12,10)
	var logtext:String=book.transcript()
	ck.call("both sides recorded","我方束缚" in logtext and "宿傩束缚" in logtext and "你觉得" in logtext and logtext.count("那你的领域")==1)
	for i in 16:
		b.remember("玩家","第%d句"%i)
	ck.call("full journal","你觉得" in book.transcript() and b.conversation.size()==12)
	Settings.profiles={}
	g.hp=0
	g.die()
	b._on_player_killed("melee",sk)
	b._check_end()
	var start:=sk.position
	var frozen:float=b.stats.time
	var lives:=sk.hp
	_v12_run({},60)
	ck.call("silent until plan",sk.position.distance_to(start)<0.05 and not book.result_sent and b._end_t>=0.99)
	book.set_beats([{"at":0,"action":"approach","speech":"[“宿傩说”：你的判断倒是快。]"},{"at":4,"action":"sign","speech":"应当隐藏"},{"at":7,"action":"leave","speech":""}])
	_v12_run({},138)
	ck.call("advance and line",sk.position.distance_to(start)>1 and "你的判断" in book.transcript())
	_v12_run({},126)
	ck.call("second beat",book.action=="sign" and "应当隐藏" not in book.transcript())
	_v12_run({},260)
	ck.call("pre 10",b._end_t<10 and not book.result_sent and sk.hp==lives and b.stats.time==frozen)
	_v12_run({},20)
	await get_tree().process_frame
	await get_tree().process_frame
	ck.call("post 10",book.result_sent and not b.rec.active and book.grade in Paper.GRADES and book.cursor==3)
	print("UI ",panels.result.size," log ",log_scroll.size," / ",log_scroll.get_v_scroll_bar().max_value)
	ck.call("scroll to grade",log_scroll.get_v_scroll_bar().max_value>log_scroll.size.y and panels.result.size.y<=menu_root.size.y and review_badge.text.ends_with(book.grade))
	ck.call("review quotes","我方束缚" in book.story and "宿傩束缚" in book.story and "你的判断" in book.story)
	var h:=HTTPRequest.new()
	book.add_child(h)
	var body:=JSON.stringify({"choices":[{"message":{"content":JSON.stringify({"text":"你以清空领域换取增伤。宿傩最后说你的判断倒是快。这场的关键在主动放弃蓄力。","rank":"SSS"})}}]}).to_utf8_buffer()
	book.receive(0,200,[],body,"review",h)
	ck.call("online rerate",book.grade=="SSS" and b.stats.rank=="SSS" and review_badge.text.ends_with("SSS"))
	var endlog:String=book.transcript()
	book.set_beats([{"at":0,"action":"watch","speech":"[“宿傩说”：晚到]"}])
	_v12_run({},5)
	ck.call("late discarded",book.transcript()==endlog)
	await _v12_fresh("yuji")
	battle.sukuna.die()
	battle._check_end()
	_v12_run({},222)
	ck.call("win skips curtain",battle.book.result_sent and battle.book.journal.size()<10 and battle.book.grade in Paper.GRADES)
	hud.unbind()
	battle.queue_free()
	battle = null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.35).timeout
	print("V20 DONE ",score)
	get_tree().quit(0 if score[1]==0 else 1)

func _codex_wait(cond: Callable, limit_s:= 5.0) -> bool:
	var deadline:= Time.get_ticks_msec() + int(limit_s * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()

func _codex_suite() -> void:
	Settings.sfx_volume = 0
	Settings.ai_on = false
	Settings.ai_key = ""
	Settings.pairing = ""
	Settings.profiles = {}
	Settings.ai_base = 2
	Settings.codex_via = 0
	var score:= [0, 0]
	var ck:= func(title: String, ok: bool):
		score[0 if ok else 1] += 1
		print("CODEX ", "PASS " if ok else "FAIL ", title)
	var test_root:= ProjectSettings.globalize_path("user://codex_mock")
	DirAccess.make_dir_recursive_absolute(test_root)
	var mock_bin:= test_root + "/mock_codex.sh"
	var mock_script:= """#!/bin/sh
set -e
H="${CODEX_HOME:?}"
case "$1" in
  --version)
    echo "codex-cli 0.172.0-mock"
    exit 0
    ;;
  logout)
    rm -f "$H/auth.json"
    echo "Logged out"
    exit 0
    ;;
  login)
    if [ "$2" = "status" ]; then
      if [ -f "$H/auth.json" ]; then
        echo "Logged in using ChatGPT"
        exit 0
      fi
      echo "Not logged in"
      exit 1
    fi
    if [ "$2" = "--device-auth" ]; then
      printf '\\033[36mVisit https://auth.openai.com/codex/device\\033[0m\\nEnter one-time code: SHIN-2026\\n'
      sleep 0.55
      echo '{"mode":"chatgpt"}' > "$H/auth.json"
      echo "Logged in using ChatGPT"
      exit 0
    fi
    echo "Open https://auth.openai.com/oauth/authorize?state=ABCD-9999"
    sleep 0.3
    echo '{"mode":"chatgpt"}' > "$H/auth.json"
    exit 0
    ;;
  exec)
    if [ "$2" = "--help" ]; then
      echo "Usage: codex exec --skip-git-repo-check --ephemeral --ignore-user-config --sandbox read-only --disable shell_tool -o FILE -"
      exit 0
    fi
    if [ -n "${OPENAI_API_KEY:-}" ] || [ -n "${CODEX_API_KEY:-}" ] || [ -n "${OPENAI_BASE_URL:-}" ]; then
      echo "ENV LEAK" >&2
      exit 2
    fi
    OUT=""
    MODEL=""
    while [ $# -gt 0 ]; do
      case "$1" in
        -o) OUT="$2"; shift 2 ;;
        -m) MODEL="$2"; shift 2 ;;
        *) shift ;;
      esac
    done
    PROMPT=$(cat)
    case "$MODEL" in
      fail-401) echo "401 Unauthorized: please run codex login" >&2; exit 1 ;;
      fail-404) echo "Error: model not found" >&2; exit 1 ;;
      fail-429) echo "429 rate limit exceeded" >&2; exit 1 ;;
      slow-timeout) sleep 5; exit 0 ;;
    esac
    if printf '%s' "$PROMPT" | grep -q "judge_vow"; then
      printf '{"id":1,"accept":true,"reason":"清空领域换输出+40%%","seconds":12,"code":"pay dom = 0; buff power += 40"}' > "$OUT"
    elif printf '%s' "$PROMPT" | grep -q "choose_action"; then
      printf '{"speech":"","calls":[{"name":"change_stat","arguments":{"stat":"power","delta":12}}]}' > "$OUT"
    elif printf '%s' "$PROMPT" | grep -q "update_mood"; then
      printf '{"speech":"[“宿傩说”：无需脚本，直接来战。]","calls":[{"name":"update_mood","arguments":{"anger":12,"appreciation":20,"playfulness":10}}]}' > "$OUT"
    elif printf '%s' "$PROMPT" | grep -q "接下来十秒"; then
      printf '{"beats":[{"at":0,"action":"approach","speech":"[“宿傩说”：总算站稳了。]"},{"at":4,"action":"watch","speech":""}]}' > "$OUT"
    elif printf '%s' "$PROMPT" | grep -q "战术评论员"; then
      printf '{"text":"本局全程由软件内置 Codex 驱动，未依赖外部脚本。你在中段以清空领域换取 40%% 输出增幅，成功改写换血节奏。宿傩回应直接且与战况贴合。下次可保留更多咒力应对反转。","rank":"SS"}' > "$OUT"
    else
      printf '{"speech":""}' > "$OUT"
    fi
    exit 0
    ;;
esac
echo "unknown subcommand" >&2
exit 1
"""
	var mf:= FileAccess.open(mock_bin, FileAccess.WRITE)
	mf.store_string(mock_script)
	mf.close()
	OS.execute("/bin/chmod", PackedStringArray(["+x", mock_bin]))
	OS.set_environment("OPENAI_API_KEY", "should-be-cleared")
	Settings.codex.override_binary = mock_bin
	Settings.codex.setup()
	ck.call("parent environment intact", OS.get_environment("OPENAI_API_KEY") == "should-be-cleared")
	ck.call("mock binary located", Settings.codex.available() and Settings.codex.binary == mock_bin)
	Settings.codex.check()
	await _codex_wait(func(): return Settings.codex.login != "checking" and Settings.codex.login != "unknown")
	ck.call("version and logged out", Settings.codex.version == "Codex 0.172.0-mock" and Settings.codex.login == "none" and not Settings.codex.usable())
	ck.call("flags probed", Settings.codex.flags.ephemeral and Settings.codex.flags.ignore_user_config and Settings.codex.flags.disable)
	var url_only: Dictionary = Settings.codex.parse_login("Open https://auth.openai.com/oauth/authorize?state=ABCD-9999")
	ck.call("url query not parsed as device code", url_only.url.begins_with("https://auth.openai.com/") and url_only.code == "")
	_open_select()
	_open_ai()
	await get_tree().process_frame
	ck.call("panel fits with codex UI", panels.ai.size.y <= menu_root.size.y and panels.ai.size.x <= menu_root.size.x)
	source_pick.select(1)
	codex_mode_pick.select(0)
	_refresh_codex_ui()
	_enable_ai()
	ck.call("blocks enable before login", not Settings.ai_on and "登录" in api_info.text)
	Settings.codex.start_login(true)
	var saw_code:= await _codex_wait(func(): return Settings.codex.device_code == "SHIN-2026" and codex_code_box.visible, 3.0)
	ck.call("device code shown in UI", saw_code and Settings.codex.device_url == "https://auth.openai.com/codex/device")
	var logged_in:= await _codex_wait(func(): return Settings.codex.login == "chatgpt" and not Settings.codex.login_running, 4.0)
	ck.call("device login completes", logged_in and Settings.codex.usable() and not codex_code_box.visible)
	_enable_ai()
	ck.call("enable builtin codex without pairing", Settings.ai_on and Settings.ai_base == 2 and Settings.codex_via == 0 and Settings.pairing == "" and Settings.active("combat"))
	Settings.profiles = {
		"combat": {"source": 2, "model": "", "effort": 1, "notes": ""},
		"reply": {"source": 2, "model": "", "effort": 2, "notes": "直接作答"},
		"judge": {"source": 2, "model": "", "effort": 1, "notes": ""},
		"ending": {"source": 2, "model": "", "effort": 1, "notes": ""},
		"review": {"source": 2, "model": "", "effort": 1, "notes": ""},
	}
	await _v12_fresh("gojo")
	_v12_face(9)
	var b:= battle
	var book = b.book
	book.model_allowed = true
	var api = b._channel("combat")
	var voice = b._channel("reply")
	var judge = b._channel("judge")
	b.director = api
	b.talker = voice
	b.referee = judge
	# 1. Combat role via CodexHost
	api.latest = api.snapshot()
	api.busy = true
	api.sent_t = b.stats.time
	api.issued_ms = Time.get_ticks_msec()
	var err_c:= Settings.send_model(api.http, "combat", api.payload(api.latest), KingAPI.API)
	await _codex_wait(func(): return not api.busy, 4.0)
	ck.call("combat role via builtin codex", err_c == OK and b.ai_boost > 0 and api.status == "在线")
	# 2. Reply role via CodexHost
	b.hear("还需要跑脚本吗？")
	voice.submit_n = 1
	voice.sent_turn = 1
	voice.latest = voice.snapshot()
	voice.busy = true
	voice.sent_t = b.stats.time
	voice.issued_ms = Time.get_ticks_msec()
	var err_r:= Settings.send_model(voice.http, "reply", voice.payload(voice.latest), KingAPI.API)
	await _codex_wait(func(): return not voice.busy, 4.0)
	ck.call("reply role via builtin codex", err_r == OK and voice.last_spoken == "无需脚本，直接来战。" and b.respect > 15)
	# 3. Judge role via CodexHost (bare JSON -> judge_vow -> vow_vm)
	b.gojo.dom = 100
	b.submit_words("[束缚：清空领域，换输出提升40%]")
	judge.judging = b.vow_counter
	judge.latest = judge.snapshot()
	judge.busy = true
	judge.sent_t = b.stats.time
	judge.issued_ms = Time.get_ticks_msec()
	var err_j:= Settings.send_model(judge.http, "judge", judge.payload(judge.latest), KingAPI.API)
	await _codex_wait(func(): return not judge.busy, 4.0)
	ck.call("judge role applies real vow_vm", err_j == OK and b.gojo.dom == 0 and not b.gojo.pact.is_empty() and b.gojo.pact.has("vm"))
	# 4. Ending role via CodexHost
	b.gojo.hp = 0
	b.gojo.die()
	b._on_player_killed("melee", b.sukuna)
	b._check_end()
	book.request("ending")
	await _codex_wait(func(): return not book.beats.is_empty(), 4.0)
	ck.call("ending role via builtin codex", book.beats.size() == 2 and book.beats[0][1] == "approach")
	# 5. Review role via CodexHost
	book.finish()
	book.request("review")
	await _codex_wait(func(): return not book.tentative and book.grade == "SS", 4.0)
	ck.call("review role via builtin codex", book.grade == "SS" and book.note == "模型复盘" and "内置 Codex" in book.story)
	# 6. Error codes, timeout & cancellation
	var probe_codes:= []
	for bad_model in ["fail-404", "fail-429", "slow-timeout", "fail-401"]:
		var ph:= HTTPRequest.new()
		ph.timeout = 0.55 if bad_model == "slow-timeout" else 5.0
		add_child(ph)
		var got:= [-1]
		ph.request_completed.connect(func(_res, code, _h, _body): got[0] = code)
		Settings.codex.send(ph, "combat", {"model": bad_model, "reasoning_effort": "low", "messages": [{"role": "system", "content": "s"}, {"role": "user", "content": "u"}]})
		await _codex_wait(func(): return got[0] >= 0, 4.0)
		probe_codes.append(got[0])
		ph.queue_free()
	ck.call("error classification 404/429/504/401", probe_codes == [404, 429, 504, 401] and Settings.codex.login == "none")
	var host = Settings.codex
	ck.call("limit wins over hp",host.classify("hp=1401\n429 rate limit exceeded")==429)
	ck.call("id not status",host.classify("request id=4012 failed")==502 and host.classify("hp=429")==502)
	ck.call("http auth",host.classify("unexpected status 401: session expired")==401)
	ck.call("log links",host.parse_login("https://example.org/ https://auth.openai.com/ok").url=="https://auth.openai.com/ok")
	host.login="apikey"
	ck.call("billing mode blocked",not host.usable() and not Settings.active("judge"))
	var jt:=[{"name":"judge_vow"}]
	ck.call("empty judge",host.convert_reply("{}","judge",jt).is_empty() and host.convert_reply('{"calls":[]}',"judge",jt).is_empty())
	ck.call("empty award",host.convert_reply('{"accept":true,"reason":"ok","id":2}',"judge",jt,2).is_empty())
	var denial:='{"accept":false,"reason":"wait","id":2}'
	ck.call("id integrity",host.convert_reply(denial,"judge",jt,1).is_empty() and not host.convert_reply(denial,"judge",jt,2).is_empty())
	ck.call("deliberate silence",not host.convert_reply('{"beats":[]}',"ending",[]).is_empty() and not host.convert_reply('{"speech":""}',"reply",[]).is_empty())
	# Re-login to test cancellation
	Settings.codex.login = "chatgpt"
	var ch:= HTTPRequest.new()
	ch.timeout = 10.0
	add_child(ch)
	Settings.codex.send(ch, "combat", {"model": "slow-timeout", "reasoning_effort": "low", "messages": [{"role": "system", "content": "s"}, {"role": "user", "content": "u"}]})
	ck.call("busy while running", Settings.model_busy(ch))
	Settings.cancel_model(ch)
	ck.call("cancel kills codex job", not Settings.model_busy(ch))
	ch.queue_free()
	ck.call("diagnostics recorded", Settings.codex.history.size() >= 5 and "退出码" in Settings.codex.diagnostics())
	# 7. Logout + Termux fallback toggle
	Settings.codex.logout()
	await _codex_wait(func(): return Settings.codex.login == "none" and not FileAccess.file_exists(Settings.codex.home + "/auth.json"), 3.0)
	ck.call("logout clears auth.json", Settings.codex.login == "none" and not FileAccess.file_exists(Settings.codex.home + "/auth.json") and not Settings.active("combat"))
	_open_ai()
	codex_mode_pick.select(1)
	_refresh_codex_ui()
	ck.call("termux fallback toggle", bridge_box.visible and not codex_box.visible)
	# 8. Font glyph check on new UI strings
	var font: Font = ThemeDB.fallback_font
	if font == null and ResourceLoader.exists("res://assets/fonts/game.fontdata"):
		font = load("res://assets/fonts/game.fontdata") as Font
	var sample:= "软件内置无需脚本设备码登录浏览器登录刷新状态退出登录一次性代码登录链接打开登录页复制代码取消登录最近请求记录登录失效鉴权拒绝模型不可用频率限制请求超时御厨子斩击骤停结界密闭粉尘竈开温压炸药爆轰满贯碎裂"
	var miss:= 0
	if font:
		for idx in sample.length():
			if not font.has_char(sample.unicode_at(idx)):
				miss += 1
	ck.call("font covers all new UI glyphs", font != null and miss == 0)
	Settings.codex.shutdown()
	hud.unbind()
	battle.queue_free()
	battle = null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.35).timeout
	print("CODEX DONE ", score)
	get_tree().quit(0 if score[1] == 0 else 1)

func _visible_triangles(n: Node) -> int:
	var result:=0
	for item in n.find_children("*","MeshInstance3D",true,false):
		if item.is_visible_in_tree() and item.mesh!=null:
			for surf in item.mesh.get_surface_count():
				var count:int=item.mesh.surface_get_array_index_len(surf)
				if count<=0:
					count=item.mesh.surface_get_array_len(surf)
				result+=count/3
	return result

func _test_motion202() -> void:
	Settings.ai_on=false
	Settings.sfx_volume=0
	var score:=[0,0]
	var ck:=func(label:String,ok:bool):
		score[0 if ok else 1]+=1
		print("MOTION ", "PASS " if ok else "FAIL ",label)
	var extra:=["slip_left","slip_right","body_hook","rising_strike","palm_recoil","knee_drive","kick_recover","cross_block","ascend","drop","touchdown","pull_blue","prime_red","dual_orbit","converge","fuga_ignite","draw_fire","bow","release_fire","enmaten","world_point","gavel_raise","gavel_court","trumpet_call","boogie_clap","piercing_blood","iai_draw","iai_slash","spear_thrust","shadow_dog","shadow_bird","shadow_elephant","wheel_brace","wheel_rise","voice_focus","voice_burst"]
	# v20.3 visible triangles in the same pose, excluding hidden hand variants.
	var baseline:={
		"gojo":[23854, 6508],
		"yuji":[23550, 6620],
		"yuta":[24088, 6990],
		"kashimo":[22331, 6668],
		"higuruma":[22160, 6740],
		"maki":[23461, 7398],
		"todo":[21982, 3686],
		"sukuna_yuji":[25329, 6572],
		"sukuna_megumi":[25858, 6508],
		"sukuna_true":[31758, 12904],
		"megumi":[24518, 6508],
		"angel":[25729, 6508],
		"toji":[24931, 7068],
		"yutajo":[25916, 6468],
		"shoko":[1040000, 18000],
		"inumaki":[26966, 6508],
		"mahoraga":[31840, 6863],
		"choso":[23203, 6636],
		"uro":[21258, 6396],
		"nanami":[500000, 15000],
		"miwa":[1590000, 6400],
		"miwa_grad":[1590000, 6400],
		"mai":[53000,11000],"utahime":[53000,11000],"naoya":[60000,11000],"gojo_school":[61000,11000],
		"ryu":[28588, 7660],
		"kurourushi":[19968, 7310],
	}
	var all_tris:=0
	for kit in Kits.ORDER:
		var r:=Rig.build_player(kit,false)
		add_child(r)
		r.pose("maho_idle" if kit=="mahoraga" else "relaxed")
		r.snap()
		var tris:=_visible_triangles(r)
		all_tris+=tris
		var arms:=Viewmodel.new()
		add_child(arms)
		arms.build(false,kit)
		var fp:=_visible_triangles(arms)
		arms.free()
		var body_key:String="sukuna" if kit=="sukuna_megumi" else Kits.model_of(kit)
		var cached:=not MeshKit.group("body_"+body_key).is_empty() and not MeshKit.group("arms_"+kit).is_empty()
		ck.call("%s body %d arms %d"%[kit,tris,fp], cached and tris>baseline[kit][0] and fp>baseline[kit][1])
		if kit=="uro":
			var upper:=r.joints.spine.get_node_or_null("sky_upper") as MeshInstance3D
			var lower:=r.joints.hips.get_node_or_null("sky_lower") as MeshInstance3D
			var bank:=MeshKit.group("body_uro")
			var hands:=MeshKit.group("arms_uro")
			var fingers_ok:=hands.size()==Viewmodel.SHAPES.size()*2
			for part in hands.values():
				fingers_ok=fingers_ok and part.surface_get_array_index_len(0)>24000
			ck.call("Uro first-person gestures %d"%hands.size(),fingers_ok)
			var curved:=true
			for side in ["l","r"]:
				for key in ["hand_"+side+"_open","hand_"+side+"_fist","hip_"+side,"kn_"+side,"sh_"+side,"el_"+side]:
					var part: ArrayMesh=bank[key]
					curved=curved and part.surface_get_array_index_len(0)>42000
					var data:=part.surface_get_arrays(0)
					var pts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
					var ns:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
					for vi in pts.size():
						if not pts[vi].is_finite() or not ns[vi].is_finite() or ns[vi].length_squared()<0.9:
							curved=false
							break
			ck.call("Uro indexed arms hands thighs and feet",curved)
			var split:=MeshKit._read_group("body_uro_limbs")
			ck.call("Uro limb cache complete",split.size()==12 and split.has("kn_r") and split.has("sh_l") and split.has("el_r"))
			var total:=0
			for part:String in ["hips","spine","hip_l","hip_r","kn_l","kn_r","sh_l","sh_r","el_l","el_r"]:
				total+=bank[part].surface_get_array_index_len(0)/3
			ck.call("Uro geometry delta "+str(total-392811),total-392811==650000)
			r.sky_effect.set_enabled(false)
			var box: AABB=r.extras.uro_hair.mesh.get_aabb()
			ck.call("Uro hanging hair",box.position.y+0.18 < -0.40 and box.end.y+0.18 < 0.32)
			var lower_node: MeshInstance3D=r.joints.hips.get_child(0)
			var skeleton: Skeleton3D=r.extras.lower_rig
			var skin_ok:=lower_node.get_node(lower_node.skeleton)==skeleton and lower_node.skin.get_bind_count()==4
			var lower_data:=lower_node.mesh.surface_get_arrays(0)
			var weights: PackedFloat32Array=lower_data[Mesh.ARRAY_WEIGHTS]
			var points: PackedVector3Array=lower_data[Mesh.ARRAY_VERTEX]
			skin_ok=skin_ok and weights.size()==points.size()*4
			for vi in points.size():
				var wi:=vi*4
				var sum:=weights[wi]+weights[wi+1]+weights[wi+2]+weights[wi+3]
				skin_ok=skin_ok and absf(sum-1.0)<0.0001
			ck.call("Uro skin and normalized weights",skin_ok)
			var body_only:=_visible_triangles(r)
			ck.call("Uro visible body during burnout %d"%body_only,body_only==531204+650000 and tris-body_only==12910)
			r._set_hand("l","fist")
			r._set_hand("r","fist")
			var combat_tris:=_visible_triangles(r)
			ck.call("Uro burnout closed fists %d"%combat_tris,combat_tris==body_only)
			r._set_hand("l","open")
			r._set_hand("r","open")
			r.sky_effect.set_enabled(true)
			ck.call("Uro sky restores separate count",_visible_triangles(r)==tris)
			ck.call("Uro body is independent of runtime sky",bank.has("hair") and not bank.has("sky_upper") and not bank.has("sky_lower") and bank.size()==18)
			var instance:=Rig.build_player("uro",true)
			var sky:=r.sky_effect
			ck.call("Uro shared geometry, independent materials",sky.material!=instance.sky_effect.material and upper.mesh==instance.sky_effect.panels[0].mesh)
			sky.cast("purple")
			for tick in 8:
				r.animate(1.0/60)
			ck.call("Uro cast displaces sky on this actor only",sky.elapsed>0 and sky.strength>0.38 and instance.sky_effect.strength==0 and absf(r.extras.uro_hair.rotation.z)>0.0001)
			instance.free()
			var follows:=true
			for pose_name in ["knee_drive","kick","relaxed"]:
				r.pose(pose_name)
				for step in 12:
					r.animate(1.0/60.0)
					for joint in ["hip_l","hip_r","spine"]:
						var bone:=skeleton.find_bone(joint)
						follows=follows and skeleton.get_bone_pose(bone).is_equal_approx(r.joints[joint].transform)
			ck.call("Uro raises knee, kicks and returns to rest",follows)
			for tick in 100:
				r.animate(1.0/60)
			ck.call("Uro settles after cast",sky.strength<0.01)
			var separate:=is_instance_valid(upper) and is_instance_valid(lower) and upper.mesh!=lower.mesh
			for lite in [true,false]:
				r.set_quality(lite)
				ck.call("Uro screen refraction setting "+str(lite),sky.material.shader.code.contains("hint_screen_texture")!=lite and (r.mat.next_pass==null)==lite)
				separate=separate and upper.material_override is ShaderMaterial and upper.material_override==lower.material_override and upper.material_override!=r.mat
			ck.call("Uro sky follows separate joints and keeps shader across quality changes",separate)
		var ok:=true
		for p in extra:
			ok=ok and r._pose_cache.has(p)
			r.pose(p,64)
			for fps in [120,60,30,24,15]:
				r.animate(1.0/fps)
				for j in Rig.JOINTS:
					ok=ok and r.joints[j].global_transform.is_finite() and r._cur[j].length()<6.0
		ck.call(kit+" joints",ok)
		r.free()
	print("LIVE TRIS ",all_tris)
	ck.call("28 high-detail rigs (>=1M tris)",all_tris>=1000000)
	# Check the actual player state machine, canonical poses, and first-person rig at 60 Hz.
	for spec in [
		["gojo","blue_max",0.22,"pull_blue"],
		["gojo","red_max",0.22,"prime_red"],
		["gojo","purple",0.4,"dual_orbit"],
		["gojo","purple",0.95,"converge"],
		["yuji","divergent",0.14,"rising_strike"],
		["yuji","blood",0.08,"piercing_blood"],
		["sukuna_yuji","sfuga",0.04,"fuga_ignite"],
		["sukuna_yuji","sfuga",0.14,"draw_fire"],
		["sukuna_yuji","sfuga",0.48,"bow"],
		["sukuna_yuji","sfuga",0.76,"release_fire"],
		["sukuna_true","domain",0.25,"enmaten"],
		["higuruma","domain",0.25,"gavel_court"],
		["angel","ladder",0.35,"trumpet_call"],
		["todo","swap",0.06,"boogie_clap"],
		["maki","iai",0.12,"iai_slash"],
		["toji","spear",0.08,"spear_thrust"],
		["megumi","dogs",0.15,"shadow_dog"],
		["megumi","nue",0.12,"shadow_bird"],
		["megumi","elephant",0.15,"shadow_elephant"],
		["inumaki","assist_red",0.22,"voice_burst"],
		["mahoraga","wheel_purple",0.58,"wheel_rise"]
	]:
		await _v12_fresh(spec[0])
		var g:Gojo=battle.gojo
		g.start_action(spec[1])
		g.action_t=spec[2]
		for n in 6:
			g._body_pose(1.0/60.0)
			g.rig.animate(1.0/60.0)
			battle.vm.update(1.0/60.0,g)
		ck.call(spec[0]+":"+spec[3],g.rig.active_pose==spec[3] and battle.vm.arm_l.transform.is_finite() and battle.vm.arm_r.transform.is_finite())
	# Verify Furnace Open (灶·开) sideways archer alignment & 1st/3rd person flame bow-and-arrow VFX
	await _v12_fresh("sukuna_yuji")
	var sg:Gojo=battle.gojo
	sg.rotation = Vector3.ZERO
	sg.look_yaw = 0.0
	sg.start_action("sfuga")
	sg.action_t = 0.48
	sg._body_pose(1.0/60.0)
	sg.rig.look_w = 0.0
	sg.rig.snap()
	sg.rig.animate(0.0)
	battle.vm.update(1.0/60.0, sg)
	var hl_local:= sg.rig.global_transform.affine_inverse() * sg.rig.hand_l.global_position
	var hr_local:= sg.rig.global_transform.affine_inverse() * sg.rig.hand_r.global_position
	var bow_aim:= (hl_local - hr_local).normalized()
	var l_open: bool = (sg.rig._hands["l"]["open"] as MeshInstance3D).visible
	var r_fist: bool = (sg.rig._hands["r"]["fist"] as MeshInstance3D).visible
	ck.call("fuga archer bow alignment + open left / drawn right fist", bow_aim.z > 0.90 and hl_local.z > 0.65 and hr_local.z < 0.05 and l_open and r_fist)
	ck.call("fuga 1st-person flame arrow & bow visible + single-surface fx meshes",
		battle.vm._fuga_arrow != null and battle.vm._fuga_arrow.visible and battle.vm._fuga_bow != null and battle.vm._fuga_bow.visible
		and battle.fx.mesh_arrow.get_surface_count() == 1 and battle.fx.mesh_fuga_bow.get_surface_count() == 1)
	# Verify JJK Ch. 258-259 Domain Kamino (伏魔御厨子 · 竈「开」): dust accumulation, slash-stop barrier seal, full-Shrine thermobaric detonation & Simple Domain counterplay
	await _v12_fresh("sukuna_true")
	var pg: Gojo = battle.gojo
	var es: Sukuna = battle.sukuna
	pg.position = Vector3.ZERO
	es.position = Vector3(48.0, 0.0, 0.0)
	pg.hp = pg.max_hp
	es.hp = es.max_hp
	battle.roster._fuga_burst(Vector3.ZERO)
	var out_no_dom: bool = es.hp == es.max_hp
	pg.ce = pg.max_ce
	battle.roster._pshrine_open()
	for i in 120:
		battle.roster._pshrine_tick(1.0 / 60.0)
	var p_dust: float = float(battle.roster.ps.get("dust", 0.0))
	es.hp = es.max_hp
	es.invuln = 0.0
	pg.start_action("sfuga")
	var hp_before_seal:= es.hp
	for i in 24:
		battle.roster._pshrine_tick(1.0 / 60.0)
	var p_sealed_pauses_slashes: bool = bool(battle.roster.ps.get("sealed", false)) and es.hp == hp_before_seal
	battle.roster.ps["dust"] = 100.0
	battle.roster._fuga_burst(Vector3.ZERO)
	var p_thermo_dmg: float = es.max_hp - es.hp
	ck.call("player pshrine dust + slash-stop seal + 48m full-domain thermobaric detonation",
		out_no_dom and p_dust > 25.0 and p_sealed_pauses_slashes and p_thermo_dmg > 2400.0 and float(battle.roster.ps.get("dust", 1.0)) == 0.0)
	var m_dom:= await _test_maho("sukuna_true")
	battle.roster._pshrine_open()
	battle.roster.ps["dust"] = 100.0
	m_dom.position = battle.gojo.position + Vector3(46.0, 0.0, 0.0)
	m_dom.hp = 500.0
	m_dom.invuln = 0.0
	battle.roster._fuga_burst(battle.gojo.position)
	_v12_run({}, 1)
	ck.call("domain Kamino lethal tag 竈「开」 shares 开 adaptation phenomenon",
		not m_dom.alive and battle.maho_finish == "竈「开」" and m_dom.adapt.has("开"))
	await _v12_fresh("yuji")
	var yg: Gojo = battle.gojo
	var bsk: Sukuna = battle.sukuna
	bsk.position = Vector3.ZERO
	yg.position = Vector3(35.0, 0.0, 0.0)
	bsk.ce = 150.0
	battle._start_shrine(bsk, 1.0)
	yg.invuln = 60.0
	_v12_run({}, 90)
	var e_dust: float = float(battle.shrine.get("dust", 0.0))
	yg.invuln = 0.0
	yg.hp = yg.max_hp
	bsk.start_action("fuga")
	battle._domain(0.25)
	var e_sealed_pauses_slashes: bool = bool(battle.shrine.get("sealed", false)) and yg.hp == yg.max_hp
	bsk.end_action()
	yg.position = Vector3(42.0, 0.0, 0.0)
	yg.hp = yg.max_hp
	yg.invuln = 0.0
	yg.sd = 100.0
	battle.on_simple_domain(true)
	battle.shrine["dust"] = 100.0
	battle._fuga_explode(Vector3.ZERO)
	var sd_thermo_hit: float = yg.max_hp - yg.hp
	var sd_saved_and_broke: bool = yg.alive and sd_thermo_hit > 0.0 and yg.sd <= 0.0
	yg.position = Vector3(58.0, 0.0, 0.0)
	yg.hp = yg.max_hp
	yg.invuln = 0.0
	battle.shrine["dust"] = 100.0
	battle._fuga_explode(Vector3.ZERO)
	var escaped_ok: bool = yg.hp == yg.max_hp
	yg.position = Vector3(42.0, 0.0, 0.0)
	yg.hp = yg.max_hp
	yg.invuln = 0.0
	battle.shrine["dust"] = 100.0
	battle._fuga_explode(Vector3.ZERO)
	var raw_thermo_dead: bool = not yg.alive
	ck.call("enemy shrine dust + seal + 42m thermobaric lethal + Simple Domain saves + escape",
		e_dust > 25.0 and e_sealed_pauses_slashes and raw_thermo_dead and sd_saved_and_broke and escaped_ok)
	# Verify exact Mahoraga one-shot calibration across all 3 difficulties (enemy Mahoraga 1800/2200/3000 & player Mahoraga 1840)
	var saved_diff: int = Settings.difficulty
	var expect_mhp:= [1800.0, 2200.0, 3000.0]
	for d_idx in [0, 1, 2]:
		for sk_kit in ["sukuna_yuji", "sukuna_true"]:
			var m_one:= await _test_maho(sk_kit, d_idx)
			m_one.stunned = 0.0
			m_one.invuln = 0.0
			m_one.hp = m_one.max_hp
			var dealt_zero: float = battle.roster.deal(m_one, battle.roster._fuga_base_dmg(), "purple", Vector3.ZERO, 0.0, -1.0, Vector3.INF, "开")
			var exact_kill: bool = m_one.max_hp == expect_mhp[d_idx] and not m_one.alive and dealt_zero >= m_one.max_hp and dealt_zero <= m_one.max_hp + 0.5
			var m_one2:= await _test_maho(sk_kit, d_idx)
			m_one2.stunned = 0.0
			m_one2.invuln = 0.0
			m_one2.hp = m_one2.max_hp
			m_one2.contact("开")
			m_one2.adapt_lv["开"] = 1
			battle.roster._fuga_burst(m_one2.position)
			var one_turn_lives: bool = m_one2.alive and absf(m_one2.hp - m_one2.max_hp * 0.25) < 1.0
			ck.call("diff%d %s exact 1-shot enemy Mahoraga (%.0f) & 1-turn survives (%.0f)" % [d_idx, sk_kit, m_one2.max_hp, m_one2.hp], exact_kill and one_turn_lives)
		await _v12_fresh("mahoraga", 300, d_idx)
		var mg: Gojo = battle.gojo
		mg.invuln = 0.0
		mg.hp = mg.max_hp
		battle._fuga_explode(mg.position)
		var p_maho_dead: bool = not mg.alive
		await _v12_fresh("mahoraga", 300, d_idx)
		var mg2: Gojo = battle.gojo
		mg2.invuln = 0.0
		mg2.hp = mg2.max_hp
		battle.wheel_actor.contact("灶·开", "灶·开", false, 5.2)
		battle.wheel_actor.adapt_lv["灶·开"] = 1
		battle._fuga_explode(mg2.position)
		var p_maho_1turn: bool = mg2.alive and absf(mg2.hp - mg2.max_hp * 0.25) < 1.0
		ck.call("diff%d enemy Fuga exact 1-shot player Mahoraga (1840) & 1-turn survives (%.0f)" % [d_idx, mg2.hp], p_maho_dead and p_maho_1turn)
	Settings.difficulty = saved_diff
	await _v12_fresh("yuji")
	var player:Gojo=battle.gojo
	player.position.y=1.2
	player.vel.y=6.0
	player._body_pose(0.016)
	ck.call("ascend",player.rig.active_pose=="ascend")
	player.vel.y=-6.0
	player._body_pose(0.016)
	ck.call("drop",player.rig.active_pose=="drop")
	player.position.y=0
	player._body_pose(0.016)
	ck.call("touchdown",player.rig.active_pose=="touchdown")
	player.rig.parry_left=0.13
	player.rig.animate(0.016)
	ck.call("parry",player.rig.active_pose=="cross_block")
	for i in 20:
		player._body_pose(0.016)
		player.rig.animate(0.016)
	ck.call("release",player.rig.active_pose not in ["cross_block","touchdown"])
	hud.unbind()
	battle.queue_free()
	battle=null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.4).timeout
	print("MOTION DONE ",score)
	get_tree().quit(0 if score[1]==0 else 1)


func _run_sendai_tests() -> void:
	var suite = load("res://scripts/sendai_test.gd").new()
	await suite.run(self)

func _run_lab_tests() -> void:
	var suite=load("res://scripts/lab_test.gd").new()
	await suite.run(self)


func _summer_button(slot:String,n:=47) -> void:
	var input:={"move":Vector2.ZERO}
	input[slot]=true
	_v12_run(input,1)
	_v12_run({"move":Vector2.ZERO},n)

func _run_summer_tests() -> void:
	var score:=[0,0]
	var ck:=func(title:String,ok:bool):
		score[0 if ok else 1]+=1
		print("SUMMER ", "PASS " if ok else "FAIL ",title)
	Settings.ai_on=false
	Settings.voice_on=false
	Settings.start_view=0
	_open_summer()
	await get_tree().process_frame
	ck.call("mode intro",panels.summer.visible and panels.summer.size.y<=720)
	_open_select()
	for key:String in ["shoko","miwa","miwa_grad","gojo_school","mai","naoya","utahime"]:
		_select_kit(key)
		await get_tree().process_frame
		ck.call(key+" select",_uro_button.visible and panels.select.size.y<=720)
		_inspect_uro()
		await get_tree().process_frame
		var tri:=_visible_triangles(_uro_view.model)
		var ok:=tri>25000
		if key in Kits.MIWA:ok=tri>=1600000 and tri<=1610000
		if key=="shoko":ok=tri>=1040000 and tri<=1060000
		ck.call(key+" visible %d"%tri,ok)
		_close_uro()
	for key:String in Kits.SCHOOL:
		await start_battle(451,true,key,true)
		battle.set_process(false)
		battle.bot=null
		_v12_run({"move":Vector2.ZERO},3)
		var g:=battle.gojo
		var r:=battle.roster
		_v12_face(2.1)
		var hp:=battle.sukuna.hp
		g.tech=100.0
		_summer_button("blue",70)
		ck.call(key+" blue",battle.stats.get(key+"_blue",0)==1)
		match key:
			"mai":
				ck.call("shot",r.rounds==5 and battle.sukuna.hp<hp)
				_summer_button("red",62)
				ck.call("reload",r.rounds==6)
				for i in 6:_summer_button("blue")
				ck.call("empty cylinder",r.rounds==0 and not g.ready_for("blue"))
				g.tech=100.0
				_summer_button("purple",60)
				ck.call("seventh round",r.constructed and not r.ammo_ready("purple"))
			"utahime":
				ck.call("ward",r.in_ward())
				_summer_button("red")
				ck.call("clap",battle.sukuna.hp<hp)
				g.tech=100.0
				_summer_button("purple",64)
				ck.call("full ritual",r.ward_full and r.ward_radius>10)
				g.position+=Vector3.RIGHT*21
				ck.call("outside ward",not r.in_ward())
			"naoya":
				ck.call("projection",r.projected==1 and battle.sukuna.hp<hp)
				_summer_button("red",23)
				ck.call("freeze",battle.stats.get("naoya_red",0)==1)
				_v12_run({"move":Vector2.ZERO},31)
				g.tech=100.0
				_summer_button("purple")
				ck.call("combo",r.projected==0 and battle.stats.get("naoya_purple",0)==1)
			"gojo_school":
				ck.call("compression",battle.sukuna.hp<hp)
				ck.call("slots",g.techniques()==["blue","sdomain"] and not g.ready_for("domain") and not g.ready_for("red") and not g.ready_for("purple") and not g.ready_for("heal"))
				_summer_button("sdomain",17)
				ck.call("falling blossom",r.petals>0 and r.falling_guard(battle.sukuna,{"kind":"shrine"}))
				g.burnout=3.0
				_v12_run({"move":Vector2.ZERO},2)
				ck.call("burnout",r.petals==0 and r.pull.is_empty())
	var saved_kit:=Settings.kit
	await start_battle(443,true,"",false,true)
	battle.bot=null
	battle.set_process(false)
	var b:=battle
	ck.call("summer",b.summer and not b.training and b.state=="fight" and b.gojo.kit=="gojo_school" and b.sukuna.display_name=="禅院甚尔" and b.geto.display_name=="夏油杰")
	ck.call("team",b.enemies.size()==1 and b.enemies[0]==b.sukuna and b.geto.team==b.gojo.team)
	var initial:=b.geto.position
	_v12_run({"move":Vector2.ZERO},540)
	ck.call("partner movement",b.geto.position.distance_to(initial)>1)
	ck.call("partner damage %.1f"%b.stats.partner_damage,b.stats.partner_damage>0 and b.sukuna.hp<b.sukuna.max_hp)
	ck.call("spirit cast",b.stats.spirit_hits>0)
	ck.call("boss strikes",b.geto.hp<b.geto.max_hp or b.gojo.hp<b.gojo.max_hp)
	ck.call("no shrine",b.sukuna.dom==0 and b.state=="fight")
	_v12_face(2.0)
	b.roster.petals=1.0
	var old:=b.gojo.hp
	b._hit_player(b.sukuna,{"kind":"spear","dmg":58.0,"knock":4.0,"stun":0.3},Vector3.BACK)
	ck.call("real guard",b.gojo.hp==old and b.stats.get("petal_blocks",0)>0)
	b._deal(b.sukuna,9999,"blue",Vector3.ZERO,0.0)
	b._check_end()
	ck.call("victory",b.state=="end" and b._won)
	_v12_run({"move":Vector2.ZERO},270)
	ck.call("results",panels.result.visible and b.rec.frames.size()>5)
	ck.call("partner review","夏油" in b.book.story and "甚尔" in b.book.story and "宿傩" not in b.book.story)
	start_replay()
	await get_tree().process_frame
	if replay:
		replay.seek(2.0)
		ck.call("replay",replay._names[1]=="禅院甚尔" and replay._rigs[1]!=null and replay._rigs[3]!=null)
		replay.close()
	else:ck.call("replay",false)
	ck.call("selection unchanged",Settings.kit==saved_kit)
	await start_battle(451,true,"gojo")
	ck.call("standard fight",not battle.summer and not battle.training and battle.geto==null and battle.gojo.kit=="gojo")
	hud.unbind()
	battle.queue_free()
	battle=null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.2).timeout
	print("SUMMER DONE ",score)
	get_tree().quit(1 if score[1] else 0)

func _jump_peak212()->float:
	_v12_run({"jump":true,"jump_held":true},1)
	var apex:=0.0
	for i in 100:
		apex=maxf(apex,battle.gojo.position.y)
		_v12_run({"jump_held":true},1)
	return apex

func _run_miwa_tests()->void:
	var score:=[0,0]
	var ck:=func(title:String,ok:bool):
		score[0 if ok else 1]+=1
		print("MIWA ", "PASS " if ok else "FAIL ",title)
	Settings.ai_on=false
	Settings.voice_on=false
	Settings.start_view=Battle.View.THIRD
	var rig:=Rig.build_player("miwa_grad",false)
	add_child(rig)
	rig.pose("relaxed")
	rig.snap()
	var angles:=[]
	for v:Vector3 in [Vector3.ZERO,Vector3.RIGHT*6,Vector3.RIGHT*16,Vector3.LEFT*16,Vector3.BACK*16,Vector3.DOWN*15,Vector3.ZERO]:
		for i in 60:
			rig.position+=v/60
			rig.animate(1.0/60)
		angles.append(rig.dangles[3].rot)
	ck.call("wind "+str(angles),angles[2].y<angles[1].y and angles[1].y<-0.04 and angles[3].y>0.12 and angles[4].x>0.23 and angles[5].x>0.06 and angles[6].distance_to(angles[0])<0.08)
	ck.call("shoulder sockets",rig.joints.sh_l.position.y<0.435 and absf(rig.joints.sh_r.position.x)<0.17)
	rig.free()
	for key:String in ["miwa","miwa_grad","uro","toji","gojo_school","shoko","choso","mai","naoya","utahime","angel","kurourushi","inumaki","todo","kashimo"]:
		await start_battle(451,true,key,true)
		battle.set_process(false)
		battle.bot=null
		_v12_run({"move":Vector2.ZERO},3)
		_v12_face(5)
		var g:=battle.gojo
		var r:=battle.roster
		g.bf_chain=12
		if key not in Gojo.LATENT_DOMAINS:
			ck.call(key+" excluded",not g.try_awaken_domain(0.0) and not g.domain_awakened)
		g.bf_chain=0
		if key in Kits.MIWA:
			var grad:=key=="miwa_grad"
			ck.call(key+" roster",g.display_name==("毕业三轮霞" if grad else "京都校三轮霞") and (not grad or g.K.age==20))
			ck.call(key+" shared asset",Kits.model_of(key)=="miwa" and _visible_triangles(g.rig)>1590000)
			battle.lab.change_weapon("empty")
			ck.call(key+" unarmed",not g.ready_for("red"))
			battle.lab.change_weapon("default")
			var apex:=_jump_peak212()
			g.K.jump=15.0
			var original:=_jump_peak212()
			g.K.jump=Kits.DEF[key].jump
			ck.call(key+" apex %.4f / %.4f"%[apex,original],absf(apex/original-0.5)<0.01)
			_summer_button("red",30)
			ck.call(key+" simple domain",g.sd>0 and r.miwa_time>0)
			_v12_face(2.05)
			_v12_run({},3)
			ck.call(key+" movement",(g.sd>0)==grad and (r.miwa_time>0)==grad and (not grad or battle.stats.get("miwa_counter",0)==1))
			if grad:
				_summer_button("jump",15)
				ck.call("in air",g.position.y>1 and g.sd>0 and g.position.distance_to(r.miwa_origin)<0.25)
				_v12_run({},46)
				_summer_button("blink",22)
				ck.call("step",g.sd>0 and r.miwa_time>0)
				g.tech=100.0
				_summer_button("purple",46)
				ck.call("mobile slash",g.sd>0 and battle.stats.get(key+"_purple",0)==1 and g.position.distance_to(r.miwa_origin)<0.25)
				_v12_run({},190)
				ck.call("expires",g.sd==0 and r.miwa_time==0)
		elif key=="uro":
			_v12_run({"jump_held":true},12)
			ck.call("Uro flying",g.thrusting and g.position.y>0)
			var y:=g.position.y
			battle.lab.option("burn",true)
			_v12_run({"jump_held":true},3)
			hud.update_battle(battle,0.016)
			ck.call("thrust cut",not g.thrusting and g.position.y<y and not g.rig.sky_effect.enabled and hud._captions.jump.text=="跳跃")
			_v12_run({},70)
			var apex:=_jump_peak212()
			ck.call("burn jump %.4f"%apex,apex>3.8 and apex<4.2 and g.position.y<0.05 and not g.thrusting)
			battle.lab.option("burn",false)
			_v12_run({"jump_held":true},8)
			hud.update_battle(battle,0.016)
			ck.call("flight restored",g.thrusting and g.rig.sky_effect.enabled and hud._captions.jump.text=="飞行")
		elif key in Gojo.LATENT_DOMAINS:
			g.bf_chain=2
			ck.call(key+" RCT threshold",is_equal_approx(g.awaken_chance(),0.36) or key=="kurourushi")
			g.bf_chain=3
			ck.call(key+" streak",not g.try_awaken_domain(0.0))
			g.bf_chain=4
			g.max_ce=0
			ck.call(key+" zero CE",not g.try_awaken_domain(0.0))
			g.max_ce=100
			ck.call(key+" chance",is_equal_approx(g.domain_chance(),0.08) and not g.try_awaken_domain(0.08))
			g.bf_chain=15
			ck.call(key+" cap",is_equal_approx(g.domain_chance(),0.4))
			g.bf_chain=4
			if key=="choso":
				g.try_awaken(0.01)
				for i in 70:
					if g.domain_awakened:break
					battle._black_flash(g,battle.sukuna,battle.sukuna.center())
				ck.call("real chain + both slots",g.awakened and g.has_slot("heal") and not hud._hidden.has("heal"))
			else:g.try_awaken_domain(0.079)
			ck.call(key+" unlocked",g.domain_awakened and g.has_slot("domain") and not hud._hidden.has("domain") and g.dom>=100 and g.domain_chance()==0.0 and Kits.DEF[key].domain.is_empty())
			g.ce=100
			var hp:=battle.sukuna.hp
			_summer_button("domain",88)
			ck.call(key+" domain active and damages "+str(hp-battle.sukuna.hp),battle.domain=="kdomain" and battle.sukuna.hp<hp and not g.ready_for("domain"))
			_v12_run({},380)
			ck.call(key+" burnout",battle.domain=="" and g.burnout>0)
	# Exercise a real fourth contact in regular mode, including the boss counter.
	await start_battle(451,true,"choso",false)
	battle.set_process(false)
	battle.bot=null
	_v12_run({},3)
	_v12_face(1.8)
	var attacker:=battle.gojo
	attacker.bf_chain=3
	attacker.zone=9
	battle.sukuna.invuln=0.0
	var probe:=RandomNumberGenerator.new()
	for seed_id in 4096:
		probe.seed=seed_id
		if probe.randf()<0.08:
			battle.rule_rng.seed=seed_id
			break
	battle.player_melee(attacker,attacker.melee_hit(0),true)
	ck.call("fourth impact before counter",attacker.domain_awakened and attacker.bf_chain==0 and battle.stats.get("domain_awakened",0)==4)
	hud.unbind()
	battle.queue_free()
	battle=null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.2).timeout
	print("MIWA DONE ",score)
	get_tree().quit(1 if score[1] else 0)


func _test_tailor()->void:
	var score:=[0,0]
	var ck:=func(title:String,ok:bool):
		score[0 if ok else 1]+=1
		print("TAILOR ", "PASS " if ok else "FAIL ",title)
	Settings.ai_on=false
	Settings.voice_on=false
	Settings.start_view=Battle.View.THIRD
	_open_select()
	_select_kit("nanami")
	await get_tree().process_frame
	await get_tree().process_frame
	ck.call("28 fighters, Nanami preview and list bounds "+str(panels.select.size),_uro_button.visible and Kits.ORDER.size()==28 and panels.select.size.y<=720)
	for key:String in ["miwa","miwa_grad","nanami"]:
		await start_battle(451,true,key,true)
		battle.set_process(false)
		battle.bot=null
		_v12_run({"move":Vector2.ZERO},3)
		var g:=battle.gojo
		var r:=battle.roster
		var lab:=battle.lab
		var native:=_visible_triangles(g.rig)
		ck.call(key+" baked viewmodel",not MeshKit.group("arms_"+key).is_empty() and not lab.original_arms.is_empty())
		if key in Kits.MIWA:
			# Turning should pivot the jaw and hair around the upper cervical joint.
			# The bottom of the neck must remain with the spine through outfit swaps.
			var neck:=g.rig.joints.spine.get_node_or_null("Neck") as MeshInstance3D
			ck.call(key+" neck is a body part",neck!=null and not g.rig.garment.values().has(neck))
			if neck:
				var joint:Node3D=g.rig.joints.head
				var old:=joint.transform
				var base:=neck.global_transform
				var crown:Node3D=joint.get_node("Crown")
				var initial:=crown.global_position
				var stable:=true
				var moved:=false
				for angle:Vector3 in [Vector3(23,32,5),Vector3(-23,32,5),Vector3(0,-46,0),Vector3(-15,-42,-4)]:
					joint.rotation_degrees=angle
					stable=stable and neck.global_transform.is_equal_approx(base)
					moved=moved or crown.global_position.distance_to(initial)>0.008
				joint.transform=old
				ck.call(key+" stable neck in pitch and yaw",stable and moved and crown.global_position.distance_to(initial)<0.0001)
				var box:=neck.mesh.get_aabb()
				ck.call(key+" neck overlaps shirt and skull",box.position.y<0.48 and box.end.y>joint.position.y+0.02)
			# Sample the baked 320-column head loft in local millimetres.
			var face_pts:PackedVector3Array=MeshKit.group("body_miwa").head.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var chin_tip:=face_pts[0]*1000.0
			var chin_side:=face_pts[4*320+80]*1000.0
			var chin_rise:=chin_side.y-chin_tip.y
			ck.call(key+" rounded chin %.2f, radius %.2f, rise %.2f"%[chin_tip.y,chin_side.x,chin_rise],chin_tip.y>10.0 and chin_tip.y<12.0 and chin_side.x>10.5 and chin_rise>0.0 and chin_rise<1.7)
			var cheek_ok:=true
			for row in range(37,241):
				var cheek:=face_pts[row*320+80]*1000.0
				var outline:=Rig.Miwa.Form._section(Rig.Miwa.FACE,cheek.y)
				cheek_ok=cheek_ok and absf(cheek.x-outline.x)<0.1 and absf(cheek.z-outline.z)<0.1
			ck.call(key+" unchanged cheek and upper outline",cheek_ok)
			var width:float=g.rig.garment.sh_r.mesh.get_aabb().size.x
			ck.call(key+" sleeve width "+str(width),width<0.10 and width>0.075)
			ck.call(key+" school tie only",lab.native_dangles.size()==(1 if key=="miwa_grad" else 2))
			var layer:=MeshKit.group("suit_miwa_grad" if key=="miwa_grad" else "body_miwa")
			ck.call(key+" own suit",g.rig.garment.spine.mesh==layer.spine)
			lab.change_suit("nanami")
			lab.change_weapon("nanami")
			ck.call(key+" loan",lab.attached.size()>=10 and g.weapon_kit()=="nanami" and g.rig.grip_r)
		lab.change_suit("empty")
		lab.change_weapon("empty")
		if key in Kits.MIWA:
			var throat:=g.rig.joints.spine.get_node_or_null("Neck") as MeshInstance3D
			ck.call(key+" neck retained in shirtsleeves",throat!=null and throat.visible and not lab.attached.has(throat))
		ck.call(key+" shirt trousers shoes",lab.attached.size()==10 and lab.base_meshes.size()==10 and lab.base_meshes.kn_l==g.rig.garment.kn_l.mesh)
		ck.call(key+" unarmed",g.fists_only and not g.ready_for("blue") and not g.rig.grip_r)
		lab.reset()
		g.rig.pose("relaxed")
		g.rig.snap()
		ck.call(key+" reset "+str(_visible_triangles(g.rig)),lab.attached.is_empty() and not g.fists_only and abs(_visible_triangles(g.rig)-native)<5000)
		if key!="nanami":continue
		var sk:=battle.sukuna
		_v12_face(2.0)
		var hp0:=sk.hp
		_summer_button("blue",26)
		ck.call("ratio damage + mark",hp0>sk.hp and r.ratio_target==sk and r.ratio_left>3.3 and r.melee_mult(sk)==2)
		ck.call("ratio cooldown",g.cd.blue>0 and not g.ready_for("blue"))
		_v12_face(1.95)
		battle.player_melee(g,g.melee_hit(0),false)
		ck.call("one melee consumes",r.ratio_left==0 and r.melee_mult(sk)==1 and battle.stats.get("nanami_breaks")==1)
		lab.option("ce",true)
		lab.option("cd",true)
		_v12_run({},20)
		_v12_face(2.4)
		_summer_button("blue",30)
		_v12_face(2.4)
		hp0=sk.hp
		_summer_button("red",45)
		ck.call("collapse hit + break",sk.hp<hp0 and r.ratio_left==0 and battle.stats.get("nanami_breaks")==2)
		var base:=r.out_mult("melee")
		_summer_button("purple",44)
		ck.call("overtime",r.overtime>11 and is_equal_approx(r.out_mult("melee"),base*1.25) and not g.ready_for("purple"))
		_v12_run({},715)
		ck.call("overtime expiry",r.overtime==0 and is_equal_approx(r.out_mult("melee"),base))
		_v12_face(11.0)
		_summer_button("blue",28)
		ck.call("out of range",r.ratio_target==null)
		_v12_face(2.0)
		_summer_button("blue",29)
		_v12_run({},240)
		ck.call("mark expiry",r.ratio_target==null and r.ratio_left==0)
		_summer_button("purple",42)
		lab.option("burn",true)
		_v12_run({},4)
		ck.call("burnout",r.overtime==0 and not g.ready_for("blue") and not g.ready_for("red"))
		lab.reset()
		g.bf_chain=4
		ck.call("latent domain",g.try_awaken_domain(0.0) and g.K.domain[0]=="刻度回廊")
	hud.unbind()
	battle.queue_free()
	battle=null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.2).timeout
	print("TAILOR DONE ",score)
	get_tree().quit(1 if score[1] else 0)


func _flight_check()->void:
	var score:=[0,0]
	var ck:=func(title:String,ok:bool):
		score[0 if ok else 1]+=1
		print("FLIGHT ", "PASS " if ok else "FAIL ",title)
	Settings.ai_on=false
	Settings.voice_on=false
	Settings.start_view=Battle.View.THIRD
	for key:String in ["gojo","yutajo","angel","uro","miwa","miwa_grad"]:
		await start_battle(451,true,key,true)
		battle.set_process(false)
		battle.bot=null
		_v12_run({"move":Vector2.ZERO},3)
		var g:=battle.gojo
		var lab:=battle.lab
		if key in Kits.MIWA:
			_v12_run({"jump":true,"jump_held":true},1)
			_v12_run({"jump_held":true},11)
			_v12_run({},1)
			_v12_run({"jump":true},1)
			_v12_run({},4)
			ck.call(key+" ground jump",g.vel.y!=0 and not g.flight_hold and not g.hover and not g.can_fly())
		else:
			_v12_run({"jump":true,"jump_held":true},1)
			_v12_run({"jump_held":true},512)
			ck.call(key+" cap %.4f"%g.position.y,g.thrusting and absf(g.position.y-66)<0.001 and g.rig.active_pose=="ascend")
			_v12_run({},18)
			var h:=g.position.y
			ck.call(key+" release %.4f"%h, h<66 and h>60 and g.vel.y<0)
			_v12_run({"jump":true,"jump_held":true},1)
			_v12_run({"jump_held":true},4)
			_v12_run({},72)
			ck.call(key+" hover %.4f pose "%g.position.y+g.rig.active_pose,g.flight_hold and g.rig.active_pose=="ascend" and absf(g.position.y-h)<0.001 and g.vel.y==0 and hud._captions.jump.text=="悬浮中")
			var x0:=g.position
			_v12_run({"move":Vector2.RIGHT},10)
			ck.call(key+" horizontal flight",g.position.distance_to(x0)>0.1 and absf(g.position.y-h)<0.001)
			_v12_run({"jump":true},1)
			_v12_run({},15)
			ck.call(key+" toggle fall",g.position.y<h and g.vel.y<0 and not g.flight_hold)
			_v12_run({"jump":true},1)
			_v12_run({},3)
			h=g.position.y
			ck.call(key+" one tick tap",g.flight_hold and g.vel.y==0)
			_v12_run({"jump_held":true},22)
			ck.call(key+" climb after latch",g.position.y>h and g.thrusting and not g.flight_hold)
			_v12_run({},5)
			_v12_run({"jump":true},1)
			_v12_run({},8)
			if key=="uro":
				lab.option("burn",true)
				_v12_run({"jump_held":true},5)
				ck.call(key+" burnout breaks latch",g.vel.y<0 and not g.hover and not g.thrusting and not g.flight_hold and hud._captions.jump.text=="跳跃")
			if key=="gojo":
				var sk:=battle.sukuna
				sk.position.y=58
				sk.hover=true
				sk.physics(1.0/60.0)
				ck.call("high altitude pursuit",sk.position.y==58)
				sk.hover=false
				_v12_run({"jump_held":true},23)
				_v12_run({"jump":true,"jump_again":true},1)
				_v12_run({},3)
				ck.call("fast re-press",g.flight_hold and g.vel.y==0)
				battle._pin_dummy()
		if key not in ["miwa","gojo","miwa_grad"]:continue
		if key=="miwa":
			battle.view_mode=Battle.View.FIRST
		if key=="miwa_grad":
			battle.view_mode=Battle.View.SECOND
		_v12_run({"move":Vector2.RIGHT},1)
		var oldview:=battle.view_mode
		var oldcam:=battle.cam.global_transform
		var lock0:bool=battle.view_locked[Battle.View.SECOND]
		var player:=g.global_transform
		var speed0:=g.vel
		var original:=battle.sukuna.global_transform
		var tick0:=battle.t_total
		var original_pose:=g.rig.active_pose
		g.cd.blink=3.0
		var act0:=g.action_t
		toggle_pause()
		lab.open(self)
		await get_tree().process_frame
		await get_tree().process_frame
		var row:=panels.lab.get_node("VBoxContainer/Body").get_child(-1) as HBoxContainer
		var btn:=row.get_child(1) as Button
		ck.call(key+" lab UI "+str(panels.lab.size),btn.text=="接管宿傩" and panels.lab.size.y<=720 and panels.lab.size.x<=1280)
		btn.pressed.emit()
		_v12_run({"move":Vector2(0,-1),"look":Vector2(0.012,-0.01),"jump_held":true,"blue":true},18)
		ck.call(key+" observer movement",lab.piloting and not get_tree().paused and battle.view_mode==Battle.View.SECOND and battle.sukuna.position.distance_to(original.origin)>0.5 and battle.sukuna.position.y>0.1 and battle.cam.global_position.is_equal_approx(battle._observer_eye()) and g.rig.visible and not battle.sukuna.rig.visible and not battle.vm.visible)
		ck.call(key+" pilot HUD",hud.view_button.text=="交还操控" and hud._captions.atk.text=="下降" and not hud.buttons.blue.visible and hud.buttons.atk.visible and hud.buttons.jump.visible)
		var sy:=battle.sukuna.position.y
		battle.toggle_lock()
		_v12_run({"move":Vector2.RIGHT,"atk_held":true},9)
		ck.call(key+" down and observer lock",battle.sukuna.position.y<sy and (-battle.cam.global_basis.z).dot(battle._observer_eye().direction_to(g.center()))>0.999)
		ck.call(key+" clock and pose freeze",g.global_transform==player and g.vel==speed0 and g.cd.blink==3.0 and g.action_t==act0 and g.rig.active_pose==original_pose and battle.t_total==tick0)
		if key=="miwa":
			var tap:=InputEventScreenTouch.new()
			tap.pressed=true
			tap.index=4
			tap.position=hud.view_button.get_global_rect().get_center()
			hud._input(tap)
		elif key=="gojo":
			toggle_pause()
			lab.open(self)
			var back:Button=panels.lab.get_node("VBoxContainer/Body").get_child(-1).get_child(1)
			back.pressed.emit()
		else:
			battle.cycle_view()
		ck.call(key+" return",not lab.piloting and battle.view_mode==oldview and battle.cam.global_transform.is_equal_approx(oldcam) and battle.sukuna.global_transform.is_equal_approx(original) and battle.view_locked[Battle.View.SECOND]==lock0 and hud._captions.atk.text=="攻击")
		_v12_run({},4)
		ck.call(key+" resume",g.cd.blink<3 and battle.t_total>tick0)
	hud.unbind()
	battle.queue_free()
	battle=null
	await get_tree().process_frame
	Sfx.shutdown()
	await get_tree().create_timer(0.2).timeout
	print("FLIGHT DONE ",score)
	get_tree().quit(1 if score[1] else 0)

