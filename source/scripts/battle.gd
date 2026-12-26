class_name Battle
extends Node3D
signal finished(win: bool, stats: Dictionary)
const DMG_OUT:= 1.6
const DMG_IN:= 1.5
const DIFF:= [
	{"hp": 4650.0, "mhp": 1800.0, "dmg": 0.45, "think": 0.85, "react": 0.4, "dodge": 0.3, "clash": 5.0, "agg": 1.0, "counter": 0.45},
	{"hp": 6200.0, "mhp": 2200.0, "dmg": 0.7, "think": 0.6, "react": 0.25, "dodge": 0.5, "clash": 6.4, "agg": 1.25, "counter": 0.7},
	{"hp": 8600.0, "mhp": 3000.0, "dmg": 1.0, "think": 0.38, "react": 0.14, "dodge": 0.7, "clash": 7.8, "agg": 1.5, "counter": 0.9},
]
const PURPLE:= Color(0.62, 0.3, 1.0)
const BLUE:= Color(0.3, 0.6, 1.0)
const RED:= Color(1.0, 0.2, 0.15)
var main: Node
var hud: Node
var cam: Camera3D
var arena: Arena
var fx: Fx
var gojo: Gojo
var sukuna: Sukuna
var mahoraga: Mahoraga
var enemies: Array[Fighter] = []
var P: Dictionary
var diff:= 1
var deco:= 1.0
var bot: Bot
var _all: Array[Fighter] = []
var vm: Viewmodel
var _fov_kick:= 0.0
var _amp_shown:= false
var _burn_hit_shown:= false
var _maho_ready: Mahoraga
var cam_fwd:= Vector3.FORWARD
var cam_right:= Vector3.RIGHT
var state:= "intro"
var t_total:= 0.0
var shake:= 0.0
var rule_rng:= RandomNumberGenerator.new()
var hit_rng:= RandomNumberGenerator.new()
var world_by_example:= false
var death_kind:= ""
var _death_src: Fighter
var _death_fwd:= Vector3.FORWARD
var _death_base:= Vector3.ZERO
var _cut_cap: MeshInstance3D
var rec: Recorder
var roster: Roster
var _death_alt:= 0.0
var void_len:= 4.6
var test_input:= {}
var stats:= {"time": 0.0, "dealt": 0.0, "taken": 0.0, "bf": 0, "blocked": 0, "purple": 0, "void": 0, "max_combo": 0, "repairs": 0, "max_blue": 0, "max_red": 0, "purple120": 0, "taken_by": {}, "results": {}}
var projectiles: Array[Dictionary] = []
var zones: Array[Dictionary] = []
var domain:= ""
var domain_t:= 0.0
var clash:= {}
var counter_window:= false
var cut:= {}
var rng:= RandomNumberGenerator.new()
var _hitstop:= 0.0
var _thrown: Array[Dictionary] = []
var _carry_vis: MeshInstance3D
var _carry_bld:= {}
var _bld_tip:= false
var _fuse_tip:= false
const BLD_REACH:= 7.0
const LIFT_T:= 0.6
const BLD_SPEED:= 40.0
const BLD_G:= 9.0
var _enemy_carry:= {}
var _throw_tip:= false
var _summon_t:= -1.0
var _slowmo:= 0.0
var _cam_pos:= Vector3(0, 30, 60)
var _cam_look:= Vector3.ZERO
var _shadow_mat: StandardMaterial3D
var _shadow_mesh: PlaneMesh
var _end_t:= 0.0
var _won:= false
var _perf:= {"t": 0.0, "frames": 0, "time": 0.0, "decided": false}
var _purple_fx:= {}
var _mash:= 0
var _combo:= 0
var _combo_t:= 0.0
const TrainingLab=preload("res://scripts/training_lab.gd")
var lab:TrainingLab
var training:= false
const TRAINING_ANCHOR:= Vector3(0,0,-3.5)
enum View { FIRST, THIRD, SECOND }
var view_mode: int = View.FIRST
var view_locked:= [false,true,true]
var observer_yaw:= 0.0
var observer_pitch:= 0.0

func setup(m: Node, seed_value: int, autoplay:= false, kit:= "") -> void:
	main = m
	view_mode = Settings.start_view
	hud = m.hud
	cam = m.cam
	arena = m.arena
	fx = m.fx
	fx.filter_effects({})
	diff = Settings.difficulty
	P = DIFF[diff]
	deco = 0.5 if Settings.effective_quality() == 0 else 1.0
	rng.seed = seed_value
	rule_rng.seed = seed_value * 7919 + 2018
	hit_rng.seed = seed_value * 104729 + 10
	_shadow_mat = Fx.add_material(Color(0, 0, 0, 0.55), true)
	var img:= Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d:= Vector2(x - 31.5, y - 31.5).length() / 32.0
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 1.5))
	_shadow_mat.albedo_texture = ImageTexture.create_from_image(img)
	_shadow_mesh = PlaneMesh.new()
	_shadow_mesh.size = Vector2(1, 1)
	gojo = Gojo.new()
	gojo.setup(self, kit if kit != "" else Settings.kit)
	initial_kit = gojo.kit
	danger_rng.seed = seed_value*3109+42
	add_child(gojo)
	roster = Roster.new()
	roster.setup(self, gojo)
	gojo.position = Vector3(0, 0, 11)
	gojo.yaw = PI
	sukuna = Sukuna.new()
	sukuna.setup(self, P, seed_value + 1)
	add_child(sukuna)
	sukuna.position = Vector3(0, 0, -11)
	sukuna.player = gojo
	sukuna.knows_repair = not gojo.is_gojo()
	gojo.look_yaw = PI
	gojo.rig.visible = false
	vm = Viewmodel.new()
	vm.build(Settings.effective_quality() == 0, gojo.kit)
	vm.visible = false
	cam.add_child(vm)
	enemies = [sukuna]
	_all = [gojo, sukuna]
	_add_shadow(gojo)
	_add_shadow(sukuna)
	_maho_ready = Mahoraga.new()
	_maho_ready.setup(self, P, seed_value + 3)
	if autoplay:
		bot = Bot.new()
		bot.setup(self, seed_value + 7)
	fx.clear()
	arena.select_map(Settings.map_id)
	arena.set_mode("normal")
	arena.fx_ref = fx
	arena.reset_destruction()
	add_child(book)
	book.b=self
	book.model_allowed=not autoplay and not training and not summer
	if Settings.ai_on and not autoplay and not training and not summer:
		if Settings.active("combat") or Settings.active("judge") or Settings.active("reply"):
			director=_channel("combat")
		if (Settings.separate("reply") or Settings.separate("combat")) and Settings.active("reply"):
			talker=_channel("reply")
		if Settings.active("judge") and (Settings.separate("judge") or Settings.separate("combat")):
			referee=_channel("judge")
	if training and Settings.ai_on and not autoplay and Settings.active("judge"):
		referee = _channel("judge")
	hud.bind_battle(self)
	rec = Recorder.new()
	rec.map_id = arena.map_id
	rec.start()
	_rec_attach(rec)
	Voice.clear_progress()
	Voice.chant_level.connect(_on_chant)
	Voice.phrase_heard.connect(_on_phrase)
	if summer:
		_begin_summer()
	elif training:
		_begin_training()
	else:
		_begin_intro()

func _begin_training() -> void:
	state = "fight"
	gojo.position = Vector3(0,0,3.5)
	gojo.rotation.y = PI
	gojo.tech = 100
	if not gojo.K.domain.is_empty():
		gojo.dom = 100
	if gojo.kit=="mahoraga":
		prepare_ritual()
	_pin_dummy()
	sukuna.physics(0)
	sukuna.rig.set_base("relaxed")
	sukuna.rig.pose("relaxed")
	sukuna.rig.snap()
	hud.letterbox(false)
	hud.reset_input()
	hud.announce("训练场 · 调试",Color("aaeaff"),56,1.1)
	lab=TrainingLab.new()
	lab.bind(self)
	Sfx.bgm_play()

func _pin_dummy() -> void:
	# Position swaps, pulls, throws and executions can write to the target directly.
	sukuna.position = TRAINING_ANCHOR
	sukuna.vel = Vector3.ZERO
	sukuna.yaw = 0
	sukuna.rotation.y = 0
	sukuna.invuln = 0
	sukuna.hitstun = 0
	sukuna.stunned = 0
	sukuna.dom = 0
	if sukuna.action!="":
		sukuna.end_action()
	if sukuna.hp<=0 or not sukuna.alive:
		sukuna.alive = true
		sukuna.hp = sukuna.max_hp
		sukuna.soul = 0

func _rec_attach(r: Recorder) -> void:
	for o: Object in [arena, fx, Sfx, hud]:
		if r != null or o.get("recorder") == rec:
			o.set("recorder", r)
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_rec_attach(null)
		Voice.stop()
		hud.fade(Color.BLACK, 0.0)
		if is_instance_valid(_maho_ready):
			_maho_ready.free()
		if is_instance_valid(vm):
			vm.queue_free()
		if is_instance_valid(old_vm):
			old_vm.queue_free()
func _add_shadow(f: Fighter) -> void:
	var s:= MeshInstance3D.new()
	s.mesh = _shadow_mesh
	s.material_override = _shadow_mat
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	f.shadow = s
func domain_busy() -> bool:
	return domain != "" or state != "fight"
func _process(delta: float) -> void:
	step(delta)
func step(delta: float) -> void:
	# Move only the observer, before any simulation, AI, recording or pose tick.
	if training and lab and lab.piloting and state=="fight":
		var dt_view:=minf(delta,0.1)
		lab.pilot_step(dt_view,test_input if not test_input.is_empty() else hud.read_input(dt_view))
		return
	var remaining:= minf(delta, 0.15) if state!="end" else minf(delta,10.0)
	if rec:
		rec.advance(delta)
	var inp: Dictionary = {}
	if state in ["fight", "intro"]:
		if not test_input.is_empty():
			inp = test_input.duplicate()
		else:
			inp = bot.input(minf(delta, 1.0 / 30.0)) if bot else hud.read_input(minf(delta, 0.1))
	var dest_dt:= 0.0
	while remaining > 0.0001:
		var rdt:= minf(remaining, 1.0 / 30.0)
		remaining -= rdt
		var ts:= 1.0
		if _hitstop > 0.0:
			_hitstop -= rdt
			ts = 0.06
		elif _slowmo > 0.0:
			_slowmo -= rdt
			ts = 0.3
		var dt:= rdt * ts
		t_total += dt
		dest_dt += dt
		match state:
			"intro":
				_intro(dt, inp)
			"cutscene":
				_cutscene(dt)
			"fight":
				_fight(dt, inp)
			"end":
				_ending(dt)
		if lab: lab.tick()
		fx.tick(dt)
		inp = _held_only(inp)
	if not summer and state == "fight" and gojo.kit!="mahoraga" and Settings.voice_on and not Voice.listening:
		Voice.start()
	elif (state != "fight" or gojo.kit=="mahoraga") and Voice.listening:
		Voice.stop()
	arena.tick_destruction(dest_dt)
	arena.update_stream(gojo.position, 1)
	_camera(minf(delta, 0.1))
	hud.update_battle(self, minf(delta, 0.1))
	_perf_sample(delta)
	if rec and rec.active:
		rec.snap(self)
func _held_only(inp: Dictionary) -> Dictionary:
	if inp.is_empty():
		return inp
	var out:= {"move": inp.get("move", Vector2.ZERO),"blue_axis":inp.get("blue_axis",Vector2.ZERO)}
	for k in ["atk_held", "blue_held", "red_held", "purple_held", "heal_held", "jump_held", "domain_held"]:
		out[k] = inp.get(k, false)
	return out
func _fight(dt: float, inp: Dictionary) -> void:
	stats["time"] += dt
	if training:
		wheel_tick(dt)
		flush_hits()
		pact_tick(dt)
		if referee:
			referee.tick(dt)
		if domain=="" and gojo.burnout<=0 and not gojo.K.domain.is_empty() and vow_delay<=0 and gojo.pact.get("cost","")!="domain":
			gojo.dom = 100
	elif summer:
		flush_hits()
	else:
		duel_tick(dt)
	if not gojo.alive or not sukuna.alive:
		_check_end()
		return
	maho_finish_t = maxf(0.0, maho_finish_t - dt)
	if counter_window and inp.get("domain", false) and gojo.ready_for("domain") and gojo.action == "":
		counter_window = false
	_tick_fighters(dt, inp)
	roster.tick(dt)
	if not training and not summer and _summon_t >= 0.0:
		_summon_t += dt
		if _summon_t >= 1.4 and domain == "":
			_summon_t = -1.0
			if mahoraga == null:
				_spawn_mahoraga()
	_separate()
	_collide_buildings(dt)
	_tick_thrown(dt)
	_projectiles(dt)
	_zones(dt)
	_domain(dt, inp)
	_tick_simple_domain(dt)
	_combo_t -= dt
	if _combo_t <= 0.0:
		_combo = 0
	_check_end()
	if state == "fight":
		if gojo.immobile:
			gojo.position = gojo.still_at
			gojo.vel = Vector3.ZERO
		if not training and not summer:
			_consider_restart(dt)
			_phases()
		_check_end()
	# Resolve all spell and phase announcements before the kill banner.
	if _finish_notice:
		_finish_notice = false
		if state == "fight":
			hud.announce("魔虚罗击破 · " + maho_finish, Color(1, 0.9, 0.6), 44, 1.8)
func _tick_fighters(dt: float, inp: Dictionary) -> void:
	_view_input(inp)
	if lab: lab.tick()
	gojo.tick(dt, inp)
	if summer:
		_summer_ai(dt)
		return
	if training:
		_pin_dummy()
		return
	agito_tick(dt)
	for e in enemies:
		e.rig.look_at_pos = gojo.eye()
		e.rig.look_w = 1.0 if e.alive else 0.0
		if e == sukuna:
			sukuna.mahoraga_alive = mahoraga != null and mahoraga.alive
			sukuna.tick(dt)
		elif e == mahoraga:
			mahoraga.tick(dt)
func _separate() -> void:
	for i in _all.size():
		for j in range(i + 1, _all.size()):
			var a:= _all[i]
			var b:= _all[j]
			if not a.alive or not b.alive:
				continue
			var d:= Vector2(b.position.x - a.position.x, b.position.z - a.position.z)
			var min_d:= a.radius + b.radius
			if absf(a.position.y - b.position.y) > 1.8:
				continue
			if a == gojo or b == gojo:
				min_d = maxf(min_d, 1.35)
			if d.length() < min_d and d.length() > 0.0001:
				var over:= d.normalized() * (min_d - d.length())
				if a == gojo or b == gojo:
					var e:= b if a == gojo else a
					var sgn:= 1.0 if e == b else -1.0
					if training and e==sukuna:
						gojo.position -= Vector3(over.x, 0, over.y) * sgn
					else:
						e.position += Vector3(over.x, 0, over.y) * sgn
				else:
					a.position -= Vector3(over.x, 0, over.y) * 0.5
					b.position += Vector3(over.x, 0, over.y) * 0.5
func _prop_node(inf: Dictionary) -> MeshInstance3D:
	var mi:= MeshInstance3D.new()
	var car: bool = inf["type"] == "car"
	mi.mesh = arena.car_mesh if car else arena.rubble_mesh
	var m:= ((arena.prop_mat if car else arena._rubble_mat) as StandardMaterial3D).duplicate() as StandardMaterial3D
	var col: Color = inf["col"]
	m.albedo_color = col if car else Color(col.r * 1.6, col.g * 1.6, col.b * 1.6)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
func _player_lift_building(g: Gojo) -> bool:
	var bi:= arena.find_building(g.eye(), g.aim_dir(), BLD_REACH)
	if bi < 0:
		return false
	var inf:= arena.lift_building(bi)
	if inf.is_empty():
		return false
	_carry_bld = _bld_carry_begin(inf)
	g.carrying = inf
	stats["bld_lift"] = int(stats.get("bld_lift", 0)) + 1
	hud.toast("整栋楼 · 威力 ×%.1f" % throw_mult(inf))
	if not _bld_tip:
		_bld_tip = true
		hud.prompt("松开「攻击」：把整栋楼砸出去", 2.0)
	return true
func _bld_carry_begin(inf: Dictionary) -> Dictionary:
	var node:= arena.make_lifted_node(inf)
	add_child(node)
	if rec:
		rec.track(node, "bld", inf)
	var xf: Transform3D = inf["xf"]
	var q:= xf.basis.orthonormalized().get_rotation_quaternion()
	var c:= xf * Vector3(0, 0.5, 0)
	Sfx.play("slam", 6.0, 0.5)
	Sfx.play("heavy", 4.0, 0.45)
	shake = maxf(shake, 1.2)
	Settings.buzz(140)
	return {"node": node, "inf": inf, "sc": xf.basis.get_scale(), "t": 0.0, "c": c, "q": q, "from_c": c, "from_q": q, "base": xf.origin}
func _bld_hold_target(c: Dictionary, at: Vector3, fwd: Vector3, ahead: float, above: float) -> Array:
	var sc: Vector3 = c["sc"]
	var f:= Vector3(fwd.x, 0.0, fwd.z)
	f = f.normalized() if f.length() > 0.01 else Vector3.FORWARD
	var right:= f.cross(Vector3.UP).normalized()
	var rot:= Basis(f, right, f.cross(right))
	var centre:= at + f * ahead + Vector3.UP * (sc.z * 0.5 + above)
	return [centre, rot.get_rotation_quaternion()]
func _bld_carry_step(c: Dictionary, dt: float, target: Array) -> void:
	c["t"] = float(c["t"]) + dt
	var k:= clampf(float(c["t"]) / LIFT_T, 0.0, 1.0)
	var tc: Vector3 = target[0]
	var tq: Quaternion = target[1]
	if k < 1.0:
		var e:= k * k * (3.0 - 2.0 * k)
		c["c"] = (c["from_c"] as Vector3).lerp(tc, e) + Vector3.UP * sin(e * PI) * 4.0
		c["q"] = (c["from_q"] as Quaternion).slerp(tq, e)
		if fmod(float(c["t"]), 0.12) < dt:
			var b: Vector3 = c["base"]
			fx.dust(b + Vector3(randf_range(-4, 4), 0.6, randf_range(-4, 4)), Color(0.55, 0.52, 0.48, 0.85))
			shake = maxf(shake, 0.6)
	else:
		c["c"] = (c["c"] as Vector3).lerp(tc, 1.0 - exp(-12.0 * dt))
		c["q"] = (c["q"] as Quaternion).slerp(tq, 1.0 - exp(-10.0 * dt))
	_bld_place(c["node"], c["c"], c["q"], c["sc"])
	_bld_sweep_city(c["c"], c["q"], c["sc"], Vector3.ZERO)
	if (c["node"] as Node3D).get_parent() == self:
		(c["node"] as Node3D).visible = arena.mode != "void"
func _bld_keep_gojo_out(node: Node3D) -> void:
	if not gojo.alive or not is_instance_valid(node):
		return
	var xf:= node.global_transform
	var inv:= xf.affine_inverse()
	var sc:= xf.basis.get_scale()
	var m:= gojo.radius + 0.15
	var inside:= func (p: Vector3) -> bool:
		var l: Vector3 = inv * p
		return absf(l.x) < 0.5 + m / sc.x and absf(l.z) < 0.5 + m / sc.z and l.y > - m / sc.y and l.y < 1.0 + m / sc.y
	var axis_a:= xf.origin
	var axis_b:= xf * Vector3(0, 1, 0)
	for it in 40:
		var hit:= false
		for hy: float in [0.15, gojo.height * 0.5, gojo.height - 0.1]:
			if inside.call(gojo.position + Vector3(0, hy, 0)):
				hit = true
				break
		if not hit:
			return
		var p:= Geometry3D.get_closest_point_to_segment(gojo.position, axis_a, axis_b)
		var off:= Vector3(gojo.position.x - p.x, 0, gojo.position.z - p.z)
		var away:= off.normalized() if off.length() > 0.05 else - gojo.flat_dir_to(sukuna.position)
		gojo.position += away * 0.5
func _bld_place(node: Node3D, centre: Vector3, q: Quaternion, sc: Vector3) -> void:
	var rot:= Basis(q)
	node.global_transform = Transform3D(rot * Basis.from_scale(sc), centre - rot * Vector3(0, sc.y * 0.5, 0))
func _bld_sweep_city(centre: Vector3, q: Quaternion, sc: Vector3, vel: Vector3) -> int:
	if arena.mode == "void":
		return 0
	var half:= _bld_half(q, sc)
	var n:= 0
	for bi in arena.buildings_along(centre - half, centre + half, _bld_r(sc)):
		var p: Vector3 = arena._b_c[bi]
		var from:= p - (vel.normalized() * 3.0 if vel.length() > 0.5 else (centre - p).normalized() * -3.0)
		arena.damage_slot(bi, 1000000.0, from)
		fx.burst(Geometry3D.get_closest_point_to_segment(p, centre - half, centre + half), Color(0.85, 0.8, 0.7, 0.6), 0.6, 4.0, 0.4)
		shake = maxf(shake, 0.7)
		n += 1
	return n
func _bld_half(q: Quaternion, sc: Vector3) -> Vector3:
	return Basis(q) * Vector3(0, sc.y * 0.5 + 2.5, 0)
func _bld_r(sc: Vector3) -> float:
	return Vector2(sc.x, sc.z).length() * 0.5
func _bld_drop_below(q: Quaternion, sc: Vector3) -> float:
	var b:= Basis(q)
	return (absf(b.x.y) * sc.x + absf(b.y.y) * sc.y + absf(b.z.y) * sc.z) * 0.5
func _bld_launch(c: Dictionary, target: Vector3, team: int, src: Fighter, dmg: float) -> void:
	var centre: Vector3 = c["c"]
	var sc0: Vector3 = c["sc"]
	var to:= target + Vector3.UP * _bld_r(sc0) - centre
	var dist:= Vector2(to.x, to.z).length()
	var tt:= clampf(dist / BLD_SPEED, 0.3, 2.4)
	var v:= Vector3(to.x, 0.0, to.z) / tt + Vector3(0, (to.y + 0.5 * BLD_G * tt * tt) / tt, 0)
	var sc: Vector3 = c["sc"]
	_thrown.append({"node": c["node"], "bld": true, "sc": sc, "c": centre, "q": c["q"], "vel": v, "team": team, "src": src,
		"dmg": dmg, "r": _bld_r(sc), "size": 3.0, "t": 0.0, "hit": [], "roll": hit_rng.randf_range(0.8, 1.4) * (1.0 if hit_rng.randf() < 0.5 else -1.0)})
	Sfx.play("whoosh", 6.0, 0.4)
	shake = maxf(shake, 0.8)
func _bld_drop(c: Dictionary, src: Fighter) -> void:
	var sc: Vector3 = c["sc"]
	_thrown.append({"node": c["node"], "bld": true, "sc": sc, "c": c["c"], "q": c["q"], "vel": Vector3(0, -2.0, 0), "team": 2, "src": src,
		"dmg": 0.0, "r": _bld_r(sc), "size": 3.0, "t": 0.0, "hit": [], "roll": 0.0})
func _player_bld_target(g: Gojo) -> Vector3:
	var aim:= g.aim_dir()
	var eye:= g.eye()
	if g.aim_target and g.aim_target.alive and aim.angle_to((g.aim_target.center() - eye).normalized()) < 0.3:
		return g.aim_target.center()
	if aim.y < -0.03:
		return eye + aim * minf(- eye.y / aim.y, 90.0)
	var p:= eye + aim * 90.0
	p.y = minf(p.y, eye.y + 25.0)
	return p
func _capsule_hit(a: Vector3, b: Vector3, f: Fighter, r: float) -> bool:
	var c:= f.position + Vector3(0, f.height * 0.5, 0)
	var ab:= b - a
	var t:= clampf((c - a).dot(ab) / maxf(ab.length_squared(), 1e-06), 0.0, 1.0)
	var p:= a + ab * t
	return p.distance_to(_closest_on_body(f, p)) <= r + f.radius
func _tick_bld_flight(t: Dictionary, dt: float) -> bool:
	t["t"] = float(t["t"]) + dt
	var sc: Vector3 = t["sc"]
	var team: int = t["team"]
	var v: Vector3 = t["vel"]
	v.y -= (BLD_G if team != 2 else 22.0) * dt
	t["vel"] = v
	var c0: Vector3 = t["c"]
	var c1:= c0 + v * dt
	var q: Quaternion = t["q"]
	q = (q * Quaternion(Vector3.UP, float(t["roll"]) * dt)).normalized()
	var half:= _bld_half(q, sc)
	var below:= _bld_drop_below(q, sc)
	var r: float = t["r"]
	var hit: Array = t["hit"]
	var flat:= Vector3(v.x, 0, v.z).normalized() if Vector2(v.x, v.z).length() > 0.5 else Vector3.FORWARD
	var done:= false
	var steps:= maxi(1, ceili(c0.distance_to(c1) / 0.75))
	var prev:= c0
	for st in steps:
		var cc:= c0.lerp(c1, float(st + 1) / float(steps))
		if cc.y - below <= 0.05:
			cc.y = below + 0.05
			c1 = cc
			done = true
		var a:= cc - half
		var b:= cc + half
		if team == 0:
			for e in enemies:
				if e.alive and e.is_vulnerable() and not (e in hit) and _capsule_hit(a, b, e, r):
					hit.append(e)
					_deal(e, float(t["dmg"]), "throw", flat * 16.0 + Vector3(0, 8, 0), 1.0, Vector3.INF, -1.0, "投掷大楼")
					done = true
		elif team == 1 and gojo.alive and not (gojo in hit) and _capsule_hit(a, b, gojo, r):
			hit.append(gojo)
			var blocked:= gojo.infinity_on() and gojo.invuln <= 0.0
			_hit_player(t["src"], {"dmg": t["dmg"], "kind": "throw", "knock": 16.0, "stun": 0.6}, flat)
			if blocked:
				cc = prev
				t["team"] = 2
				team = 2
				t["roll"] = 0.0
				var off:= Vector3(cc.x - gojo.position.x, 0, cc.z - gojo.position.z)
				t["vel"] = (off.normalized() if off.length() > 0.1 else - flat) * 6.0 + Vector3(0, -2.0, 0)
				c1 = cc
				break
			done = true
		if team == 2 and gojo.alive and _capsule_hit(a, b, gojo, r):
			var p:= Geometry3D.get_closest_point_to_segment(gojo.position + Vector3(0, gojo.height * 0.5, 0), a, b)
			var off2:= Vector3(p.x - gojo.position.x, 0, p.z - gojo.position.z)
			var away:= off2.normalized() if off2.length() > 0.1 else Vector3(cc.x - gojo.position.x, 0, cc.z - gojo.position.z).normalized()
			if away.length() < 0.1:
				away = - flat
			cc += away * maxf(0.0, r + gojo.radius + 0.2 - off2.length())
			c1 = cc
		if team != 2 or float(t["t"]) > 0.1:
			_bld_sweep_city(cc, q, sc, v)
		if done:
			c1 = cc
			break
		prev = cc
	if not done and float(t["t"]) > 8.0:
		done = true
	t["c"] = c1
	t["q"] = q
	_bld_place(t["node"], c1, q, sc)
	(t["node"] as Node3D).visible = arena.mode != "void"
	if done:
		_bld_impact(t)
	return done
func _bld_impact(t: Dictionary) -> void:
	var sc: Vector3 = t["sc"]
	var centre: Vector3 = t["c"]
	var half:= _bld_half(t["q"], sc)
	var a:= centre - half
	var b:= centre + half
	var r: float = t["r"]
	var team: int = t["team"]
	var n:= clampi(int(sc.y / 8.0) + 2, 3, 10)
	for k in n:
		var p:= a.lerp(b, (float(k) + 0.5) / float(n))
		p.y = maxf(0.6, p.y - r * 0.5)
		fx.dust(p, Color(0.6, 0.56, 0.5, 0.9))
		if k % 2 == 0:
			arena.spray(p, Vector3.UP, 6, 1.6)
	var ground:= Vector3(centre.x, 0.3, centre.z)
	fx.burst(ground, Color(0.85, 0.8, 0.7, 0.7), 1.0, r * 1.6, 0.55)
	fx.ring(ground, Color(0.8, 0.75, 0.65, 0.6), 1.0, r * 2.5 + sc.y * 0.3, 0.6)
	var yaw:= atan2(half.x, half.z)
	fx.spawn(fx.mesh_disc, Transform3D(Basis(Vector3.UP, yaw), Vector3(centre.x, 0.04, centre.z)), Color(0.14, 0.12, 0.1, 0.75), 16.0, "flash",
		Vector3(r * 1.3, 1, sc.y * 0.55 + r), Vector3(r * 1.3, 1, sc.y * 0.55 + r), false, true)
	if arena.mode != "void":
		for k in 5:
			arena.damage_at(a.lerp(b, float(k) / 4.0), r + 4.0, 1000000.0)
	var hit: Array = t["hit"]
	var vel: Vector3 = t["vel"]
	var away:= Vector3(vel.x, 0, vel.z).normalized() if Vector2(vel.x, vel.z).length() > 0.5 else Vector3.FORWARD
	if team == 0:
		for e in enemies:
			if e.alive and e.is_vulnerable() and not (e in hit) and _capsule_hit(a, b, e, r + 5.0):
				_deal(e, float(t["dmg"]), "throw", away * 12.0 + Vector3(0, 7, 0), 1.0, Vector3.INF, -1.0, "投掷大楼")
	elif team == 1 and gojo.alive and not (gojo in hit) and _capsule_hit(a, b, gojo, r + 3.0):
		_hit_player(t["src"], {"dmg": t["dmg"], "kind": "throw", "knock": 14.0, "stun": 0.6}, away)
	shake = maxf(shake, 1.4 if team != 2 else 0.9)
	Sfx.play("slam", 8.0, 0.5)
	Sfx.play("red_boom", 4.0, 0.45)
	Settings.buzz(160 if team == 0 else 80)
	(t["node"] as Node).queue_free()
func player_pickup(g: Gojo) -> bool:
	var inf:= arena.find_throwable(g.eye(), g.aim_dir(), 4.5)
	if inf.is_empty() or not arena.take_prop(inf):
		return _player_lift_building(g) if g.is_gojo() else false
	_carry_vis = _prop_node(inf)
	vm.add_child(_carry_vis)
	if rec:
		rec.track(_carry_vis, "prop", inf)
	if inf["type"] == "car":
		_carry_vis.position = Vector3(0.0, 0.95, -2.6)
		_carry_vis.rotation = Vector3(0.0, PI * 0.5, -0.22)
	else:
		var sc:= (inf["xf"] as Transform3D).basis.get_scale().x
		_carry_vis.basis = Basis.from_euler(Vector3(0.4, 0.8, 0.2)) * Basis.from_scale(Vector3.ONE * sc)
		_carry_vis.position = Vector3(0.0, 0.45 + 0.25 * sc, -1.2 - 0.4 * sc)
	g.carrying = inf
	hud.toast("%s · 威力 ×%.1f" % ["汽车" if inf["type"] == "car" else "碎石", throw_mult(inf)])
	Sfx.play("heavy", -2.0, 0.6)
	shake = maxf(shake, 0.25)
	if not _throw_tip:
		_throw_tip = true
		hud.prompt("松开「攻击」：朝准星砸出去", 1.8)
	return true
func player_throw(g: Gojo) -> void:
	if not _carry_bld.is_empty():
		var c:= _carry_bld
		_carry_bld = {}
		g.carrying = {}
		_bld_launch(c, _player_bld_target(g), 0, g, Gojo.THROW_MULT * float(Gojo.MELEE[0]["dmg"]) * throw_mult(c["inf"]))
		vm.gesture("block")
		if g.aim_target == sukuna:
			sukuna.notify_threat("red")
		return
	if _carry_vis == null:
		g.carrying = {}
		return
	var inf:= g.carrying
	var node:= _carry_vis
	_carry_vis = null
	g.carrying = {}
	node.reparent(self)
	var dir:= _aim(g)
	var size: float = inf.get("size", 1.0)
	_thrown.append({"node": node, "vel": dir * 46.0 + Vector3(0, 1.5, 0), "spin": Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6)),
		"team": 0, "src": g, "move": "投掷汽车" if inf["type"] == "car" else "投掷碎石", "dmg": Gojo.THROW_MULT * float(Gojo.MELEE[0]["dmg"]) * throw_mult(inf), "r": 1.5 if inf["type"] == "car" else 0.5 + 0.5 * size, "size": size, "t": 0.0})
	Sfx.play("whoosh", 2.0, 0.6)
	vm.gesture("block")
	if g.aim_target == sukuna:
		sukuna.notify_threat("red")
func enemy_pickup(s: Fighter, inf: Dictionary) -> bool:
	enemy_drop(s)
	if inf.get("type", "") == "building":
		var binf:= arena.lift_building(int(inf["slot"]), inf.get("key", Vector2i(1 << 30, 0)))
		if binf.is_empty():
			return false
		var c:= _bld_carry_begin(binf)
		c["bld"] = true
		_enemy_carry[s] = c
		return true
	if inf.is_empty() or not arena.take_prop(inf):
		return false
	var node:= _prop_node(inf)
	add_child(node)
	if rec:
		rec.track(node, "prop", inf)
	_enemy_carry[s] = {"node": node, "inf": inf}
	Sfx.play("heavy", -2.0, 0.55)
	return true
func enemy_throw(s: Fighter) -> void:
	if not _enemy_carry.has(s):
		return
	var c: Dictionary = _enemy_carry[s]
	_enemy_carry.erase(s)
	if c.get("bld", false):
		_bld_launch(c, gojo.center() + gojo.vel * 0.3, 1, s, Gojo.THROW_MULT * float(Sukuna.RUSH_HITS[0][2]) * throw_mult(c["inf"]))
		return
	var node: MeshInstance3D = c["node"]
	var inf: Dictionary = c["inf"]
	var target:= gojo.center() + gojo.vel * 0.3
	var dir:= (target - node.global_position).normalized()
	var size: float = inf.get("size", 1.0)
	_thrown.append({"node": node, "vel": dir * 40.0 + Vector3(0, 2.5, 0), "spin": Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-5, 5)),
		"team": 1, "src": s, "dmg": Gojo.THROW_MULT * float(Sukuna.RUSH_HITS[0][2]) * throw_mult(inf), "r": 1.5 if inf["type"] == "car" else 0.5 + 0.5 * size, "size": size, "t": 0.0})
	Sfx.play("whoosh", 2.0, 0.55)
func enemy_drop(s: Fighter) -> void:
	if not _enemy_carry.has(s):
		return
	var c: Dictionary = _enemy_carry[s]
	_enemy_carry.erase(s)
	if c.get("bld", false):
		_bld_drop(c, s)
		return
	_thrown.append({"node": c["node"], "vel": Vector3(0, -1, 0), "spin": Vector3.ZERO, "team": 2, "src": s, "dmg": 0.0,
		"r": 1.0, "size": float((c["inf"] as Dictionary).get("size", 1.0)), "t": 0.0})
func _drop_all_thrown() -> void:
	for t: Dictionary in _thrown:
		(t["node"] as Node).queue_free()
	_thrown.clear()
	for s in _enemy_carry.keys():
		((_enemy_carry[s] as Dictionary)["node"] as Node).queue_free()
	_enemy_carry.clear()
	_release_hand()
func _release_hand() -> void:
	if _carry_vis:
		_carry_vis.queue_free()
		_carry_vis = null
	if not _carry_bld.is_empty():
		(_carry_bld["node"] as Node).queue_free()
		_carry_bld = {}
	gojo.carrying = {}
func _tick_thrown(dt: float) -> void:
	if not _carry_bld.is_empty():
		var sc0: Vector3 = _carry_bld["sc"]
		_bld_carry_step(_carry_bld, dt, _bld_hold_target(_carry_bld, gojo.eye(), gojo.aim_dir(), sc0.x * 0.5 + 9.0, 3.0))
	for s: Fighter in _enemy_carry.keys():
		var ec: Dictionary = _enemy_carry[s]
		if ec.get("bld", false):
			var head:= s.rig.head_tip.global_position
			_bld_carry_step(ec, dt, _bld_hold_target(ec, head, s.flat_dir_to(gojo.position), 0.0, 0.6))
			_bld_keep_gojo_out(ec["node"])
			continue
		var node: MeshInstance3D = (_enemy_carry[s] as Dictionary)["node"]
		var mid:= (s.rig.hand_l.global_position + s.rig.hand_r.global_position) * 0.5
		node.global_position = mid + Vector3(0, 0.7, 0)
		node.rotation = Vector3(0, s.yaw + PI * 0.5, 0)
	var keep: Array[Dictionary] = []
	for t in _thrown:
		if t.get("bld", false):
			if not _tick_bld_flight(t, dt):
				keep.append(t)
			continue
		var node: MeshInstance3D = t["node"]
		t["t"] += dt
		var prev:= node.global_position
		var v: Vector3 = t["vel"]
		v.y -= 16.0 * dt
		t["vel"] = v
		var pos:= prev + v * dt
		node.global_position = pos
		node.rotation += (t["spin"] as Vector3) * dt
		var r: float = t["r"]
		var dir:= v.normalized()
		var done:= false
		var steps:= maxi(1, ceili(prev.distance_to(pos) / 0.5))
		var a:= prev
		for st in steps:
			var b:= prev.lerp(pos, float(st + 1) / float(steps))
			if t["team"] == 0:
				for e in enemies:
					if e.alive and e.is_vulnerable() and _swept_hit(a, b, e, r):
						_deal(e, float(t["dmg"]), "throw", dir * Vector3(1, 0, 1) * 14.0 + Vector3(0, 6, 0), 0.9, Vector3.INF, -1.0, str(t.get("move", "投掷")))
						done = true
						break
			elif t["team"] == 1 and gojo.alive and _swept_hit(a, b, gojo, r):
				var blocked:= gojo.infinity_on() and gojo.invuln <= 0.0
				_hit_player(t["src"], {"dmg": t["dmg"], "kind": "throw", "knock": 14.0, "stun": 0.6}, dir * Vector3(1, 0, 1))
				if blocked:
					t["vel"] = Vector3(0, -1.0, 0)
					t["spin"] = (t["spin"] as Vector3) * 0.2
					t["team"] = 2
					pos = b
					node.global_position = pos
					break
				done = true
			if not done:
				var bi:= arena.building_at(b, r * 0.6)
				if bi >= 0:
					arena.damage_slot(bi, float(t["dmg"]) * 2.5, b - dir * 3.0)
					done = true
			if done:
				pos = b
				node.global_position = pos
				break
			a = b
		if not done and pos.y < 0.35 * float(t["size"]):
			done = true
		if not done and t["t"] > 6.0:
			done = true
		if done:
			fx.burst(pos, Color(0.85, 0.8, 0.7, 0.6), 0.3, 2.4, 0.35)
			fx.dust(Vector3(pos.x, maxf(0.2, pos.y - 0.5), pos.z), Color(0.6, 0.56, 0.5, 0.8))
			arena.spray(pos, - dir * 0.6, 8, float(t["size"]))
			Sfx.play("slam", 2.0, randf_range(0.8, 0.95), 0.1)
			shake = maxf(shake, 0.5 if t["team"] != 2 else 0.2)
			node.queue_free()
		else:
			keep.append(t)
	_thrown = keep
func _collide_buildings(dt: float) -> void:
	for f in _all:
		f.supported = false
		if not f.alive:
			continue
		var p:= arena.push_out(f.position, f.radius, f.vel.y)
		if arena.landed:
			f.supported = true
			if f.vel.y < 0.0:
				f.vel.y = 0.0
		if p != f.position:
			f.position = p
		if arena.last_hit >= 0 and f != gojo:
			arena.damage_slot(arena.last_hit, 1500.0 * dt, f.center())
var maho_finish:= ""
var maho_finish_t:= 0.0
var _finish_notice:= false
func _deal(e: Fighter, dmg: float, cat: String, knock: Vector3, stun: float, at_pos:= Vector3.INF, soul:= -1.0, move_name:= "", phenomenon:= "") -> float:
	if not e.alive or not e.is_vulnerable() or not (state in ["fight", "intro"]):
		return 0.0
	if roster.court_active():
		return 0.0
	var mult:= roster.out_mult(cat)*gojo.power_ratio
	if e.stunned > 0.0 or (e == sukuna and sukuna.recover_t > 0.0):
		mult *= 1.5
	var label:= roster.tech_label(cat, move_name)
	if e == mahoraga:
		# Native attacks carry a physics category. Roster actions supply
		# their own phenomenon because their UI slots are shared.
		var ak:= cat if phenomenon.is_empty() else phenomenon
		var resist:= mahoraga.contact(ak, "", false, 5.8 if cat == "domain" else 0.0)
		if resist <= 0.0:
			return 0.0
		mult *= resist
		knock *= resist
		stun *= resist
	var final:= dmg * mult * DMG_OUT
	var hp0:= e.hp
	e.apply_damage(final, knock, stun)
	if hp0>e.hp:
		rule_event("hit",maxf(0,hp0-maxf(0,e.hp)))
	stats["dealt"] += final
	if e == sukuna:
		_burst_memory += maxf(0.0,hp0-sukuna.hp)
		player_damage += maxf(0.0,hp0-maxf(0,sukuna.hp))
		if taunt_spoke:
			taunt_t = 0
		var sf:= soul if soul >= 0.0 else roster.soul_frac(cat)
		if sf > 0.0:
			sukuna.soul = minf(sukuna.soul + (hp0 - sukuna.hp) * sf, sukuna.max_hp - sukuna.hp)
			stats["soul"] = sukuna.soul
	if e == sukuna:
		sukuna.dom = minf(100.0, sukuna.dom + 1.65)
	_combo += 1
	_combo_t = 1.6
	stats["max_combo"] = maxi(stats["max_combo"], _combo)
	hud.damage_number(at_pos if at_pos != Vector3.INF else e.center() + Vector3(0, 0.6, 0), final, Color(1, 0.95, 0.7) if mult >= 1.0 else Color(0.75, 0.75, 0.8))
	if not e.alive and e==agito:
		hud.toast("颚吐被「"+label+"」击破")
		fx.burst(e.center(),Color("c69cff"),0.2,2.0,0.45)
	if not e.alive and e == mahoraga:
		_mahoraga_down(label)
	return final
func player_melee(g: Gojo, m: Dictionary, bf: bool) -> bool:
	if roster.court_active():
		return false
	var any:= false
	var hits: Array = []
	for e in enemies:
		if not e.alive:
			continue
		var d:= g.dist_to(e) - e.radius
		var locked: bool = e==sukuna and m.get("locked",false)
		if not locked and (d > float(m["range"]) or absf(e.position.y - g.position.y) > 2.4):
			continue
		var ang:= rad_to_deg(g.forward().angle_to(g.flat_dir_to(e.position)))
		if not locked and ang > 75.0 and d > 0.6:
			continue
		if not e.is_vulnerable():
			continue
		if g.sword_t > 0.0 and not roster.court_active():
			roster.sword_kill(e)
			any = true
			continue
		var dmg: float = m["dmg"] * (2.5 if bf else 1.0) * roster.melee_mult(e)
		if bf:
			dmg += BF_BASE
			dmg *= 1.0 + 0.25 * float(clampi(g.bf_chain, 0, int(g.K["bf_chain"]) - 1))
		var big: bool = bf or float(m["knock"]) > 5.0
		var knock:= g.forward() * float(m["knock"]) * (2.0 if bf else 1.0) + Vector3(0, 4.0 if big else 0.0, 0)
		var hp_pos:= e.center() + g.forward() * -0.2
		var arm:= _arm_under_aim(g, e)
		if arm != "":
			var hpos:= (e.rig.hand_l if arm == "l" else e.rig.hand_r).global_position
			_wound_sukuna_arm(arm, dmg * DMG_OUT, hpos)
			if not bf:
				dmg *= 0.5
			hp_pos = hpos
		if bf and e == sukuna:
			sukuna.bf_taken = g.bf_chain
		var family:= "黑闪" if bf else str(Roster.MELEE_NAME.get(g.weapon_kit(), "melee"))
		var name_of_hit:= "黑闪" if bf else roster.tech_label("melee", "")
		if _deal(e, dmg, "melee", knock, 0.95 if bf else float(m["stun"]), Vector3.INF, -1.0, name_of_hit, family) <= 0.0:
			continue
		any = true
		hits.append(e)
		if bf:
			if hits.size()==1:
				_black_flash(g, e, hp_pos)
		else:
			fx.ring(hp_pos, Color(1, 0.25, 0.3, 0.9), 0.15, 0.7, 0.14, cam.global_position - hp_pos)
			fx.impact_star(hp_pos, Color(0.85, 0.95, 1.0, 0.95), 0.55 if not big else 0.95, 0.14)
			fx.sparks(hp_pos, Color(0.8, 0.9, 1.0), 0.8)
			fx.flash(hp_pos, Color(0.7, 0.85, 1.0, 0.7), 0.35 if not big else 0.6, 0.12)
			Sfx.play("heavy" if big else "hit", -2.0)
			shake = maxf(shake, 0.25 if big else 0.1)
			g.gain(1.6, 0.4)
	roster.after_melee(any, hits)
	if any and not bf:
		g.bf_chain = 0
	return any
const BF_BASE:= 180.0
func _black_flash(g: Gojo, e: Fighter, p: Vector3) -> void:
	stats["bf"] += 1
	g.last_skill = "黑闪"
	g.last_skill_at = stats.time
	g.bf_count += 1
	# Sukuna marks the countering blow with -1 in apply_damage. Count
	# that last impact for awakening before clearing the combo.
	var countered:=g.bf_chain<0
	g.bf_chain=int(g.K.bf_chain) if countered else g.bf_chain+1
	rule_event("flash")
	g.rct_focus = 12.0
	g.cd.heal = maxf(0.0,float(g.cd.heal)*0.68)
	if g.repair_t>=0:
		g.repair_t += 0.12
	if not countered and g.awaken_chance()>0:
		g.try_awaken(rule_rng.randf())
	if g.domain_chance()>0.0:
		g.try_awaken_domain(rule_rng.randf())
	stats["bf_chain"] = maxi(int(stats.get("bf_chain", 0)), g.bf_chain)
	g.zone = float(g.K["zone"])
	g.ce = minf(g.max_ce, g.ce + 30.0)
	g.gain(12.0, 3.0)
	var n:= 6 + 2 * mini(g.bf_chain, 4)
	for i in n:
		var a:= Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 1.0), rng.randf_range(-1, 1)).normalized()
		fx.bolt(p, p + a * rng.randf_range(0.8, 1.6) * (1.0 + 0.15 * g.bf_chain), Color(0.02, 0.0, 0.02, 0.95), 0.3, 1.0 + 0.2 * mini(g.bf_chain, 4), true)
		fx.bolt(p, p + a.rotated(Vector3.UP, 0.4) * rng.randf_range(0.7, 1.4), Color(1.0, 0.1, 0.12, 1.0), 0.26, 0.6)
	var chain_k:= mini(g.bf_chain, 4)
	fx.impact_star(p, Color(0.02, 0.0, 0.03, 0.95), 1.6 + 0.25 * chain_k, 0.24, true)
	fx.impact_star(p, Color(1.0, 0.12, 0.18, 1.0), 1.35 + 0.25 * chain_k, 0.22)
	fx.flash(p, Color(0.05, 0.0, 0.05, 0.85), 1.1 + 0.2 * chain_k, 0.18)
	fx.burst(p, Color(1, 0.15, 0.2, 0.55), 0.2, 1.3 + 0.3 * chain_k, 0.25)
	fx.ring(p, Color(0.05, 0.0, 0.05, 0.8), 0.3, 2.6 + 0.4 * chain_k, 0.3, cam.global_position - p)
	fx.ring(p, Color(1.0, 0.12, 0.18, 0.92), 0.2, 2.2 + 0.35 * chain_k, 0.26, cam.global_position - p)
	fx.sparks(p, Color(1, 0.2, 0.25), 1.6)
	var title:= "黑闪！" if g.bf_chain <= 1 else "黑闪 × %d" % g.bf_chain
	hud.announce(title, Color(1, 0.2, 0.25), 72 + 4 * chain_k, 1.1)
	hud.screen_flash(Color(0, 0, 0, 0.35 + 0.05 * chain_k), 0.16)
	_fov_kick = maxf(_fov_kick, 0.6)
	Sfx.play("blackflash", 2.0 + mini(g.bf_chain, 3))
	Settings.buzz(45 + 10 * mini(g.bf_chain, 3))
	shake = maxf(shake, 0.7 + 0.1 * chain_k)
	if countered:g.bf_chain=0
func enemy_melee(src: Fighter, h: Dictionary) -> void:
	if not gojo.alive:
		return
	if src==sukuna and h.kind=="melee":
		h = h.duplicate()
		h.dmg *= _imbue(sukuna,h.dmg)
		h.charged = true
	if absf(gojo.position.y - src.position.y) > 2.2:
		return
	var d:= src.dist_to(gojo) - gojo.radius
	if d > float(h["range"]):
		return
	var ang:= rad_to_deg(src.forward().angle_to(src.flat_dir_to(gojo.position)))
	if ang > float(h["angle"]) * 0.5 and d > 0.6:
		return
	_hit_player(src, h, src.flat_dir_to(gojo.position))
func enemy_aoe(src: Fighter, pos: Vector3, r: float, h: Dictionary) -> void:
	fx.ring(pos + Vector3(0, 0.15, 0), Color(1, 0.9, 0.8, 0.8), 0.5, r, 0.45)
	fx.ring(pos + Vector3(0, 0.22, 0), Color(1.0, 0.95, 0.85, 0.9), 0.3, r * 0.72, 0.3)
	fx.dust(pos + Vector3(0, 0.2, 0))
	fx.dust(pos + Vector3(1.5, 0.2, 0.5))
	Sfx.play("slam")
	shake = maxf(shake, 0.6)
	if not gojo.alive:
		return
	var d:= Vector2(gojo.position.x - pos.x, gojo.position.z - pos.z).length()
	if d <= r + gojo.radius and absf(gojo.position.y - pos.y) < 2.5:
		var dir:= Vector3(gojo.position.x - pos.x, 0, gojo.position.z - pos.z).normalized()
		_hit_player(src, h, dir)
func _hit_player(src: Fighter, h: Dictionary, push_dir: Vector3) -> void:
	if training and src==sukuna:
		return
	if not gojo.alive or state != "fight" or roster.court_active():
		return
	if src==sukuna and h.kind in ["melee","cleave","counter"] and not h.get("settled",false):
		var strike:= h.duplicate()
		strike.settled = true
		if h.kind!="cleave" and not h.get("charged",false):
			strike.dmg *= _imbue(sukuna,h.dmg)
		var ev:= {"us":false,"when":float(stats.time),"h":strike,"dir":push_dir,"seal":gojo.seal}
		if _parry(ev):
			return
		if gojo.action=="atk" or sukuna.action in ["rush","counter","cleave"]:
			pending_hits.append(ev)
			return
		h = strike
	var hh:= h.duplicate()
	hh["dmg"] = float(h["dmg"]) * (sukuna.power_ratio if src==sukuna else 1.0) * (1.0 if h.get("raw", false) else float(P["dmg"]) * DMG_IN)
	var res:= gojo.defend(hh)
	if res.result=="hit" and gojo.kit=="gojo_school" and roster.falling_guard(src,hh):
		res={"result":"blocked","dmg":0.0}
	if res.result=="hit" and gojo.kit in Kits.MIWA and roster.miwa_block(src,hh):
		res={"result":"blocked","dmg":0.0}
	if res.result=="hit" and gojo.kit=="uro" and roster.bend_sky(src,hh):
		res = {"result":"blocked","dmg":0.0}
	if res["result"] == "hit":
		res["dmg"] = roster.incoming(float(res["dmg"]), h, src)
	var result: String = res["result"]
	var kind: String = h.get("kind", "")
	var rk:= "%s:%s" % [kind, result]
	stats["results"][rk] = int(stats["results"].get(rk, 0)) + 1
	var dmg: float = res["dmg"]
	var c:= gojo.center()
	if result == "dodge":
		return
	if result == "blocked":
		var to_src:= (src.center() - gojo.eye()).normalized() if src else - push_dir
		var rp:= gojo.eye() + to_src * 0.9
		fx.ring(rp, Color(0.55, 0.9, 1.0, 0.9), 0.3, 1.1, 0.3, to_src)
		fx.burst(rp, Color(0.4, 0.8, 1.0, 0.18), 0.4, 0.9, 0.2)
		Sfx.play("block", 0.0)
		if not h.get("dot", false):
			gojo.gain(2.0, 0.5)
		vm.gesture("block")
		stats["blocked"] += 1
		if src != null and src == mahoraga:
			mahoraga.register_block()
		return
	if src == sukuna and kind in ["melee", "cleave", "counter"] and gojo.is_gojo():
		battle_flash_hands(sukuna)
		if not _amp_shown:
			_amp_shown = true
			hud.announce("领域展延", Color(0.75, 0.6, 1.0), 48, 1.4)
			hud.subtitle("宿傩用领域展延中和了无下限：近身的攻击会打到你！", 2.6, Color(1, 0.75, 0.75))
	if gojo.burnout > 0.0 and kind in ["dismantle", "fuga"] and not _burn_hit_shown and gojo.is_gojo():
		_burn_hit_shown = true
		hud.subtitle("术式熔断：无下限失效，「解」「开」都会命中！", 2.4, Color(1, 0.6, 0.5))
	if wheel_actor and dmg>0:
		var resist:= wheel_damage(kind)
		if resist<=0:
			fx.ring(c,Color("ffe999"),0.3,1.6,0.25)
			return
		dmg *= resist
		h = h.duplicate()
		h.stun = float(h.get("stun",0.3))*resist
		h.knock = float(h.get("knock",0.0))*resist
	var stun: float = h.get("stun", 0.3)
	var knock:= push_dir * float(h.get("knock", 0.0)) + Vector3(0, 3.0 if float(h.get("knock", 0.0)) > 7.0 else 0.0, 0)
	if not wheel_actor and src == sukuna and kind in ["melee", "cleave", "dismantle", "counter"] and hit_rng.randf() < (0.6 if sukuna.aim_hands else 0.2):
		var side:= "l" if gojo.arm_hp["l"] > 0.0 and (gojo.arm_hp["r"] <= 0.0 or hit_rng.randf() < 0.5) else "r"
		_wound_gojo_arm(side, dmg)
		if not h.get("raw", false):
			dmg *= 0.6
	if gojo.pact.has("vm"):
		dmg *= clampf(2.0-gojo.rule_factor("guard"),0.0,2.0)
	var dealt:= minf(gojo.hp,dmg)
	if src==mahoraga and src!=null:
		maho_damage += dealt
	elif src==sukuna:
		enemy_damage += dealt
	if dmg>0 and h.get("mouth",false) and is_chanting():
		mouth_hit()
	gojo.apply_damage(dmg, knock, stun)
	if dealt>0:
		rule_event("hurt",dealt)
	if src == sukuna and kind != "shrine" and src.center().distance_to(gojo.center()) <= 6.0:
		var broke:= gojo.break_sign() if gojo.action!="vow_chant" else ""
		if gojo.seal:
			gojo.seal = false
			gojo.seal_break = 0.45
			broke = "帝释天印"
		if broke != "":
			hud.prompt("结印被打断：%s" % broke, 1.4)
			hud.screen_flash(Color(1, 0.25, 0.25, 0.18), 0.15)
			vm.gesture("block")
			stats["signs_broken"] = int(stats.get("signs_broken", 0)) + 1
	if not gojo.alive and death_kind == "":
		_on_player_killed(kind, src)
	stats["taken"] += dmg
	stats["taken_by"][kind] = int(stats["taken_by"].get(kind, 0) + dmg)
	gojo.gain(0.0, 2.5)
	var col:= Color(1, 0.3, 0.3) if kind != "fuga" else Color(1, 0.6, 0.2)
	var front:= gojo.eye() + (src.center() - gojo.eye()).normalized() * 0.7 if src else c
	fx.sparks(front, col, 1.0)
	hud.hurt_flash()
	hud.damage_number(c + Vector3(0, 0.9, 0), dmg, Color(1, 0.35, 0.35))
	if kind in ["cleave", "blade", "world", "dismantle", "shrine"]:
		hud.slash_mark()
	if kind != "shrine":
		Sfx.play("cleave" if kind in ["cleave", "blade"] else "hit", 2.0)
		shake = maxf(shake, 0.6 if dmg > 80.0 else 0.3)
		if dmg > 80.0:
			Settings.buzz(40)
func battle_flash_hands(s: Sukuna) -> void:
	fx.flash(s.rig.hand_r.global_position, Color(0.45, 0.2, 0.8, 0.8), 0.35, 0.18)
	fx.flash(s.rig.hand_l.global_position, Color(0.45, 0.2, 0.8, 0.8), 0.35, 0.18)
func _proj(kind: String, pos: Vector3, v: Vector3, r: float, dmg: float, life: float, team: int, vis: Dictionary, extra:= {}) -> Dictionary:
	var p:= {"kind": kind, "pos": pos, "prev": pos, "vel": v, "r": r, "dmg": dmg, "life": life, "team": team, "vis": vis, "hit": [], "t": 0.0}
	p.merge(extra)
	projectiles.append(p)
	return p
const DIS_P:= [[0.5, 85.0, 35.0, 1.0], [0.75, 95.0, 70.0, 1.4], [1.0, 95.0, 120.0, 1.9], [1.5, 110.0, 220.0, 3.0]]
func dismantle_tell(s: Sukuna, ver: int) -> void:
	match ver:
		2:
			fx.flash(s.rig.hand_r.global_position, Color(1, 0.9, 0.9, 0.7), 0.3, 0.18)
		3:
			fx.flash(s.rig.hand_r.global_position, Color(1, 0.5, 0.5, 0.8), 0.45, 0.4)
			fx.flash(s.rig.hand_l.global_position, Color(1, 0.5, 0.5, 0.8), 0.45, 0.4)
		4:
			hud.subtitle("宿傩：（咏唱 · 结印 · 手势）——「解」", 1.0, Color(1, 0.55, 0.55))
			fx.ring(s.center(), Color(1, 0.3, 0.3, 0.8), 0.5, 3.0, 0.9, Vector3.UP)
			Sfx.play("chant", -2.0, 1.2)
func spawn_dismantle(s: Sukuna, ver:= 1, fixed_dir:= Vector3.ZERO) -> void:
	var sp: Array = DIS_P[clampi(ver, 1, 4) - 1]
	var from:= s.rig.hand_r.global_position
	var dir:= fixed_dir
	if dir == Vector3.ZERO:
		dir = roster.aim_error((gojo.center() + gojo.vel * 0.12 - from).normalized(), s)
		if roster.hidden():
			dir = (roster.lost_pos + Vector3(0, 1.0, 0) - from).normalized()
	var tilt:= rng.randf_range(-0.8, 0.8)
	var b:= Basis.looking_at(dir, Vector3.UP, true) * Basis(Vector3.FORWARD, tilt)
	var w: float = sp[3]
	var vis:= fx.spawn(fx.mesh_crescent, Transform3D(b, from), Color(1, 0.92, 0.92, 0.95), 2.0, "keep", Vector3(1.1, 1, 1.1) * w, Vector3.ONE * w)
	_proj("dismantle", from, dir * float(sp[1]), float(sp[0]), float(sp[2]), 1.6, 1, vis, {"basis": b, "ver": ver})
	Sfx.play("slash", -3.0 + ver, 1.15 - 0.08 * ver)
	stats["dis%d" % ver] = int(stats.get("dis%d" % ver, 0)) + 1
	if domain == "shrine" and not shrine.is_empty():
		shrine["dust"] = minf(100.0, float(shrine.get("dust", 0.0)) + 9.0 + 2.0 * float(ver))
func _dismantle_cuts(a: Vector3, b: Vector3, r: float, ver:= 1) -> void:
	var dir:= (b - a).normalized() if a.distance_to(b) > 0.001 else Vector3.FORWARD
	var side:= Vector3(- dir.z, 0, dir.x)
	for bi in arena.buildings_along(a, b, r):
		arena.collapse(bi, side)
		stats["buildings"] = int(stats.get("buildings", 0)) + 1
	arena.wreck_props_along(a, b, r + 1.0)
	if ver >= 3:
		arena.pulverize_along(a, b, r + 1.0)
	if not _carry_bld.is_empty():
		var c: Vector3 = _carry_bld["c"]
		var half:= _bld_half(_carry_bld["q"], _carry_bld["sc"])
		var pq: PackedVector3Array = Geometry3D.get_closest_points_between_segments(a, b, c - half, c + half)
		if pq[0].distance_to(pq[1]) <= r + _bld_r(_carry_bld["sc"]):
			_cut_carried_building()
	if _carry_vis != null and is_instance_valid(_carry_vis):
		var cp:= _carry_vis.global_position
		if cp.distance_to(Geometry3D.get_closest_point_to_segment(cp, a, b)) <= r + 1.6:
			_cut_carried_prop()
	var keep: Array[Dictionary] = []
	for t in _thrown:
		var near:= false
		if int(t["team"]) == 0:
			if t.get("bld", false):
				var tc: Vector3 = t["c"]
				var th:= _bld_half(t["q"], t["sc"])
				var pq2: PackedVector3Array = Geometry3D.get_closest_points_between_segments(a, b, tc - th, tc + th)
				near = pq2[0].distance_to(pq2[1]) <= r + _bld_r(t["sc"])
			else:
				var tp:= (t["node"] as Node3D).global_position
				near = tp.distance_to(Geometry3D.get_closest_point_to_segment(tp, a, b)) <= r + float(t["r"]) + 0.5
		if near:
			_shatter_thrown(t)
		else:
			keep.append(t)
	_thrown = keep
func _cut_carried_building() -> void:
	var c: Dictionary = _carry_bld
	_carry_bld = {}
	gojo.carrying = {}
	if gojo.action == "carry":
		gojo.end_action()
	var centre: Vector3 = c["c"]
	var half:= _bld_half(c["q"], c["sc"])
	for k in 5:
		var p:= (centre - half).lerp(centre + half, float(k) / 4.0)
		fx.slash(p, Vector3(randf_range(-1, 1), randf_range(-0.3, 0.3), randf_range(-1, 1)), Color(1, 1, 1, 0.95), 8.0, 0.08, 0.25)
		arena.spray(p, Vector3.DOWN, 8, 1.6)
		fx.dust(p, Color(0.6, 0.56, 0.5, 0.85))
	(c["node"] as Node).queue_free()
	hud.announce("被「解」切碎了！", Color(1, 0.6, 0.6), 46, 1.2)
	Sfx.play("slash", 4.0, 0.7)
	shake = maxf(shake, 0.9)
	stats["carried_cut"] = int(stats.get("carried_cut", 0)) + 1
func _cut_carried_prop() -> void:
	var p:= _carry_vis.global_position
	_carry_vis.queue_free()
	_carry_vis = null
	gojo.carrying = {}
	if gojo.action == "carry":
		gojo.end_action()
	fx.slash(p, Vector3(1, 0.2, 0), Color(1, 1, 1, 0.95), 4.0, 0.06, 0.2)
	arena.spray(p, Vector3.DOWN, 10, 1.0)
	Sfx.play("slash", 2.0, 0.8)
	stats["carried_cut"] = int(stats.get("carried_cut", 0)) + 1
func _shatter_thrown(t: Dictionary) -> void:
	var p: Vector3 = t["c"] if t.get("bld", false) else (t["node"] as Node3D).global_position
	fx.slash(p, Vector3(1, 0.3, 0.2), Color(1, 1, 1, 0.95), 6.0, 0.08, 0.2)
	arena.spray(p, Vector3.DOWN, 12, 1.4)
	fx.dust(p, Color(0.6, 0.56, 0.5, 0.85))
	(t["node"] as Node).queue_free()
func sukuna_cleave(s: Sukuna) -> void:
	var n:= arena.slice_line(s.position + Vector3(0, 0, 0), s.forward(), 7.5, 2.2)
	stats["buildings"] = int(stats.get("buildings", 0)) + n
	arena.wreck_props_along(s.position, s.position + s.forward() * 7.5, 2.5)
	if domain == "shrine" and not shrine.is_empty():
		shrine["dust"] = minf(100.0, float(shrine.get("dust", 0.0)) + 14.0)
	fx.slash(s.center() + s.forward() * 2.0, s.forward().rotated(Vector3.UP, 1.2), Color(1, 0.85, 0.85, 0.9), 5.0, 0.12, 0.18)
	fx.slash(s.center() + s.forward() * 2.0, s.forward().rotated(Vector3.UP, -1.0), Color(1, 0.45, 0.45, 0.9), 4.2, 0.10, 0.18, 0.6)
	fx.sparks(s.center() + s.forward() * 2.0, Color(1, 0.8, 0.8), 1.0)
	var frac:= 0.25 if gojo.is_gojo() else 0.15
	enemy_melee(s, {"dmg": gojo.max_hp * frac, "raw": true, "range": 3.6, "angle": 110.0, "kind": "cleave", "knock": 10.0, "stun": 0.7,
		"pierce": player_exposed()})
func player_exposed() -> bool:
	return gojo.immobile or gojo.burnout > 0.0 or (domain == "shrine" and in_shrine(gojo.position) and gojo.sd <= 0.0) or not gojo.is_gojo()
func grid_target(_s: Sukuna) -> Vector3:
	if not _carry_bld.is_empty():
		return _carry_bld["c"]
	return gojo.position + Vector3(0, 1.0, 0)
func grid_tell(s: Sukuna, at: Vector3) -> void:
	hud.subtitle("宿傩：（网格之「解」）", 0.8, Color(1, 0.6, 0.6))
	fx.ring(Vector3(at.x, 0.2, at.z), Color(1, 0.3, 0.3, 0.7), 1.0, GRID_HALF * 1.4, 0.4, Vector3.UP)
	fx.flash(s.rig.hand_r.global_position, Color(1, 0.5, 0.5, 0.8), 0.4, 0.35)
	fx.flash(s.rig.hand_l.global_position, Color(1, 0.5, 0.5, 0.8), 0.4, 0.35)
const GRID_HALF:= 8.0
const GRID_H:= 26.0
func grid_slash(s: Sukuna, at: Vector3) -> void:
	var b:= Basis(Vector3.UP, s.yaw)
	var ex:= b * Vector3.RIGHT
	var ez:= b * Vector3.BACK
	var base:= Vector3(at.x, 0.0, at.z)
	for i in 6:
		var o:= - GRID_HALF + GRID_HALF * 2.0 * float(i) / 5.0
		for hh in [2.0, 8.0, 15.0, 22.0]:
			fx.slash(base + ez * o + Vector3(0, hh, 0), ex, Color(1, 0.95, 0.95, 0.9), GRID_HALF * 2.2, 0.05, 0.35)
			fx.slash(base + ex * o + Vector3(0, hh, 0), ez, Color(1, 0.95, 0.95, 0.9), GRID_HALF * 2.2, 0.05, 0.35)
		fx.slash(base + ex * o + Vector3(0, GRID_H * 0.5, 0), Vector3.UP, Color(1, 0.9, 0.9, 0.8), GRID_H, 0.05, 0.35)
	var n:= 0
	for bi in arena.buildings_along(base + Vector3(0, 1, 0), base + Vector3(0, GRID_H, 0), GRID_HALF):
		arena.dice(bi)
		n += 1
	arena.wreck_props_along(base - ex * GRID_HALF, base + ex * GRID_HALF, GRID_HALF)
	for s2 in arena._slots_near(base, GRID_HALF + 20.0):
		var c2: Vector3 = arena._b_c[s2]
		if arena._b_t[s2] >= 0.0 and Vector2(c2.x - base.x, c2.z - base.z).length() < GRID_HALF + 4.0:
			arena.dice(s2)
	stats["buildings"] = int(stats.get("buildings", 0)) + n
	stats["grid"] = int(stats.get("grid", 0)) + 1
	_dismantle_cuts(base + Vector3(0, GRID_H, 0), base, GRID_HALF, 1)
	Sfx.play("world_slash", 0.0, 1.3)
	shake = maxf(shake, 0.9)
	var rel:= gojo.position - base
	if gojo.alive and absf(rel.dot(ex)) < GRID_HALF + gojo.radius and absf(rel.dot(ez)) < GRID_HALF + gojo.radius and gojo.position.y < GRID_H:
		_hit_player(s, {"dmg": 180.0, "kind": "dismantle", "knock": 4.0, "stun": 0.3}, (gojo.position - s.position).normalized())
func _arm_under_aim(g: Gojo, e: Fighter) -> String:
	if e != sukuna:
		return ""
	var o:= g.eye()
	var far:= o + g.aim_dir() * 8.0
	var best:= ""
	var bd:= 0.2
	for side: String in ["l", "r"]:
		var sh: Vector3 = (e.rig.joints["sh_" + side] as Node3D).global_position
		var el: Vector3 = (e.rig.joints["el_" + side] as Node3D).global_position
		var hd: Vector3 = (e.rig.hand_l if side == "l" else e.rig.hand_r).global_position
		for seg in [[sh, el], [el, hd]]:
			var pq: PackedVector3Array = Geometry3D.get_closest_points_between_segments(o, far, seg[0], seg[1])
			var d:= pq[0].distance_to(pq[1])
			if d < bd:
				bd = d
				best = side
	if best == "":
		return ""
	var spine: Vector3 = (e.rig.joints["spine"] as Node3D).global_position
	var head: Vector3 = (e.rig.joints["head"] as Node3D).global_position
	var pt: PackedVector3Array = Geometry3D.get_closest_points_between_segments(o, far, spine, head)
	return best if bd < pt[0].distance_to(pt[1]) - 0.04 else ""
func _arm_near(e: Fighter, p: Vector3, reach: float) -> String:
	if e != sukuna:
		return ""
	var best:= ""
	var bd:= reach
	for side: String in ["l", "r"]:
		var el: Vector3 = (e.rig.joints["el_" + side] as Node3D).global_position
		var hd: Vector3 = (e.rig.hand_l if side == "l" else e.rig.hand_r).global_position
		var d:= p.distance_to(Geometry3D.get_closest_point_to_segment(p, el, hd))
		if d < bd:
			bd = d
			best = side
	return best
func _wound_sukuna_arm(side: String, amount: float, at: Vector3) -> void:
	if training:
		return
	var was: float = sukuna.arm_hp[side]
	sukuna.arm_hp[side] = maxf(0.0, was - amount)
	fx.flash(at, Color(1, 0.6, 0.2, 0.8), 0.35, 0.15)
	fx.sparks(at, Color(1, 0.55, 0.2), 1.0)
	hud.damage_number(at + Vector3(0, 0.3, 0), amount, Color(1, 0.6, 0.2))
	Sfx.play("block", 0.0, 0.6)
	stats["arm_hits"] = int(stats.get("arm_hits", 0)) + 1
	if was > 0.0 and sukuna.arm_hp[side] <= 0.0:
		var nm:= "左手" if side == "l" else "右手"
		hud.announce("宿傩 %s受创" % nm, Color(1, 0.6, 0.3), 48, 1.4)
		if sukuna.arm_hp["l"] <= 0.0 and sukuna.arm_hp["r"] <= 0.0:
			hud.subtitle("宿傩双手受创：无法结印，领域和结印的「解」都用不了（直到他用反转术式治好）", 3.0, Color(1, 0.75, 0.5))
		else:
			hud.subtitle("宿傩单手受创：领域只能单手强开（输出下降），结印的「解」用不了", 3.0, Color(1, 0.75, 0.5))
func _wound_gojo_arm(side: String, amount: float) -> void:
	var was: float = gojo.arm_hp[side]
	gojo.arm_hp[side] = maxf(0.0, was - amount)
	vm.wound(side, 1.0 - gojo.arm_hp[side] / Gojo.ARM_MAX)
	stats["arms_hit"] = int(stats.get("arms_hit", 0)) + 1
	if was > 0.0 and gojo.arm_hp[side] <= 0.0:
		hud.announce("%s受损" % ("左手" if side == "l" else "右手"), Color(1, 0.4, 0.4), 46, 1.2)
		if not gojo.hands_ok():
			hud.subtitle("双手受损：无法结印，领域展开用不了 —— 用「反转」治好双手", 3.0, Color(1, 0.6, 0.5))
var shrine:= {}
var _shrine_ring:= {}
var _sd_ring:= {}
const SHRINE_RING_COL:= Color(1, 0.15, 0.15, 0.55)
const SD_RING_COL:= Color(0.8, 0.9, 1.0, 0.7)
func _fx_mine(it: Dictionary, col: Color) -> bool:
	return not it.is_empty() and it.get("active", false) and it.get("anim", "") == "keep" and it.get("col", Color.BLACK) == col
func in_shrine(p: Vector3) -> bool:
	if shrine.is_empty():
		return false
	var c: Vector3 = shrine["c"]
	return Vector2(p.x - c.x, p.z - c.z).length() <= float(shrine["R"])
func _start_shrine(s: Sukuna, power: float) -> void:
	domain = "shrine"
	domain_t = 0.0
	var d0:= Vector2(gojo.position.x - s.position.x, gojo.position.z - s.position.z).length()
	var rmax:= 200.0 if power >= 1.0 else 100.0
	shrine = {"c": s.position, "R": clampf(d0 + 15.0, 30.0, rmax), "rmax": rmax, "power": power, "out": false, "dust": 0.0, "sealed": false, "step": 0}
	arena.set_mode("shrine", s.position, s.flat_dir_to(gojo.position))
	if not _fx_mine(_shrine_ring, SHRINE_RING_COL):
		_shrine_ring = fx.spawn(fx.mesh_ring, Transform3D(Basis(), s.position + Vector3(0, 0.3, 0)), SHRINE_RING_COL, 99.0, "keep", Vector3.ONE, Vector3.ONE)
	stats["shrine"] = int(stats.get("shrine", 0)) + 1
func _tick_shrine(dt: float) -> void:
	if shrine.is_empty():
		return
	var c: Vector3 = shrine["c"]
	var d:= Vector2(gojo.position.x - c.x, gojo.position.z - c.z).length()
	var R: float = shrine["R"]
	var sealed: bool = bool(shrine.get("sealed", false))
	if domain == "clash":
		R = move_toward(R, minf(maxf(22.0, d + 8.0), float(shrine["rmax"])), 25.0 * dt)
	elif not sealed:
		if d > R * 0.82:
			R = minf(float(shrine["rmax"]), R + 42.0 * dt)
		elif d < R * 0.5:
			R = maxf(30.0, R - 6.0 * dt)
	shrine["R"] = R
	if not _fx_mine(_shrine_ring, SHRINE_RING_COL):
		_shrine_ring = fx.spawn(fx.mesh_ring, Transform3D(Basis(), c + Vector3(0, 0.3, 0)), SHRINE_RING_COL, 99.0, "keep", Vector3.ONE, Vector3.ONE)
	_shrine_ring["t"] = 0.0
	var rm: MeshInstance3D = _shrine_ring["mi"]
	rm.global_position = c + Vector3(0, 0.3, 0)
	rm.scale = Vector3(R, 1.0, R)
	(_shrine_ring["mat"] as StandardMaterial3D).albedo_color = Color(1.0, 0.62, 0.18, 0.86) if sealed else SHRINE_RING_COL
	if sealed and fmod(domain_t, 0.11) < dt:
		fx.shrine_dust(c, R, maxf(0.35, float(shrine.get("dust", 0.0)) / 100.0), domain_t, true)
	var inside:= d <= R
	if not inside and not shrine["out"]:
		shrine["out"] = true
		hud.announce("逃出了伏魔御厨子", Color(0.8, 0.9, 1.0), 48, 1.2)
		stats["shrine_escaped"] = int(stats.get("shrine_escaped", 0)) + 1
	elif inside and shrine["out"]:
		shrine["out"] = false
		hud.prompt("又被领域罩住了：继续瞬移拉开距离！", 1.2)
func on_simple_domain(on: bool) -> void:
	if on:
		hud.announce("新阴流 · 简易领域", Color(0.85, 0.92, 1.0), 48, 1.0)
		Sfx.play("block", 2.0, 0.7)
		_sd_ring = fx.spawn(fx.mesh_ring, Transform3D(Basis(), gojo.position + Vector3(0, 0.08, 0)), SD_RING_COL, 99.0, "keep", Vector3(2.21, 1, 2.21), Vector3(2.21, 1, 2.21))
		stats["sdomain"] = int(stats.get("sdomain", 0)) + 1
	else:
		if _fx_mine(_sd_ring, SD_RING_COL):
			_sd_ring["life"] = 0.0
		_sd_ring = {}
func _tick_simple_domain(dt: float) -> void:
	if gojo.sd <= 0.0:
		if not _sd_ring.is_empty():
			on_simple_domain(false)
		return
	if not _fx_mine(_sd_ring, SD_RING_COL):
		_sd_ring = fx.spawn(fx.mesh_ring, Transform3D(Basis(), gojo.position + Vector3(0, 0.08, 0)), SD_RING_COL, 99.0, "keep", Vector3(2.21, 1, 2.21), Vector3(2.21, 1, 2.21))
	_sd_ring["t"] = 0.0
	(_sd_ring["mi"] as MeshInstance3D).global_position = gojo.position + Vector3(0, 0.08, 0)
	if domain == "shrine" and in_shrine(gojo.position):
		sd_wear(9.0 * float(shrine.get("power", 1.0)) * dt)
func sd_wear(amount: float) -> void:
	if gojo.sd <= 0.0:
		return
	gojo.sd = maxf(0.0, gojo.sd - amount)
	if gojo.sd <= 0.0:
		gojo.cd["sdomain"] = Gojo.COOLDOWN["sdomain"]
		hud.announce("简易领域 被侵蚀殆尽", Color(1, 0.6, 0.6), 44, 1.2)
		on_simple_domain(false)
func _start_clash() -> void:
	domain = "clash"
	clash = {"v": 1.0 + 0.15 * _domain_chant, "t": 0.0, "small": false}
	_domain_chant = 0
	gojo.dom = 0.0
	sukuna.dom = 0.0
	counter_window = false
	if shrine.is_empty():
		_start_shrine(sukuna, sukuna_domain_power())
		domain = "clash"
	hud.announce("领域对决", Color(1, 1, 1), 66, 1.2)
	hud.clash_show(true)
	Sfx.play("domain", 4.0, 1.2)
	shake = 0.6
	stats["clash"] = int(stats.get("clash", 0)) + 1
func _clash(dt: float, inp: Dictionary) -> void:
	clash["t"] += dt
	var held: bool = inp.get("domain_held", false)
	var small: bool = held and inp.get("atk_held", false)
	clash["small"] = small
	var R: float = shrine.get("R", 40.0)
	var rate:= 2.0
	if held:
		rate = minf((1.0 / 3.0) * sqrt(40.0 / maxf(R, 10.0)), 1.0 / 1.5)
		if small:
			rate *= 0.35
	clash["v"] = float(clash["v"]) - rate * dt
	if fmod(float(clash["t"]), 0.12) < dt:
		arena.set_mode(roster.domain_mode() if not small and fmod(float(clash["t"]), 0.24) < 0.12 else "shrine", shrine["c"], sukuna.flat_dir_to(gojo.position), false)
		var mid:= (gojo.center() + sukuna.center()) * 0.5
		fx.bolt(mid, mid + Vector3(rng.randf_range(-3, 3), rng.randf_range(-1, 3), rng.randf_range(-3, 3)), Color(1, 1, 1, 0.9), 0.15)
		if small:
			fx.flash(gojo.eye() + gojo.aim_dir() * 0.9 + Vector3(0, -0.2, 0), Color(0.75, 0.85, 1.0, 0.9), 0.13, 0.13)
	shake = maxf(shake, 0.12)
	if float(clash["v"]) <= 0.0:
		hud.clash_show(false)
		domain = "shrine"
		arena.set_mode("shrine", shrine["c"], sukuna.flat_dir_to(gojo.position))
		gojo.start_burnout()
		hud.announce("%s 被击溃 · 术式熔断" % roster.domain_name(), Color(1, 0.4, 0.3), 54, 1.6)
		hud.prompt("按「简易」挡必中，或瞬移逃出红圈" if gojo.K["sd"] else "冲刺逃出红圈！", 2.4)
		stats["clash_lost"] = int(stats.get("clash_lost", 0)) + 1
func sukuna_domain_power() -> float:
	if training:
		return 0.0
	if sukuna.brain>0 or sukuna.ce<=0 or sukuna.pact.get("cost","")=="domain":
		return 0.0
	var ok_l: bool = sukuna.arm_hp["l"] > 0.0
	var ok_r: bool = sukuna.arm_hp["r"] > 0.0
	if ok_l and ok_r:
		return 1.0
	return 0.6 if ok_l or ok_r else 0.0
func sukuna_sees_gojo() -> bool:
	if not sukuna.alive or domain == "void" or sukuna.stunned > 1.0:
		return false
	var to:= gojo.position - sukuna.position
	if Vector2(to.x, to.z).length() > 40.0:
		return false
	if rad_to_deg(sukuna.forward().angle_to(Vector3(to.x, 0, to.z).normalized())) > 60.0:
		return false
	return arena.buildings_along(sukuna.center() + Vector3(0, 0.5, 0), gojo.eye(), 0.2).is_empty()
func on_sukuna_repair(s: Sukuna) -> void:
	hud.announce("宿傩 · 术式恢复", Color(1, 0.4, 0.4), 52, 1.4)
	hud.subtitle("宿傩用反转术式修复熔断，领域槽满后可再次展开伏魔御厨子", 3.2, Color(1, 0.6, 0.6))
	fx.flash(s.rig.head_tip.global_position, Color(1, 0.3, 0.3, 0.8), 0.6, 0.3)
	stats["sukuna_repair"] = int(stats.get("sukuna_repair", 0)) + 1
static func throw_mult(inf: Dictionary) -> float:
	var vol:= 6.6
	match str(inf.get("type", "")):
		"car":
			vol = 6.6
		"rub":
			vol = 0.77 * pow(float(inf.get("size", 1.0)), 3.0)
		"building":
			var sc: Vector3 = (inf["xf"] as Transform3D).basis.get_scale()
			vol = sc.x * sc.y * sc.z
	return clampf(pow(vol / 6.6, 1.0 / 3.0), 0.4, 8.0)
func _aim(g: Gojo) -> Vector3:
	var d:= g.aim_dir()
	if g.aim_target and g.aim_target.alive:
		var to:= (g.aim_target.center() - g.eye()).normalized()
		if d.angle_to(to) < 0.12:
			d = to
	return d
func _aim_point(g: Gojo, max_d: float, min_y:= 1.0) -> Vector3:
	var d:= _aim(g)
	var dist:= max_d
	if g.aim_target and g.aim_target.alive:
		dist = minf(max_d, maxf(2.0, g.eye().distance_to(g.aim_target.center()) - 1.2))
	if d.y < -0.05 and g.eye().y > min_y:
		dist = minf(dist, (g.eye().y - min_y) / - d.y)
	dist = maxf(dist, 0.5)
	var p:= g.eye() + d * dist
	p.y = maxf(p.y, min_y)
	return p
func _hand(g: Gojo, side: float) -> Vector3:
	var right:= Vector3(- cos(g.look_yaw), 0, sin(g.look_yaw))
	return g.eye() + right * 0.22 * side - Vector3(0, 0.2, 0) + g.aim_dir() * 0.55
func _aim_red(g: Gojo, from: Vector3) -> Vector3:
	var d:= _aim(g)
	var best:= 0.12
	for z in zones:
		if (z["kind"] == "blue" or (z["kind"] == "blue_max" and not z["held"])) and not z.get("cancel", false):
			var to:= ((z["pos"] as Vector3) - from).normalized()
			var ang:= g.aim_dir().angle_to(to)
			if ang < best:
				best = ang
				d = to
	return d
func spawn_red(g: Gojo) -> void:
	var lv:= _use_chant("red")
	var from:= _hand(g, 1.0)
	var dir:= _aim_red(g, from)
	var vis:= fx.spawn(fx.mesh_sphere, Transform3D(Basis(), from), Color(1, 0.18, 0.12, 0.95), 1.2, "keep", Vector3.ONE * 0.45, Vector3.ONE)
	_proj("red", from, dir * 30.0, 0.55, 120.0, 1.1, 0, vis, {"k": 0.25 * lv, "pow": chant_pow(lv)})
	fx.flash(from, Color(1, 0.3, 0.2, 0.9), 0.4, 0.15)
	Sfx.play("red", 2.0)
	if g.aim_target == sukuna:
		sukuna.notify_threat("red")
func spawn_purple(g: Gojo, intro:= false, big:= false) -> void:
	var from:= g.eye() + g.aim_dir() * 1.4 - Vector3(0, 0.25, 0)
	var dir:= _aim(g)
	if intro:
		dir = (sukuna.center() - g.eye()).normalized()
		from = g.eye() + dir * 2.5
	else:
		dir.y = clampf(dir.y, -0.35, 0.35)
		dir = dir.normalized()
	var lv:= 0 if intro else _use_chant("purple")
	var s:= 2.0 * (1.5 if big else 1.0) * (1.0 + 0.2 * lv)
	if intro:
		s = 2.0 * 1.5 * 1.4
	var vis:= fx.spawn(fx.mesh_sphere, Transform3D(Basis(), from), Color(0.7, 0.4, 1.0, 0.6), 3.5, "keep", Vector3.ONE * 1.1 * s, Vector3.ONE)
	var halo:= fx.spawn(fx.mesh_ring, Transform3D(Basis(), from), Color(0.55, 0.25, 1.0, 0.7), 3.5, "keep", Vector3.ONE * 2.4 * s, Vector3.ONE)
	var title:= "120%「茈」" if big else "虚式「茈」"
	if lv == 2 or intro:
		title = "200%「茈」" if big or intro else "完全咏唱 · 虚式「茈」"
	var dmg:= sukuna.max_hp * 0.08 if intro else (720.0 if big else 600.0)
	var life:= (from.distance_to(sukuna.center()) / 90.0 + 0.4) if intro else 3.2
	_proj("purple", from, dir * (90.0 if intro else 26.0), 1.7 * s, dmg, life, 0, vis, {"halo": halo, "move": title, "intro": intro, "s": s, "pow": chant_pow(lv), "vis_r": 1.1 * s})
	_purple_vis_clamp(vis, halo, from, 1.1 * s, 2.4 * s)
	_clear_purple_charge()
	fx.flash(from + dir * 1.5, Color(0.8, 0.5, 1.0, 1.0), 1.6 * s, 0.3)
	hud.screen_flash(Color(0.7, 0.5, 1.0, 0.45 if big else 0.35), 0.3)
	Sfx.play("purple", 6.0 if big else 4.0)
	shake = maxf(shake, 1.2 if big else 0.8)
	Settings.buzz(70 if big else 45)
	if not intro:
		stats["purple"] += 1
		if big:
			stats["purple120"] += 1
		hud.announce(title, PURPLE.lightened(0.3), 72 if big or lv == 2 else 64, 1.3)
		if g.aim_target == sukuna:
			sukuna.notify_threat("purple")
func _fusing_blue(a: Vector3, b: Vector3, red_r: float) -> Dictionary:
	for z in zones:
		if z.get("cancel", false) or z.get("fused", false) or float(z["t"]) >= float(z["life"]):
			continue
		var reach:= 0.0
		if z["kind"] == "blue":
			reach = 1.4 * float(z.get("boost", 1.0))
		elif z["kind"] == "blue_max" and not z["held"]:
			reach = float(z["r"])
		else:
			continue
		var p: Vector3 = z["pos"]
		if p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b)) <= reach + red_r + 0.8:
			return z
	return {}
func _fuse_unlimited(z: Dictionary, p: Dictionary) -> void:
	z["fused"] = true
	z["cancel"] = true
	z["life"] = 0.0
	var dir:= (p["vel"] as Vector3).normalized()
	if dir.y < -0.5:
		dir.y = -0.5
		dir = dir.normalized()
	var big:= 1.0 + 0.25 * (float(z.get("k", 0.0)) + float(p.get("k", 0.0)))
	var pw:= maxf(float(z.get("pow", 1.0)), float(p.get("pow", 1.0)))
	spawn_purple_unlimited_at(z["pos"], dir, big, pw)
func spawn_purple_unlimited_at(from: Vector3, dir: Vector3, big:= 1.0, pw:= 1.0) -> void:
	var lv:= _use_chant("purple")
	var r:= 13.0 * (1.0 + 0.15 * lv) * big
	var origin:= from
	fx.hollow_sky(origin,dir,r,0.0,true)
	var o:= from - gojo.eye()
	var keep:= r + 2.5
	if o.length() < keep:
		var b:= o.dot(dir)
		from += dir * (- b + sqrt(maxf(0.0, b * b - (o.length_squared() - keep * keep))))
	var pre_hit: Array = []
	if from.distance_to(origin) > 0.1:
		for e in enemies:
			if e.alive and e.is_vulnerable() and _swept_hit(origin, from, e, r):
				pre_hit.append(e)
	var vis:= fx.spawn(fx.mesh_sphere, Transform3D(Basis(), from), Color("6325be75"), 8.0, "keep", Vector3.ONE * r * 0.92, Vector3.ONE)
	var halo:= fx.spawn(fx.eclipse, Transform3D(Basis(Quaternion(Vector3.UP,dir.normalized())), from), Color("c695ffdf"), 8.0, "keep", Vector3.ONE * r * 1.6, Vector3.ONE)
	var core:= fx.spawn(fx.mesh_sphere, Transform3D(Basis(), from), Color("230841eb"), 8.0, "keep", Vector3.ONE * r * 0.45, Vector3.ONE,false,true)
	var title:= "无限制「茈」" if lv < 2 else "完全咏唱 · 无限制「茈」"
	var pu:= _proj("purple", from, dir * 20.0, r, 2400.0, 7.0, 0, vis, {"halo": halo, "shell": core, "intro": false, "s": r / 1.7, "pow": chant_pow(lv) * pw, "unl": true, "move": title, "vis_r": r * 0.92})
	_purple_vis_clamp(vis, halo, from, r * 0.92, r * 1.6, core, r * 0.45)
	for e: Fighter in pre_hit:
		fx.hollow_sky(e.center(),dir,r*0.68,0.0,true)
		(pu["hit"] as Array).append(e)
		_deal(e, 2400.0 * chant_pow(lv) * pw, "purple", dir * 18.0 + Vector3(0, 8, 0), 1.5, Vector3.INF, -1.0, title)
		fx.burst(e.center(), Color(0.7, 0.4, 1.0, 0.5), 0.4, 2.5, 0.4)
	fx.flash(origin, Color(0.85, 0.6, 1.0, 1.0), 3.0, 0.4)
	fx.ring(origin, Color(0.5, 0.75, 1.0, 0.9), 1.0, r * 1.6, 0.5, cam.global_position - origin)
	fx.ring(origin, Color(1.0, 0.35, 0.3, 0.9), 1.0, r * 1.3, 0.45, Vector3.UP)
	fx.flash(from, Color(0.85, 0.6, 1.0, 1.0), r * 0.9, 0.5)
	hud.screen_flash(Color(0.65, 0.38, 1.0, 0.31), 0.3)
	hud.announce(("苍 × 赫 · " if lv < 2 else "") + title, PURPLE.lightened(0.4), 58, 2.0)
	Sfx.play("purple", 10.0, 0.6)
	Sfx.play("red_boom", 6.0, 0.5)
	shake = maxf(shake, 2.0)
	Settings.buzz(160)
	stats["purple"] += 1
	stats["purple_unl"] = int(stats.get("purple_unl", 0)) + 1
	gojo.last_skill = title
	gojo.last_skill_at = stats.time
	sukuna.notify_threat("purple")
func _purple_vis_clamp(vis: Dictionary, halo: Dictionary, pos: Vector3, vis_r: float, halo_r: float, core:= {}, core_r:= 0.0) -> void:
	var room:= maxf(0.05, minf(cam.global_position.distance_to(pos), gojo.eye().distance_to(pos)) - 0.8)
	(vis["mi"] as MeshInstance3D).scale = Vector3.ONE * minf(vis_r, room)
	(halo["mi"] as MeshInstance3D).scale = Vector3.ONE * minf(halo_r, room + 0.6)
	if not core.is_empty():
		(core["mi"] as MeshInstance3D).scale = Vector3.ONE * minf(core_r, room * 0.9)
func on_purple120_ready() -> void:
	hud.prompt("120%！松手发射", 1.0)
	Sfx.play("perfect", 2.0, 0.7)
func purple_charge_fx(g: Gojo, t: float) -> void:
	var k:= clampf(t / (Gojo.PURPLE_CHARGE * 0.9), 0.0, 1.0)
	var front:= g.eye() + g.aim_dir() * 1.1 - Vector3(0, 0.3, 0)
	var lp:= vm.glow_l.global_position.lerp(front, k * k)
	var rp:= vm.glow_r.global_position.lerp(front, k * k)
	if _purple_fx.is_empty():
		_purple_fx["b"] = fx.spawn(fx.mesh_sphere, Transform3D(Basis(), lp), Color(0.3, 0.6, 1.0, 0.95), 1.6, "keep", Vector3.ONE * 0.08, Vector3.ONE)
		_purple_fx["r"] = fx.spawn(fx.mesh_sphere, Transform3D(Basis(), rp), Color(1.0, 0.2, 0.15, 0.95), 1.6, "keep", Vector3.ONE * 0.08, Vector3.ONE)
	_purple_fx["b"]["t"] = 0.0
	_purple_fx["r"]["t"] = 0.0
	(_purple_fx["b"]["mi"] as MeshInstance3D).global_position = lp
	(_purple_fx["r"]["mi"] as MeshInstance3D).global_position = rp
	var over:= clampf((t - Gojo.PURPLE_CHARGE) / (Gojo.PURPLE_FULL - Gojo.PURPLE_CHARGE), 0.0, 1.0)
	var s:= 0.05 + 0.05 * k + 0.07 * over + 0.01 * sin(t * 40.0)
	(_purple_fx["b"]["mi"] as MeshInstance3D).scale = Vector3.ONE * s
	(_purple_fx["r"]["mi"] as MeshInstance3D).scale = Vector3.ONE * s
	if fmod(t, 0.1) < 0.02:
		if k<0.9:
			fx.vortex(lp,"blue",s,t,g.aim_dir())
			fx.vortex(rp,"red",s,t,g.aim_dir())
		else:
			fx.vortex(front,"purple",s*1.3,t,g.aim_dir())
		fx.ring(front, Color(0.7, 0.4, 1.0, 0.6), 0.45 - 0.3 * k + over * 0.3, 0.1, 0.2, g.aim_dir())
	shake = maxf(shake, 0.12 * k + 0.25 * over)
func _clear_purple_charge() -> void:
	for k in _purple_fx:
		_purple_fx[k]["life"] = 0.0
	_purple_fx = {}
func spawn_fuga(s: Sukuna, point: Vector3) -> void:
	var in_dom: bool = domain == "shrine" and not shrine.is_empty()
	var from:= s.rig.hand_l.global_position
	var dir:= (point + Vector3(0, 0.5, 0) - from).normalized()
	var b:= Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.96 else Vector3.RIGHT)
	var sc:= Vector3(1.36, 1.36, 1.96) if in_dom else Vector3(1.18, 1.18, 1.68)
	var vis:= fx.spawn(fx.mesh_arrow, Transform3D(b, from), Color(1.0, 0.72, 0.20, 1.0), 2.2, "keep", sc, Vector3.ONE)
	fx.ring(from, Color(1.0, 0.82, 0.36, 0.92), 0.35, 4.2 if in_dom else 3.2, 0.24, dir)
	fx.impact_star(from + dir * 0.45, Color(1.0, 0.95, 0.72, 0.95), 1.85 if in_dom else 1.45, 0.18)
	var spd:= 48.0 if in_dom else 32.0
	var dist:= from.distance_to(point)
	_proj("fuga", from, dir * spd, 0.6, 210.0, dist / spd + 0.05, 1, vis, {"basis": b, "target": point, "dom_fuga": in_dom})
	Sfx.play("whoosh", 2.0 if in_dom else 0.0, 0.7)
func spawn_blue(g: Gojo) -> void:
	var prev_group:String=fx.channel
	fx.channel="blue"
	spawn_blue_run(g)
	fx.channel=prev_group

func spawn_blue_run(g: Gojo) -> void:
	if not _fuse_tip:
		_fuse_tip = true
		hud.prompt("苍还没消散时朝它发射「赫」= 无限制「茈」", 2.4)
	var lv:= _use_chant("blue")
	var p:= _aim_point(g, 7.0, 1.2)
	if g.aim_target and g.aim_target.alive and g.dist_to(g.aim_target) < 16.0:
		p = g.aim_target.position - g.flat_dir_to(g.aim_target.position) * 1.7
		p.y = 1.6
	var core:= fx.spawn(fx.mesh_sphere, Transform3D(Basis(), p), Color(0.35, 0.65, 1.0, 0.9), 1.8, "keep", Vector3.ONE * 0.35, Vector3.ONE)
	var halo:= fx.spawn(fx.mesh_ring, Transform3D(Basis(), p), Color(0.3, 0.55, 1.0, 0.6), 1.8, "keep", Vector3.ONE * 1.3, Vector3.ONE)
	zones.append({"kind": "blue", "pos": p, "t": 0.0, "life": 3.2, "tick": 0.0, "core": core, "halo": halo, "pow": chant_pow(lv)})
	Sfx.play("blue", 2.0)
func max_begin(g: Gojo, key: String) -> void:
	var prev_group:String=fx.channel
	fx.channel="blue" if key=="blue" else "slot_red"
	max_begin_run(g,key)
	fx.channel=prev_group

func max_begin_run(g: Gojo, key: String) -> void:
	var lv:= _use_chant(key)
	var p:= _aim_point(g, 8.0, 1.3) if key == "blue" else g.eye() + _aim(g) * 2.5
	var col:= Color(0.35, 0.65, 1.0, 0.85) if key == "blue" else Color(1, 0.2, 0.12, 0.95)
	var core:= fx.spawn(fx.mesh_sphere, Transform3D(Basis(), p), col, 9.0, "keep", Vector3.ONE * 0.4, Vector3.ONE)
	var halo:= fx.spawn(fx.mesh_ring, Transform3D(Basis(), p), Color(col.r, col.g, col.b, 0.6), 9.0, "keep", Vector3.ONE * 1.2, Vector3.ONE)
	var shell:= fx.spawn(fx.mesh_sphere, Transform3D(Basis(), p), Color(col.r * 0.5, col.g * 0.5, col.b, 0.14), 9.0, "keep", Vector3.ONE, Vector3.ONE)
	zones.append({"pledged":g.bound_spell(key),"kind": key + "_max", "pos": p, "t": 0.0, "life": 99.0, "tick": 0.0, "core": core, "halo": halo, "shell": shell, "held": true, "r": 0.4, "k": 0.0, "grow": 1.0 + 0.2 * lv, "pow": chant_pow(lv)})
	stats["max_" + key] += 1
	if key == "blue":
		hud.announce("术式顺转「苍」· 最大输出", BLUE.lightened(0.35), 50, 1.4)
		Sfx.play("blue", 6.0, 0.8)
	else:
		hud.announce("术式反转「赫」· 最大输出", RED.lightened(0.3), 50, 1.4)
		Sfx.play("red", 6.0, 0.8)
	Settings.buzz(30)
func max_cancel(_g: Gojo) -> void:
	for z in zones:
		if z["kind"] in ["blue_max", "red_max"] and z["held"]:
			z["held"] = false
			z["cancel"] = true
			z["life"] = 0.0
			var col:= Color(0.5, 0.75, 1.0, 0.6) if z["kind"] == "blue_max" else Color(1, 0.4, 0.3, 0.6)
			fx.burst(z["pos"], col, float(z.get("r", 0.5)), 0.1, 0.3)
			fx.sparks(z["pos"], col, 0.8)
func max_release(g: Gojo) -> void:
	for z in zones:
		if z["kind"] in ["blue_max", "red_max"] and z["held"]:
			z["held"] = false
			if z["kind"] == "blue_max":
				z.life = INF
				z.sustain = true
				hud.prompt("苍维持 · 轻点解除，长按牵引，拖动控制",2.0)
			else:
				var k: float = float(z["k"]) * float(z.get("grow", 1.0))
				var from: Vector3 = z["pos"]
				var dir:= _aim_red(gojo, from)
				_proj("red", from, dir * (32.0 + 12.0 * k), 0.6 + 0.9 * k, 120.0, 2.2 * float(z.get("dur", 1.0)), 0, z["core"], {"move": "最大输出「赫」", "k": k, "halo": z["halo"], "shell": z["shell"], "pow": float(z.get("pow", 1.0)),
					"chant_boost": float(z.get("chant_boost", 1.0)), "chant_lv": int(z.get("chant_lv", 0))})
				z["transfer"] = true
				z["life"] = 0.0
				Sfx.play("red", 8.0, 0.7)
				shake = maxf(shake, 0.4 + 0.6 * k)
				if gojo.aim_target == sukuna:
					sukuna.notify_threat("red")
func _projectiles(dt: float) -> void:
	var keep: Array[Dictionary] = []
	for p in projectiles:
		fx.channel="slot_"+str(p.kind) if p.kind in ["red","purple"] else "other"
		p["t"] += dt
		p["prev"] = p["pos"]
		p["pos"] += p["vel"] * dt
		var pos: Vector3 = p["pos"]
		var prev: Vector3 = p["prev"]
		if p.get("unl",false):
			if fmod(p.t,0.074/deco)<dt:
				fx.hollow_sky(pos,p.vel,minf(p.r,cam.global_position.distance_to(pos)*0.78),p.t)
		elif p.kind in ["fuga","purple","red"] and fmod(p.t,0.054/deco)<dt:
			fx.vortex(pos,p.kind,clampf(p.r,0.58,3.0),p.t,p.vel)
		var vis: Dictionary = p["vis"]
		var mi: MeshInstance3D = vis["mi"]
		vis["t"] = 0.0
		mi.global_position = pos
		var done:= false
		match p["kind"]:
			"dismantle":
				_dismantle_cuts(prev, pos, float(p["r"]), int(p.get("ver", 1)))
				if gojo.alive and _swept_hit(prev, pos, gojo, p["r"]):
					_hit_player(sukuna, {"dmg": p["dmg"], "kind": "dismantle", "knock": 3.0, "stun": 0.3}, (p["vel"] as Vector3).normalized() * Vector3(1, 0, 1))
					done = true
			"red":
				var rk2: float = p.get("k", 0.0)
				if int(p.get("team", 0)) == 0:
					var fz:= _fusing_blue(prev, pos, float(p["r"]))
					if not fz.is_empty():
						_fuse_unlimited(fz, p)
						done = true
				for e in enemies:
					if done:
						break
					if e.alive and e.is_vulnerable() and _swept_hit(prev, pos, e, p["r"]):
						_red_explode(pos, e, rk2, float(p.get("pow", 1.0)), str(p.get("move", "赫")))
						done = true
						break
				if not done and pos.y < 0.2:
					_red_explode(pos, null, rk2, float(p.get("pow", 1.0)), str(p.get("move", "赫")))
					done = true
				if not done:
					var bi:= arena.building_at(pos, float(p["r"]))
					if bi >= 0 and not (bi in (p.get("holes", []) as Array)):
						if not p.has("holes"):
							p["holes"] = []
						(p["holes"] as Array).append(bi)
						var dir:= (p["vel"] as Vector3).normalized()
						arena.punch_through(bi, pos, dir, (650.0 + 3200.0 * rk2) * float(p.get("pow", 1.0)))
						fx.burst(pos, Color(1, 0.35, 0.2, 0.8), 0.3, 2.2 + 3.0 * rk2, 0.3)
						fx.sparks(pos, Color(1, 0.4, 0.25), 1.2 + rk2)
						Sfx.play("heavy", 2.0, 0.8)
						shake = maxf(shake, 0.35 + 0.4 * rk2)
				if p.has("halo"):
					(p["halo"] as Dictionary)["t"] = 0.0
					var hmi: MeshInstance3D = p["halo"]["mi"]
					hmi.global_position = pos
					hmi.rotation = Vector3(p["t"] * 9.0, p["t"] * 5.0, 0.0)
				if p.has("shell"):
					(p["shell"] as Dictionary)["t"] = 0.0
					(p["shell"]["mi"] as MeshInstance3D).global_position = pos
				if fmod(p["t"], 0.05 / deco) < dt:
					fx.flash(pos, Color(1, 0.25, 0.15, 0.5), 0.35, 0.15)
			"purple":
				var halo: Dictionary = p["halo"]
				halo["t"] = 0.0
				(halo["mi"] as MeshInstance3D).global_position = pos
				var hmi: MeshInstance3D = halo["mi"]
				var room:= maxf(0.05, minf(cam.global_position.distance_to(pos), gojo.eye().distance_to(pos)) - 0.8)
				hmi.scale = Vector3.ONE * minf((2.4 + 0.2 * sin(p["t"] * 30.0)) * float(p.get("s", 1.0)), room + 0.6)
				if p.has("vis_r"):
					mi.scale = Vector3.ONE * minf(float(p["vis_r"]), room)
				if p.has("shell"):
					(p["shell"] as Dictionary)["t"] = 0.0
					var cmi: MeshInstance3D = p["shell"]["mi"]
					cmi.global_position = pos
					cmi.scale = Vector3.ONE * minf(float(p["r"]) * (0.42 + 0.05 * sin(p["t"] * 22.0)), room * 0.9)
				if p.get("unl",false):
					var a: float = p.t*2.3
					var base:= Basis(Quaternion(Vector3.UP,(p.vel as Vector3).normalized()))
					hmi.global_basis = base*Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,0.17*sin(a))*Basis.from_scale(Vector3.ONE*minf(p.r*1.3,room+0.5))
				else:
					hmi.rotation = Vector3(p["t"] * 6.0, p["t"] * 9.0, 0.5)
				if fmod(p["t"], 0.04 / deco) < dt:
					fx.flash(pos, Color(0.6, 0.3, 1.0, 0.3), 1.4, 0.25)
					fx.dust(Vector3(pos.x, 0.2, pos.z), Color(0.5, 0.45, 0.6, 0.5))
				shake = maxf(shake, 0.25)
				if fmod(p["t"], 0.05) < dt:
					if not (p.get("intro", false) and pos.distance_to(gojo.eye()) < 16.0):
						arena.damage_at(pos, float(p["r"]) * (2.0 if p.get("unl", false) else 1.6), 4000.0 * float(p.get("s", 1.0)) * float(p.get("pow", 1.0)))
				if p.get("unl", false):
					shake = maxf(shake, 0.9)
					if fmod(p["t"], 0.35) < dt:
						fx.spawn(fx.mesh_disc, Transform3D(Basis(), Vector3(pos.x, 0.03, pos.z)), Color(0.2, 0.15, 0.19, 0.6), 18.0, "flash", Vector3(float(p["r"]) * 1.2, 1, float(p["r"]) * 1.2), Vector3(float(p["r"]) * 1.2, 1, float(p["r"]) * 1.2), false, true)
						fx.dust(Vector3(pos.x + randf_range(-6, 6), 0.4, pos.z + randf_range(-6, 6)), Color(0.55, 0.45, 0.65, 0.7))
				for e in enemies:
					if e.alive and not (e in p["hit"]) and _swept_hit(prev, pos, e, p["r"]) and e.is_vulnerable():
						p["hit"].append(e)
						if p.get("unl",false):
							fx.hollow_sky(e.center(),p.vel,p.r,p.t,true)
						var dir:= (p["vel"] as Vector3).normalized()
						_deal(e, float(p["dmg"]) * float(p.get("pow", 1.0)), "purple", dir * 18.0 + Vector3(0, 8, 0), 1.5, Vector3.INF, -1.0, str(p["move"]))
						fx.burst(e.center(), Color(0.7, 0.4, 1.0, 0.5), 0.4, 2.5, 0.4)
						fx.sparks(e.center(), Color(0.8, 0.6, 1.0), 2.0)
						shake = 1.0
						if p.get("intro", false):
							hud.announce("200%「茈」", PURPLE.lightened(0.35), 60, 1.6)
							if state == "intro" and not cut.is_empty():
								cut["sk_hit_t"] = cut["t"]
								cut["impact_at"] = e.center()
								fx.burst(e.center(), Color(0.75, 0.45, 1.0, 0.7), 1.0, 9.0, 0.6)
								fx.ring(Vector3(e.position.x, 0.3, e.position.z), Color(0.8, 0.6, 1.0, 0.7), 1.0, 16.0, 0.7)
								for k in 5:
									fx.dust(e.position + Vector3(randf_range(-5, 5), 0.4, randf_range(-5, 5)), Color(0.6, 0.55, 0.62, 0.85))
								arena.spray(e.center(), Vector3.UP, 14, 1.4)
								Sfx.play("red_boom", 6.0, 0.6)
								shake = maxf(shake, 1.4)
			"fuga":
				var b: Basis = p["basis"]
				mi.global_transform = Transform3D(b * Basis(Vector3.FORWARD, float(p["t"]) * 14.0), pos)
				mi.scale = Vector3(1.18, 1.18, 1.68)
				if fmod(p["t"], 0.03) < dt:
					fx.flash(pos, Color(1, 0.52, 0.12, 0.68), 0.56, 0.18)
				if gojo.alive and _swept_hit(prev, pos, gojo, 0.6):
					done = true
		if p["t"] >= p["life"] and not done:
			done = true
			match p["kind"]:
				"red":
					_red_explode(pos, null, p.get("k", 0.0), float(p.get("pow", 1.0)), str(p.get("move", "赫")))
				"fuga":
					pass
				"purple":
					fx.burst(pos, Color(0.6, 0.3, 1.0, 0.8), 1.0, 5.0, 0.6)
		if done and p.get("unl",false):
			fx.hollow_sky(pos,p.vel,p.r,p.t,true)
		if done and p["kind"] == "fuga":
			_fuga_explode(p["target"] if p["t"] >= p["life"] else pos)
		if done:
			vis["life"] = 0.0
			if p.has("halo"):
				p["halo"]["life"] = 0.0
			if p.has("shell"):
				p["shell"]["life"] = 0.0
		else:
			keep.append(p)
	projectiles = keep
	fx.channel="other"
func _swept_hit(a: Vector3, b: Vector3, f: Fighter, r: float) -> bool:
	var c:= Vector2(f.position.x, f.position.z)
	var a2:= Vector2(a.x, a.z)
	var b2:= Vector2(b.x, b.z)
	var ab:= b2 - a2
	var t:= 0.0
	if ab.length_squared() > 1e-08:
		t = clampf((c - a2).dot(ab) / ab.length_squared(), 0.0, 1.0)
	var p:= a.lerp(b, t)
	if Vector2(p.x, p.z).distance_to(c) > r + f.radius:
		return false
	return p.y >= f.position.y - r and p.y <= f.position.y + f.height + r
func _closest_on_body(f: Fighter, p: Vector3) -> Vector3:
	return Vector3(f.position.x, clampf(p.y, f.position.y + 0.3, f.position.y + f.height - 0.2), f.position.z)
func _red_explode(pos: Vector3, direct: Fighter, k:= 0.0, pw:= 1.0, move_name:= "赫") -> void:
	var rad:= 3.2 + 6.0 * k
	fx.vortex(pos,"red",rad*0.61,0.0,pos-cam.global_position)
	for i in 7:
		var ray:= Vector3.RIGHT.rotated(Vector3.UP,TAU*i/7.0)+Vector3.UP*sin(i*2.13)*0.63
		fx.bolt(pos,pos+ray*rad,Color("ff805bbf"),0.27,0.96)
	arena.damage_at(pos, rad, (180.0 + 700.0 * k) * pw)
	fx.burst(pos, Color(1, 0.25, 0.12, 0.9), 0.4, rad * 1.1, 0.4 + 0.3 * k)
	fx.ring(pos, Color(1, 0.5, 0.3, 0.8), 0.5, rad * 1.4, 0.35 + 0.2 * k, cam.global_position - pos)
	if k > 0.3:
		fx.ring(Vector3(pos.x, 0.2, pos.z), Color(1, 0.6, 0.3, 0.8), 1.0, rad * 1.8, 0.6)
		for i in 3:
			fx.dust(Vector3(pos.x + rng.randf_range(- rad, rad) * 0.5, 0.2, pos.z + rng.randf_range(- rad, rad) * 0.5))
	fx.sparks(pos, Color(1, 0.4, 0.2), 1.8 + k)
	fx.dust(Vector3(pos.x, 0.2, pos.z))
	Sfx.play("red_boom" if k > 0.3 else "heavy", 4.0 + 4.0 * k, 0.9)
	shake = maxf(shake, 0.6 + 0.8 * k)
	Settings.buzz(int(30 + 50 * k))
	var landed:= 0.0
	for e in enemies:
		if not e.alive:
			continue
		var d:= pos.distance_to(_closest_on_body(e, pos))
		if d < rad + e.radius:
			var dir:= Vector3(e.position.x - pos.x, 0, e.position.z - pos.z)
			dir = dir.normalized() if dir.length() > 0.1 else gojo.forward()
			var dmg:= ((120.0 + 330.0 * k) if e == direct else (60.0 + 200.0 * k)) * pw
			var arm2:= _arm_near(e, pos, 0.5) if e == direct else ""
			if arm2 != "":
				_wound_sukuna_arm(arm2, dmg * DMG_OUT, pos)
				dmg *= 0.5
			landed += _deal(e, dmg, "red", dir * (15.0 + 15.0 * k) + Vector3(0, 6.0 + 6.0 * k, 0), 1.0, Vector3.INF, -1.0, move_name)
	if landed > 0.0:
		gojo.gain(6.0 + 8.0 * k, 1.5)
func _fuga_base_dmg() -> float:
	# Calibrated so non-adapted player Mahoraga (1840 HP, dmg_in=0.92 -> 2000 pre-mitigation) is exact 1-shot across all difficulties
	var mk: Dictionary = Kits.DEF["mahoraga"]
	var eff_hp: float = float(mk["hp"]) / float(mk["dmg_in"])
	return eff_hp / (float(P["dmg"]) * DMG_IN) + 0.01
func _fuga_explode(pos: Vector3) -> void:
	pos.y = 0.3
	var base_fuga: float = _fuga_base_dmg()
	if domain == "shrine" and not shrine.is_empty():
		var sc_pos: Vector3 = shrine["c"]
		sc_pos.y = 0.3
		var sr: float = maxf(30.0, float(shrine.get("R", 30.0)))
		var dust_k: float = clampf(float(shrine.get("dust", 40.0)) / 100.0, 0.25, 1.0)
		shrine["dust"] = 0.0
		shrine["sealed"] = false
		stats["domain_fuga"] = int(stats.get("domain_fuga", 0)) + 1
		arena.damage_at(sc_pos, sr, 950.0)
		fx.thermobaric_furnace(sc_pos, pos, sr, dust_k)
		hud.announce("伏魔御厨子 · 竈「开」", Color(1.0, 0.68, 0.26), 60, 1.6)
		hud.screen_flash(Color(1.0, 0.92, 0.72, 0.56), 0.35)
		Sfx.play("fuga_boom", 5.0, 0.88)
		shake = maxf(shake, 1.35)
		Settings.buzz(75)
		if gojo.alive:
			var d_sh:= Vector2(gojo.position.x - sc_pos.x, gojo.position.z - sc_pos.z).length()
			var d_imp:= Vector2(gojo.position.x - pos.x, gojo.position.z - pos.z).length()
			if (d_sh <= sr + gojo.radius or d_imp < 30.0 + gojo.radius) and absf(gojo.position.y - sc_pos.y) < 28.0:
				var tdmg: float = base_fuga * (1.15 + 0.35 * dust_k)
				if gojo.sd > 0.0 and not gojo.infinity_on():
					tdmg *= 0.45
					sd_wear(120.0)
					fx.ring(gojo.center(), Color(0.82, 0.94, 1.0, 0.95), 0.5, 4.2, 0.35)
					hud.subtitle("简易领域拼死抵消了部分温压爆轰，结界碎裂！", 2.2, Color(0.88, 0.94, 1.0))
					stats["sd_thermo_block"] = int(stats.get("sd_thermo_block", 0)) + 1
				var push_from: Vector3 = sc_pos if d_sh >= 1.0 else pos
				var dir_t:= Vector3(gojo.position.x - push_from.x, 0, gojo.position.z - push_from.z)
				dir_t = dir_t.normalized() if dir_t.length_squared() > 0.01 else sukuna.forward()
				_hit_player(sukuna, {"dmg": tdmg, "kind": "fuga", "knock": 18.0, "stun": 0.95, "thermobaric": true}, dir_t)
		var fire_r: float = sr * 0.92
		var glow_t:= fx.spawn(fx.mesh_disc, Transform3D(Basis(), sc_pos + Vector3(0, -0.2, 0)), Color(1, 0.38, 0.06, 0.32), 4.4, "keep", Vector3(fire_r, 1, fire_r), Vector3.ONE)
		zones.append({"kind": "fire", "pos": sc_pos, "r": fire_r, "t": 0.0, "life": 4.2, "tick": 0.35, "core": glow_t})
		return
	arena.damage_at(pos, 30.0, 700.0)
	fx.furnace(pos,30.0)
	fx.burst(pos, Color(1, 0.5, 0.1, 0.9), 1.0, 6.0, 0.6)
	fx.burst(pos, Color(1, 0.85, 0.4, 0.8), 0.5, 3.0, 0.35)
	fx.ring(pos, Color(1, 0.6, 0.2, 0.9), 1.0, 7.0, 0.5)
	fx.sparks(pos, Color(1, 0.6, 0.2), 2.0)
	fx.dust(pos)
	Sfx.play("fuga_boom", 3.0)
	shake = maxf(shake, 0.9)
	if gojo.alive:
		var d:= Vector2(gojo.position.x - pos.x, gojo.position.z - pos.z).length()
		if d < 30.0 + gojo.radius and absf(gojo.position.y - pos.y) < 12.0:
			var dir:= Vector3(gojo.position.x - pos.x, 0, gojo.position.z - pos.z).normalized()
			_hit_player(sukuna, {"dmg": base_fuga, "kind": "fuga", "knock": 12.0, "stun": 0.7}, dir)
	var glow:= fx.spawn(fx.mesh_disc, Transform3D(Basis(), pos + Vector3(0, -0.2, 0)), Color(1, 0.35, 0.05, 0.28), 3.2, "keep", Vector3(24, 1, 24), Vector3.ONE)
	zones.append({"kind": "fire", "pos": pos, "r": 24.0, "t": 0.0, "life": 3.0, "tick": 0.3, "core": glow})
func _zones(dt: float) -> void:
	var keep: Array[Dictionary] = []
	for z in zones:
		fx.channel="blue" if z.kind in ["blue","blue_max"] else ("slot_red" if z.kind=="red_max" else "other")
		z["t"] += dt
		var t: float = z["t"]
		var pos: Vector3 = z["pos"]
		if z.kind in ["blue","blue_max","red_max"] and not z.get("fused",false) and fmod(t,0.063/deco)<dt:
			var sz:= 1.18 if z.kind=="blue" else (0.38+minf(t*0.6,1.24))
			fx.vortex(pos,z.kind,minf(sz,maxf(0.12,cam.global_position.distance_to(pos)*0.19)),t,pos-cam.global_position)
		(z["core"] as Dictionary)["t"] = 0.0
		match ("" if z.get("fused", false) else str(z["kind"])):
			"blue":
				var halo: Dictionary = z["halo"]
				halo["t"] = 0.0
				var hm: MeshInstance3D = halo["mi"]
				var bb: float = z.get("boost", 1.0)
				hm.scale = Vector3.ONE * (1.4 + 0.2 * sin(t * 25.0)) * bb
				hm.rotation = Vector3(t * 2.0, t * 5.0, 0.4)
				(z["core"]["mi"] as MeshInstance3D).scale = Vector3.ONE * (0.32 + 0.06 * sin(t * 40.0)) * bb
				if fmod(t, 0.09 / deco) < dt:
					var a:= rng.randf() * TAU
					var o:= Vector3(cos(a), rng.randf_range(-0.6, 0.6), sin(a)) * 3.5
					fx.slash(pos + o * 0.5, - o, Color(0.4, 0.7, 1.0, 0.6), 3.0, 0.08, 0.18)
				for e in enemies:
					if not e.alive:
						continue
					var to:= Vector3(pos.x - e.position.x, 0, pos.z - e.position.z)
					var d:= to.length()
					if d < 7.0 * bb and d > 0.3 and absf(e.center().y - pos.y) < 5.0 * bb:
						var pull:= 7.5 * bb * (0.45 * mahoraga.contact("blue", "", true) if e == mahoraga else 1.0)
						e.position += to.normalized() * minf(d, pull * dt)
				z["tick"] -= dt
				if z["tick"] <= 0.0:
					z["tick"] = 0.2
					for e in enemies:
						if e.alive and Vector2(e.position.x - pos.x, e.position.z - pos.z).length() < 2.3 * bb + e.radius and absf(e.center().y - pos.y) < 3.5 * bb:
							if _deal(e, 8.0 * float(z.get("pow", 1.0)), "blue", Vector3.ZERO, 0.25, Vector3.INF, -1.0, "苍") > 0.0:
								gojo.gain(0.5, 0.2)
				if t >= z["life"]:
					fx.burst(pos, Color(0.4, 0.7, 1.0, 0.9), 1.6, 0.2, 0.25)
					fx.ring(pos, Color(0.5, 0.8, 1.0, 0.8), 3.0, 0.5, 0.3, cam.global_position - pos)
			"blue_max":
				_blue_max(z, dt)
			"red_max":
				if z["held"]:
					_red_max(z, dt)
			"fire":
				var fr: float = float(z.get("r", 24.0))
				if fmod(t, 0.12 / deco) < dt:
					var o:= Vector3(rng.randf_range(1.0, maxf(2.0, fr - 1.0)), 0.3, 0).rotated(Vector3.UP, rng.randf_range(0, TAU))
					fx.burst(pos + o, Color(1, rng.randf_range(0.3, 0.6), 0.05, 0.7), 0.2, 1.0, 0.4)
				z["tick"] -= dt
				if z["tick"] <= 0.0:
					z["tick"] = 0.4
					if gojo.alive and gojo.position.y < 2.0 and Vector2(gojo.position.x - pos.x, gojo.position.z - pos.z).length() < fr:
						_hit_player(sukuna, {"dmg": 20.0, "kind": "fuga", "knock": 0.0, "stun": 0.0, "dot": true}, Vector3.ZERO)
		if t < z["life"]:
			keep.append(z)
		elif not z.get("transfer", false):
			if z["kind"] == "blue_max" and not z.get("cancel", false):
				_blue_max_collapse(z)
			(z["core"] as Dictionary)["life"] = 0.0
			if z.has("halo"):
				(z["halo"] as Dictionary)["life"] = 0.0
			if z.has("shell"):
				(z["shell"] as Dictionary)["life"] = 0.0
	fx.channel="other"
	zones = keep
func _blue_max(z: Dictionary, dt: float) -> void:
	blue_motion(z,dt)
	if z.get("cancel", false):
		return
	var t: float = z["t"]
	if z["held"]:
		var k:= clampf(t / 3.5, 0.0, 1.0)
		z["k"] = k
		z["r"] = (0.4 + 3.6 * k) * float(z.get("grow", 1.0))
		var r0: float = z["r"]
		var target:= _aim_point(gojo, 8.0 + r0 * 1.5, 1.2 + r0 * 0.5)
		var min_d:= r0 * 1.6 + 1.6
		var flat_aim:= Vector3(sin(gojo.look_yaw), 0, cos(gojo.look_yaw))
		var off:= target - gojo.eye()
		if Vector2(off.x, off.z).length() < min_d:
			target = Vector3(gojo.eye().x, target.y, gojo.eye().z) + flat_aim * min_d
		if not z.get("manual",false):
			z["pos"] = _clear_of_eye((z["pos"] as Vector3).move_toward(target, (12.0 + 4.0 * k) * dt), r0 * 1.1 + 0.9)
	var r: float = z["r"]
	var pos: Vector3 = z["pos"]
	for key in ["core", "halo", "shell"]:
		(z[key] as Dictionary)["t"] = 0.0
		(z[key]["mi"] as MeshInstance3D).global_position = pos
	(z["core"]["mi"] as MeshInstance3D).scale = Vector3.ONE * (r * 0.42 + 0.05 * sin(t * 40.0))
	(z["shell"]["mi"] as MeshInstance3D).scale = Vector3.ONE * r
	var hm: MeshInstance3D = z["halo"]["mi"]
	hm.scale = Vector3.ONE * r * (1.5 + 0.1 * sin(t * 20.0))
	hm.rotation = Vector3(t * 2.0, t * 5.0, 0.5)
	if fmod(t, maxf(0.03, 0.09 - r * 0.012) / deco) < dt:
		var a:= rng.randf() * TAU
		var o:= Vector3(cos(a), rng.randf_range(-0.7, 0.7), sin(a)) * (r * 2.0 + 3.0)
		fx.slash(pos + o * 0.5, - o, Color(0.4, 0.7, 1.0, 0.65), o.length(), 0.08 + r * 0.03, 0.2)
		if r > 1.5 and rng.randf() < 0.3:
			fx.dust(Vector3(pos.x + o.x, 0.3, pos.z + o.z), Color(0.5, 0.55, 0.65, 0.6))
	shake = maxf(shake, 0.08 * r)
	var pull_r:= 6.0 + r * 3.0
	for e in enemies:
		if not e.alive:
			continue
		var to:= Vector3(pos.x - e.position.x, 0, pos.z - e.position.z)
		var d:= to.length()
		if d < pull_r and d > 0.3 and absf(e.center().y - pos.y) < pull_r * 0.6:
			var pull:= (6.0 + r * 2.5) * (0.5 * mahoraga.contact("blue", "", true) if e == mahoraga else 1.0)
			e.position += to.normalized() * minf(d, pull * dt)
	z["tick"] -= dt
	if z["tick"] <= 0.0:
		z["tick"] = 0.2
		arena.damage_at(pos, r + 1.0, (30.0 + 25.0 * r) * float(z.get("pow", 1.0)))
		for e in enemies:
			if e.alive and Vector2(e.position.x - pos.x, e.position.z - pos.z).length() < r + 1.2 + e.radius and absf(e.center().y - pos.y) < r + 1.5:
				if _deal(e, (5.0 + 6.0 * r) * float(z.get("pow", 1.0)), "blue", Vector3.ZERO, 0.7 if r > 2.5 else 0.3, Vector3.INF, -1.0, "牵引·苍" if z.has("orbit") else "最大输出「苍」") > 0.0:
					gojo.gain(0.4, 0.15)
func _blue_max_collapse(z: Dictionary) -> void:
	var r: float = z["r"]
	var pos: Vector3 = z["pos"]
	fx.burst(pos, Color(0.45, 0.75, 1.0, 0.9), r * 1.4, 0.2, 0.3)
	fx.ring(pos, Color(0.5, 0.8, 1.0, 0.9), r * 2.5, 0.4, 0.35, cam.global_position - pos)
	fx.sparks(pos, Color(0.6, 0.85, 1.0), 1.5 + r * 0.3)
	Sfx.play("heavy", 6.0, 0.7)
	shake = maxf(shake, 0.4 + 0.15 * r)
	for e in enemies:
		if e.alive and Vector2(e.position.x - pos.x, e.position.z - pos.z).length() < r + 2.0 + e.radius and absf(e.center().y - pos.y) < r + 2.0:
			var dir:= Vector3(pos.x - e.position.x, 0, pos.z - e.position.z).normalized()
			_deal(e, (40.0 + 60.0 * r) * float(z.get("pow", 1.0)), "blue", dir * 6.0 + Vector3(0, 4, 0), 0.9, Vector3.INF, -1.0, "最大输出「苍」")
func _clear_of_eye(p: Vector3, clear: float) -> Vector3:
	var off:= p - gojo.eye()
	var d:= off.length()
	if d >= clear:
		return p
	var dir:= off / d if d > 0.01 else gojo.aim_dir()
	return gojo.eye() + dir * clear
func _red_max(z: Dictionary, dt: float) -> void:
	var t: float = z["t"]
	var k:= clampf(t / 2.5, 0.0, 1.0)
	z["k"] = k
	z["r"] = (0.35 + 1.3 * k) * float(z.get("grow", 1.0))
	var target:= gojo.eye() + _aim(gojo) * (2.5 + 4.5 * k) - Vector3(0, 0.1, 0)
	z["pos"] = _clear_of_eye((z["pos"] as Vector3).lerp(target, 1.0 - exp(-14.0 * dt)), float(z["r"]) * 2.0 + 0.6)
	var pos: Vector3 = z["pos"]
	var r: float = z["r"]
	for key in ["core", "halo", "shell"]:
		(z[key] as Dictionary)["t"] = 0.0
		(z[key]["mi"] as MeshInstance3D).global_position = pos
	(z["core"]["mi"] as MeshInstance3D).scale = Vector3.ONE * (r + 0.05 * sin(t * 50.0))
	(z["shell"]["mi"] as MeshInstance3D).scale = Vector3.ONE * r * 2.0
	var hm: MeshInstance3D = z["halo"]["mi"]
	hm.scale = Vector3.ONE * r * 2.2
	hm.rotation = Vector3(t * 9.0, t * 4.0, 0.0)
	if fmod(t, 0.07 / deco) < dt:
		fx.bolt(pos, pos + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized() * r * 2.0, Color(1, 0.4, 0.25, 0.9), 0.12, 0.6)
	shake = maxf(shake, 0.1 + 0.25 * k)
const WORLD_HALF:= 0.9
func world_chant_begin(s: Sukuna) -> void:
	hud.subtitle("宿傩：龙鳞、反发、成双之流星——", 2.2, Color(1, 0.6, 0.6))
	hud.prompt("世界斩：离开红线！（无视无下限）", 2.2)
	Sfx.play("chant")
func world_slash(s: Sukuna, dir: Vector3, instant:= false) -> void:
	stats["buildings"] = int(stats.get("buildings", 0)) + arena.slice_line(s.position, dir, 95.0, WORLD_HALF)
	arena.pulverize_along(s.position, s.position + dir * 95.0, WORLD_HALF)
	var from:= s.position + Vector3(0, 1.2, 0)
	var mid:= from + dir * 40.0
	fx.slash(mid, dir, Color(1, 1, 1, 1), 95.0, 1.6, 0.45)
	fx.slash(mid + Vector3(0, 0.05, 0), dir, Color(1, 0.2, 0.2, 0.9), 95.0, 3.0, 0.6)
	fx.impact_star(from + dir * 1.5, Color(1.0, 0.85, 0.85, 1.0), 2.4, 0.28)
	fx.ring(from + dir * 1.5, Color(1.0, 0.22, 0.22, 0.95), 0.5, 4.5, 0.35, dir)
	hud.screen_flash(Color(1, 1, 1, 0.5), 0.2)
	hud.announce("世界斩", Color(1, 0.95, 0.95), 70, 1.2)
	Sfx.play("world_slash", 4.0)
	Settings.buzz(80)
	shake = 1.2
	for i in 6:
		fx.dust(s.position + dir * (6.0 + i * 6.0) + Vector3(0, 0.2, 0))
	if not gojo.alive:
		return
	if instant:
		hud.slash_mark()
		hud.screen_flash(Color(1, 0.92, 0.92, 0.6), 0.4)
		var frac: float = [0.35, 0.45, 0.55][diff]
		var dmg:= gojo.max_hp * frac
		if diff == 0:
			dmg = minf(dmg, maxf(0.0, gojo.hp - 1.0))
		_hit_player(s, {"dmg": dmg, "kind": "world", "knock": 4.0, "stun": 1.0, "pierce": true, "raw": true}, Vector3(- dir.z, 0, dir.x))
		return
	var rel:= Vector3(gojo.position.x - s.position.x, 0, gojo.position.z - s.position.z)
	var along:= rel.dot(dir)
	var perp:= (rel - dir * along).length()
	if along > -1.0 and along < 96.0 and perp < WORLD_HALF + gojo.radius * 0.5 and gojo.position.y - s.position.y < 60.0:
		_hit_player(s, {"dmg": gojo.max_hp * 5.0, "kind": "world", "knock": 6.0, "stun": 0.9, "pierce": true, "raw": true}, Vector3(- dir.z, 0, dir.x))
func player_domain_begin() -> void:
	hud.announce("领域展开" if gojo.is_gojo() else "领域展开「%s」" % roster.domain_name(), Color(0.85, 0.9, 1.0), 64, 1.0)
	Sfx.play("domain", 2.0)
	_fov_kick = 1.0
var _domain_chant:= 0
func player_domain_cast() -> void:
	gojo.last_skill = roster.domain_name()
	gojo.last_skill_at = stats.time
	if domain in ["clash", "void"]:
		return
	_domain_chant = _use_chant("domain")
	gojo.dom = 0.0
	if roster.is_sukuna():
		roster.domain_cast()
		return
	if domain == "shrine":
		_start_clash()
		return
	if not gojo.is_gojo() and gojo.kit == "higuruma" and sukuna.alive and sukuna.action == "domain":
		sukuna.end_action()
	elif not gojo.is_gojo():
		var pw0:= sukuna_domain_power()
		if sukuna.alive and sukuna.action == "domain" and pw0 > 0.0:
			sukuna.dom = 0.0
			sukuna.end_action()
			_start_shrine(sukuna, pw0)
			_start_clash()
			return
		if sukuna.alive and sukuna.dom >= 100.0 and sukuna.burnout <= 0.0 and sukuna.can_act() and pw0 > 0.0 and roster.confiscated <= 0.0 and rng.randf() < P["counter"]:
			sukuna.dom = 0.0
			hud.subtitle("宿傩：领域展开——「伏魔御厨子」", 1.6, Color(1, 0.5, 0.5))
			_start_shrine(sukuna, pw0)
			_start_clash()
			return
	if not gojo.is_gojo():
		roster.domain_cast()
		return
	var pw:= sukuna_domain_power()
	if sukuna.alive and sukuna.action == "domain" and pw > 0.0:
		sukuna.dom = 0.0
		sukuna.end_action()
		_start_shrine(sukuna, pw)
		_start_clash()
		return
	if sukuna.alive and sukuna.dom >= 100.0 and sukuna.burnout <= 0.0 and sukuna.can_act() and pw > 0.0 and rng.randf() < P["counter"]:
		sukuna.dom = 0.0
		hud.subtitle("宿傩：领域展开——「伏魔御厨子」", 1.6, Color(1, 0.5, 0.5))
		_start_shrine(sukuna, pw)
		_start_clash()
		return
	_start_void()
func enemy_domain_begin(s: Sukuna) -> void:
	hud.announce("领域展开", Color(1, 0.4, 0.4), 64, 1.0)
	hud.subtitle("宿傩：领域展开——「伏魔御厨子」", 1.8, Color(1, 0.5, 0.5))
	Sfx.play("domain", 2.0, 0.85)
	if gojo.dom >= 100.0:
		counter_window = true
		hud.prompt("迎击！点「领域」", 1.4)
func enemy_domain_cast(s: Sukuna) -> void:
	counter_window = false
	var pw:= sukuna_domain_power()
	if pw <= 0.0 or s.burnout > 0.0:
		return
	if domain in ["void", "kdomain"]:
		roster.kd = {}
		_start_shrine(s, pw)
		_start_clash()
		return
	if domain == "pshrine":
		roster.open_clash(pw, true)
		return
	if domain != "":
		return
	_start_shrine(s, pw)
	hud.announce("伏魔御厨子" if pw >= 1.0 else "单手 · 伏魔御厨子", Color(1, 0.3, 0.3), 70, 1.4)
	if pw < 1.0:
		hud.subtitle("宿傩单手强开领域：输出下降、范围最多 100 米", 2.0, Color(1, 0.6, 0.6))
	hud.screen_flash(Color(0.6, 0.0, 0.0, 0.5), 0.3)
	shake = 0.8
func _start_void() -> void:
	domain = "void"
	void_len = 4.6 + 1.0 * _domain_chant
	_domain_chant = 0
	domain_t = 0.0
	stats["void"] += 1
	arena.set_mode("void")
	hud.announce("无量空处", Color(0.85, 0.9, 1.0), 76, 1.6)
	hud.screen_flash(Color(1, 1, 1, 0.55), 0.35)
	Sfx.play("domain", 4.0, 1.3)
	for e in enemies:
		if e.alive:
			e.stunned = void_len if e==agito else (1.0 if e == sukuna else (void_len * mahoraga.contact("无量空处") if mahoraga._rising <= 0.0 else 0.0))
	if sukuna.alive:
		sukuna.dom = maxf(0.0, sukuna.dom - 40.0)
		sukuna.brain = 9.0
		sukuna._cancel()
		sukuna.vel = Vector3.ZERO
		sukuna.recover_t = 0.0
		hud.prompt("无量空处命中 · 脑伤 9 秒",1.8)
func _domain(dt: float, inp:= {}) -> void:
	if domain in ["kdomain", "court", "pshrine"]:
		roster.domain_tick(dt)
		return
	if domain in ["shrine", "clash"]:
		sukuna.ce = maxf(0,sukuna.ce-9.0*dt)
		sukuna.ce_rest = 0.8
		if sukuna.ce<=0:
			var won:= domain=="clash"
			_end_domain()
			if won and gojo.alive:
				if gojo.is_gojo():
					_start_void()
				else:
					roster.domain_cast()
			return
		_tick_shrine(dt)
	if domain == "clash":
		domain_t += dt
		_clash(dt, inp)
		return
	match domain:
		"void":
			domain_t += dt
			if fmod(domain_t, 0.1) < dt and sukuna.alive:
				var c:= sukuna.center()
				fx.slash(c + Vector3(rng.randf_range(-2, 2), rng.randf_range(-1, 2), rng.randf_range(-2, 2)), Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)), Color(1, 1, 1, 0.8), 3.0, 0.05, 0.2)
			if mahoraga and mahoraga.alive and mahoraga._rising <= 0.0:
				if mahoraga.contact("无量空处", "", true) > 0.0:
					mahoraga.stunned = maxf(mahoraga.stunned, 0.12)
			if mahoraga and mahoraga.alive and mahoraga.adapt_mult("无量空处") <= 0.0:
				hud.announce("魔虚罗 破坏了「无量空处」", Color(1, 0.85, 0.45), 44, 1.8)
				Sfx.play("break", 3.0)
				hud.screen_flash(Color(1, 1, 1, 0.45), 0.25)
				sukuna.stunned = minf(sukuna.stunned, 0.8)
				_end_domain()
			elif domain_t >= void_len:
				_end_domain()
		"shrine":
			domain_t += dt
			var drawing_fuga: bool = sukuna.alive and sukuna.action == "fuga"
			if drawing_fuga:
				if not shrine.is_empty() and not bool(shrine.get("sealed", false)):
					shrine["sealed"] = true
					hud.announce("御厨子斩击骤停 · 结界密闭粉尘", Color(1.0, 0.64, 0.22), 46, 1.35)
					hud.subtitle("宿傩：竈 ·「开」—— 领域粉尘化作温压炸药！", 1.85, Color(1.0, 0.76, 0.38))
			else:
				if not shrine.is_empty():
					shrine["sealed"] = false
				if fmod(domain_t, 0.22) < dt:
					if not shrine.is_empty():
						var c_sh: Vector3 = shrine["c"]
						var r_sh: float = float(shrine.get("R", 30.0))
						var step_i: int = int(shrine.get("step", 0)) + 1
						shrine["step"] = step_i
						var crushed:= 0
						if step_i % 3 == 0:
							var ang:= rng.randf_range(0.0, TAU)
							var rr:= rng.randf_range(3.0, r_sh * 0.78)
							crushed = arena.damage_at(c_sh + Vector3(cos(ang) * rr, 0.4, sin(ang) * rr), 9.0, 460.0)
						shrine["dust"] = clampf(float(shrine.get("dust", 0.0)) + 8.5 * float(shrine.get("power", 1.0)) + 6.0 * float(mini(crushed, 2)) + (3.5 if in_shrine(gojo.position) else 0.0), 0.0, 100.0)
						fx.shrine_dust(c_sh, r_sh, float(shrine["dust"]) / 100.0, domain_t, false)
					if gojo.alive and in_shrine(gojo.position):
						var c:= gojo.center()
						for i in 2:
							var o:= Vector3(rng.randf_range(-1.5, 1.5), rng.randf_range(-0.8, 1.2), rng.randf_range(-1.5, 1.5))
							fx.slash(c + o, Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.6), rng.randf_range(-1, 1)), Color(1, 0.85, 0.85, 0.95), 3.2, 0.12, 0.16)
						for i in 3:
							var far:= Vector3(c.x + rng.randf_range(-30, 30), rng.randf_range(0.5, 12), c.z + rng.randf_range(-30, 30))
							fx.slash(far, Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)), Color(1, 0.7, 0.7, 0.7), 8.0, 0.2, 0.2)
						Sfx.play("shrine", -2.0, 1.0, 0.1)
						if gojo.sd > 0.0:
							sd_wear(4.0)
							fx.sparks(c, Color(0.8, 0.9, 1.0), 0.8)
							stats["sure_hit_negated"] = int(stats.get("sure_hit_negated", 0)) + 1
						else:
							_hit_player(sukuna, {"dmg": 10.0 * float(shrine.get("power", 1.0)), "kind": "shrine", "knock": 0.0, "stun": 0.0}, Vector3.ZERO)

func _end_domain() -> void:
	var was:= domain
	domain = ""
	domain_t = 0.0
	if was == "clash":
		hud.clash_show(false)
		was = "shrine"
	shrine = {}
	if was == "pshrine":
		roster.clear_pshrine_ring()
		roster.ps = {}
	if _fx_mine(_shrine_ring, SHRINE_RING_COL):
		_shrine_ring["life"] = 0.0
	_shrine_ring = {}
	if state == "fight":
		if was == "void" and gojo.alive:
			gojo.start_burnout()
			hud.announce("术式熔断", Color(1, 0.4, 0.3), 60, 1.6)
			hud.subtitle("无下限停转：苍·赫·茈·瞬移·领域暂时不可用", 3.0, Color(1, 0.75, 0.6))
		elif was == "shrine" and sukuna.alive:
			sukuna.start_burnout(10.0)
			hud.toast("宿傩 · 术式熔断 10 秒")
	arena.set_mode("normal")
	hud.screen_flash(Color(1, 1, 1, 0.4), 0.25)
	for e in enemies:
		if e == mahoraga:
			e.stunned = 0.0
func _phases() -> void:
	if sukuna.brain>0 or domain != "" or not sukuna.alive or not gojo.alive:
		return
	if sukuna.phase == 1 and sukuna.hp <= sukuna.max_hp * 0.65:
		_phase2()
	elif sukuna.phase >= 1 and sukuna.phase < 3 and _world_ready() and roster.confiscated <= 0.0:
		_phase3()
func _world_ready() -> bool:
	var maho_gone:= sukuna.phase == 2 and _summon_t < 0.0 and (mahoraga == null or not mahoraga.alive)
	return (maho_gone and sukuna.hp <= sukuna.max_hp * 0.3) or sukuna.hp < sukuna.max_hp * 0.05
func _phase2() -> void:
	sukuna.phase = 2
	if wheel_actor:
		hud.toast("调伏仪式 · 宿傩解放御厨子")
		return
	sukuna.end_action()
	sukuna.start_action("summon")
	_summon_t = 0.0
	hud.subtitle("宿傩：布瑠部由良由良——", 1.6, Color(1, 0.6, 0.6))
	Sfx.play("chant")
func _phase3() -> void:
	sukuna.phase = 3
	if sukuna.action != "":
		sukuna._cancel()
	sukuna.stunned = 0.0
	sukuna.hitstun = 0.0
	world_by_example = mahoraga != null and mahoraga.inf_adapted
	sukuna.first_world_slash()
func _spawn_mahoraga() -> void:
	mahoraga = _maho_ready
	_maho_ready = null
	add_child(mahoraga)
	_all.append(mahoraga)
	var side:= Vector3(- sukuna.forward().z, 0, sukuna.forward().x)
	var p:= sukuna.position + side * 4.0 - sukuna.forward() * 2.0
	mahoraga.position = Vector3(p.x, mahoraga.position.y, p.z)
	mahoraga.yaw = sukuna.yaw
	mahoraga.player = gojo
	_add_shadow(mahoraga)
	enemies.append(mahoraga)
	fx.spawn(fx.mesh_disc, Transform3D(Basis(), mahoraga.position + Vector3(0, 0.04, 0)), Color(0.02, 0.0, 0.04, 0.9), 2.2, "flash", Vector3(3.5, 1, 3.5), Vector3(3.5, 1, 3.5), false, true)
	hud.announce("八握剑异戒神将·魔虚罗", Color(1, 0.9, 0.6), 50, 2.2)
	Sfx.play("summon", 3.0)
	shake = 0.7
func _mahoraga_down(move_name: String) -> void:
	if not maho_finish.is_empty():
		return
	maho_finish = move_name
	maho_finish_t = 3.8
	stats["maho_finish"] = move_name
	stats["maho_turns"] = mahoraga.wheel_turns
	var w: Node3D = mahoraga.rig.extras["wheel"]
	fx.burst(w.global_position, Color(1, 0.85, 0.4, 0.9), 0.4, 3.0, 0.5)
	fx.sparks(w.global_position, Color(1, 0.85, 0.4), 2.0)
	w.visible = false
	_finish_notice = true
	Sfx.play("break", 2.0)
func _check_end() -> void:
	if training:
		_pin_dummy()
	if state != "fight":
		return
	if not gojo.alive:
		_finish(false)
	elif not sukuna.alive:
		_finish(true)
func _finish(win: bool) -> void:
	state = "end"
	if summer:
		spirit.hide()
		if geto.alive:geto.rig.pose("victory" if win else "guard")
		if not win:sukuna.rig.pose("victory")
		geto.rig.run_amt=0
		sukuna.rig.run_amt=0
	for ctl in [director,talker,referee]:
		if ctl:
			Settings.cancel_model(ctl.http)
			ctl.disabled=true
	if not vow_request.is_empty():
		book.record("待裁决的提议",str(vow_request.terms))
		vow_request.clear()
	_drop_all_thrown()
	gojo.heal_t = -1.0
	gojo.repair_t = -1.0
	_summon_t = -1.0
	_end_t = 0.0
	_won = win
	_slowmo = 1.2 if win else 0.0
	if not win:
		_hitstop=0.0
	roster.kd = {}
	roster.court = {}
	roster.ps = {}
	gojo.rika_t = 0.0
	roster.dismiss_rika()
	if domain != "":
		_end_domain()
	domain = ""
	hud.clash_show(false)
	if gojo.sd > 0.0:
		gojo.sd = 0.0
	on_simple_domain(false)
	_clear_transients()
	if win:
		if agito and agito.alive:
			agito.die()
			agito.hide()
			agito.shadow.hide()
		if mahoraga and mahoraga.alive:
			mahoraga.die()
		gojo.end_action()
		gojo.start_action("victory")
		vm.gesture("victory")
		gojo.rig.pose("victory", 6.0)
		hud.subtitle(str(Kits.LINES[gojo.kit][1]), 3.0, Color(0.8, 0.9, 1.0))
		Sfx.play("victory")
	else:
		sukuna.end_action()
		sukuna.vel=Vector3.ZERO
		sukuna.rig.run_amt=0.0
		if sukuna.alive and not training and not summer:
			book.request("ending")
		if stats.get("death_cause","")=="life":
			hud.subtitle("束缚已履行 · 生命耗尽",3.0,Color("ffe3a8"))
		elif stats.get("death_cause", "") == "repair":
			hud.subtitle("破坏大脑失败……五条悟倒下了。", 3.0, Color(1, 0.5, 0.5))
		elif stats.get("death_cause", "") == "amber":
			hud.subtitle("幻兽琥珀结束……鹿紫云的身体崩溃了。", 3.0, Color(0.7, 0.9, 1.0))
		else:
			hud.subtitle("",0)
		Sfx.play("defeat", 4.0)
	Sfx.bgm_stop()
func _ending(dt: float) -> void:
	if book.result_sent:
		return
	_end_t += dt
	gojo.tick(dt, {})
	for e in enemies:
		if e == sukuna:
			if summer:
				if _won:sukuna.rig.lying=move_toward(sukuna.rig.lying,1.0,dt*2)
				sukuna.rig.animate(dt)
				geto.rig.animate(dt)
			elif training:
				_pin_dummy()
			elif not _won and sukuna.alive:
				book.move_actor(dt)
			else:
				sukuna.tick(dt)
		elif e == mahoraga and not _won and mahoraga:
			mahoraga.rig.animate(dt)
		elif e==mahoraga:
			mahoraga.tick(dt)
	if death_kind != "":
		gojo.vel = Vector3.ZERO
		gojo.position = _death_base
	if death_kind == "world":
		gojo.rig.lying = 0.0
		gojo.rig.pose("idle", 20.0)
		if fmod(_end_t, 0.2) < dt and _end_t > 0.9 and _end_t < 2.6:
			fx.sparks(_death_base + Vector3(0, 1.0, 0), Color(0.75, 0.02, 0.05), 0.45)
	if death_kind == "maho" and mahoraga and mahoraga.alive and _end_t > 1.0:
		var tgt:= _death_base - _death_fwd * 4.0
		if mahoraga.position.distance_to(tgt) > 2.2:
			mahoraga.position += mahoraga.flat_dir_to(tgt) * 3.0 * dt
			mahoraga.face_toward(tgt, dt)
			mahoraga.rig.run_amt = 0.6
	if death_kind == "fire" and fmod(_end_t, 0.15) < dt and _end_t < 2.5:
		var ang:= randf() * TAU
		fx.burst(_death_base + Vector3(cos(ang), 0, sin(ang)) * randf_range(1.6, 2.6) + Vector3(0, 0.3, 0), Color(1, 0.45, 0.08, 0.7), 0.2, 0.9, 0.4)
	if death_kind == "shrine" and fmod(_end_t, 0.11) < dt and _end_t < 1.2:
		hud.slash_mark()
		Sfx.play("slash", -2.0, 1.0, 0.05)
	stats["buildings"] = arena.destroyed
	var emit_at:= 2.6 if summer else 1.5 if training else (10.0 if not _won and sukuna.alive else (4.4 if not _won else 2.6))
	if _end_t >= emit_at and _end_t - dt < emit_at:
		stats["win"] = _won
		stats["hp_left"] = gojo.hp / gojo.max_hp
		book.finish()
		if rec:
			rec.snap(self, true)
			rec.stop()
			_rec_attach(null)
		finished.emit(_won, stats)
func _rank() -> String:
	return book.grade if book.grade!="" else book.final_grade()
func _begin_intro() -> void:
	if gojo.kit != "gojo":
		_begin_intro_kit()
		return
	state = "intro"
	cut = {"kind": "intro", "t": 0.0, "dur": 99.0, "fired": false, "hit_t": -1.0, "blink_t": -1.0}
	hud.letterbox(true)
	hud.title_card("仙台  ·  车站西口" if arena.map_id=="sendai" else "2018.12.24  新宿", "五条悟  VS  两面宿傩")
	var roof:= _pick_intro_roof()
	cut["roof"] = roof
	if not roof.is_empty():
		gojo.position = roof["stand"]
	var to:= sukuna.center() - gojo.eye()
	gojo.look_yaw = atan2(to.x, to.z)
	gojo.look_pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.2, 0.3)
	gojo.yaw = gojo.look_yaw
	gojo.rotation.y = gojo.yaw
	gojo.rig.visible = true
	gojo.rig.run_amt = 0.0
	gojo.rig.set_base("pocket")
	gojo.rig.pose("pocket", 30.0)
	gojo.rig.snap()
	sukuna.yaw = atan2(gojo.position.x - sukuna.position.x, gojo.position.z - sukuna.position.z) + 0.9
	sukuna.rotation.y = sukuna.yaw
	_cam_pos = gojo.position + Vector3(0, 1.5, 0)
	_cam_look = gojo.position
	cam.fov = 62.0
func _pick_intro_roof() -> Dictionary:
	var best:= -1
	var bs:= - INF
	for i in arena.active_slots():
		if arena._b_t[i] >= 0.0:
			continue
		var xf: Transform3D = arena._b_xf[i]
		var h:= xf.basis.get_scale().y
		if h < 28.0 or h > 75.0 or absf(xf.basis.get_euler().x) > 0.01 or absf(xf.basis.get_euler().z) > 0.01:
			continue
		var d:= Vector2(xf.origin.x - sukuna.position.x, xf.origin.z - sukuna.position.z).length()
		if d < 70.0 or d > 170.0:
			continue
		var score:= h - absf(d - 110.0) * 0.25
		if score > bs:
			bs = score
			best = i
	if best < 0:
		return {}
	var bx: Transform3D = arena._b_xf[best]
	var l: Vector3 = arena._b_inv[best] * sukuna.position
	var sc:= bx.basis.get_scale()
	var lx:= clampf(l.x, -0.5 + 1.5 / sc.x, 0.5 - 1.5 / sc.x)
	var lz:= clampf(l.z, -0.5 + 1.5 / sc.z, 0.5 - 1.5 / sc.z)
	return {"slot": best, "stand": bx * Vector3(lx, 1.0, lz), "base": bx * Vector3(lx, 0.0, lz)}
func _begin_intro_kit() -> void:
	state = "intro"
	cut = {"kind": "intro_kit", "t": 0.0}
	hud.letterbox(true)
	hud.title_card("仙台  ·  车站西口" if arena.map_id=="sendai" else "2018.12.24  新宿", "%s  VS  两面宿傩" % str(gojo.K["name"]))
	var to:= sukuna.center() - gojo.eye()
	gojo.look_yaw = atan2(to.x, to.z)
	gojo.look_pitch = 0.0
	gojo.yaw = gojo.look_yaw
	gojo.rotation.y = gojo.yaw
	gojo.rig.visible = true
	gojo.rig.run_amt = 0.0
	gojo.rig.set_base("relaxed")
	gojo.rig.pose("guard" if gojo.kit in ["yuji", "todo", "maki"] else "relaxed", 30.0)
	gojo.rig.snap()
	sukuna.face_now(gojo.position)
	sukuna.rotation.y = sukuna.yaw
	_cam_pos = gojo.position + gojo.forward() * 5.0 + Vector3(0, 1.0, 0)
	_cam_look = gojo.center()
	cam.fov = 60.0
	if gojo.kit=="mahoraga":
		prepare_ritual()
func _intro_kit(dt: float, inp: Dictionary) -> void:
	cut["t"] += dt
	var t: float = cut["t"]
	gojo.rotation.y = gojo.yaw
	gojo.rig.animate(dt)
	sukuna.rig.animate(dt)
	sukuna.physics(dt)
	if wheel_actor:
		ritual_intro(t,dt)
		if t>=5.0 or (t>0.6 and (inp.get("atk",false) or inp.get("skip",false)) and bot==null):
			_intro_end()
		return
	if t >= 0.35 and not cut.get("line", false):
		cut["line"] = true
		hud.subtitle(str(Kits.LINES[gojo.kit][0]), 2.0, Color(0.85, 0.9, 1.0))
	if t >= 3.0 or (t > 0.6 and (inp.get("atk", false) or inp.get("skip", false)) and bot == null):
		_intro_end()
func _intro(dt: float, inp: Dictionary) -> void:
	if cut.get("kind", "") == "intro_kit":
		_intro_kit(dt, inp)
		return
	cut["t"] += dt
	var t: float = cut["t"]
	if t > 0.8 and (inp.get("atk", false) or inp.get("skip", false)) and bot == null:
		if float(cut["blink_t"]) < 0.0:
			_intro_skip()
		else:
			_intro_end()
		return
	gojo.rig.visible = t < 1.6 and float(cut["blink_t"]) < 0.0
	gojo.rotation.y = gojo.yaw
	gojo.rig.animate(dt)
	sukuna.rig.animate(dt)
	sukuna.physics(dt)
	_projectiles(dt)
	if float(cut["blink_t"]) < 0.0:
		if t >= 1.6 and gojo.action == "" and not cut["fired"]:
			gojo.start_action("purple")
			hud.subtitle("九纲、偏光、乌与声明、表里之间——", 1.2, Color(0.85, 0.75, 1.0))
			Sfx.play("purple_charge", 2.0)
		if gojo.action == "purple":
			gojo.action_t += dt
			if not cut["fired"]:
				purple_charge_fx(gojo, gojo.action_t)
		if t >= 2.85 and not cut["fired"]:
			cut["fired"] = true
			gojo._action_flags["fired"] = gojo.action_t
			hud.subtitle("虚式「茈」", 1.0, Color(0.9, 0.7, 1.0))
			spawn_purple(gojo, true)
		if cut["fired"] and float(cut["hit_t"]) < 0.0:
			if cut.has("sk_hit_t"):
				cut["hit_t"] = float(cut["sk_hit_t"])
			elif not projectiles.any(func (p: Dictionary) -> bool: return p.get("intro", false)):
				cut["hit_t"] = t
		if float(cut["hit_t"]) >= 0.0 and t >= float(cut["hit_t"]) + 1.3:
			_intro_blink()
	elif t >= float(cut["blink_t"]) + 0.25 and not cut.get("line", false):
		cut["line"] = true
		hud.subtitle("五条悟：放心吧，我是最强的。", 1.8, Color(0.8, 0.9, 1.0))
	if float(cut["blink_t"]) >= 0.0 and t >= float(cut["blink_t"]) + 1.5:
		_intro_end()
func _intro_blink() -> void:
	cut["blink_t"] = cut["t"]
	gojo.end_action()
	fx.flash(gojo.center(), Color(0.7, 0.85, 1.0, 0.8), 1.4, 0.25)
	var away:= Vector3(gojo.position.x - sukuna.position.x, 0, gojo.position.z - sukuna.position.z)
	away = away.normalized() if away.length() > 0.5 else Vector3.BACK
	var p:= arena.push_out(Vector3(sukuna.position.x, 0, sukuna.position.z) + away * 20.0, 0.6)
	gojo.position = Vector3(p.x, 0.0, p.z)
	gojo.vel = Vector3.ZERO
	var to:= sukuna.position - gojo.position
	gojo.look_yaw = atan2(to.x, to.z)
	gojo.look_pitch = 0.0
	gojo.yaw = gojo.look_yaw
	gojo.rig.visible = false
	fx.flash(gojo.center(), Color(0.7, 0.85, 1.0, 0.8), 1.4, 0.25)
	fx.dust(gojo.position + Vector3(0, 0.3, 0), Color(0.6, 0.6, 0.65, 0.6))
	Sfx.play("blink", 2.0)
	shake = maxf(shake, 0.4)
func _intro_skip() -> void:
	var hit: bool = cut.has("sk_hit_t")
	for p in projectiles:
		if p.get("intro", false):
			hit = hit or sukuna in (p["hit"] as Array)
			(p["vis"] as Dictionary)["life"] = 0.0
			(p["halo"] as Dictionary)["life"] = 0.0
	projectiles = projectiles.filter(func (p: Dictionary) -> bool: return not p.get("intro", false))
	_clear_purple_charge()
	if not hit:
		_deal(sukuna, sukuna.max_hp * 0.08, "purple", Vector3.ZERO, 0.0)
		fx.burst(sukuna.center(), Color(0.7, 0.4, 1.0, 0.6), 1.0, 6.0, 0.5)
	cut["fired"] = true
	_intro_blink()
	_intro_end()
func _intro_end() -> void:
	if wheel_actor:
		gojo.rig.position = Vector3.ZERO
		gojo.rig.extras.wheel.rotation.y = 0
		summoner.lying = 1
		summoner.animate(0.1)
	gojo.end_action()
	gojo.rig.visible = false
	hud.letterbox(false)
	if gojo.kit != "gojo":
		_tips_for_kit()
	hud.announce("开战", Color(1, 1, 1), 80, 1.0)
	state = "fight"
	hud.reset_input()
	Sfx.bgm_play()
	cut = {}
const KIT_TIPS:= {
	"mai":"六发打空后可构筑第七弹，或装填新弹巢",
	"utahime":"在禁区内击掌或普攻，完整仪式进一步扩大增幅",
	"naoya":"投射接近，触帧定格，再用高速连打",
	"gojo_school":"苍牵引对手 · 落花之情迎击斩击和近身攻击",
	"choso":"穿血命中凝聚血珠 · 靠近后用超新星，赤鳞强化近战",
	"uro":"扭空偏转正面攻击 · 长按飞行，近身用宇守罗弹",
	"ryu":"用爆射和近战积蓄输出，极射可贯穿建筑",
	"kurourushi":"虫群附身后接土中蠕定，烂生刀命中后延迟孵化",
	"mahoraga":"调伏仪式 · 伏黑惠假死，击败宿傩。法轮每转再生，四转完全适应。",
	"shoko":"正能量输出 · 近身更强，按「再生」持续减伤回血",
	"inumaki":"先用「别动」定身接「压溃」，留意喉咙负担，按「润喉」恢复",
	"yutajo": "咒言录音 · 按「录音」定住对手，接虚式「茈」",
	"yuji": "黑闪判定最宽 · 拳头造成灵魂伤：宿傩的反转治不回来",
	"yuta": "先按「里香」完全显现，里香在场时「纯爱」才能发射",
	"kashimo": "打中就积蓄电荷，「放电」必中 ·「琥珀」一生一次，时间到即死",
	"higuruma": "开局就能开庭，但罪证越多越可能判「死刑」：处刑人之剑砍中即死",
	"maki": "零咒力：没有黑闪 ·「龙骨」按住格挡、松开把挡下的力道打回去",
	"todo": "「换位」与宿傩互换位置，打断他正在放的招",
	"sukuna_yuji": "解远、捌近（按对手体力计伤）· 领域和对手相撞时比拼手指数",
	"sukuna_megumi": "世界斩开局就能放 ·「魔虚罗」召唤为己方作战 20 秒",
	"sukuna_true": "四臂：解一次两道、捌连斩两次 · 腹部的嘴咏唱：世界斩几乎不用等，冷却 25 秒",
	"megumi": "先放「玉犬」一起打 · 魔虚罗未调伏：20 秒后它会转而攻击你",
	"angel": "按住飞翔上升 · 每一掌都能打断宿傩的术式 · 雅各布的天梯开局就能放",
	"toji": "天逆鉾刺中能强制解除伏魔御厨子 · 万里锁把宿傩拽到面前",
}
func _tips_for_kit() -> void:
	hud.subtitle(str(KIT_TIPS.get(gojo.kit, "")), 3.6, Color(1, 0.95, 0.6))
func _begin_cut(kind: String, dur: float) -> void:
	if gojo.repair_t >= 0.0:
		on_repair_roll(gojo)
		gojo.repair_t = -1.0
		if not gojo.alive:
			_finish(false)
			return
	hud.reset_input()
	state = "cutscene"
	cut = {"kind": kind, "t": 0.0, "dur": dur}
	hud.letterbox(true)
	if gojo.action in ["blue_max", "red_max"]:
		max_release(gojo)
	_clear_transients()
	if gojo.action in ["atk", "blink", "blue_max", "red_max"]:
		gojo.end_action()
	gojo.vel.y = minf(gojo.vel.y, 0.0)
	for e in enemies:
		if e.action != "summon" and e.action != "rct":
			e.end_action()
			e.armor = false
func _clear_transients(keep_player:= false) -> void:
	if not keep_player:
		roster.clear()
	var kept_p: Array[Dictionary] = []
	for p in projectiles:
		if keep_player and int(p.get("team", 1)) == 0:
			kept_p.append(p)
			continue
		(p["vis"] as Dictionary)["life"] = 0.0
		if p.has("halo"):
			(p["halo"] as Dictionary)["life"] = 0.0
		if p.has("shell"):
			(p["shell"] as Dictionary)["life"] = 0.0
	projectiles = kept_p
	var kept_z: Array[Dictionary] = []
	for z in zones:
		if keep_player and z["kind"] in ["blue", "blue_max", "red_max"]:
			kept_z.append(z)
			continue
		if z.get("transfer", false):
			continue
		(z["core"] as Dictionary)["life"] = 0.0
		if z.has("halo"):
			(z["halo"] as Dictionary)["life"] = 0.0
		if z.has("shell"):
			(z["shell"] as Dictionary)["life"] = 0.0
	zones = kept_z
	if not keep_player:
		_clear_purple_charge()
	counter_window = false
func _cutscene(dt: float) -> void:
	cut["t"] += dt
	var t: float = cut["t"]
	gojo.rig.run_amt = 0.0
	gojo.rig.pose(gojo.rig.base_pose, 8.0)
	gojo.rig.animate(dt)
	gojo.physics(dt)
	for e in enemies:
		if e.action in ["summon", "rct"] or (e == mahoraga and mahoraga._rising > 0.0):
			e.call("tick", dt)
		else:
			e.rig.run_amt = 0.0
			e.rig.pose(e.rig.base_pose, 8.0)
			e.rig.animate(dt)
			e.physics(dt)
	if cut["kind"] == "summon" and t >= 1.4 and mahoraga == null:
		_spawn_mahoraga()
	if t >= cut["dur"]:
		hud.letterbox(false)
		state = "fight"
		hud.reset_input()
		cut = {}
func cycle_view() -> void:
	if lab and lab.piloting:
		lab.pilot(false)
		return
	view_mode = (view_mode+1)%3
	if view_mode==View.SECOND:
		_face_observer()

func toggle_lock() -> void:
	if view_mode==View.FIRST:
		return
	view_locked[view_mode] = not view_locked[view_mode]
	if view_mode==View.SECOND:
		_face_observer()

func _observer_eye() -> Vector3:
	return sukuna.position+Vector3.UP*(sukuna.height*0.91)

func _face_observer() -> void:
	var v:= (gojo.center()-_observer_eye()).normalized()
	if v.length_squared()>0.1:
		observer_yaw = atan2(v.x,v.z)
		observer_pitch = clampf(asin(clampf(v.y,-1,1)),-1.52,1.52)

func _view_input(inp: Dictionary) -> void:
	if view_mode==View.FIRST or (view_mode==View.THIRD and not view_locked[view_mode]):
		return
	var aim:= (sukuna.center()-gojo.eye()).normalized()
	if Vector2(aim.x,aim.z).length_squared()>0.00001:
		gojo.look_yaw = atan2(aim.x,aim.z)
	gojo.look_pitch = clampf(asin(clampf(aim.y,-1,1)),-1.25,1.25)
	if view_mode==View.SECOND:
		if view_locked[view_mode]:
			_face_observer()
		else:
			var drag: Vector2 = inp.get("look",Vector2.ZERO)
			observer_yaw -= drag.x
			observer_pitch = clampf(observer_pitch-drag.y,-1.52,1.52)
	inp.look = Vector2.ZERO

func _follow_camera() -> Vector3:
	var anchor:= gojo.eye()
	var side:= Vector3(-cos(gojo.look_yaw),0,sin(gojo.look_yaw))
	# Move closer to shoulder height as the player zooms in. Scale the
	# side offset with the lens so a narrow FOV keeps the character in shot.
	var distance:= Settings.follow_distance
	var lens:= tan(deg_to_rad(Settings.view_fov[View.THIRD]*0.5))
	var offset:= minf(0.82,distance*lens*0.42)
	var height:= clampf(distance*0.15-0.76,-0.55,0.38)
	var end:= anchor-gojo.aim_dir()*distance+side*offset+Vector3.UP*height
	end.y = maxf(0.42,end.y)
	var dir:= anchor.direction_to(end)
	var wall:= arena.find_building(anchor,dir,anchor.distance_to(end)+0.2)
	if wall>=0:
		end = anchor+dir*maxf(0.1,arena._ray_box(wall,anchor,dir)-0.24)
	return end

func _camera(rdt: float) -> void:
	if state=="fight" or view_mode==View.SECOND:
		sukuna.rig.visible = not (state=="fight" and view_mode==View.SECOND)
	if state=="fight":
		gojo.rig.visible = view_mode!=View.FIRST
	var kind: String = cut.get("kind", "")
	shake = maxf(0.0, shake - rdt * 2.6)
	_fov_kick = maxf(0.0, _fov_kick - rdt * 1.2)
	var sh:= Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * shake * shake * 0.09
	var fp:= false
	var pos:= _cam_pos
	var look:= _cam_look
	var snap_cam:= false
	if state == "intro" and cut.get("kind", "") == "intro_kit":
		var tk: float = cut.get("t", 0.0)
		var fk:= gojo.forward()
		var sk_side:= fk.cross(Vector3.UP)
		snap_cam = true
		if wheel_actor:
			if tk<1.4:
				look = summoner.position+Vector3.UP*1.37
				pos = look+fk*(3.0-0.48*tk)+sk_side*0.75
			elif tk<3.55:
				look = gojo.position+Vector3.UP*lerpf(0.8,2.2,smoothstep(1.4,2.65,tk))-sk_side*0.6
				pos = gojo.position+fk*6.4+sk_side*(tk-2.25)*2.1+Vector3.UP*0.92
			else:
				pos = gojo.position-fk*3.8+sk_side*2.3+Vector3.UP*3
				look = sukuna.center()
			cam.fov = 56
		elif tk < 1.5:
			var k:= clampf(tk / 1.5, 0.0, 1.0)
			pos = gojo.position + fk * (4.2 - 0.6 * k) + sk_side * 1.4 + Vector3(0, 0.7 + 0.5 * k, 0)
			look = gojo.center() + Vector3(0, 0.35, 0)
			cam.fov = 55.0
		else:
			var k2:= clampf((tk - 1.5) / 1.5, 0.0, 1.0)
			pos = gojo.eye() - fk * (2.6 - 0.8 * k2) + sk_side * 0.9 + Vector3(0, 0.35, 0)
			look = sukuna.center()
			cam.fov = 58.0
	elif state == "intro":
		var t: float = cut.get("t", 0.0)
		var f:= Vector3(sukuna.position.x - gojo.position.x, 0, sukuna.position.z - gojo.position.z)
		f = f.normalized() if f.length() > 0.1 else Vector3.FORWARD
		var side:= f.cross(Vector3.UP)
		var roof: Dictionary = cut.get("roof", {})
		snap_cam = true
		if float(cut.get("blink_t", -1.0)) >= 0.0 or (t >= 1.6 and not cut.get("fired", false)):
			fp = true
		elif t < 0.8:
			var k:= clampf(t / 0.8, 0.0, 1.0)
			pos = gojo.position + f * 11.0 + side * 6.0 + Vector3(0, -1.5 + 3.0 * k, 0)
			look = gojo.position + Vector3(0, 4.2, 0)
			pos.y = maxf(pos.y, 1.2)
			cam.fov = 58.0
		elif t < 1.6:
			var k2:= clampf((t - 0.8) / 0.8, 0.0, 1.0)
			pos = gojo.eye() - f * (4.6 - 1.2 * k2) + side * 1.7 + Vector3(0, 0.9, 0)
			look = sukuna.center().lerp(gojo.eye() + gojo.aim_dir() * 40.0, 0.3)
			cam.fov = 60.0
		elif cut.has("impact_at"):
			var at: Vector3 = cut["impact_at"]
			pos = at - f * 4.0 + side * 11.0 + Vector3(0, 3.2, 0)
			look = sukuna.center()
			cam.fov = 64.0
		else:
			var ip: Dictionary = {}
			for p in projectiles:
				if p.get("intro", false):
					ip = p
			if not ip.is_empty():
				var d:= (ip["vel"] as Vector3).normalized()
				var sd:= d.cross(Vector3.UP).normalized()
				pos = (ip["pos"] as Vector3) - d * 18.0 + Vector3(0, 6.0, 0) + sd * 5.0
				look = (ip["pos"] as Vector3) + d * 14.0
				cut["chase_last"] = pos
			else:
				pos = cut.get("chase_last", sukuna.center() + f * -16.0 + Vector3(0, 6, 0))
				look = sukuna.center()
			cam.fov = 68.0
	elif state == "cutscene" and kind in ["summon", "world"]:
		var t2: float = cut["t"]
		var ang:= sukuna.yaw + 0.5 + t2 * 0.12
		pos = sukuna.position + Vector3(sin(ang) * 7.5, 2.6, cos(ang) * 7.5)
		look = sukuna.center() + (Vector3(- sukuna.forward().z, 0, sukuna.forward().x) * 2.0 if mahoraga else Vector3.ZERO)
		cam.fov = 62.0
	elif state=="end" and not _won and sukuna.alive and _end_t>1.6:
		vm.visible=false
		var facing:=sukuna.flat_dir_to(gojo.position)
		if facing.length()<0.2:
			facing=Vector3.FORWARD
		var eye:=sukuna.center()+Vector3.UP*0.35
		var target:=eye+facing*0.36
		var offset:=facing.rotated(Vector3.UP,0.72)*4.25+Vector3.UP*0.35
		var focus:=clampf((_end_t-1.6)/0.75,0,1)
		var origin:=gojo.position+Vector3.UP*0.5
		pos=origin.lerp(eye+offset,focus)
		look=target
		cam.fov=65.0
	elif state == "end" and not _won and death_kind != "":
		vm.visible = false
		cam.fov = 75.0
		cam.global_transform = _death_camera(_end_t)
		cam.global_position += sh
		_death_overlays(_end_t)
		_cam_pos = cam.global_position
		_cam_look = cam.global_position - cam.global_transform.basis.z * 5.0
		cam_fwd = Vector3(sin(gojo.look_yaw), 0, cos(gojo.look_yaw))
		cam_right = Vector3(- cos(gojo.look_yaw), 0, sin(gojo.look_yaw))
		return
	elif state == "end" and not _won:
		var k3:= clampf(_end_t / 1.2, 0.0, 1.0)
		pos = gojo.position + Vector3(0, lerpf(1.74, 0.35, k3), 0)
		look = pos + gojo.aim_dir().slerp(Vector3.UP, k3 * 0.6) * 5.0
		cam.fov = 75.0
	elif state=="fight" and view_mode!=View.FIRST:
		snap_cam = true
		cam.fov = Settings.view_fov[view_mode] - 6.0*_fov_kick
		if view_mode==View.THIRD:
			pos = _follow_camera()
			look = sukuna.center() if view_locked[view_mode] else gojo.eye()+gojo.aim_dir()*12
			gojo.rig.visible = pos.distance_to(gojo.eye())>0.66
		else:
			if view_locked[view_mode]:
				_face_observer()
			pos = _observer_eye()
			look = pos+Vector3(sin(observer_yaw)*cos(observer_pitch),sin(observer_pitch),cos(observer_yaw)*cos(observer_pitch))*5
	else:
		fp = true
	if fp:
		var bob:= Vector3(0, sin(t_total * 9.0) * 0.03 * gojo.move_world.length(), 0)
		cam.fov = (Settings.view_fov[View.FIRST] if state=="fight" else 75.0) - 10.0 * _fov_kick
		cam.global_transform = Transform3D(Basis.looking_at(gojo.aim_dir(), Vector3.UP), gojo.eye() + bob + sh)
		_cam_pos = cam.global_position
		_cam_look = cam.global_position + gojo.aim_dir() * 10.0
		vm.visible = gojo.alive and not gojo.immobile
		vm.update(rdt, gojo)
	else:
		vm.visible = false
		var k2:= 1.0 - exp(-4.0 * rdt) if state != "end" and not snap_cam else 1.0
		_cam_pos = _cam_pos.lerp(pos, k2)
		_cam_look = _cam_look.lerp(look, minf(1.0, k2 * 1.5))
		cam.global_position = _cam_pos + sh
		var camera_dir:= cam.global_position.direction_to(_cam_look)
		if not camera_dir.is_zero_approx():
			cam.look_at(_cam_look, Vector3.UP if absf(camera_dir.y)<0.99999 else Vector3.FORWARD)
	cam_fwd = Vector3(sin(gojo.look_yaw), 0, cos(gojo.look_yaw))
	cam_right = Vector3(- cos(gojo.look_yaw), 0, sin(gojo.look_yaw))
func _on_player_killed(kind: String, src: Fighter) -> void:
	if kind=="life":
		death_kind = "life"
	elif kind == "world":
		death_kind = "world"
	elif kind == "repair":
		death_kind = "repair"
	elif kind == "amber":
		death_kind = "amber"
	elif src != null and src == mahoraga:
		death_kind = "maho"
	elif kind == "fuga":
		death_kind = "fire"
	elif kind == "shrine":
		death_kind = "shrine"
	elif kind == "dismantle":
		death_kind = "cut"
	else:
		death_kind = "beaten"
	stats["death_cause"] = stats.get("death_cause", death_kind) if kind in ["repair", "amber"] else death_kind
	_death_src = src
	_death_fwd = Vector3(sin(gojo.look_yaw), 0, cos(gojo.look_yaw))
	var floor_y:= gojo.position.y if gojo.supported else 0.0
	_death_base = Vector3(gojo.position.x, floor_y, gojo.position.z)
	_death_alt = gojo.position.y - floor_y
	gojo.hover = false
	gojo.flying = false
	gojo.vel = Vector3.ZERO
	if death_kind == "world":
		gojo.rig.visible = true
		(gojo.rig.joints["spine"] as Node3D).visible = false
		gojo.rig.lying = 0.0
		gojo.position.y = 0.0
		var cap:= MeshInstance3D.new()
		cap.mesh = MeshKit.new().cyl(Transform3D(), 0.19, 0.19, 0.03, 10, Color(0.55, 0.0, 0.03)).commit()
		cap.material_override = Rig.make_material(false)
		cap.position = Vector3(0, 0.1, 0)
		(gojo.rig.joints["hips"] as Node3D).add_child(cap)
		_cut_cap = cap
		hud.slash_mark()
		hud.screen_flash(Color(1, 1, 1, 0.8), 0.25)
	elif death_kind == "repair":
		hud.fade(Color(1, 1, 1), 0.0)
	Sfx.play("break" if death_kind in ["world", "shrine"] else "heavy", 4.0, 0.7)
static func _ease(a: float, b: float, t: float) -> float:
	var k:= clampf((t - a) / maxf(b - a, 0.001), 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)
func _death_camera(t: float) -> Transform3D:
	var fwd:= _death_fwd
	var back:= - fwd
	var right:= Vector3(- fwd.z, 0, fwd.x)
	var base:= _death_base
	var pos:= base + Vector3(0, 1.74, 0)
	var dir:= fwd
	var roll:= 0.0
	match death_kind:
		"life":
			var down:= _ease(0,1.2,t)
			pos = base+Vector3.UP*(1.74-1.46*down)
			roll = 1.3*down
			dir = fwd.rotated(right,0.32*down)
			hud.fade(Color("141320"),0.9*_ease(1.35,3.2,t))
		"world":
			var e:= _ease(0.2, 1.4, t)
			pos = base + back * (1.2 * e) + Vector3(0, 1.74 - 1.5 * e * e, 0)
			dir = fwd.rotated(right, 1.35 * e)
			if t > 1.4:
				pos.y += absf(sin((t - 1.4) * 14.0)) * 0.08 * maxf(0.0, 1.0 - (t - 1.4) * 3.0)
			var legs:= base + Vector3(0, 0.75, 0)
			dir = dir.slerp((legs - pos).normalized(), _ease(1.8, 3.0, t))
			roll = 0.25 * _ease(1.8, 3.0, t)
		"maho":
			var e2:= _ease(0.0, 0.8, t)
			pos = base + back * 5.5 * e2 + Vector3(0, 1.74 + 1.2 * sin(PI * e2) - 1.45 * e2, 0)
			roll = 1.3 * e2
			dir = fwd.rotated(right, 0.5 * sin(PI * e2 * 2.0))
			if mahoraga and t > 1.0:
				var head:= mahoraga.position + Vector3(0, 3.2, 0)
				dir = dir.slerp((head - pos).normalized(), _ease(1.0, 2.0, t))
				roll = lerpf(1.3, 0.5, _ease(1.0, 2.0, t))
		"beaten":
			var e3:= _ease(0.0, 0.9, t)
			pos = base + back * (6.5 * e3 + 1.2 * _ease(0.9, 1.4, t)) + Vector3(0, 1.74 + 1.5 * sin(PI * e3) - 1.5 * e3, 0)
			dir = fwd.rotated(right, - TAU * 1.15 * e3)
			if t > 1.4:
				var face:= sukuna.center() + Vector3(0, 0.6, 0) if sukuna.alive else pos + Vector3.UP
				dir = Vector3.UP.slerp((face - pos).normalized(), _ease(1.8, 2.8, t))
		"fire":
			pos = base + Vector3(0, 1.74 - 0.7 * _ease(0.0, 0.6, t) - 0.7 * _ease(0.9, 1.7, t), 0)
			dir = fwd.rotated(right, -0.35 * _ease(0.0, 0.6, t))
			roll = 1.4 * _ease(0.9, 1.7, t)
		"shrine":
			var jit:= Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.03 * (1.0 - _ease(0.0, 1.2, t))
			pos = base + Vector3(0, 1.74 - 0.75 * _ease(0.4, 1.0, t) - 0.6 * _ease(1.3, 2.0, t), 0) + jit
			dir = fwd.rotated(right, -1.2 * _ease(1.3, 2.0, t))
		"cut":
			pos = base + Vector3(0, 1.74 - 1.4 * _ease(0.3, 1.3, t), 0)
			roll = -1.45 * _ease(0.3, 1.3, t)
			dir = fwd.rotated(right, -0.2 * _ease(0.3, 1.3, t))
		"amber":
			var jt:= Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.02 * (1.0 - _ease(0.0, 1.6, t))
			pos = base + Vector3(0, 1.74 - 0.75 * _ease(0.2, 0.9, t) - 0.7 * _ease(1.3, 2.2, t), 0) + jt
			dir = fwd.rotated(right, -0.4 * _ease(0.2, 0.9, t) - 0.8 * _ease(1.3, 2.2, t))
			roll = 0.5 * _ease(1.3, 2.2, t)
		"repair":
			pos = base + Vector3(0, 1.74 - 1.2 * _ease(0.4, 2.0, t), 0)
			dir = fwd.rotated(right, -0.9 * _ease(0.4, 2.0, t))
			roll = 0.3 * _ease(0.4, 2.0, t)
	pos.y += _death_alt * (1.0 - _ease(0.0, 0.55, t))
	var b:= Basis.looking_at(dir.normalized(), Vector3.UP if absf(dir.normalized().y) < 0.98 else fwd)
	b = b * Basis(Vector3.FORWARD, roll)
	return Transform3D(b, pos)
func _death_overlays(t: float) -> void:
	match death_kind:
		"amber":
			hud.fade(Color(0.55, 0.8, 1.0), 0.45 * _ease(0.0, 0.8, t) * (1.0 - _ease(1.6, 2.4, t)) + 0.8 * _ease(2.6, 3.8, t))
			if fmod(t, 0.12) < 0.02 and t < 2.0:
				var c:= _death_base + Vector3(0, 1.0, 0)
				fx.bolt(c, c + Vector3(randf_range(-1, 1), randf_range(0, 1.5), randf_range(-1, 1)), Roster.ELEC, 0.12, 0.8)
		"repair":
			hud.fade(Color(1, 1, 1), 0.85 * _ease(0.0, 1.5, t))
			if t > 2.4:
				hud.fade(Color(0, 0, 0), 0.9 * _ease(2.4, 3.4, t))
		"fire":
			hud.fade(Color(1.0, 0.35, 0.05), 0.35 + 0.15 * sin(t * 10.0))
		"shrine":
			hud.fade(Color(0.5, 0.0, 0.02), 0.6 * _ease(1.4, 3.2, t))
		"maho":
			if t > 2.6:
				if mahoraga and mahoraga.alive:
					mahoraga.rig.pose("sword_wind", 6.0)
				hud.fade(Color(0, 0, 0), _ease(3.1, 3.4, t))
		"beaten":
			hud.fade(Color(0, 0, 0), 0.7 * _ease(3.0, 4.2, t))
		"world":
			hud.fade(Color(0.3, 0.0, 0.0), 0.35 * _ease(2.8, 4.2, t))
		"cut":
			hud.fade(Color(0, 0, 0), 0.7 * _ease(2.4, 4.0, t))
func _on_phrase(label: String) -> void:
	if summer or gojo.kit=="mahoraga" or get_tree().paused:
		return
	if state == "fight" and not gojo.immobile:
		if gojo.mute_time>0:
			Voice.clear_progress()
			return
		gojo.chant_time = 2.6
		voiced_vow(label)
		hud.voice_phrase(label)
func _on_chant(tech: String, lv: int) -> void:
	if gojo.kit=="mahoraga" or get_tree().paused:
		return
	if state != "fight" or not gojo.alive or gojo.immobile or gojo.mute_time>0 or get_tree().paused:
		return
	if vow_window>0:
		return
	if lv==2:
		gojo.chant_time = 0
	if tech=="slash":
		if not (gojo.is_sukuna() or gojo.kit=="yuji"):
			return
		gojo.add_chant("slash",lv)
		stats["chants"] = int(stats.get("chants",0))+1
		hud.announce("完全咏唱 · 解 150%" if lv==2 else "咏唱 · 解 125%",Color("ffb596"),44,1.15)
		Sfx.play("chant",1.0)
		return
	if not gojo.is_gojo() and (tech != "domain" or (gojo.K["domain"] as Array).is_empty()):
		return
	if tech in ["blue", "red", "purple"] and chant_on_field(tech, lv) > 0:
		var col0:= {"blue": BLUE, "red": RED, "purple": PURPLE} [tech] as Color
		hud.announce(("完全咏唱 · " if lv == 2 else "咏唱 · ") + str(Voice.NAMES[tech]) + " —— 扩大输出", col0.lightened(0.35), 50 if lv == 2 else 44, 1.3)
		Sfx.play("perfect", 2.0, 1.3 if lv == 2 else 1.1)
		stats["chants"] = int(stats.get("chants", 0)) + 1
		stats["chant_boosts"] = int(stats.get("chant_boosts", 0)) + 1
		return
	var had:= int(gojo.chant.get(tech, {"lv": 0})["lv"])
	gojo.add_chant(tech, lv)
	if lv <= had:
		return
	var name: String = roster.domain_name() if tech == "domain" else Voice.NAMES[tech]
	var col:= {"blue": BLUE, "red": RED, "purple": PURPLE, "domain": Color(0.85, 0.9, 1.0)} [tech] as Color
	hud.announce(("完全咏唱 · " if lv == 2 else "咏唱 · ") + name, col.lightened(0.35), 52 if lv == 2 else 44, 1.3)
	Sfx.play("perfect", 0.0, 1.3 if lv == 2 else 1.1)
	stats["chants"] = int(stats.get("chants", 0)) + 1
func chant_on_field(tech: String, lv: int) -> int:
	var objs: Array[Dictionary] = []
	for z in zones:
		if z.get("cancel", false) or z.get("fused", false) or float(z["t"]) >= float(z["life"]):
			continue
		if (tech == "blue" and z["kind"] in ["blue", "blue_max"]) or (tech == "red" and z["kind"] == "red_max" and z["held"]):
			objs.append(z)
	for p in projectiles:
		if int(p.get("team", 1)) == 0 and p["kind"] == tech:
			objs.append(p)
	var n:= 0
	for d in objs:
		var had: int = d.get("chant_lv", 0)
		if lv <= had:
			continue
		var b0: float = d.get("chant_boost", 1.0)
		var b1:= minf(2.25, b0 * chant_pow(lv) / chant_pow(had))
		d["chant_lv"] = lv
		var f:= b1 / b0
		if f <= 1.0001:
			continue
		d["chant_boost"] = b1
		d["pow"] = float(d.get("pow", 1.0)) * f
		if d.has("vis") and d.has("kind") and d["kind"] in ["red", "purple"]:
			d["r"] = float(d["r"]) * f
			if d.has("s"):
				d["s"] = float(d["s"]) * f
			if d.has("k"):
				d["k"] = float(d["k"]) * f
			if d.has("vis_r"):
				d["vis_r"] = float(d["vis_r"]) * f
			else:
				((d["vis"] as Dictionary)["mi"] as MeshInstance3D).scale *= f
			if d["kind"] == "red":
				d["life"] = float(d["t"]) + (float(d["life"]) - float(d["t"])) * f
			fx.ring(d["pos"], (RED if tech == "red" else PURPLE).lightened(0.4), 0.5, float(d["r"]) * 2.5, 0.35, cam.global_position - (d["pos"] as Vector3))
		else:
			d["boost"] = float(d.get("boost", 1.0)) * f
			if d.has("grow"):
				d["grow"] = float(d["grow"]) * f
			if d.has("r"):
				d["r"] = float(d["r"]) * f
			if d["kind"] == "blue" or (d["kind"] == "blue_max" and not d["held"]):
				d["life"] = float(d["t"]) + (float(d["life"]) - float(d["t"])) * f
			else:
				d["dur"] = float(d.get("dur", 1.0)) * f
			fx.ring(d["pos"], (BLUE if tech == "blue" else RED).lightened(0.4), 0.5, 4.0 * f, 0.35, cam.global_position - (d["pos"] as Vector3))
		n += 1
	if lv >= 2 and not objs.is_empty():
		Voice.spend(tech)
		for d in objs:
			d["chant_lv"] = 0
	if n > 0:
		shake = maxf(shake, 0.5)
	return n
func _use_chant(tech: String) -> int:
	var lv:= gojo.take_chant(tech)
	if lv > 0:
		Voice.spend(tech)
		stats["chants_used"] = int(stats.get("chants_used", 0)) + 1
	return lv
static func chant_pow(lv: int) -> float:
	return [1.0, 1.25, 1.5][clampi(lv, 0, 2)]
func on_burnout_end(_repaired: bool) -> void:
	hud.toast("术式恢复 · 无下限重新运转" if gojo.is_gojo() else "术式恢复")
	Sfx.play("perfect", 2.0)
func on_repair_begin(g: Gojo) -> void:
	if not sukuna.knows_repair and sukuna_sees_gojo():
		sukuna.knows_repair = true
		hud.subtitle("宿傩看着你破坏大脑、修复术式……（他学会了）", 2.4, Color(1, 0.6, 0.6))
		stats["repair_seen"] = true
	if g.is_sukuna():
		hud.announce("反转术式 · 修复熔断", Color(0.55, 1, 0.84), 48, 1.2)
		Sfx.play("brain", 2.0)
		return
	var p:= g.repair_death_chance()
	hud.announce("破坏大脑", Color(1, 0.3, 0.3), 64, 1.4)
	hud.subtitle("用反转术式破坏并修复烧坏的大脑……死亡率 %d%%" % int(round(p * 100.0)), 1.6, Color(1, 0.6, 0.6))
	hud.screen_flash(Color(0.6, 0.0, 0.0, 0.45), 1.3)
	Sfx.play("brain", 6.0)
	Settings.buzz(60)
func on_repair_roll(g: Gojo) -> void:
	if not g.alive or g.repair_t < 0.0 or g.burnout <= 0.0 or state != "fight":
		return
	if g.is_sukuna():
		g.burnout = 0.0
		g.repair_streak += 1
		stats["repairs"] += 1
		hud.announce("术式恢复 · 领域可再次展开", Color(0.65, 1, 0.85), 46, 1.6)
		hud.subtitle("领域槽满后按「领域」", 1.8)
		Sfx.play("heal", 4.0)
		return
	var p:= g.repair_death_chance()
	var roll:= rule_rng.randf()
	stats["repairs"] += 1
	var rolls: Array = stats.get("repair_rolls", [])
	rolls.append([snappedf(p, 0.01), snappedf(roll, 0.001)])
	stats["repair_rolls"] = rolls
	if roll < p:
		stats["death_cause"] = "repair"
		_on_player_killed("repair", null)
		hud.announce("修复失败", Color(1, 0.15, 0.15), 76, 2.0)
		hud.screen_flash(Color(0.5, 0.0, 0.0, 0.9), 1.5)
		Sfx.play("break", 6.0, 0.6)
		g.hp = 0.0
		g.die()
	else:
		g.burnout = 0.0
		g.repair_streak += 1
		hud.announce("修复成功 · 术式恢复", Color(0.7, 1.0, 0.85), 60, 1.6)
		hud.subtitle("下次修复死亡率：%d%%" % int(round(g.repair_death_chance() * 100.0)), 2.2, Color(1, 0.8, 0.7))
		hud.screen_flash(Color(1, 1, 1, 0.5), 0.3)
		Sfx.play("heal", 6.0, 1.2)
		Settings.buzz(40)
func on_blink(from: Vector3, to: Vector3) -> void:
	fx.flash(from + Vector3(0, 1.0, 0), Color(0.5, 0.8, 1.0, 0.6), 0.9, 0.2)
	fx.flash(to + Vector3(0, 1.0, 0), Color(0.6, 0.9, 1.0, 0.7), 0.7, 0.2)
	fx.slash((from + to) * 0.5 + Vector3(0, 1.0, 0), to - from, Color(0.5, 0.8, 1.0, 0.5), from.distance_to(to), 0.25, 0.18)
	Sfx.play("blink", -2.0)
var _fly_tip:= false
func on_takeoff(g: Gojo) -> void:
	if not _fly_tip:
		_fly_tip = true
		hud.prompt("长按上升，松开后轻点悬浮，再点下降", 3.4)
	fx.ring(g.position + Vector3(0, 0.1, 0), Color(0.6, 0.85, 1.0, 0.8), 0.5, 3.0, 0.4)
	fx.dust(g.position + Vector3(0, 0.2, 0))
	Sfx.play("blink", 0.0, 0.7)
func on_player_healed() -> void:
	hud.screen_flash(Color(0.55, 1.0, 0.7, 0.3), 0.5)
	fx.ring(gojo.position + Vector3(0, 0.1, 0), Color(0.6, 1.0, 0.8, 0.8), 0.6, 3.2, 0.6)
	fx.ring(gojo.center(), Color(0.45, 1.0, 0.85, 0.85), 0.35, 2.4, 0.48)
	fx.sparks(gojo.center(), Color(0.55, 1.0, 0.8), 0.9)
	hud.announce("反转术式", Color(0.7, 1.0, 0.85), 44, 1.0)
	vm.wound("l", 0.0)
	vm.wound("r", 0.0)
func enemy_say(text: String, dur: float) -> void:
	if training:
		return
	hud.subtitle("宿傩：%s" % text, dur, Color(1, 0.65, 0.4))
	hud.announce(text, Color(1, 0.5, 0.25), 56, dur)
func _perf_sample(rdt: float) -> void:
	if _perf["decided"] or Settings.quality >= 0 or bot != null or state != "fight" or DisplayServer.get_name() == "headless" or get_tree().paused:
		return
	_perf["t"] += rdt
	if _perf["t"] < 2.0:
		return
	_perf["frames"] += 1
	_perf["time"] += rdt
	if _perf["time"] >= 4.0:
		var fps: float = _perf["frames"] / _perf["time"]
		var q:= Settings.effective_quality()
		var cap:= float(Settings.fps_cap)
		if fps < cap * 0.85 and q > 0:
			Settings.auto_level = q - 1
			main.apply_quality(false)
			hud.toast("自动画质：%s（%d FPS）" % [Settings.QUALITY_NAMES[q - 1], int(fps)])
			_perf["t"] = 0.0
			_perf["frames"] = 0
			_perf["time"] = 0.0
		elif fps < cap * 0.7 and q == 0 and Settings.render_scale_override == 0.0:
			Settings.render_scale_override = 0.5
			main.apply_quality(false)
			hud.toast("自动画质：降低分辨率（%d FPS）" % int(fps))
			_perf["decided"] = true
		else:
			Settings.auto_level = q
			_perf["decided"] = true

var _recheck:= 0.0
var _last_risk:= 0.0
var initial_kit:= ""
var old_vm: Viewmodel
var danger_rng:= RandomNumberGenerator.new()
var _burst_memory:= 0.0
func restart_chance() -> float:
	var fraction:= sukuna.hp/sukuna.max_hp
	if sukuna.reformed or not sukuna.alive or fraction>0.38 or not gojo.alive:
		return 0.0
	var total:= 0
	var free:= 0
	var usable:= 0
	for key: String in ["blue","red","purple","sdomain","domain","blink","heal"]:
		if not gojo.has_slot(key):
			continue
		total += 1
		if float(gojo.cd.get(key,0.0)) <= 0.0:
			free += 1
			if gojo.ready_for(key):
				usable += 1
	var available:= float(free)/maxi(1,total)
	var actual:= float(usable)/maxi(1,total)
	var gone:= mahoraga != null and not mahoraga.alive
	var pressure:= clampf((0.38-fraction)/0.31,0.0,1.0)
	var lethal:= clampf(_burst_memory/maxf(sukuna.hp,1.0),0,1)
	var casting:= gojo.action in ["purple","beam","railgun","sworld","ladder","sfuga","domain","ydis"]
	var armed:= 1.0 if casting or gojo.sword_t>0 else (0.52 if gojo.ready_for("purple") else 0.0)
	var score:= 0.33*pressure + 0.15*available + 0.11*actual + 0.09*gojo.hp/gojo.max_hp + 0.105*lethal + 0.1*armed
	score += 0.21 if gone else (-0.17 if mahoraga != null and mahoraga.alive else -0.08)
	if fraction < 0.15 and gone and available>=0.5:
		score += 0.16
	if gojo.burnout>0.0 or gojo.immobile:
		score -= 0.23
	if fraction >= 0.15:
		score *= 0.05 + 0.44*pow(pressure,2)
	return clampf(score if score<0.88 else 0.88+0.11*(1.0-exp(-5.0*(score-0.88))),0.0,0.99)
func _consider_restart(dt: float) -> void:
	_burst_memory *= exp(-dt*1.3)
	_recheck = maxf(0.0,_recheck-dt)
	if sukuna.reformed or domain in ["court","clash","void"] or sukuna.action=="summon" or _summon_t>=0.0 or sukuna.phase<2:
		return
	if sukuna.phase==2 and _world_ready() and mahoraga and mahoraga.alive and domain=="" and roster.confiscated<=0.0:
		return
	var chance:= restart_chance()
	if chance <= 0 or (_recheck>0 and chance<_last_risk+0.18):
		return
	_last_risk = chance
	_recheck = 1.7 if chance>0.5 else 3.5
	if danger_rng.randf()<chance:
		restart_body(false)
func restart_body(as_player: bool) -> bool:
	if state!="fight" or domain in ["court","clash"]:
		return false
	var who: Fighter = gojo if as_player else sukuna
	if not who.alive or who.hp<=0:
		return false
	var lite:= Settings.effective_quality()==0
	if as_player:
		if gojo.kit not in ["sukuna_yuji","sukuna_megumi"] or not gojo.carrying.is_empty():
			return false
		gojo.end_action()
		gojo.kit = "sukuna_true"
		gojo.K = Kits.DEF[gojo.kit].duplicate(true)
		gojo.max_hp = float(gojo.K.hp)
		gojo.height = float(gojo.K.height)
		gojo.speed = float(gojo.K.speed)
		gojo.display_name = str(gojo.K.name)
		gojo.arm_hp = {"l":Gojo.ARM_MAX,"r":Gojo.ARM_MAX}
		gojo.ce = gojo.max_ce
		gojo.heal_t = -1
		gojo.repair_t = -1
		gojo.repair_streak = 0
		gojo.burnout = 0
		gojo.dash_t = -1
		gojo._buf.clear()
		for key in gojo.cd:
			gojo.cd[key] = 0.0
		gojo.tech = 100.0
		old_vm = vm
		old_vm.visible = false
		vm = Viewmodel.new()
		vm.build(lite,gojo.kit)
		cam.add_child(vm)
		hud.apply_kit(gojo.kit)
		stats["player_reform"] = true
	else:
		if sukuna.reformed:
			return false
		sukuna._cancel()
		sukuna.reformed = true
		sukuna.brain = 0
		sukuna.ce = sukuna.max_ce
		sukuna.recover_t = 0
		sukuna.soul = 0
		sukuna.burnout = 0
		sukuna.arm_hp = {"l":Sukuna.ARM_MAX,"r":Sukuna.ARM_MAX}
		sukuna.height = 2.1
		sukuna.phase = 3
		sukuna.think_t = 0.45
		sukuna.cd.world = maxf(3.0,sukuna.cd.world)
		sukuna.rct_used = false
		sukuna.knows_repair = true
		sukuna._light_hits = 0
		sukuna._heavy_hits = 0
		roster.rct_block = 0
		counter_window = false
		stats["soul"] = 0
		stats["enemy_reform"] = true
	who.hp = who.max_hp
	who.invuln = 0.58
	who.hitstun = 0
	who.stunned = 0
	who.vel = Vector3.ZERO
	who.hover = false
	who.armor = false
	var visible_body:= who.rig.visible
	who.rig.hide()
	who.rig.queue_free()
	who.rig = Rig.build_sukuna_true(lite)
	who.add_child(who.rig)
	who.rig.visible = visible_body
	if as_player and lab:lab.rebind()
	who.rig.pose("spread",14)
	who.rig.hit_flash(Color("ffc7a0"),0.95)
	for i in 3:
		fx.ring(who.center()+Vector3.UP*(i-1)*0.75,Color(1,0.33,0.11,0.85),0.3,3.5+i*0.6,0.48+i*0.1)
	fx.burst(who.center(),Color(0.93,0.09,0.04,0.72),0.25,3.0,0.46)
	Sfx.play("summon",2,0.73)
	hud.announce("原身重启 · 伤势全愈" if as_player else "两面宿傩 · 原身复归", Color("ffb592"),52,1.7)
	shake = 0.85
	return true


var blue_axis:= Vector2.ZERO
var blue_retry:= -1.0
var blue_dragged:= false
func blue_zone() -> Dictionary:
	for z in zones:
		if z.kind=="blue_max" and not z.get("cancel",false) and z.life>z.t:
			return z
	return {}
func blue_active() -> bool:
	return blue_zone().get("sustain",false)
func blue_title() -> String:
	var z:= blue_zone()
	if z.has("orbit"):
		return "牵引"
	return "维持" if z.get("sustain",false) else "苍"
func blue_command(inp: Dictionary, dt: float) -> void:
	if not gojo.is_gojo():
		return
	blue_axis = (inp.get("blue_axis",Vector2.ZERO) as Vector2).limit_length()
	var z:= blue_zone()
	if z.is_empty() or not z.get("sustain",false):
		blue_retry = -1
		return
	var held: bool = inp.get("blue_held",false)
	if inp.get("blue",false) and blue_retry<0:
		blue_retry = 0
		blue_dragged = false
	inp.blue = false
	inp.blue_held = false
	gojo._buf.erase("blue")
	if blue_retry<0 or z.has("orbit"):
		return
	blue_retry += dt
	if blue_axis.length_squared()>0.02:
		blue_dragged = true
	if not held:
		if not blue_dragged:
			z.cancel = true
			z.life = 0.0
			hud.prompt("苍 · 解除维持",0.8)
		blue_retry = -1
	elif blue_retry>=Gojo.HOLD and not blue_dragged:
		z.orbit = 0.0
		z.initial = z.pos
		var v: Vector3 = z.pos-gojo.position
		z.angle = atan2(v.x,v.z)
		z.sustain = false
		blue_retry = -1
		gojo.cd.blue = maxf(gojo.cd.blue,2.5)
		gojo.last_skill = "牵引·苍"
		gojo.last_skill_at = stats.time
		hud.announce("牵引 · 苍",Color("71dbff"),51,1.25)
		Sfx.play("blue",3.0,0.72)
func blue_motion(z: Dictionary,dt: float) -> void:
	if gojo.burnout>0 or gojo.immobile or not gojo.alive:
		z.cancel = true
		z.life = 0
		return
	if z.has("orbit"):
		var elapsed: float = z.orbit+dt
		z.orbit = elapsed
		var u:= clampf((elapsed-0.19)/1.55,0,1)
		var angle: float = z.angle+u*TAU
		var anchor:= gojo.position+Vector3(0,1.3,0)
		var rad:= maxf(4.4,1.6*z.r+1.0)
		var point:= anchor+Vector3(sin(angle),0.07*sin(2*angle),cos(angle))*rad
		z.pos = (z.initial as Vector3).lerp(point,smoothstep(0,0.19,elapsed))
		if fmod(elapsed,0.065)<dt:
			fx.bolt(z.pos,anchor+Vector3.UP*0.1,Color("5abaff99"),0.11,0.65)
		if u>=1:
			fx.burst(z.pos,Color("72d3ffbd"),z.r*1.7,0.05,0.31)
			z.cancel = true
			z.life = 0
			stats["orbits"] = int(stats.get("orbits",0))+1
		return
	if z.get("sustain",false):
		var factor: float = gojo.spell_rate("blue") if z.get("pledged",false) else 1.0
		gojo.spend(dt*(3.0+1.25*z.r)*factor)
		if gojo.ce<=0.001:
			z.life = 0
			z.cancel = true
			hud.prompt("咒力耗尽 · 苍消散",1.1)
			return
	if blue_axis.length_squared()>0.01:
		z.manual = true
		var right:= Vector3(-cos(gojo.look_yaw),0,sin(gojo.look_yaw))
		var p: Vector3 = z.pos+(right*blue_axis.x-Vector3.UP*blue_axis.y)*dt*14
		p.y = clampf(p.y,0.4,27.0)
		z.pos = _clear_of_eye(gojo.eye()+(p-gojo.eye()).limit_length(48),z.r*1.1+0.9)


# Contact times are simulation times. A strike only waits for a competing swing.
var pending_hits: Array[Dictionary] = []
var ce_output:= 1.0
var maho_damage:= 0.0
var player_damage:= 0.0
var enemy_damage:= 0.0
var disadvantage:= 0.0
var vow_step:= ""
var vow_window:= 0.0
var overheard:= false
var last_caster_move:= ""
var tactic:= ""
var tactic_left:= 0.0
var taunt_cd:= 0.0
var taunt_t:= 0.0
var taunt_spoke:= false
var taunt_line:= ""
var ai_boost:= 0.0
var boost_left:= 0.0
var ai_cd:= 0.0
var director = null
var talker=null
var referee=null
var book=preload("res://scripts/match_book.gd").new()
func _channel(job:String):
	var ctl=preload("res://scripts/king.gd").new()
	add_child(ctl)
	ctl.mode=job
	ctl.setup(self)
	return ctl
func can_propose() -> bool:
	var ref=referee if referee else director
	return ref!=null and not ref.disabled and (not Settings.ai_on or Settings.active("judge"))

func _imbue(who: Fighter, force: float) -> float:
	var ours:= who==gojo
	if ours and not gojo.K.ce:
		return 1.0
	var output:= (1.0 if ours else (1.12 if sukuna.reformed else 1.0))
	if ours:
		output *= roster.out_mult("melee")*gojo.power_ratio
	else:
		output *= sukuna.power_ratio
	var cost:= clampf(force*0.042*output,0.65,6.0)
	var fuel:= gojo.ce if ours else sukuna.ce
	var fill:= minf(1.0,fuel/cost)
	if ours:
		gojo.spend(cost)
		ce_output = output
	else:
		sukuna.ce = maxf(0,sukuna.ce-cost)
		sukuna.ce_rest = 0.75
	return lerpf(0.48,1.0+(output-1)*0.55,fill)

func punch(g: Gojo, m: Dictionary, bf: bool) -> bool:
	var data:= m.duplicate()
	data.dmg *= _imbue(g,m.dmg)*(0.65 if g.seal else 1.0)
	if not sukuna.alive or not sukuna.is_vulnerable() or absf(sukuna.position.y-g.position.y)>2.4:
		return player_melee(g,data,bf)
	var gap:= g.dist_to(sukuna)-sukuna.radius
	if gap>float(m.range) or (gap>0.6 and g.forward().angle_to(g.flat_dir_to(sukuna.position))>deg_to_rad(75)):
		return player_melee(g,data,bf)
	var event:= {"us":true,"when":float(stats.time),"m":data,"bf":bf,"seal":g.seal}
	if _parry(event):
		return false
	if sukuna.action in ["rush","counter","cleave"]:
		data.locked = true
		pending_hits.append(event)
		return true
	return player_melee(g,data,bf)

func _parry(ev: Dictionary) -> bool:
	for first in pending_hits:
		if first.us==ev.us or absf(first.when-ev.when)>=0.1-0.0000001:
			continue
		pending_hits.erase(first)
		var ours: Dictionary = ev if ev.us else first
		var theirs: Dictionary = first if ev.us else ev
		var broken: bool = ours.seal or theirs.seal
		var mid:= (gojo.center()+sukuna.center())*0.5
		fx.sparks(mid, Color("fff6b3"),1.25)
		fx.impact_star(mid, Color(1.0, 0.96, 0.75, 1.0), 1.2, 0.18)
		fx.ring(mid,Color("ccf9ff"),0.2,2.25,0.17,gojo.center()-mid)
		fx.ring(mid, Color("ffe899"), 0.15, 1.8, 0.16)
		sukuna.rig.parry_left=0.135
		sukuna.rig.pose("cross_block",60)
		if not broken:
			gojo.rig.parry_left=0.135
		Sfx.play("heavy",1.0,1.22)
		if broken:
			_hit_player(sukuna,theirs.h,theirs.dir)
			hud.prompt("宿傩格挡 · 结印被破",1.0)
		else:
			vm.gesture("block")
			hud.prompt("同时出拳 · 双方格挡",0.8)
		stats["parries"] = int(stats.get("parries",0))+1
		return true
	return false

func flush_hits() -> void:
	while not pending_hits.is_empty() and float(stats.time)-float(pending_hits[0].when)>=0.0999999:
		var ev: Dictionary = pending_hits.pop_front()
		if not gojo.alive or not sukuna.alive:
			continue
		if ev.us:
			player_melee(gojo,ev.m,ev.bf)
		else:
			_hit_player(sukuna,ev.h,ev.dir)

func is_chanting() -> bool:
	return gojo.chant_time>0 or gojo.action in ["vow_chant","sworld","sfuga","smaho","mahoraga","ladder"]
func signing() -> bool:
	return gojo.seal or gojo.action in ["domain","purple","blue_max","red_max"] or gojo.clash_hold!=""
func mouth_hit() -> void:
	gojo.chant_time = 0
	gojo.mute_time = 0.85
	Voice.clear_progress()
	vow_step = ""
	vow_window = 0
	if gojo.action in ["vow_chant","sworld","sfuga","smaho","mahoraga","ladder"]:
		gojo.end_action()
	hud.prompt("嘴部命中 · 咏唱中断",1.3)
	stats["chant_breaks"] = int(stats.get("chant_breaks",0))+1

func skill_state() -> Dictionary:
	var slots:= {}
	for key: String in ["blue","red","purple","sdomain","domain","heal","blink"]:
		if not gojo.has_slot(key):
			continue
		var cap: Array = Kits.BTN[gojo.kit].get(key,["反转"])
		slots[cap[0]] = [snappedf(gojo.cd.get(key,0),0.1),gojo.ready_for(key)]
	return slots
func risk_value() -> float:
	var total:= 0
	var down:= 0
	for k: String in ["blue","red","purple","sdomain","domain","heal","blink"]:
		if gojo.has_slot(k):
			total += 1
			if gojo.cd.get(k,0)>0 or (k=="purple" and gojo.tech<100) or (k=="domain" and gojo.dom<100):
				down += 1
	var spent:= 1.0-gojo.ce/maxf(gojo.max_ce,1) if gojo.K.ce else 0.0
	var share:= float(down)/maxi(1,total)
	var hurt:= 1.0-gojo.hp/gojo.max_hp
	return clampf(36.0*float(gojo.burnout>0)+32.0*spent+40.0*share+12.0*hurt+24.0*float(share>0.5),0,100)
func start_taunt(line:= "") -> void:
	if training:
		return
	if taunt_cd>0 or sukuna.hp<sukuna.max_hp*0.18:
		return
	taunt_cd = 16.0+maxf(0,40-playfulness)*0.15
	taunt_t = 3.8
	taunt_spoke = false
	taunt_line = line
func mock_move(dt: float) -> bool:
	if taunt_t<=0:
		return false
	sukuna.face_toward(gojo.position,dt,11)
	var d:= gojo.dist_to(sukuna)
	if d>3.2 and not taunt_spoke:
		sukuna.position += sukuna.flat_dir_to(gojo.position)*minf(d-2.9,dt*12*sukuna.pace_ratio)
		sukuna.rig.run_amt = 0.82
		sukuna.rig.pose("relaxed",10)
	elif not taunt_spoke:
		taunt_spoke = true
		taunt_t = 1.1+playfulness*0.014
		sukuna.rig.run_amt = 0
		sukuna.vel = Vector3.ZERO
		var line:= taunt_line
		if line.is_empty():
			line = "怎么，连咒力都榨干了？" if gojo.ce<25 and gojo.K.ce else "我就在这里。再来一次啊。"
		remember("宿傩",line)
		hud.subtitle("宿傩："+line,2.0,Color("ffbfa6"))
		stats["taunts"] = int(stats.get("taunts",0))+1
	else:
		sukuna.rig.pose("spread",8)
	return true
func duel_tick(dt: float) -> void:
	wheel_tick(dt)
	anger = move_toward(anger,10.0,dt*0.46)
	playfulness = move_toward(playfulness,36.0,dt*0.23)
	flush_hits()
	tactic_left = maxf(0,tactic_left-dt)
	if tactic_left<=0:
		tactic = ""
	taunt_cd = maxf(0,taunt_cd-dt)
	taunt_t = maxf(0,taunt_t-dt)
	ai_cd = maxf(0,ai_cd-dt)
	boost_left = maxf(0,boost_left-dt)
	if boost_left<=0:
		ai_boost = 0
	disadvantage = risk_value()
	if (not director or director.disabled) and disadvantage>=62 and anger<60 and playfulness>15 and not signing() and not is_chanting() and domain=="" and gojo.dist_to(sukuna)<26 and sukuna.can_act() and sukuna.action=="":
		start_taunt()
	if signing() or is_chanting() or sukuna.stunned>0 or sukuna.hitstun>0 or domain!="":
		taunt_t = 0
	var act:= gojo.action
	if gojo.heal_t>=0:
		act = "heal"
	if gojo.repair_t>=0:
		act = "修复熔断"
	if act!="" and act!=last_caster_move and (act in ["heal","修复熔断"] or gojo.last_skill_at!=stats.time):
		gojo.last_skill = action_label(act)
		gojo.last_skill_at = stats.time
	last_caster_move = act
	pact_tick(dt)
	if director:
		director.tick(dt)
	if talker:
		talker.tick(dt)
	if referee:
		referee.tick(dt)
func action_label(act: String) -> String:
	match act:
		"vow_chant": return "束缚咏唱·"+str(Kits.BTN[gojo.kit][gojo.vow_key][0])
		"atk": return "近战"
		"domain": return roster.domain_name()
		"blue_max": return "最大输出·苍"
		"red_max": return "最大输出·赫"
		"sworld": return "世界斩"
		"sfuga": return "灶·开"
		"ydis","sdis": return "解"
		"heal": return "反转术式"
	var moves:= {"scleave":"捌","divergent":"迳庭拳","blood":"穿血","speech":"咒言","rika":"里香显现","beam":"纯爱炮","zap":"放电","bolt":"落雷","railgun":"电磁炮","amber":"幻兽琥珀","gavel_big":"大锤","gavel_throw":"投锤","iai":"居合","guard":"防御","ambush":"偷袭","swap":"不义游戏","feint":"佯攻","flurry":"振动拍乱舞","smaho":"召唤魔虚罗","mahoraga":"召唤魔虚罗","dogs":"玉犬","nue":"鵺","elephant":"满象","lance":"光矛","dispel":"术式消除","ladder":"雅各布的天梯","spear":"天逆鉾","chain":"万里锁","berserk":"全力"}
	if moves.has(act):
		return moves[act]
	var slot:= act.trim_prefix("assist_")
	var cap: Array = Kits.BTN[gojo.kit].get(slot,[act])
	return cap[0]


const PRICE:= {"献出体力":"hp","献出咒力":"ce","舍弃领域":"domain","舍弃反转":"rct"}
const GIFT:= {"强化输出":"power","提升速度":"speed","恢复咒力":"energy"}
const TERMS:= {"life":"押上生命，到期阵亡","burnout":"术式熔断","break":"对手术式熔断","restore":"解除自身熔断","hp":"付出体力","ce":"付出咒力","domain":"封印领域","rct":"封印反转","power":"输出","speed":"速度","energy":"咒力"}
func voiced_vow(word: String) -> void:
	if gojo.kit=="mahoraga" or get_tree().paused:
		return
	if not vow_request.is_empty():
		return
	if word=="束缚":
		if not gojo.pact.is_empty():
			hud.prompt("当前束缚仍在生效",1.4)
			return
		vow_window = 10
		vow_step = "start"
		hud.prompt("念出代价 · 献出体力 / 献出咒力 / 舍弃领域 / 舍弃反转",2.8)
	elif vow_window>0 and PRICE.has(word):
		vow_step = PRICE[word]
		hud.prompt("念出收益 · 强化输出 / 提升速度 / 恢复咒力",2.6)
	elif vow_window>0 and vow_step not in ["","start"] and GIFT.has(word):
		var price:= 12.0 if vow_step=="hp" else 30.0
		if not bind_pact(true,vow_step,GIFT[word],price,24,15):
			hud.prompt("请换一种代价或收益，确认体力、咒力和可用术式",2.2)
		vow_step = ""
		vow_window = 0
		gojo.chant_time = 0
func bind_pact(ours: bool,cost: String,gift: String,price: float,benefit: float,seconds: float) -> bool:
	var f = gojo if ours else sukuna
	if (ours and gojo.kit=="mahoraga") or not f.alive or not f.pact.is_empty() or cost not in ["life","burnout","hp","ce","domain","rct"] or gift not in ["break","restore","power","speed","energy"]:
		return false
	if gift=="energy" and (cost=="ce" or f.max_ce<=0 or f.ce>=f.max_ce):
		return false
	if not (is_finite(price) and is_finite(benefit) and is_finite(seconds)):
		return false
	var foe = sukuna if ours else gojo
	if state!="fight" or not foe.alive or (cost=="life" and ours and not vow_request.get("life",false)):
		return false
	if gift=="restore" and (cost=="burnout" or f.burnout<=0 or costly(f) or (not ours and sukuna.brain>0)):
		return false
	if gift=="break" and (foe.burnout>0 or foe.max_ce<=0 or domain!="" or (foe==sukuna and sukuna.brain>0)):
		return false
	if gift=="break" and cost!="life" and (cost=="ce" and price<32 or cost=="hp" and price<14 or seconds<8):
		return false
	if cost=="burnout" and (f.burnout>0 or f.max_ce<=0 or domain!="" or f.action=="domain" or (not ours and sukuna.brain>0)):
		return false
	var duration:= clampf(seconds,3,15) if cost=="life" else clampf(seconds,3,30)
	var amount:= clampf(benefit,1,120 if cost=="life" else 35)
	var actual:= 0.0
	match cost:
		"life":
			actual = 0
		"burnout":
			force_burn(f,duration)
		"hp":
			price = clampf(price,6,20)
			actual = f.max_hp*price/100
			if f.hp<=actual:
				return false
			amount = minf(amount,price*2.0)
			f.hp -= actual
		"ce":
			price = clampf(price,16,45)
			if f.ce<price:
				return false
			amount = minf(amount,price*0.8)
			actual = price
			f.ce -= price
			if ours:
				gojo.ce_delay = 1.2
			else:
				sukuna.ce_rest = 1.2
		"domain":
			if (ours and not gojo.has_slot("domain")) or f.action=="domain" or domain!="" or f.burnout>0 or (not ours and sukuna.brain>0):
				return false
			amount = minf(amount,30)
		"rct":
			if (ours and (gojo.K.heal.is_empty() or gojo.heal_t>=0 or gojo.repair_t>=0 or gojo.recovery>0)) or f.action in ["rct","repair"]:
				return false
			amount = minf(amount,28)
	if gift=="break":
		amount = clampf(amount,1, minf(duration,12 if cost=="life" else 6))
		force_burn(foe,amount)
	elif gift=="restore":
		amount = 0
		f.burnout = 0
		if ours:
			on_burnout_end(true)
	elif gift=="energy":
		amount = minf(amount,f.max_ce-f.ce)
		f.ce += amount
	f.pact_time = duration
	var desc:= str(TERMS[cost])+(" %d" % roundi(actual) if actual>0 else "")+" 换 "+str(TERMS[gift])+" +%d" % roundi(amount)+("%" if gift!="energy" else "")
	if gift=="break" or gift=="restore":
		desc = desc.split(" 换 ")[0]+" 换 "+str(TERMS[gift])+(" %.1f秒"%amount if gift=="break" else "")
	f.pact = {"cost":cost,"paid":actual,"gift":gift,"amount":amount,"terms":desc}
	if not ours or vow_request.is_empty():
		book.record("我方束缚" if ours else "宿傩束缚",desc+" · %.1f秒"%duration)
	elif ours:
		vow_source=desc+" · %.1f秒"%duration
	if ours:
		overheard = bool(vow_request.get("heard",gojo.center().distance_to(sukuna.center())<=12)) and sukuna.alive
		if overheard:
			tactic = "rush"
			tactic_left = 2.1
			sukuna.think_t = 0.05
			hud.subtitle("宿傩听见了你的束缚。",2.0,Color("ffb78a"))
	hud.prompt(("我方" if ours else "宿傩")+"束缚 · "+desc,2.35)
	fx.ring(f.center(),Color("ffdc91"),0.18,2.5,0.6)
	pact_tick(0)
	return true
func pact_tick(dt: float) -> void:
	vow_window = maxf(0,vow_window-dt)
	if vow_window<=0:
		vow_step = ""
	if vow_delay>0:
		vow_delay=maxf(0,vow_delay-dt)
		gojo.dom=0.0
	for f in [gojo,sukuna]:
		var pass_time:= dt
		if f==gojo and f.pact.has("vm") and f.pact.kit==f.kit and f.alive:
			pass_time=f.pact.vm.step(self,dt)
		f.pact_time = maxf(0,f.pact_time-pass_time)
		if costly(f):
			f.burnout = maxf(f.burnout,f.pact_time)
		if not f.pact.is_empty() and ((f.pact_time<=0 and not f.pact.get("permanent",false)) or (f==gojo and f.pact.get("kit",gojo.kit)!=gojo.kit)):
			if f.pact.cost=="life" and f.alive:
				f.hp = 0
				f.die()
				if f==gojo:
					_on_player_killed("life",null)
				hud.toast(f.display_name+" · 生命束缚到期")
			f.pact = {}
			if f==gojo:
				overheard = false
		var multiplier:= float(f.pact.get("amount",0))/100.0
		f.power_ratio = 1.0+(multiplier if f.pact.get("gift")=="power" else 0.0)+(ai_boost if f==sukuna else 0.0)
		f.pace_ratio = 1.0+(multiplier if f.pact.get("gift")=="speed" else 0.0)
		if f==gojo and f.pact.has("vm"):
			f.power_ratio=gojo.rule_factor("power")
			f.pace_ratio=gojo.rule_factor("speed")


# The ritual shares Mahoraga's contact integrator and wheel with the NPC.
var wheel_actor: Mahoraga
var summoner: Rig
func prepare_ritual() -> void:
	wheel_actor = Mahoraga.new()
	add_child(wheel_actor)
	wheel_actor.battle = self
	wheel_actor.rig = gojo.rig
	wheel_actor.max_hp = gojo.max_hp
	wheel_actor.hp = gojo.hp
	wheel_actor.height = gojo.height
	wheel_actor.speed = gojo.speed
	gojo.radius = 0.85
	if training:
		return
	summoner = Rig.build_megumi(Settings.effective_quality()==0)
	add_child(summoner)
	summoner.position = gojo.position+Vector3(-1.75,0,-2.4)
	summoner.rotation.y = PI
	summoner.pose("sign",20)
	summoner.snap()
	gojo.rig.visible = false
	hud.title_card("十种影法术   ·   调伏仪式","伏黑惠   ×   两面宿傩")
func ritual_intro(t: float,dt: float) -> void:
	if t>=0.24 and not cut.has("line"):
		cut.line = true
		hud.subtitle("伏黑惠：布瑠部，由良由良……",1.75,Color("d2f5ff"))
		Sfx.play("chant")
	if t>=1.35 and not cut.has("wheel"):
		cut.wheel = true
		gojo.rig.visible = true
		gojo.rig.pose("slam_wind",25)
		var at:= gojo.position+Vector3.UP*0.06
		fx.ring(at,Color("ffe199"),0.4,5,1.6)
		fx.ring(at,Color("a3c7e8"),4,0.4,1.35)
		for i in 8:
			var dir:= Vector3.FORWARD.rotated(Vector3.UP,i*PI/4)
			fx.ring(at+dir*2.8,Color("ffdea1"),0.06,0.48,1.3)
			fx.burst(at+dir*1.8,Color("87cbd8"),0.18,1.4,0.6)
		Sfx.play("wheel",2)
	if cut.has("wheel"):
		gojo.rig.position.y = -3.5*(1.0-smoothstep(1.35,2.4,t))
		gojo.rig.extras.wheel.rotation.y = TAU*smoothstep(1.35,2.85,t)
	if t>=1.99 and not cut.has("name"):
		cut.name = true
		hud.subtitle("伏黑惠：八握剑异戒神将，魔虚罗！",1.65,Color("ffe095"))
	if t>=2.7 and not cut.has("fall"):
		cut.fall = true
		gojo.rig.pose("sword",18)
		fx.slash(summoner.position+Vector3.UP,Vector3.FORWARD,Color("ffe998"),4,0.18,0.32,0.65)
		fx.dust(summoner.position,Color("8799b1"))
		Sfx.play("heavy")
	if t>2.75:
		summoner.lying = smoothstep(2.75,3.32,t)
	if t>=3.68 and not cut.has("bound"):
		cut.bound = true
		hud.subtitle("伏黑惠陷入假死。击败仪式中剩下的宿傩。",2.35,Color("ffdd93"))
	summoner.animate(dt)
func wheel_tick(dt: float) -> void:
	var m:= wheel_actor
	if m==null or not gojo.alive:
		return
	m.position = gojo.position
	m.hp = gojo.hp
	m._analyse(dt)
	gojo.hp = m.hp
	gojo.speed = m.speed
	m._shown_turn = move_toward(m._shown_turn,m._wheel_target,dt*4.6)
	gojo.rig.extras.wheel.rotation.y = m._shown_turn
	var target:= sukuna.position
	if m._last_target!=Vector3.INF and dt>0:
		var motion:= target-m._last_target
		var toward:= gojo.flat_dir_to(target)
		var getting_away:= motion.length()>1.8*dt and motion.dot(toward)>-0.12*motion.length()
		var chasing:= gojo.position.distance_to(m._last_target)>4 and (gojo.position-m._last_chaser).dot(toward)>1.2*dt
		if getting_away and chasing and gojo.stunned<=0:
			m._pursuit += dt
			if m._pursuit>0.27:
				m.contact("speed","追击",m._chase_open)
				m._chase_open = true
		else:
			m._pursuit = 0
			m._chase_open = false
	m._last_target = target
	m._last_chaser = gojo.position
func wheel_damage(kind: String) -> float:
	var types:= {"melee":"体术","counter":"体术","cleave":"捌","grid":"蛛网","dismantle":"解","shrine":"伏魔御厨子","fuga":"灶·开","world":"世界斩","throw":"投掷"}
	var key:= str(types.get(kind,kind))
	var period:= float({"体术":2.1,"解":3.4,"捌":4.1,"灶·开":5.2,"伏魔御厨子":6.6,"世界斩":8.0}.get(key,3.8))
	return wheel_actor.contact(key,key,false,period)
func wheel_cast(slot: String) -> void:
	var heavy:= slot=="purple"
	var slam:= slot=="red"
	var color:= Color("ffdd85") if heavy else Color("bbf7ed")
	var r:= 12.0 if heavy else (8.5 if slam else 6.8)
	var dmg:= (310.0+minf(160.0,16.0*wheel_actor.wheel_turns)) if heavy else (128.0 if slam else 105.0)
	var foot:= gojo.position+Vector3.UP*0.12
	var dir:= gojo.forward()
	if slam or heavy:
		fx.ring(foot,color,0.2,r,0.45)
		fx.ring(foot+Vector3.UP*0.1,color.lightened(0.45),0.1,r*0.76,0.6)
		for i in (8 if heavy else 4):
			var ray:= dir.rotated(Vector3.UP,i*PI/(4.0 if heavy else 2.0))
			fx.burst(foot+ray*r*0.6,color,0.26,2.3,0.38)
			if heavy:
				fx.slash(foot+Vector3.UP+ray*3,ray,color,9,0.16,0.34,0.9)
		shake = maxf(shake,0.52 if heavy else 0.32)
	else:
		fx.slash(gojo.center()+dir*2.4,dir,color,7,0.2,0.28,0.48)
		fx.slash(gojo.center()+dir*2.3,dir,Color.WHITE,6,0.08,0.21,0.48)
	Sfx.play("slam" if slam or heavy else "heavy")
	if gojo.center().distance_to(sukuna.center())<=r and (slam or heavy or dir.dot(gojo.flat_dir_to(sukuna.position))>0.22):
		_deal(sukuna,dmg,"melee",gojo.flat_dir_to(sukuna.position)*(14 if heavy else 7),0.8 if heavy or slam else 0.42,Vector3.INF,-1,str(Kits.BTN.mahoraga[slot][0]))
		gojo.gain(4,0)


var anger:= 10.0
var respect:= 12.0
var playfulness:= 36.0
var conversation: Array = []
var vow_request:= {}
var vow_source:= ""
var vow_delay:= 0.0
func vow_domain_state() -> Dictionary:
	return {"拥有领域":gojo.has_slot("domain"),"玩家领域进度":snappedf(gojo.dom,0.01),"充能完成":gojo.dom>=100,"按钮就绪":gojo.ready_for("domain"),"当前领域":domain,"熔断秒":snappedf(gojo.burnout,0.01),"重新蓄力等待秒":vow_delay}
func rule_event(kind: String,amount:=0.0) -> void:
	if gojo.pact.has("vm"):
		gojo.pact.vm.event(self,kind,amount)

var vow_counter:= 0
var vow_report:= ""
func mind() -> Dictionary:
	return {"愤怒值":roundi(anger),"欣赏值":roundi(respect),"玩心":roundi(playfulness)}
func affect(a: float,r: float,p: float) -> void:
	anger = clampf(anger+clampf(a,-25,25),0,100)
	respect = clampf(respect+clampf(r,-25,25),0,100)
	playfulness = clampf(playfulness+clampf(p,-25,25),0,100)
func remember(who: String,words: String) -> void:
	if who in ["玩家","宿傩"]:
		book.record(who,words)
	conversation.append([snappedf(stats.time,0.1),who,words.left(240)])
	while conversation.size()>12:
		conversation.pop_front()
func hear(words: String) -> void:
	if words.is_empty() or wheel_actor:
		return
	remember("玩家",words)
	var hot:= false
	var skilled:= false
	for w in ["懦夫","垃圾","废物","弱","胆小","怕了","只会","小丑"]:
		if w in words:
			hot = true
	for w in ["领教","请教","佩服","厉害","法轮","领域","术式","斩击","咒力","对手","敬意"]:
		if w in words:
			skilled = true
	affect(13 if hot else (-3 if skilled else 0),7 if skilled else 0,-6 if hot else (6 if "？" in words or "?" in words or "试试" in words else 2))
	if talker and not talker.disabled:
		talker.alert()
	if director and not director.disabled:
		director.alert()
	else:
		tactic = "rush" if hot else ("retreat" if skilled else "")
		tactic_left = 1.15
		sukuna.think_t = 0
	hud.subtitle("你："+words.left(44),2.6,Color("b5e9ff"))
func parse_line(line: String) -> Dictionary:
	var rx:= RegEx.new()
	rx.compile("\\[束缚[：:]([^\\[\\]]*)\\]")
	var parts:= rx.search_all(line)
	var say:= rx.sub(line,"",true).strip_edges()
	if parts.size()>1 or "[束缚" in say:
		return {"error":"每次提交一条完整的 [束缚：代价换收益]"}
	var terms: String = parts[0].get_string(1).strip_edges() if parts.size() else ""
	if parts.size()>0 and terms.is_empty():
		return {"error":"请在方括号里写明代价和收益"}
	if terms.is_empty() and say.is_empty():
		return {"error":"请输入发言或束缚"}
	return {"say":say,"terms":terms}
func asks_life(terms: String) -> bool:
	var clean:=terms.replace("生命值","体力").replace("最大生命","最大体力").replace("恢复生命","恢复体力").replace("回复生命","回复体力")
	for word in ["生命","性命","一命","命为","献命","赌命","押命","我的命","这条命","死亡","必死","阵亡","牺牲自己","同归于尽"]:
		if word in clean:
			return true
	return false
func submit_words(line: String,life_ok:= false) -> String:
	if gojo.kit=="mahoraga" or state!="fight" or not gojo.alive:
		return "当前角色无法发言"
	var parts:= parse_line(line.strip_edges().left(240))
	if parts.has("error"):
		return parts.error
	var terms: String = parts.terms
	if not terms.is_empty():
		if not can_propose():
			return "请在模型设置中启用束缚裁判。"
		if not vow_request.is_empty() or not gojo.pact.is_empty():
			return "请等待当前束缚裁决或结束"
		if asks_life(terms) and not life_ok:
			return "请确认是否押上本局生命"
		vow_counter += 1
		vow_request = {"提交时领域":vow_domain_state(),"id":vow_counter,"terms":terms,"life":life_ok and asks_life(terms),"heard":gojo.center().distance_to(sukuna.center())<=12,"kit":gojo.kit}
		if vow_request.heard:
			remember("近处听见的束缚提议",terms)
		vow_source = ""
		vow_report = "裁决中"
		hud.prompt("束缚 · 等待裁决",1.8)
		(referee if referee else director).alert()
	hear(parts.say)
	return ""
func verdict(id: int,report: String) -> void:
	if id!=int(vow_request.get("id",-1)):
		return
	var accepted:=report.begins_with("成立")
	var detail: String=str(vow_request.terms)+" · "+(vow_source if accepted and vow_source!="" else report)
	book.record("我方束缚" if accepted else "提议结果",detail)
	vow_report = report
	vow_request = {}
	hud.prompt("束缚 · "+report,4)
func force_burn(f,seconds: float) -> void:
	if f==gojo:
		if domain in ["void","pshrine"]:
			_end_domain()
		elif domain=="kdomain" and (gojo.domain_awakened or gojo.kit in ["uro","ryu"]):
			roster.domain_end()
		gojo.break_sign()
		if gojo.action not in ["","atk","blink","carry"] and not gojo.action.begins_with("wheel_"):
			gojo.end_action()
		gojo.seal = false
		gojo.burnout = maxf(gojo.burnout,seconds)
		var z:= blue_zone()
		if not z.is_empty():
			z.sustain = false
			z.cancel = true
			z.life = 0
	else:
		if domain=="shrine":
			_end_domain()
		sukuna.start_burnout(seconds)
	fx.ring(f.center(),Color("ff8468"),0.3,3,0.42)
func costly(f) -> bool:
	return f.pact.get("cost","")=="burnout" and f.pact_time>0.0


func pledge_chant(a: Dictionary) -> bool:
	if vow_request.is_empty() or not gojo.alive or gojo.kit!=vow_request.kit or state!="fight" or not gojo.pact.is_empty():
		return false
	var slot = a.get("slot","")
	var spells:= gojo.vow_spells()
	if not slot is String or not spells.has(slot) or a.get("gift")!="discount" or vow_request.life:
		return false
	for field in ["price","benefit","seconds"]:
		if a.has(field) and not (a[field] is float or a[field] is int):
			return false
	var amount:= float(a.get("benefit",40))
	var wind:= float(a.get("price",0))
	var seconds:= float(a.get("seconds",0))
	if amount==0 or not a.has("benefit"):
		amount = minf(40,floorf(wind/0.03)) if wind>0 else 40
	if wind==0:
		wind = maxf(1.2,amount*0.03)
	if amount<1 or amount>60 or wind<0.6 or wind>5.0 or amount>wind/0.03+0.001 or (seconds!=0 and (seconds<3 or seconds>300)):
		return false
	var skill:= str(spells[slot]["招式"])
	var desc:= "%s必咏 %.2f秒 · 省咒力 %d%%"%[skill,wind,roundi(amount)]
	gojo.pact = {"cost":"chant","gift":"discount","amount":amount,"terms":desc,"slot":slot,"kit":gojo.kit,"wind":wind,"permanent":seconds==0}
	gojo.pact_time = seconds
	overheard = vow_request.heard
	if overheard:
		remember("听到束缚成立",desc)
		sukuna.think_t = 0.0
	fx.ring(gojo.center(),Color("ffdc91"),0.2,2.8,0.6)
	return true


var agito: Rika
var agito_wait:= 2.0
var agito_cool:= 0.0
func call_agito(ours: bool) -> bool:
	if state!="fight" or roster.court_active() or domain!="" or not sukuna.alive or not gojo.alive or get_tree().paused:
		return false
	var f: Fighter = gojo if ours else sukuna
	if not f.can_act():
		return false
	if ours:
		if gojo.kit!="sukuna_megumi" or gojo.burnout>0 or gojo.ce<20 or agito_cool>0 or roster.ally_of("agito")!=null:
			return false
		gojo.spend(20)
		agito_cool = 40
	else:
		if agito!=null or wheel_actor or sukuna.phase!=2 or sukuna.reformed or sukuna.brain>0 or sukuna.burnout>0 or sukuna.ce<20 or _summon_t>=0 or roster.confiscated>0:
			return false
		sukuna.ce -= 20
		sukuna.ce_rest = 0.75
	var a:= Rika.new()
	a.setup(self,f,"agito")
	a.life = 22.0 if ours else -1.0
	a.team = 0 if ours else 1
	a.max_hp = 920.0 if ours else 880.0+diff*160.0
	a.hp = a.max_hp
	a.target = sukuna if ours else gojo
	if ours:
		roster._add_ally(a)
		gojo.last_skill = "嵌合兽·颚吐"
		gojo.last_skill_at = stats.time
	else:
		agito = a
		add_child(a)
		enemies.append(a)
		_all.append(a)
		_add_shadow(a)
	a.position = arena.push_out(f.position+f.forward().rotated(Vector3.UP,-1.1)*4.4,a.radius)
	a.position.y = maxf(0.24,f.position.y)
	a.face_now(a.target.position)
	a.fade = 0.01
	a.scale = Vector3.ONE*0.4
	fx.ring(a.position,Color("be98ff"),0.24,3.4,0.7)
	fx.bolt(a.position+Vector3.UP*6,a.center(),Color("d1b4ff"),0.4,2)
	hud.announce(("我方" if ours else "宿傩")+" · 嵌合兽「颚吐」",Color("e2d3ff"),42,1.4)
	Sfx.play("summon",1.5)
	return true
func agito_tick(dt: float) -> void:
	agito_cool = maxf(0,agito_cool-dt)
	if agito:
		if agito.alive and sukuna.reformed:
			agito.die()
		if agito.visible:
			agito.tick(dt)
		return
	if not wheel_actor and sukuna.phase==2 and not sukuna.reformed and _summon_t<0 and mahoraga!=null:
		agito_wait = maxf(0,agito_wait-dt)
		if agito_wait<=0 and sukuna.hp<=sukuna.max_hp*0.59:
			call_agito(false)


# Bitter Summer uses the battle camera and damage pipeline, with local AI for both NPCs.
var summer:=false
var geto:Fighter
var foe_target:Fighter
var switch_t:=0.0
var opening_t:=0.8
var partner_t:=0.6
var spear_t:=3.0
var sweep_t:=1.5
var wind_target:=Vector3.ZERO
var command_left:=0.0
var spirit:Node3D
var spirit_age:=-1.0
var spirit_from:=Vector3.ZERO
var spirit_end:=Vector3.ZERO

func _begin_summer() -> void:
	geto=Fighter.new()
	geto.setup_common(self,Rig.build_player("geto",Settings.effective_quality()==0))
	geto.display_name="夏油杰"
	geto.team=0
	geto.max_hp=1120.0
	geto.hp=geto.max_hp
	geto.position=Vector3(-3.6,0,8)
	geto.face_now(sukuna.position)
	add_child(geto)
	_all.append(geto)
	_add_shadow(geto)
	foe_target=gojo
	stats["partner_damage"]=0.0
	stats["spirit_hits"]=0
	stats["summer"]=true
	sukuna.rig.equip_blade(Rig.spear_of_heaven())
	sukuna.face_now(gojo.position)
	gojo.rotation.y=gojo.yaw
	state="fight"
	hud.letterbox(false)
	hud.reset_input()
	hud.announce("苦夏",Color("f5deaa"),64,1.25)
	hud.subtitle("夏油杰：悟，我来牵制他。",2.7,Color("afddff"))
	hud.prompt("苍牵引  ·  落花之情迎击  ·  击败禅院甚尔",4.0)
	book.record("苦夏","五条悟与夏油杰迎战禅院甚尔")
	spirit=Node3D.new()
	add_child(spirit)
	for i in 10:
		var m:=MeshInstance3D.new()
		var k:=MeshKit.character()
		var size:=0.44-0.033*i
		k.sphere(MeshKit.t(Vector3.ZERO),size,18,12,Color("413357").lerp(Color("9786d3"),0.06*i),Vector3(1,0.85,1.23))
		if i==0:
			for s:float in [-1.0,1.0]:
				k.sphere(MeshKit.t(Vector3(s*0.207,0.074,0.44)),0.073,12,8,Color("ffbf64",0))
				Rig._seg(k,Vector3(s*0.19,0.125,0.16),Vector3(s*0.51,0.42,-0.58),0.091,0.004,10,Color("e9d4c9"))
		m.mesh=k.commit()
		m.material_override=geto.rig.mat
		spirit.add_child(m)
	spirit.hide()
	Sfx.bgm_play()

func _spirit_tick(dt:float) -> void:
	if spirit_age<0:return
	spirit_age+=dt
	var u:=minf(1.0,spirit_age/0.56)
	if u<0.74:spirit_end=sukuna.center()
	var forward:=(spirit_end-spirit_from).normalized()
	var across:=forward.cross(Vector3.UP)
	for i in spirit.get_child_count():
		var m:=spirit.get_child(i) as Node3D
		var t:=maxf(0,u-0.032*i)
		m.position=spirit_from.lerp(spirit_end,t)+Vector3.UP*(sin(t*PI)*2.5)+across*sin(t*PI*2.0)*0.9
		m.rotation.y=atan2(forward.x,forward.z)
		m.scale=Vector3.ONE*clampf(t*10,0.001,1)
	if u<1:return
	spirit_age=-1
	spirit.hide()
	fx.burst(spirit_end,Color("ae85ef"),0.25,1.7,0.26)
	if sukuna.center().distance_to(spirit_end)<2.3:_partner_strike(62,true)

func _partner_strike(amount:float,curse:bool) -> void:
	if not sukuna.is_vulnerable():return
	var prev:=sukuna.hp
	sukuna.apply_damage(amount,geto.flat_dir_to(sukuna.position)*2.2,0.17)
	stats.partner_damage+=prev-sukuna.hp
	if curse:stats.spirit_hits+=1
	hud.damage_number(sukuna.center()+Vector3.UP*0.85,prev-sukuna.hp,Color("a49fff"))
	fx.sparks(sukuna.center(),Color("b6a2ff"),0.81)

func _summer_ai(dt:float) -> void:
	var boss:=sukuna
	if not boss.alive or not gojo.alive:return
	_spirit_tick(dt)
	if not boss.alive:return
	geto.timers(dt)
	if geto.alive:
		partner_t-=dt
		geto.face_toward(boss.position,dt)
		var gap:=geto.dist_to(boss)
		var axis:=geto.flat_dir_to(boss.position)
		var right:=axis.cross(Vector3.UP)
		if geto.hitstun>0:
			geto.rig.pose("cross_block")
		elif geto.action!="":
			geto.action_t+=dt
			if geto.action_t>0.45:geto.end_action()
		elif partner_t<=0 and gap<30:
			if gap<3.0:
				geto.start_action("partner_punch")
				geto.rig.pose("body_hook",21)
				_partner_strike(35,false)
				partner_t=1.15
				geto.vel=-axis*8
			else:
				geto.start_action("partner_cast")
				geto.rig.pose("spread",18)
				spirit_from=geto.center()+Vector3.UP*0.49
				spirit_end=boss.center()
				spirit_age=0.0
				spirit.show()
				partner_t=2.45
				fx.ring(spirit_from,Color("b699ff"),0.1,0.92,0.32,axis)
		else:
			var pace:=clampf((gap-7)*2.5,-6,9)
			geto.vel=axis*pace+right*(2.3*cos(stats.time*0.91))
			geto.rig.pose("guard")
		geto.rig.run_amt=clampf(geto.vel.length()/9,0,1)
		geto.physics(dt)
	else:
		geto.rig.lying=move_toward(geto.rig.lying,1.0,dt*2)
		geto.rig.run_amt=0
	geto.rig.animate(dt)
	if not boss.alive:return
	boss.timers(dt)
	switch_t-=dt
	opening_t-=dt
	spear_t-=dt
	sweep_t-=dt
	if not foe_target.alive or (switch_t<=0 and boss.action==""):
		foe_target=geto if geto.alive and foe_target==gojo and geto.dist_to(boss)<34 else gojo
		switch_t=3.1+rng.randf_range(0.0,1.8)
	var axis:=boss.flat_dir_to(foe_target.position)
	var gap:=boss.dist_to(foe_target)
	if boss.hitstun>0 or boss.stunned>0:
		boss.end_action()
		boss.rig.pose("cross_block",18)
	elif boss.action!="":
		boss.action_t+=dt
		var thrust:=boss.action=="spear"
		var sweep:=boss.action=="sweep"
		var wind:=0.54 if thrust else (0.43 if sweep else 0.27)
		if boss.action_t<wind:
			if boss.action_t<wind*0.53:
				boss.face_toward(foe_target.position,dt,25)
				wind_target=axis
			boss.rig.pose("sword_wind" if thrust or sweep else "body_hook",19)
		elif boss.at(wind,"strike"):
			if thrust:
				boss.position+=wind_target*minf(6.8,maxf(0,gap-1.3))
			boss.rig.pose("sword" if thrust or sweep else "palm_recoil",32)
			fx.slash(boss.center()+wind_target*1.4,wind_target,Color("ffdfa3"),4.3 if sweep else 2.15,0.105,0.22,0.16 if sweep else 1.1)
			for victim:Fighter in [gojo,geto]:
				if not victim.alive or not victim.is_vulnerable():continue
				var reach:=4.6 if sweep else (3.4 if thrust else 2.95)
				if victim.dist_to(boss)>reach or absf(victim.position.y-boss.position.y)>2.45:continue
				var toward:=boss.flat_dir_to(victim.position)
				if not sweep and toward.dot(wind_target)<0.18:continue
				var dmg:=94.0 if thrust else (68.0 if sweep else 46.0)
				if victim==gojo:
					var old:=gojo.hp
					_hit_player(boss,{"kind":"spear" if thrust else "melee","settled":true,"dmg":dmg,"knock":9.0 if thrust else 4.0,"stun":0.29},toward)
					if thrust and old>gojo.hp:
						roster.pull.clear()
						gojo.mute_time=maxf(gojo.mute_time,1.6)
						hud.prompt("天逆鉾命中 · 苍中断",1.2)
				else:
					geto.apply_damage(dmg*P.dmg,toward*5.0,0.24)
					if not geto.alive:
						hud.subtitle("夏油杰倒下了。",1.8,Color("ffbaad"))
						book.record("苦夏","夏油杰倒下")
		elif boss.action_t>=wind+0.34:
			boss.end_action()
			opening_t=[0.44,0.25,0.14][diff]
	elif opening_t<=0 and ((gap<9.5 and spear_t<=0) or gap<2.8):
		wind_target=axis
		var act:="spear" if spear_t<=0 else ("sweep" if sweep_t<=0 else "combo")
		boss.start_action(act)
		boss.vel=Vector3.ZERO
		if act=="spear":
			spear_t=5.9
			hud.prompt("甚尔 · 天逆鉾突刺",0.62)
			fx.ring(boss.center(),Color("ffa367"),0.12,1.2,0.51,axis)
		if act=="sweep":sweep_t=3.8
	else:
		boss.face_toward(foe_target.position,dt,23)
		boss.rig.pose("guard")
		boss.vel=axis*(boss.speed if gap>2.45 else 0.0)
		if gap>11 and fmod(float(stats.time),3.1)<0.26:
			boss.vel*=1.84
			fx.dust(boss.position)
	boss.rig.run_amt=clampf(boss.vel.length()/12.0,0,1)
	boss.physics(dt)
	boss.rig.animate(dt)
