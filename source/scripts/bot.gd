class_name Bot
extends RefCounted
var b: Node
var rng:= RandomNumberGenerator.new()
var skill:= 0.75
var _press_cd:= 0.0
var _mash:= 0.0
var _bf_seen:= false
var _bf_go:= false
var _threat_seen:= ""
var _threat_go:= false
var _hold:= ""
var _hold_t:= 0.0
var _hold_len:= 0.0
var _aim_noise:= Vector2.ZERO
var _noise_t:= 0.0
var _strafe:= 1.0
var _strafe_t:= 0.0
var _repair_wait:= 0.0
var _repair_t:= -1.0
var force_max:= ""
func setup(battle: Node, seed_value: int, skill_level:= 0.75) -> void:
	b = battle
	rng.seed = seed_value
	skill = skill_level
func _to_stick(g: Gojo, dir: Vector3) -> Vector2:
	var d:= Vector3(dir.x, 0, dir.z)
	if d.length() < 0.01:
		return Vector2.ZERO
	d = d.normalized()
	var fwd:= Vector3(sin(g.look_yaw), 0, cos(g.look_yaw))
	var right:= Vector3(- cos(g.look_yaw), 0, sin(g.look_yaw))
	return Vector2(d.dot(right), - d.dot(fwd))
func _look_at(g: Gojo, p: Vector3, dt: float) -> Vector2:
	var to:= p - g.eye()
	var want_yaw:= atan2(to.x, to.z) + _aim_noise.x
	var want_pitch:= atan2(to.y, Vector2(to.x, to.z).length()) + _aim_noise.y
	var rate:= (4.0 + 6.0 * skill) * dt
	var dy:= clampf(wrapf(want_yaw - g.look_yaw, - PI, PI), - rate, rate)
	var dp:= clampf(want_pitch - g.look_pitch, - rate, rate)
	return Vector2(- dy, - dp)
func _target(g: Gojo) -> Fighter:
	var s: Sukuna = b.sukuna
	var m: Mahoraga = b.mahoraga
	if m and m.alive and (not s.alive or g.dist_to(m) < g.dist_to(s) * 0.6):
		return m
	return s if s.alive else null
func input(dt: float) -> Dictionary:
	var g: Gojo = b.gojo
	var s: Sukuna = b.sukuna
	var inp:= {"move": Vector2.ZERO, "look": Vector2.ZERO}
	_press_cd -= dt
	_repair_wait -= dt
	_noise_t -= dt
	if _noise_t <= 0.0:
		_noise_t = rng.randf_range(0.3, 0.8)
		var n:= (1.0 - skill) * 0.12
		_aim_noise = Vector2(rng.randf_range(- n, n), rng.randf_range(- n, n) * 0.5)
	if b.state == "intro":
		inp["skip"] = rng.randf() < 0.01
		return inp
	if b.domain == "clash":
		inp["domain_held"] = true
		inp["atk_held"] = skill > 0.5
	elif b.domain == "shrine" and b.in_shrine(g.position) and g.sd <= 0.0 and g.cd.get("sdomain", 0.0) <= 0.0 and g.K["sd"] and g.ce >= g.cost_of("sdomain") and rng.randf() < skill * 0.2:
		inp["sdomain"] = true
	var tgt:= _target(g)
	if tgt == null:
		return inp
	inp["look"] = _look_at(g, tgt.center(), dt)
	var d:= g.dist_to(tgt)
	var to_t:= g.flat_dir_to(tgt.position)
	var side:= Vector3(- to_t.z, 0, to_t.x)
	if _hold != "":
		_hold_t += dt
		var key:= _hold
		var charging:= g.action in [key, key + "_max", "purple", "guard", "beam", "railgun"]
		if _hold_t < _hold_len and (charging or _hold_t < 0.1):
			inp[key + "_held"] = true
			if _hold_t <= dt * 1.5:
				inp[key] = true
			inp["move"] = _to_stick(g, side * _strafe * 0.6)
			return inp
		_hold = ""
	if _repair_t >= 0.0:
		_repair_t += dt
		if g.burnout <= 0.0 or g.repair_t >= 0.0 or _repair_t > 1.0:
			_repair_t = -1.0
		else:
			inp["atk"] = _repair_t <= dt * 1.5
			inp["atk_held"] = true
			if _repair_t >= Gojo.REPAIR_HOLD + 0.05:
				inp["heal"] = _repair_t < Gojo.REPAIR_HOLD + 0.05 + dt * 1.5
				inp["heal_held"] = true
			return inp
	if g.burnout > 0.0 and g.action == "" and _repair_wait <= 0.0 and g.can_repair():
		_repair_wait = 1.0
		var p:= 0.0 if g.is_sukuna() else g.repair_death_chance()
		if g.burnout > 4.0 and d > 3.5 and p <= 0.36 and rng.randf() < 0.45 + 0.3 * skill:
			_repair_t = 0.0
			inp["atk"] = true
			inp["atk_held"] = true
			return inp
	var threat:= ""
	if s.alive and s.action == "rush":
		if (s._arrive >= 0.0 and s.action_t - s._arrive < 0.12) or (s._arrive < 0.0 and g.dist_to(s) < 3.2):
			threat = "rush"
	elif s.alive and s.action in ["counter", "cleave"] and g.dist_to(s) < 5.0:
		threat = s.action
	elif s.alive and s.action == "world" and s.action_t > 1.5:
		threat = "world"
	var m: Mahoraga = b.mahoraga
	if m and m.alive and m.action in ["swing", "slam"] and g.dist_to(m) < 5.5 and (m.inf_adapted or m.action == "slam"):
		threat = "maho"
	if g.burnout > 0.0 or not g.is_gojo():
		for p: Dictionary in b.projectiles:
			if (p["pos"] as Vector3).distance_to(g.center()) < 10.0:
				threat = "slash"
		if s.alive and s.action == "fuga" and s.action_t > 0.7:
			threat = "fuga"
	if threat != _threat_seen:
		_threat_seen = threat
		_threat_go = rng.randf() < skill * 0.72
	if threat == "world" and _threat_go:
		var wd: Vector3 = s._world_dir
		var perp:= Vector3(- wd.z, 0, wd.x)
		var off:= g.position - s.position
		if perp.dot(off) < 0.0:
			perp = - perp
		inp["move"] = _to_stick(g, perp)
		if g.ready_for("blink") and absf(perp.dot(off)) < Battle.WORLD_HALF + 1.5:
			inp["blink"] = true
		return inp
	if threat != "" and _threat_go:
		if g.ready_for("blink"):
			inp["blink"] = true
			inp["move"] = _to_stick(g, (g.position - tgt.position).normalized() + side * _strafe)
			_threat_go = false
			return inp
		inp["move"] = _to_stick(g, side * _strafe + (g.position - tgt.position).normalized() * 0.6)
		return inp
	if not g.is_gojo():
		var km:= _kit_moves(g, s, tgt, d, inp)
		if not km.is_empty():
			return km
	if (g.ready_for("domain") and b.domain == "") or (b.counter_window and g.ready_for("domain")):
		inp["domain"] = true
		return inp
	if g.kit == "yutajo" and g.ready_for("purple") and g.ready_for("sdomain") and d < 18.0 and g.action == "":
		inp["sdomain"] = true
		inp["purple"] = true
		return inp
	if g.is_gojo() and g.ready_for("purple") and d < 24.0 and (tgt.stunned > 0.0 or rng.randf() < 0.05 or force_max == "purple"):
		if g.ce >= Gojo.COST["purple120"] and (rng.randf() < 0.5 or force_max == "purple"):
			_begin_hold("purple", 2.5)
		else:
			inp["purple"] = true
		force_max = ""
		return inp
	if g.hp < g.max_hp * 0.45 and g.ready_for("heal") and d > 5.0:
		inp["heal"] = true
		return inp
	if g.is_gojo() and g.ready_for("red") and d > 4.0 and (rng.randf() < 0.03 or force_max == "red"):
		if g.ce > 50.0 and (rng.randf() < 0.4 or force_max == "red"):
			_begin_hold("red", rng.randf_range(1.2, 2.6))
		else:
			inp["red"] = true
		force_max = ""
		return inp
	if g.is_gojo() and g.ready_for("blue") and d < 14.0 and (rng.randf() < 0.025 or force_max == "blue"):
		if g.ce > 45.0 and (rng.randf() < 0.45 or force_max == "blue"):
			_begin_hold("blue", rng.randf_range(1.5, 3.6))
		else:
			inp["blue"] = true
		force_max = ""
		return inp
	_strafe_t -= dt
	if _strafe_t <= 0.0:
		_strafe_t = rng.randf_range(0.8, 2.0)
		_strafe = - _strafe
	if d > 2.8:
		inp["move"] = _to_stick(g, to_t + side * (0.4 * _strafe if d < 8.0 else 0.0))
		if d > 14.0 and g.ready_for("blink") and rng.randf() < (0.02 if g.is_gojo() else 0.05):
			inp["blink"] = true
			inp["move"] = _to_stick(g, to_t)
	else:
		if g.bf_window > 0.0 and not _bf_seen:
			_bf_seen = true
			_bf_go = rng.randf() < skill * 0.4
		if g.bf_window <= 0.0:
			_bf_seen = false
		if g.bf_window > 0.0 and _bf_go and g.action == "atk":
			_bf_go = false
			inp["atk"] = true
			_press_cd = 0.15
		elif _press_cd <= 0.0 and g.bf_window <= 0.0:
			inp["atk"] = true
			_press_cd = rng.randf_range(0.16, 0.3)
		inp["atk_held"] = inp.get("atk", false)
	return inp
func _begin_hold(key: String, length: float) -> void:
	_hold = key
	_hold_t = 0.0
	_hold_len = length
func _kit_moves(g: Gojo, s: Sukuna, tgt: Fighter, d: float, inp: Dictionary) -> Dictionary:
	var press:= func (k: String) -> Dictionary:
		inp[k] = true
		inp[k + "_held"] = true
		return inp
	if (g.ready_for("domain") and b.domain == "") or (b.counter_window and g.ready_for("domain")):
		return press.call("domain")
	if g.has_slot("heal") and g.ready_for("heal") and g.hp < g.max_hp * 0.45 and d > 4.0:
		return press.call("heal")
	if g.kit in ["sukuna_yuji","sukuna_megumi"] and g.hp < 0.27*g.max_hp:
		return press.call("reform")
	match g.kit:
		"miwa","miwa_grad":
			if g.sd<=0 and (b.domain=="shrine" or d<3.1) and g.ready_for("red"):return press.call("red")
			if g.ready_for("purple") and d<9.5 and (g.sd<=0 or g.kit=="miwa_grad"):return press.call("purple")
			if g.ready_for("blue") and d<4.1:return press.call("blue")
		"nanami":
			if g.ready_for("purple") and d<12:return press.call("purple")
			if g.ready_for("red") and b.roster.ratio_left>0 and d<7:return press.call("red")
			if g.ready_for("blue") and d<4.6:return press.call("blue")
			if g.ready_for("red") and d<7:return press.call("red")
		"gojo_school":
			if g.ready_for("sdomain") and (b.domain=="shrine" or (d<5 and s.action!="")):return press.call("sdomain")
			if g.ready_for("blue") and d<=32:return press.call("blue")
		"mai":
			if g.ready_for("purple"):return press.call("purple")
			if b.roster.rounds==0 and g.ready_for("red"):return press.call("red")
			if g.ready_for("blue") and d<60:return press.call("blue")
		"utahime":
			if not b.roster.in_ward() and g.ready_for("purple") and d<15:return press.call("purple")
			if not b.roster.in_ward() and g.ready_for("blue") and d<10:return press.call("blue")
			if d<8 and g.ready_for("red"):return press.call("red")
		"naoya":
			if d<3 and g.ready_for("red"):return press.call("red")
			if d<8 and g.ready_for("purple"):return press.call("purple")
			if d<23 and g.ready_for("blue"):return press.call("blue")
		"choso":
			if d<12 and g.ready_for("purple") and (b.roster.blood_orbs>=2 or d<4):
				return press.call("purple")
			if d<9 and g.ready_for("red"):
				return press.call("red")
			if d<48 and g.ready_for("blue"):
				return press.call("blue")
		"uro":
			if g.ready_for("blue") and (not b.projectiles.is_empty() or (d<6 and s.action!="")):
				return press.call("blue")
			if g.ready_for("purple") and d<10 and (b.roster.sky_bonus>0 or d<5):
				return press.call("purple")
			if d<7 and g.ready_for("red"):
				return press.call("red")
		"ryu":
			if g.ready_for("purple") and (b.roster.output>=65 or g.hp<600) and d<48:
				return press.call("purple")
			if d<5 and g.ready_for("red"):
				return press.call("red")
			if d<60 and g.ready_for("blue"):
				return press.call("blue")
		"kurourushi":
			if d<15 and g.ready_for("purple") and (b.roster.infest.has(tgt) or d<4):
				return press.call("purple")
			if d<5 and g.ready_for("red"):
				return press.call("red")
			if d<35 and g.ready_for("blue"):
				return press.call("blue")
		"mahoraga":
			if d<11 and g.ready_for("purple"):
				return press.call("purple")
			if d<7 and g.ready_for("red"):
				return press.call("red")
			if d<10 and g.ready_for("blue"):
				return press.call("blue")
		"shoko":
			if g.ready_for("purple") and d<15 and (g.hp<0.78*g.max_hp or s.hp<800):
				return press.call("purple")
			if g.ready_for("red") and g.hp<0.75*g.max_hp:
				return press.call("red")
			if d<12 and g.ready_for("blue"):
				return press.call("blue")
		"inumaki":
			if g.strain>64 and g.ready_for("sdomain"):
				return press.call("sdomain")
			if d<32:
				for button in ["blue","purple","red"]:
					if g.ready_for(button):
						return press.call(button)
		"yuji":
			if g.ready_for("purple") and d < 40.0 and rng.randf() < 0.1:
				return press.call("purple")
			if g.ready_for("blue") and d < 2.9 and rng.randf() < 0.08:
				return press.call("blue")
			if g.ready_for("red") and d > 6.0 and d < 40.0 and g.hp > g.max_hp * 0.35 and rng.randf() < 0.04:
				return press.call("red")
		"yuta":
			if g.ready_for("red") and d < 30.0:
				return press.call("red")
			if g.ready_for("purple") and d < 60.0 and rng.randf() < 0.2:
				_begin_hold("purple", 0.9)
				return press.call("purple")
			if g.ready_for("blue") and d < 25.0 and rng.randf() < 0.03:
				return press.call("blue")
		"kashimo":
			if g.ready_for("purple") and g.amber_t > 0.0 and d < 50.0 and rng.randf() < 0.15:
				return press.call("purple")
			if g.ready_for("purple") and g.amber_t == -1.0 and (s.hp < s.max_hp * 0.55 or g.hp < g.max_hp * 0.35):
				return press.call("purple")
			var ch: float = b.roster.charge_of(tgt)
			if g.ready_for("blue") and (ch >= 55.0 or (ch > 0.0 and rng.randf() < 0.02)):
				return press.call("blue")
			if g.ready_for("red") and d > 5.0 and d < 45.0 and rng.randf() < 0.05:
				return press.call("red")
		"higuruma":
			if g.sword_t > 0.0:
				return {}
			if g.ready_for("blue") and d < 6.5 and rng.randf() < 0.06:
				return press.call("blue")
			if g.ready_for("red") and d > 6.0 and d < 40.0 and rng.randf() < 0.05:
				return press.call("red")
		"maki":
			if g.action == "guard":
				return {}
			if g.ready_for("red") and s.alive and s.action in ["rush", "cleave", "counter"] and g.dist_to(s) < 5.0 and rng.randf() < skill * 0.5:
				_begin_hold("red", rng.randf_range(0.5, 1.2))
				return press.call("red")
			if g.ready_for("purple") and d < 30.0 and rng.randf() < 0.05:
				return press.call("purple")
			if g.ready_for("blue") and d < 9.0 and d > 2.0 and rng.randf() < 0.06:
				inp["look"] = _look_at(g, tgt.center(), 1.0)
				return press.call("blue")
		"todo":
			if g.ready_for("blue") and s.alive and s.action in ["dismantle", "fuga", "world", "grid"] and rng.randf() < skill * 0.3:
				return press.call("blue")
			if g.ready_for("purple") and d < 25.0 and rng.randf() < 0.1:
				return press.call("purple")
			if g.ready_for("red") and d < 6.0 and rng.randf() < 0.02:
				return press.call("red")
			if g.ready_for("blue") and d > 12.0 and rng.randf() < 0.02:
				return press.call("blue")
		"sukuna_yuji", "sukuna_megumi", "sukuna_true":
			if g.kit == "sukuna_megumi" and g.ready_for("sdomain") and d < 30.0 and rng.randf() < 0.1:
				return press.call("sdomain")
			if g.kit == "sukuna_true" and g.ready_for("sdomain") and d < 80.0 and rng.randf() < 0.08:
				inp["look"] = _look_at(g, tgt.center(), 1.0)
				return press.call("sdomain")
			if g.ready_for("purple") and d < 60.0 and rng.randf() < 0.1:
				inp["look"] = _look_at(g, tgt.center(), 1.0)
				return press.call("purple")
			if g.ready_for("red") and d < 3.6 and rng.randf() < 0.15:
				return press.call("red")
			if g.ready_for("blue") and d > 3.0 and d < 60.0 and rng.randf() < 0.12:
				inp["look"] = _look_at(g, tgt.center(), 1.0)
				return press.call("blue")
		"megumi":
			var mh: Rika = b.roster.ally_of("maho")
			if mh != null and mh.untamed and mh.life < 3.5:
				inp["move"] = _to_stick(g, (g.position - mh.position).normalized())
				if g.ready_for("blink"):
					inp["blink"] = true
				return inp
			if g.ready_for("blue") and d < 30.0:
				return press.call("blue")
			if g.ready_for("sdomain") and d < 25.0 and rng.randf() < 0.08:
				inp["look"] = _look_at(g, tgt.center(), 1.0)
				return press.call("sdomain")
			if g.ready_for("red") and d < 60.0 and rng.randf() < 0.06:
				return press.call("red")
			if g.ready_for("purple") and (s.hp < s.max_hp * 0.4 or g.hp < g.max_hp * 0.3) and rng.randf() < 0.05:
				return press.call("purple")
		"angel":
			var near_shot:= false
			for p: Dictionary in b.projectiles:
				if int(p.get("team", 1)) == 1 and (p["pos"] as Vector3).distance_to(g.center()) < 14.0:
					near_shot = true
			if g.ready_for("red") and (near_shot or (s.alive and g.dist_to(s) < 9.0 and s.action in ["dismantle", "fuga", "grid", "world", "domain", "rct"])):
				return press.call("red")
			if g.ready_for("purple") and d < 80.0 and rng.randf() < 0.15:
				return press.call("purple")
			if g.ready_for("blue") and d > 4.0 and d < 60.0 and rng.randf() < 0.1:
				inp["look"] = _look_at(g, tgt.center(), 1.0)
				return press.call("blue")
		"toji":
			if g.ready_for("blue") and d < 4.2 and s.alive and (s.action != "" or rng.randf() < 0.05):
				return press.call("blue")
			if g.ready_for("red") and d > 6.0 and d < 24.0 and rng.randf() < 0.08:
				inp["look"] = _look_at(g, tgt.center(), 1.0)
				return press.call("red")
			if g.ready_for("purple") and d < 10.0:
				return press.call("purple")
	return {}
