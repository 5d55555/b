class_name Replay
extends Node
signal closed
const SPEEDS:= [0.25, 0.5, 1.0, 2.0]
const SNAP_DIST:= 4.0
enum Cam {FREE, FOLLOW, FIRST}
const CAM_NAMES:= ["自由", "跟随", "第一视角"]
const FP_NAMES:= ["五条悟", "宿傩", "魔虚罗"]
var main: Node
var battle: Node
var rec: Recorder
var arena: Arena
var fx: Fx
var cam: Camera3D
var vm: Viewmodel
var t:= 0.0
var t_start:= 0.0
var t_end:= 0.0
var playing:= true
var speed_i:= 2
var mode:= Cam.FOLLOW
var fp_target:= 0
var _fi:= -1
var _fa:= {}
var _fb:= {}
var _ev_i:= 0
var _focus:= Vector3.ZERO
var _pending: Array = []
var _root: Node3D
var _rigs: Array = [null, null, null, null, null, null]
var _want_ally: Array = [-1, -1, -1]
var _ally_built: Array = [-1, -1, -1]
var _shadows: Array[MeshInstance3D] = []
var _caps: Array = [null, null, null, null, null, null]
var _fx_add: Array[MeshInstance3D] = []
var _fx_mix: Array[MeshInstance3D] = []
var _props:= {}
var _glows: Array[MeshInstance3D] = []
var _saved:= {}
var _per_vertex:= false
var _summer:=false
var _kit:= "gojo"
var _forms:= [false,false]
var _names: Array = FP_NAMES.duplicate()
var _free_pos:= Vector3.ZERO
var _free_yaw:= 0.0
var _free_pitch:= 0.0
var _orbit_yaw:= 0.0
var _orbit_pitch:= 0.0
var _follow_side:= Vector3.RIGHT
var _follow_pos:= Vector3.INF
var _fp_q:= Quaternion.IDENTITY
var _fp_pos:= Vector3.INF
var _stick_id:= -1
var _stick_o:= Vector2.ZERO
var _stick_v:= Vector2.ZERO
var _look_id:= -1
var _look_last:= Vector2.ZERO
var _up_held:= false
var _down_held:= false
var _layer: CanvasLayer
var _ui: Control
var _draw: Control
var _bar: PanelContainer
var _play_btn: Button
var _speed_btn: Button
var _fp_btn: Button
var _cam_btns: Array[Button] = []
var _slider: HSlider
var _time_lbl: Label
var _ann: Label
var _sub: Label
var _title: Label
var _flash: ColorRect
var _fade: ColorRect
var _updown: HBoxContainer
var _ann_t:= 0.0
var _ann_dur:= 1.0
var _sub_t:= 0.0
var _title_t:= 0.0
var _flash_t:= 0.0
var _flash_dur:= 0.2
var _flash_col:= Color.WHITE
var _nums: Array[Dictionary] = []
var _seeking:= false
var _hidden_ui:= false
func setup(m: Node, b: Node) -> void:
	main = m
	battle = b
	rec = b.rec
	arena = m.arena
	fx = m.fx
	cam = m.cam
	vm = b.vm
	_per_vertex = Settings.effective_quality() == 0
	_kit = b.initial_kit
	_summer=b.summer
	if _summer:_names[1]="禅院甚尔"
	_names[0] = Kits.name_of(_kit)
	t_start = rec.times[0]
	t_end = rec.times[rec.times.size() - 1]
	_saved = {"cam": cam.global_transform, "fov": cam.fov, "vm": vm.visible, "proc": battle.is_processing(),
		"bgm": Sfx.bgm_playing(), "fade": main.hud._fade_rect.color, "vis": {}, "destroyed": arena.destroyed,
		"vm_state": [vm.transform, vm.arm_l.transform, vm.arm_r.transform, vm._shape_l, vm._shape_r, vm.glow_l.visible, vm.glow_r.visible,
			vm.glow_l.transform, vm.glow_r.transform, vm._gl_mat.albedo_color, vm._gr_mat.albedo_color, vm.wound_l, vm.wound_r, vm.sword_on]}
	battle.set_process(false)
	for n: Node in battle.get_children():
		if n is Node3D and n != vm:
			_saved["vis"][n] = (n as Node3D).visible
			(n as Node3D).visible = false
	vm.visible = false
	fx.clear()
	arena.recorder = null
	arena.quiet = true
	main.hud.fade(Color.BLACK, 0.0)
	main.hud.set_battle_visible(false)
	if not _saved["bgm"]:
		Sfx.bgm_play(0.8)
	_root = Node3D.new()
	add_child(_root)
	for i in Fx.ADD_POOL:
		_fx_add.append(_fx_item(false))
	for i in Fx.MIX_POOL:
		_fx_mix.append(_fx_item(true))
	for i in Recorder.SLOTS:
		var sh:= MeshInstance3D.new()
		sh.mesh = battle._shadow_mesh
		sh.material_override = battle._shadow_mat
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sh.visible = false
		_root.add_child(sh)
		_shadows.append(sh)
	_build_ui()
	var f0:= Recorder.decode(rec.frames[0])
	var c0: Transform3D = f0["cam"]
	_free_pos = c0.origin
	_free_yaw = atan2(- c0.basis.z.x, - c0.basis.z.z)
	_free_pitch = asin(clampf(- c0.basis.z.y, -1.0, 1.0))
	seek(t_start)
	set_mode(Cam.FOLLOW)
func _fx_item(mix: bool) -> MeshInstance3D:
	var mi:= MeshInstance3D.new()
	mi.material_override = Fx.add_material(Color.WHITE, mix)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	_root.add_child(mi)
	return mi
func _rig(slot: int) -> Rig:
	if slot >= 3 and _rigs[slot] != null and int(_ally_built[slot - 3]) != int(_want_ally[slot - 3]):
		(_rigs[slot] as Node).queue_free()
		_rigs[slot] = null
		_caps[slot] = null
	if _rigs[slot] == null:
		var r: Rig
		match slot:
			0: r = Rig.build_player("sukuna_true" if _forms[0] else _kit, _per_vertex)
			1:
				if _summer:
					r=Rig.build_toji(_per_vertex)
					r.equip_blade(Rig.spear_of_heaven())
				else:r = Rig.build_sukuna_true(_per_vertex) if _forms[1] else Rig.build_sukuna(_per_vertex)
			2: r = Rig.build_mahoraga(_per_vertex)
			_:
				var ki: int = clampi(int(_want_ally[slot - 3]), 0, Recorder.ALLY_KINDS.size() - 1)
				r = Rig.build_player("geto",_per_vertex) if Recorder.ALLY_KINDS[ki]=="geto" else Rig.build_ally(Recorder.ALLY_KINDS[ki], _per_vertex)
				_ally_built[slot - 3] = ki
		r.visible = false
		_root.add_child(r)
		_rigs[slot] = r
	return _rigs[slot]
func close() -> void:
	if _root == null:
		return
	seek(t_end)
	vm.hide()
	vm = battle.vm
	arena.destroyed = _saved["destroyed"]
	arena.quiet = false
	arena.update_stream(_saved["cam"].origin, 999)
	for n in _saved["vis"]:
		if is_instance_valid(n):
			(n as Node3D).visible = _saved["vis"][n]
	vm.visible = _saved["vm"]
	var vs: Array = _saved["vm_state"]
	vm.transform = vs[0]
	vm.arm_l.transform = vs[1]
	vm.arm_r.transform = vs[2]
	if vs[3] != "":
		vm._set_shape(true, vs[3])
	if vs[4] != "":
		vm._set_shape(false, vs[4])
	vm.glow_l.visible = vs[5]
	vm.glow_r.visible = vs[6]
	vm.glow_l.transform = vs[7]
	vm.glow_r.transform = vs[8]
	vm._gl_mat.albedo_color = vs[9]
	vm._gr_mat.albedo_color = vs[10]
	vm.wound("l", vs[11])
	vm.wound("r", vs[12])
	vm.set_sword(vs[13])
	cam.global_transform = _saved["cam"]
	cam.fov = _saved["fov"]
	main.hud.fade(_saved["fade"], (_saved["fade"] as Color).a)
	if not _saved["bgm"]:
		Sfx.bgm_stop(0.6)
	fx.clear()
	battle.set_process(_saved["proc"])
	_layer.queue_free()
	_root.queue_free()
	_root = null
	closed.emit()
	queue_free()
func _frame_at(tt: float) -> int:
	var lo:= 0
	var hi:= rec.times.size() - 1
	if tt <= rec.times[0]:
		return 0
	if tt >= rec.times[hi]:
		return hi
	while hi - lo > 1:
		var mid:= (lo + hi) / 2
		if rec.times[mid] <= tt:
			lo = mid
		else:
			hi = mid
	return lo
func seek(tt: float) -> void:
	t = clampf(tt, t_start, t_end)
	_fi = -1
	_fb = {}
	_load_frames()
	var f: Array = _fa["f"]
	_focus = (f[0]["xf"] as Transform3D).origin if not (f[0] as Dictionary).is_empty() else (_fa["cam"] as Transform3D).origin
	arena.select_map(rec.map_id)
	arena.reset_destruction(_focus)
	arena.set_mode("normal")
	_fade.color = Color(0, 0, 0, 0)
	_pending.clear()
	fx.clear()
	_ev_i = 0
	_clear_captions()
	for n in _nums:
		(n["l"] as Label).queue_free()
	_nums.clear()
	_apply_events_until(t, true)
func _load_frames() -> void:
	var i:= _frame_at(t)
	if i == _fi:
		return
	if i == _fi + 1 and not _fb.is_empty():
		_fa = _fb
	else:
		_fa = Recorder.decode(rec.frames[i])
	_fb = Recorder.decode(rec.frames[mini(i + 1, rec.frames.size() - 1)])
	_fi = i
func _game_at(tt: float) -> float:
	if rec.gtimes.size() != rec.times.size() or rec.times.size() < 2:
		return tt
	var i:= _frame_at(tt)
	var j:= mini(i + 1, rec.times.size() - 1)
	var span:= rec.times[j] - rec.times[i]
	var k:= 0.0 if span < 1e-05 else clampf((tt - rec.times[i]) / span, 0.0, 1.0)
	return lerpf(rec.gtimes[i], rec.gtimes[j], k)
func _apply_events_until(tt: float, instant: bool) -> void:
	var evs: Array = rec.events
	var g_now:= _game_at(tt)
	while _ev_i < evs.size() and float(evs[_ev_i][0]) <= tt:
		var e: Array = evs[_ev_i]
		_ev_i += 1
		var age:= maxf(0.0, tt - float(e[0]))
		var g_age:= maxf(0.0, g_now - _game_at(float(e[0])))
		var kind: String = e[1]
		match kind:
			"collapse":
				var key: Vector2i = e[2]
				if not arena._chunks.has(key) and g_age < Arena.COLLAPSE_T:
					_pending.append([key, int(e[3]), _game_at(float(e[0]))])
				arena.replay_event(kind, key, e[3], e[4], g_age)
			"lift", "dust", "dice":
				arena.replay_event(kind, e[2], e[3], null, g_age)
			"take":
				arena.replay_event(kind, e[2], 0, [e[3], e[4]], age)
			"mode":
				arena.set_mode(e[2], e[3], e[4], e[5])
			"fade":
				_fade.color = Color((e[2] as Color).r, (e[2] as Color).g, (e[2] as Color).b, clampf(float(e[3]), 0.0, 1.0))
			"ann":
				if not instant or age < float(e[5]):
					_cosmetic(kind, e)
					_ann_t = age
			"sub":
				if not instant or age < float(e[3]):
					_cosmetic(kind, e)
					_sub_t = float(e[3]) - age
			"title":
				if not instant or age < 2.4:
					_cosmetic(kind, e)
					_title_t = 2.4 - age
			_:
				if not instant and age < 0.4:
					_cosmetic(kind, e)
func _cosmetic(kind: String, e: Array) -> void:
	match kind:
		"debris":
			arena.debris_raw(e[2], e[3], e[4])
		"dustfx":
			fx.dust(e[2], e[3])
		"spark":
			fx.sparks(e[2], e[3], e[4])
		"sfx":
			if SPEEDS[speed_i] <= 2.0:
				Sfx.play(e[2], e[3], float(e[4]) * (0.85 if SPEEDS[speed_i] < 0.5 else 1.0))
		"ann":
			_ann.text = e[2]
			_ann.add_theme_color_override("font_color", e[3])
			_ann.add_theme_font_size_override("font_size", int(clampf(float(e[4]), 30.0, 76.0) * _ui_scale()))
			_ann_t = 0.0
			_ann_dur = e[5]
		"sub":
			_sub.text = e[2]
			_sub_t = e[3]
			_sub.add_theme_color_override("font_color", e[4])
		"title":
			_title.text = "%s\n%s" % [e[2], e[3]]
			_title_t = 2.4
		"flash":
			_flash_col = e[2]
			_flash_dur = maxf(0.05, float(e[3]))
			_flash_t = _flash_dur
		"slash":
			_flash_col = Color(1, 0.95, 0.95, 0.5)
			_flash_dur = 0.3
			_flash_t = 0.3
		"num":
			_number(e[2], e[3], e[4])
func _process(delta: float) -> void:
	if _root == null:
		return
	var dt:= minf(delta, 0.1)
	var sp: float = SPEEDS[speed_i]
	_keys(dt)
	if playing and not _seeking:
		var t_prev:= t
		t = minf(t + dt * sp, t_end)
		_load_frames()
		arena.tick_destruction(maxf(0.0, _game_at(t) - _game_at(t_prev)))
		_apply_events_until(t, false)
		if t >= t_end:
			playing = false
			_play_btn.text = "重播"
	_apply_frame()
	_camera(dt)
	arena.update_stream(_focus, 2)
	_resume_pending()
	_tick_ui(dt, sp if playing else 0.0)
func _resume_pending() -> void:
	if _pending.is_empty():
		return
	var g:= _game_at(t)
	var keep: Array = []
	for p: Array in _pending:
		var age: float = g - float(p[2])
		if age >= Arena.COLLAPSE_T:
			continue
		var key: Vector2i = p[0]
		if not arena._chunks.has(key):
			keep.append(p)
			continue
		arena.resume_collapse(int(arena._chunks[key]) * Arena.K_B + int(p[1]), age)
	_pending = keep
func _alpha() -> float:
	var ta: float = rec.times[_fi]
	var tb: float = rec.times[mini(_fi + 1, rec.times.size() - 1)]
	return 0.0 if tb - ta < 1e-05 else clampf((t - ta) / (tb - ta), 0.0, 1.0)
static func _mix_xf(a: Transform3D, b: Transform3D, k: float, can_snap:= true) -> Transform3D:
	if k <= 0.0:
		return a
	if can_snap and a.origin.distance_to(b.origin) > SNAP_DIST:
		return a if k < 0.5 else b
	return a.interpolate_with(b, k)
static func _mix_rot(a: Vector3, b: Vector3, k: float) -> Vector3:
	return Vector3(lerp_angle(a.x, b.x, k), lerp_angle(a.y, b.y, k), lerp_angle(a.z, b.z, k))
func _apply_frame() -> void:
	var k:= _alpha()
	var fa: Array = _fa["f"]
	var fb: Array = _fb["f"]
	_want_ally = _fa.get("ally", [-1, -1, -1])
	var next_ally: Array = _fb.get("ally", [-1, -1, -1])
	for s in Recorder.SLOTS:
		var da: Dictionary = fa[s]
		if da.is_empty():
			if _rigs[s] != null:
				(_rigs[s] as Rig).visible = false
			_shadows[s].visible = false
			continue
		var db: Dictionary = fb[s] if not (fb[s] as Dictionary).is_empty() else da
		if s >= 3 and int(next_ally[s - 3]) != int(_want_ally[s - 3]):
			db = da
		if s<2 and _forms[s]!=da.true_form:
			_forms[s] = da.true_form
			if _rigs[s]!=null:
				(_rigs[s] as Rig).hide()
				(_rigs[s] as Rig).queue_free()
				_rigs[s]=null
				_caps[s]=null
			if s==0:
				_glows.clear()
				_names[0] = Kits.name_of("sukuna_true" if da.true_form else _kit)
				if is_instance_valid(battle.old_vm):
					vm.hide()
					vm = battle.vm if da.true_form else battle.old_vm
		if s<2 and da.true_form!=db.true_form:
			db = da
		var r:= _rig(s)
		var hidden:= fp_target
		if fp_target==0 and _fa.view!=Battle.View.FIRST:
			hidden = 1 if _fa.view==Battle.View.SECOND else -1
		r.visible = not (mode == Cam.FIRST and hidden==s)
		r.global_transform = _mix_xf(da["xf"], db["xf"], k)
		r.body.position = (da["bp"] as Vector3).lerp(db["bp"], k)
		r.body.rotation = _mix_rot(da["br"], db["br"], k)
		var ja: Array = da["j"]
		var jb: Array = db["j"]
		for j in Rig.JOINTS.size():
			(r.joints[Rig.JOINTS[j]] as Node3D).rotation = _mix_rot(ja[j], jb[j], k)
		r.sync_mirrors()
		var ga: Array = da["dg"]
		var gb: Array = db["dg"]
		for d in mini(ga.size(), r.dangles.size()):
			(r.dangles[d]["n"] as Node3D).rotation = _mix_rot(ga[d], gb[d] if d < gb.size() else ga[d], k)
		if r.extras.has("wheel"):
			var wheel: Node3D = r.extras["wheel"]
			var w0: Vector3 = da["wheel"]
			var w1: Vector3 = db["wheel"]
			wheel.rotation.y = lerp_angle(w0.x,w1.x,k)
			wheel.scale = Vector3.ONE * lerpf(w0.y,w1.y,k)
			wheel.visible = w0.z > 0.5
		var lid: float = da["lid"]
		for l in r.lids:
			l.visible = lid > 0.03
			var base: Vector3 = l.get_meta("base")
			l.scale = Vector3(1.0, maxf(0.05, lid), 1.0)
			l.position = base + Vector3(0, (1.0 - lid) * 0.009, 0)
		if r.mouth_node:
			var mo:= lerpf(da["mouth"], db["mouth"], k)
			r.mouth_node.visible = mo > 0.06
			r.mouth_node.scale = Vector3(1.0, maxf(0.05, mo), 1.0)
		for side: String in ["l", "r"]:
			var h: Dictionary = r._hands.get(side, {})
			if h.has("fist") and h.has("open"):
				var fist: bool = da["fist_" + side]
				(h["fist"] as Node3D).visible = fist
				(h["open"] as Node3D).visible = not fist
		if r.sky_effect:
			var sky: Vector3 = da.sky
			if sky.x==db.sky.x:
				sky = sky.lerp(db.sky,k)
			r.sky_effect.restore(sky)
			r.extras.uro_hair.rotation = (da.hair as Vector3).lerp(db.hair,k)
		var fc: Vector3 = da["flash_col"]
		r._set_flash(Color(fc.x, fc.y, fc.z) * float(da["flash"]))
		(r.joints["spine"] as Node3D).visible = da["spine"]
		if da["cut"] and _caps[s] == null:
			var cap:= MeshInstance3D.new()
			cap.mesh = MeshKit.new().cyl(Transform3D(), 0.19, 0.19, 0.03, 10, Color(0.55, 0.0, 0.03)).commit()
			cap.material_override = Rig.make_material(false)
			cap.position = Vector3(0, 0.1, 0)
			(r.joints["hips"] as Node3D).add_child(cap)
			_caps[s] = cap
		elif not da["cut"] and _caps[s] != null:
			(_caps[s] as Node).queue_free()
			_caps[s] = null
		_shadows[s].visible = da["sh_vis"]
		if da["sh_vis"]:
			_shadows[s].global_transform = _mix_xf(da["sh"], db["sh"] if db["sh_vis"] else da["sh"], k)
	_apply_glows()
	_apply_fx(k)
	_apply_props(k)
func _prop_xf(e: Array) -> Transform3D:
	var xf: Transform3D = e[1]
	if e[2] and _rigs[0] != null and (_rigs[0] as Rig).visible:
		var r0: Rig = _rigs[0]
		var top:= (r0.hand_l.global_position + r0.hand_r.global_position) * 0.5 + Vector3(0, 0.1, 0)
		return Transform3D(Basis(Vector3.UP, r0.global_rotation.y + PI * 0.5) * Basis.from_scale(xf.basis.get_scale()), top)
	return xf
func _apply_glows() -> void:
	var gojo_seen:= _rigs[0] != null and (_rigs[0] as Rig).visible
	if _glows.is_empty():
		if not gojo_seen:
			return
		var r0: Rig = _rigs[0]
		for hand: Node3D in [r0.hand_l, r0.hand_r]:
			var g:= MeshInstance3D.new()
			g.mesh = fx.mesh_sphere
			g.material_override = Fx.add_material(Color.WHITE)
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.position = Vector3(0, -0.06, 0.05)
			hand.add_child(g)
			_glows.append(g)
	var v: Dictionary = _fa["vm"]
	for i in 2:
		var on: bool = gojo_seen and bool(v["vis"]) and bool(v["gl_vis" if i == 0 else "gr_vis"])
		_glows[i].visible = on
		if on:
			var xf: Transform3D = v["gl" if i == 0 else "gr"]
			_glows[i].scale = Vector3.ONE * clampf(xf.basis.get_scale().x * 4.0, 0.06, 0.4)
			(_glows[i].material_override as StandardMaterial3D).albedo_color = v["gl_col" if i == 0 else "gr_col"]
func _apply_fx(k: float) -> void:
	var fa: Dictionary = _fa["fx"]
	var fb: Dictionary = _fb["fx"]
	var used:= {}
	for key: int in fa:
		var a: Array = fa[key]
		var mix:= key >= 1000
		var idx:= key - (1000 if mix else 0)
		var pool: Array[MeshInstance3D] = _fx_mix if mix else _fx_add
		if idx >= pool.size():
			continue
		var mi:= pool[idx]
		used[key] = true
		var mesh: Mesh = rec.meshes[a[0]]
		if mi.mesh != mesh:
			mi.mesh = mesh
		var xf: Transform3D = a[2]
		var col: Color = a[3]
		if fb.has(key) and int(fb[key][0]) == int(a[0]):
			xf = _mix_xf(xf, fb[key][2], k)
			col = col.lerp(fb[key][3], k)
		if a[1]:
			var s:= xf.basis.get_scale()
			var to:= cam.global_position - xf.origin
			if to.length_squared() > 0.001:
				xf.basis = Basis.looking_at(- to.normalized(), Vector3.UP).scaled(s)
		mi.global_transform = xf
		(mi.material_override as StandardMaterial3D).albedo_color = col
		mi.visible = true
	for pool_i in 2:
		var pool2: Array[MeshInstance3D] = _fx_add if pool_i == 0 else _fx_mix
		for i in pool2.size():
			if not used.has(i + pool_i * 1000):
				pool2[i].visible = false
func _apply_props(k: float) -> void:
	var pa: Dictionary = _fa["props"]
	var pb: Dictionary = _fb["props"]
	for id: int in _props.keys():
		if not pa.has(id):
			(_props[id] as Node).queue_free()
			_props.erase(id)
	for id: int in pa:
		if not _props.has(id):
			var info: Dictionary = rec.props.get(id, {})
			if info.is_empty():
				continue
			var node: Node3D = arena.make_lifted_node(info["inf"]) if info["kind"] == "bld" else battle._prop_node(info["inf"])
			_root.add_child(node)
			_props[id] = node
		var n: Node3D = _props[id]
		n.visible = pa[id][0]
		var xa:= _prop_xf(pa[id])
		var xb:= _prop_xf(pb[id]) if pb.has(id) else xa
		n.global_transform = _mix_xf(xa, xb, k, false)
func set_mode(m: int) -> void:
	if m == Cam.FIRST and mode == Cam.FIRST:
		for step in range(1, 4):
			var cand:= (fp_target + step) % 3
			if not ((_fa["f"] as Array)[cand] as Dictionary).is_empty():
				fp_target = cand
				break
	if m == Cam.FREE and mode != Cam.FREE:
		_free_pos = cam.global_position
		var fwd:= - cam.global_transform.basis.z
		_free_yaw = atan2(fwd.x, fwd.z)
		_free_pitch = asin(clampf(fwd.y, -1.0, 1.0))
	if m == Cam.FOLLOW:
		_orbit_yaw = 0.0
		_orbit_pitch = 0.0
		_follow_pos = Vector3.INF if mode != Cam.FOLLOW else _follow_pos
	if m == Cam.FIRST:
		_fp_pos = Vector3.INF
	mode = m
	_update_mode_ui()
func _update_mode_ui() -> void:
	for i in _cam_btns.size():
		_cam_btns[i].modulate = Color(1, 0.85, 0.4) if i == mode else Color(1, 1, 1)
	_fp_btn.visible = mode == Cam.FIRST
	_fp_btn.text = "视角：%s（点按切换）" % _names[fp_target]
	_updown.visible = mode == Cam.FREE
func _camera(dt: float) -> void:
	var fs: Array = _fa["f"]
	var vm_on:= false
	match mode:
		Cam.FREE:
			var fwd:= Vector3(sin(_free_yaw) * cos(_free_pitch), sin(_free_pitch), cos(_free_yaw) * cos(_free_pitch))
			var right:= Vector3(- cos(_free_yaw), 0, sin(_free_yaw))
			var mv:= _stick_v
			var kv:= Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
			if kv.length() > 0.0:
				mv = kv.normalized()
			var up:= float(_up_held or Input.is_key_pressed(KEY_E)) - float(_down_held or Input.is_key_pressed(KEY_Q))
			var spd:= 6.0 + 22.0 * mv.length()
			_free_pos += (right * mv.x + fwd * - mv.y) * spd * dt + Vector3.UP * up * 10.0 * dt
			_free_pos.y = maxf(_free_pos.y, 0.4)
			cam.global_position = _free_pos
			cam.global_transform.basis = Basis.looking_at(fwd, Vector3.UP)
			cam.fov = 62.0
			_focus = _free_pos
		Cam.FOLLOW:
			var a:= Vector3.INF
			var b:= Vector3.INF
			if not (fs[0] as Dictionary).is_empty():
				a = _rig(0).global_position + Vector3(0, 1.3, 0)
			for s in [1, 2]:
				if not (fs[s] as Dictionary).is_empty() and b == Vector3.INF:
					b = _rig(s).global_position + Vector3(0, 1.4, 0)
			if a == Vector3.INF:
				a = (_fa["cam"] as Transform3D).origin
			if b == Vector3.INF:
				b = a + Vector3(0, 0, -3)
			var mid:= (a + b) * 0.5
			var sep:= a.distance_to(b)
			var ab:= Vector3(b.x - a.x, 0, b.z - a.z)
			var flat:= ab.normalized() if ab.length() > 0.2 else Vector3.FORWARD
			var side:= Vector3(- flat.z, 0, flat.x)
			if side.dot(_follow_side) < 0.0:
				side = - side
			_follow_side = _follow_side.slerp(side, 1.0 - exp(-2.5 * dt)).normalized()
			var dir:= _follow_side.rotated(Vector3.UP, _orbit_yaw)
			var dist:= clampf(sep * 0.75 + 7.0, 7.0, 150.0)
			var h:= clampf(2.0 + sep * 0.2, 2.0, 60.0) + _orbit_pitch * dist
			var want:= mid + dir * dist + Vector3.UP * h
			for i in 30:
				if arena.building_at(want, 1.0) < 0:
					break
				want.y += 2.0
			if _follow_pos == Vector3.INF or _follow_pos.distance_to(want) > 60.0:
				_follow_pos = want
			_follow_pos = _follow_pos.lerp(want, 1.0 - exp(-5.0 * dt))
			cam.global_position = _follow_pos
			if _follow_pos.distance_to(mid) > 0.1:
				cam.look_at(mid, Vector3.UP)
			cam.fov = 58.0
			_focus = mid
		Cam.FIRST:
			if fp_target != 0 and (fs[fp_target] as Dictionary).is_empty():
				fp_target = 0
				_update_mode_ui()
			if fp_target == 0:
				var k:= _alpha()
				if _fa.view!=_fb.view:
					k = 0.0
				cam.global_transform = _mix_xf(_fa["cam"], _fb["cam"], k)
				cam.fov = lerpf(_fa["fov"], _fb["fov"], k)
				vm_on = _apply_vm(k)
				_focus = cam.global_position
			else:
				var r:= _rig(fp_target)
				var head: Node3D = r.joints["head"]
				var hb:= head.global_transform.basis.orthonormalized()
				var eye:= head.global_position + hb * Vector3(0, 0.16, 0.12)
				var look:= hb.z
				var other:= 0 if fp_target != 0 else 1
				if not (fs[other] as Dictionary).is_empty():
					var to: Vector3 = _rig(other).global_position + Vector3(0, 1.4, 0) - eye
					if to.length() > 0.5 and to.normalized().dot(Vector3(look.x, 0, look.z).normalized()) > 0.2:
						look = look.lerp(to.normalized(), 0.6).normalized()
				var q:= Basis.looking_at(look, Vector3.UP).get_rotation_quaternion()
				if _fp_pos == Vector3.INF:
					_fp_q = q
					_fp_pos = eye
				_fp_q = _fp_q.slerp(q, 1.0 - exp(-10.0 * dt))
				_fp_pos = _fp_pos.lerp(eye, 1.0 - exp(-20.0 * dt))
				cam.global_transform = Transform3D(Basis(_fp_q), _fp_pos)
				cam.fov = 70.0
				_focus = _fp_pos
	vm.visible = vm_on
func _apply_vm(k: float) -> bool:
	var a: Dictionary = _fa["vm"]
	var b: Dictionary = _fb["vm"]
	if not a["vis"]:
		return false
	vm.transform = _mix_xf(a["xf"], b["xf"], k)
	vm.arm_l.transform = _mix_xf(a["l"], b["l"], k)
	vm.arm_r.transform = _mix_xf(a["r"], b["r"], k)
	var keys:= Viewmodel.SHAPES.keys()
	vm._set_shape(true, keys[clampi(int(a["sl"]), 0, keys.size() - 1)])
	vm._set_shape(false, keys[clampi(int(a["sr"]), 0, keys.size() - 1)])
	vm.glow_l.visible = a["gl_vis"]
	vm.glow_r.visible = a["gr_vis"]
	vm.glow_l.transform = _mix_xf(a["gl"], b["gl"], k)
	vm.glow_r.transform = _mix_xf(a["gr"], b["gr"], k)
	vm._gl_mat.albedo_color = (a["gl_col"] as Color).lerp(b["gl_col"], k)
	vm._gr_mat.albedo_color = (a["gr_col"] as Color).lerp(b["gr_col"], k)
	vm.wound("l", a["wl"])
	vm.wound("r", a["wr"])
	vm.set_sword(a.get("sw", false))
	return true
func _unhandled_input(event: InputEvent) -> void:
	if _root == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_SPACE:
				_toggle_play()
			KEY_1:
				set_mode(Cam.FREE)
			KEY_2:
				set_mode(Cam.FOLLOW)
			KEY_3:
				set_mode(Cam.FIRST)
			KEY_ESCAPE, KEY_BACKSPACE:
				close()
			KEY_BRACKETLEFT:
				_jump(-5.0)
			KEY_BRACKETRIGHT:
				_jump(5.0)
		return
	var vs:= get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var e:= event as InputEventScreenTouch
		if e.pressed:
			if _hidden_ui:
				_set_ui_hidden(false)
				return
			if _bar.get_global_rect().has_point(e.position) or e.position.y < 70.0 * _ui_scale():
				return
			if mode == Cam.FREE and _stick_id < 0 and e.position.x < vs.x * 0.4 and e.position.y > vs.y * 0.35:
				_stick_id = e.index
				_stick_o = e.position
				_stick_v = Vector2.ZERO
			elif _look_id < 0:
				_look_id = e.index
				_look_last = e.position
		else:
			if e.index == _stick_id:
				_stick_id = -1
				_stick_v = Vector2.ZERO
			if e.index == _look_id:
				_look_id = -1
	elif event is InputEventScreenDrag:
		var d:= event as InputEventScreenDrag
		if d.index == _stick_id:
			var r:= 90.0 * _ui_scale()
			_stick_v = ((d.position - _stick_o) / r).limit_length(1.0)
		elif d.index == _look_id:
			var rel:= d.position - _look_last
			_look_last = d.position
			var sens:= 0.005 * Settings.look_sens
			match mode:
				Cam.FREE:
					_free_yaw -= rel.x * sens
					_free_pitch = clampf(_free_pitch - rel.y * sens, -1.45, 1.45)
				Cam.FOLLOW:
					_orbit_yaw -= rel.x * sens
					_orbit_pitch = clampf(_orbit_pitch + rel.y * sens * 0.5, -0.15, 1.2)
func _keys(dt: float) -> void:
	if mode != Cam.FREE:
		return
	var yaw:= float(Input.is_key_pressed(KEY_LEFT)) - float(Input.is_key_pressed(KEY_RIGHT))
	var pit:= float(Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_DOWN))
	_free_yaw += yaw * 1.8 * dt
	_free_pitch = clampf(_free_pitch + pit * 1.2 * dt, -1.45, 1.45)
func _toggle_play() -> void:
	if not playing and t >= t_end - 0.001:
		seek(t_start)
	playing = not playing
	_play_btn.text = "暂停" if playing else "播放"
func _jump(d: float) -> void:
	seek(t + d)
func _ui_scale() -> float:
	var vs:= get_viewport().get_visible_rect().size
	return clampf(minf(vs.x / 1280.0, vs.y / 720.0), 0.6, 2.5)
func _btn(text: String, cb: Callable) -> Button:
	var b:= Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", int(24 * _ui_scale()))
	b.custom_minimum_size = Vector2(0, 56 * _ui_scale())
	b.pressed.connect(cb)
	return b
func _lbl(size: int, col:= Color.WHITE) -> Label:
	var l:= Label.new()
	l.add_theme_font_size_override("font_size", int(size * _ui_scale()))
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", int(6 * _ui_scale()))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
func _build_ui() -> void:
	var s:= _ui_scale()
	_layer = CanvasLayer.new()
	_layer.layer = 8
	add_child(_layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = main._theme
	_layer.add_child(_ui)
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_flash)
	_draw = Control.new()
	_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw.draw.connect(_on_draw)
	_ui.add_child(_draw)
	_ann = _lbl(60)
	_ui.add_child(_ann)
	_pin(_ann, Vector4(0.5, 0, 0.5, 0), Vector4(-600 * s, 140 * s, 600 * s, 240 * s))
	_title = _lbl(54, Color(1, 0.95, 0.85))
	_ui.add_child(_title)
	_pin(_title, Vector4(0.5, 0.5, 0.5, 0.5), Vector4(-600 * s, -90 * s, 600 * s, 90 * s))
	_sub = _lbl(28)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ui.add_child(_sub)
	_pin(_sub, Vector4(0.5, 1, 0.5, 1), Vector4(-620 * s, -215 * s, 620 * s, -158 * s))
	var top:= HBoxContainer.new()
	top.add_theme_constant_override("separation", int(14 * s))
	_ui.add_child(top)
	_pin(top, Vector4(0, 0, 1, 0), Vector4(16 * s, 8 * s, -16 * s, 64 * s))
	var name_l:= _lbl(30, Color(0.8, 0.9, 1.0))
	name_l.text = "战斗回放"
	top.add_child(name_l)
	_time_lbl = _lbl(26)
	top.add_child(_time_lbl)
	var spacer:= Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)
	top.add_child(_btn("隐藏界面", func () -> void: _set_ui_hidden(true)))
	top.add_child(_btn("退出回放", close))
	_bar = PanelContainer.new()
	_ui.add_child(_bar)
	_pin(_bar, Vector4(0, 1, 1, 1), Vector4(10 * s, -150 * s, -10 * s, -8 * s))
	var col:= VBoxContainer.new()
	_bar.add_child(col)
	var row1:= HBoxContainer.new()
	row1.add_theme_constant_override("separation", int(10 * s))
	col.add_child(row1)
	row1.add_child(_btn("-5秒", func () -> void: _jump(-5.0)))
	_play_btn = _btn("暂停", _toggle_play)
	_play_btn.custom_minimum_size.x = 110 * s
	row1.add_child(_play_btn)
	row1.add_child(_btn("+5秒", func () -> void: _jump(5.0)))
	_speed_btn = _btn("1×", _cycle_speed)
	_speed_btn.custom_minimum_size.x = 90 * s
	row1.add_child(_speed_btn)
	_slider = HSlider.new()
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slider.custom_minimum_size = Vector2(200 * s, 48 * s)
	_slider.min_value = t_start
	_slider.max_value = t_end
	_slider.step = 0.0
	_slider.focus_mode = Control.FOCUS_NONE
	_slider.drag_started.connect(func () -> void: _seeking = true)
	_slider.drag_ended.connect(func (_c: bool) -> void:
		_seeking = false
		seek(_slider.value))
	_slider.value_changed.connect(func (v: float) -> void:
		if not _seeking:
			seek(v))
	row1.add_child(_slider)
	var row2:= HBoxContainer.new()
	row2.add_theme_constant_override("separation", int(10 * s))
	col.add_child(row2)
	var cam_l:= _lbl(24, Color(0.75, 0.8, 0.9))
	cam_l.text = "镜头"
	row2.add_child(cam_l)
	for i in 3:
		var b:= _btn(CAM_NAMES[i], func () -> void: set_mode(i))
		b.custom_minimum_size.x = 130 * s
		row2.add_child(b)
		_cam_btns.append(b)
	_fp_btn = _btn("视角：" + str(_names[0]), func () -> void: set_mode(Cam.FIRST))
	row2.add_child(_fp_btn)
	var sp2:= Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row2.add_child(sp2)
	_updown = HBoxContainer.new()
	_updown.add_theme_constant_override("separation", int(10 * s))
	row2.add_child(_updown)
	for pair in [["升", true], ["降", false]]:
		var ub:= _btn(pair[0], func () -> void: pass)
		ub.custom_minimum_size.x = 90 * s
		var up: bool = pair[1]
		ub.button_down.connect(func () -> void:
			if up:
				_up_held = true
			else:
				_down_held = true)
		ub.button_up.connect(func () -> void:
			_up_held = false
			_down_held = false)
		_updown.add_child(ub)
	_clear_captions()
static func _pin(c: Control, anchors: Vector4, offsets: Vector4) -> void:
	c.anchor_left = anchors.x
	c.anchor_top = anchors.y
	c.anchor_right = anchors.z
	c.anchor_bottom = anchors.w
	c.offset_left = offsets.x
	c.offset_top = offsets.y
	c.offset_right = offsets.z
	c.offset_bottom = offsets.w
func _cycle_speed() -> void:
	speed_i = (speed_i + 1) % SPEEDS.size()
	_speed_btn.text = ["0.25×", "0.5×", "1×", "2×"][speed_i]
func _set_ui_hidden(h: bool) -> void:
	_hidden_ui = h
	_bar.visible = not h
	for c in _ui.get_children():
		if c is HBoxContainer:
			(c as Control).visible = not h
func _clear_captions() -> void:
	if _ann == null:
		return
	_ann_t = 99.0
	_sub_t = 0.0
	_title_t = 0.0
	_flash_t = 0.0
	_ann.text = ""
	_sub.text = ""
	_title.text = ""
	_flash.color = Color(1, 1, 1, 0)
func _number(world: Vector3, value: float, col: Color) -> void:
	var l:= _lbl(30, col)
	l.text = str(int(round(value)))
	_ui.add_child(l)
	_nums.append({"l": l, "t": 0.0, "pos": world + Vector3(0, 0.35, 0)})
	if _nums.size() > 12:
		(_nums[0]["l"] as Label).queue_free()
		_nums.remove_at(0)
func _tick_ui(dt: float, sp: float) -> void:
	var gdt:= dt * maxf(sp, 0.0)
	_ann_t += gdt
	var aa:= 1.0 - clampf((_ann_t - _ann_dur) / 0.3, 0.0, 1.0)
	_ann.modulate.a = aa
	_sub_t -= gdt
	_sub.modulate.a = clampf(_sub_t / 0.3, 0.0, 1.0)
	_title_t -= gdt
	_title.modulate.a = clampf(_title_t / 0.4, 0.0, 1.0)
	if _flash_t > 0.0:
		_flash_t -= gdt
		_flash.color = Color(_flash_col.r, _flash_col.g, _flash_col.b, _flash_col.a * clampf(_flash_t / _flash_dur, 0.0, 1.0))
	else:
		_flash.color.a = 0.0
	var keep: Array[Dictionary] = []
	for n in _nums:
		n["t"] = float(n["t"]) + gdt
		var l: Label = n["l"]
		var p: Vector3 = n["pos"]
		if float(n["t"]) > 0.9 or cam.is_position_behind(p):
			l.visible = false
			if float(n["t"]) > 0.9:
				l.queue_free()
				continue
		else:
			var sp2:= cam.unproject_position(p) - Vector2(0, 60.0 * float(n["t"]))
			l.visible = true
			l.position = sp2 - l.size * 0.5
			l.modulate.a = 1.0 - clampf((float(n["t"]) - 0.6) / 0.3, 0.0, 1.0)
		keep.append(n)
	_nums = keep
	if not _seeking:
		_slider.set_value_no_signal(t)
	var cur:= t - t_start
	var tot:= t_end - t_start
	_time_lbl.text = "%d:%04.1f / %d:%04.1f" % [int(cur) / 60, fmod(cur, 60.0), int(tot) / 60, fmod(tot, 60.0)]
	_draw.queue_redraw()
func _on_draw() -> void:
	if _hidden_ui:
		return
	var s:= _ui_scale()
	var vs:= get_viewport().get_visible_rect().size
	var fs: Array = _fa.get("f", [])
	var w:= 300.0 * s
	var y:= 74.0 * s
	for i in 3:
		if fs.size() <= i or (fs[i] as Dictionary).is_empty():
			continue
		var d: Dictionary = fs[i]
		var frac:= clampf(float(d["hp"]) / maxf(1.0, float(d["mhp"])), 0.0, 1.0)
		var x:= 16.0 * s if i == 0 else vs.x - 16.0 * s - w
		var yy:= y + (40.0 * s if i == 2 else 0.0)
		var col:= Color(0.55, 0.85, 1.0) if i == 0 else (Color(1.0, 0.35, 0.3) if i == 1 else Color(1.0, 0.8, 0.4))
		_draw.draw_rect(Rect2(Vector2(x, yy), Vector2(w, 14 * s)), Color(0, 0, 0, 0.6))
		_draw.draw_rect(Rect2(Vector2(x, yy), Vector2(w * frac, 14 * s)), col)
		_draw.draw_string(main._theme.default_font if main._theme.default_font else ThemeDB.fallback_font, Vector2(x, yy + 36 * s),
			_names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(20 * s), Color(1, 1, 1, 0.9))
	if mode == Cam.FREE:
		var o:= _stick_o if _stick_id >= 0 else Vector2(170 * s, vs.y - 260 * s)
		var r:= 90.0 * s
		_draw.draw_circle(o, r, Color(1, 1, 1, 0.12))
		_draw.draw_arc(o, r, 0, TAU, 40, Color(1, 1, 1, 0.5), 3.0 * s)
		_draw.draw_circle(o + _stick_v * r, r * 0.4, Color(1, 1, 1, 0.45))
