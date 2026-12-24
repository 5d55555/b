class_name Sukuna
extends Fighter
var phase:= 1
var ce:= 150.0
var max_ce:= 150.0
var ce_rest:= 0.0
var brain:= 0.0
var power_ratio:= 1.0
var pace_ratio:= 1.0
var pact:= {}
var pact_time:= 0.0
var reformed:= false
var dom:= 0.0
var cd:= {"dismantle": 0.6, "dis2": 1.0, "dis3": 2.0, "dis4": 4.0, "grid": 5.0, "cleave": 0.0, "rush": 0.0, "fuga": 6.0, "world": 2.0, "dodge": 0.0, "rct": 0.0, "throw": 4.0}
var _throw_target:= {}
const RCT_CD:= 5.0
const ARM_MAX:= 260.0
const DIS:= [[0.05, 0.5, "dismantle", "flick"], [0.18, 1.1, "dis2", "cast_r"], [0.42, 2.4, "dis3", "sign"], [0.95, 5.0, "dis4", "chant"]]
var _dodge_left:=false
var arm_hp:= {"l": ARM_MAX, "r": ARM_MAX}
var dis_ver:= 1
var _dis_dir:= Vector3.ZERO
var _grid_at:= Vector3.ZERO
var aim_hands:= false
var knows_repair:= false
var repair_count:= 0
var repair_rest:= 0.0
var think_t:= 1.2
var strafe_dir:= 1.0
var strafe_t:= 2.0
var last:= ""
var rng:= RandomNumberGenerator.new()
var player: Gojo
var P: Dictionary
var mahoraga_alive:= false
var rct_used:= false
var burnout:= 0.0
var recover_t:= 0.0
var _fuga_point:= Vector3.ZERO
var _tele = null
var _world_dir:= Vector3.FORWARD
var _arrive:= -1.0
var _react_t:= -1.0
var _shots:= 0
var _light_hits:= 0
var _light_t:= 0.0
var _heavy_hits:= 0
var _heavy_t:= 0.0
var _tele2 = null
var _tele3 = null
var _world_said:= false
const RUSH_HITS:= [[0.13, "punch_r", 26.0, 1.5], [0.32, "punch_l", 28.0, 1.5], [0.55, "kick", 38.0, 9.0]]
func setup(b: Node, params: Dictionary, seed_value: int) -> void:
	setup_common(b, Rig.build_toji(Settings.effective_quality()==0) if b.summer else Rig.build_sukuna(Settings.effective_quality() == 0))
	display_name = "两面宿傩"
	team = 1
	P = params
	max_hp = P["hp"]
	hp = max_hp
	speed = [8.1, 9.0, 10.2][battle.diff]
	dom = [0.0, 12.0, 20.0][battle.diff]
	rng.seed = seed_value
	if b.summer:
		display_name="禅院甚尔"
		speed=[10.6,12.4,14.6][b.diff]
		max_hp=[2370.0,3100.0,3940.0][b.diff]
		hp=max_hp
		dom=0
		ce=0
func apply_damage(dmg: float, knock: Vector3, stun: float) -> bool:
	if battle.summer:
		bf_taken=-1
		return super.apply_damage(dmg,knock*0.7,minf(stun,0.32) if stun>=0.32 else 0.0)
	if battle.training:
		hp = maxf(0,hp-dmg)
		bf_taken = -1
		return false
	var bf:= bf_taken
	bf_taken = -1
	if bf >= 0 and action != "clash":
		var limit: int = int(battle.gojo.K["bf_chain"])
		if action == "counter":
			super.apply_damage(dmg, knock * 0.4, 0.0)
			return false
		if bf < limit - 1:
			_light_hits = 0
			var hit:= super.apply_damage(dmg, knock, stun)
			if hit:
				hitstun *= 0.75
				if action != "":
					_cancel()
			return hit
		super.apply_damage(dmg, knock * 0.4, 0.0)
		_heavy_hits = 0
		_light_hits = 0
		battle.gojo.bf_chain = -1
		if alive and stunned <= 0.0 and recover_t <= 0.0 and action not in ["summon", "world", "domain", "rct"]:
			hitstun = 0.0
			_cancel()
			_start("counter")
		return false
	if stun < 0.6 and stunned <= 0.0:
		_light_hits += 1
		_light_t = 1.6
		super.apply_damage(dmg, knock * 0.3, 0.0)
		return false
	_light_hits = 0
	if _heavy_hits >= 2 and stunned <= 0.0:
		super.apply_damage(dmg, knock * 0.4, 0.0)
		_heavy_hits = 0
		_light_hits = 5
		return false
	_heavy_hits += 1
	_heavy_t = 3.0
	if action == "clash":
		super.apply_damage(dmg, Vector3.ZERO, 0.0)
		return false
	var interrupted:= super.apply_damage(dmg, knock, stun)
	if interrupted:
		hitstun *= 0.75
		if action != "":
			_cancel()
	return interrupted
func die() -> void:
	if battle.training:
		battle._pin_dummy()
	else:
		super()

func notify_threat(kind: String) -> void:
	if battle.training:
		return
	if not alive or stunned > 0.0 or cd["dodge"] > 0.0 or _react_t >= 0.0:
		return
	if action != "" and action != "dismantle":
		return
	var chance: float = P["dodge"] * (1.0 if kind == "purple" else 0.6)
	if rng.randf() < chance:
		_react_t = P["react"]
var bf_taken:= -1
func _tp() -> Vector3:
	if battle.roster.hidden():
		return battle.roster.lost_pos
	return player.position
func _td() -> float:
	var p:= _tp()
	return Vector2(p.x - position.x, p.z - position.z).length()
var soul:= 0.0
func tick(dt: float) -> void:
	timers(dt)
	brain = maxf(0,brain-dt)
	ce_rest = maxf(0,ce_rest-dt)
	if alive and battle.state=="fight":
		var rate:= 1.625 if ce_rest>0 or battle.domain in ["shrine","clash"] else 6.5
		ce = minf(max_ce,ce+rate*dt)
	if brain>0 and action in ["world","domain","cleave","dismantle","fuga","grid","repair"]:
		_cancel()
	for k: String in cd:
		cd[k] = maxf(0.0, cd[k] - dt)
	burnout = maxf(0.0, burnout - dt)
	repair_rest = maxf(0.0, repair_rest - dt)
	if burnout <= 0.0 and brain<=0:
		dom = minf(100.0, dom + (2.5 if phase >= 2 else 1.75) * dt * P["agg"])
	if not alive:
		rig.lying = move_toward(rig.lying, 1.0, dt * 3.0)
		physics(dt)
		rig.animate(dt)
		return
	if recover_t > 0.0:
		recover_t -= dt
		var since:= 2.6 - recover_t
		if stunned <= 0.0:
			rig.pose("flick" if since < 0.9 else "hit", 30.0 if since < 0.9 else 5.0)
		if since >= 0.7 and not _world_said:
			_world_said = true
			if battle.world_by_example:
				battle.hud.subtitle("宿傩：多谢了，魔虚罗。示范已经够了。", 2.6, Color(1, 0.6, 0.6))
			else:
				battle.hud.subtitle("宿傩：……这就是，斩断世界的斩击。", 2.6, Color(1, 0.6, 0.6))
		stunned = maxf(0.0, stunned - dt)
		hitstun = maxf(0.0, hitstun - dt)
		if recover_t <= 0.0:
			recover_t = 0.0
			think_t = 0.3
			if battle.diff >= 1 and not rct_used and cd["rct"] <= 0.0 and pact.get("cost","")!="rct":
				rct_used = true
				start_action("rct")
		physics(dt)
		rig.animate(dt)
		return
	if stunned > 0.0:
		_cancel()
		rig.pose("relaxed" if battle.domain == "court" else "stun", 10.0)
		rig.run_amt = 0.0
		physics(dt)
		rig.animate(dt)
		return
	if hitstun > 0.0:
		if action != "" and (not armor):
			_cancel()
		if action == "":
			rig.pose("hit", 24.0)
			rig.run_amt = 0.0
			physics(dt)
			rig.animate(dt)
			return
	_light_t -= dt
	if _light_t <= 0.0:
		_light_hits = 0
	_heavy_t -= dt
	if _heavy_t <= 0.0:
		_heavy_hits = 0
	if _light_hits >= 5 and alive and action in ["", "dismantle"] and hitstun <= 0.0:
		_light_hits = 0
		_cancel()
		_start("counter")
	if _react_t >= 0.0:
		_react_t -= dt
		if _react_t < 0.0 and (action == "" or action == "dismantle"):
			_cancel()
			_start("dodge")
	if action == "":
		_free(dt)
	else:
		_run(dt)
	physics(dt)
	rig.animate(dt)
func end_action() -> void:
	if battle:
		battle.enemy_drop(self)
	super()
	hover = false
	_tele = null
	_tele2 = null
	_tele3 = null
	_arrive = -1.0
func first_world_slash() -> void:
	_world_dir = flat_dir_to(player.position)
	yaw = atan2(_world_dir.x, _world_dir.z)
	cd["world"] = 7.0
	recover_t = 2.6
	_world_said = false
	rig.pose("flick", 80.0)
	battle.world_slash(self, _world_dir, true)
func start_burnout(dur: float) -> void:
	burnout = maxf(burnout, dur)
	if action in ["dismantle", "cleave", "fuga", "world", "domain", "grid"]:
		_cancel()
func _cancel() -> void:
	battle.enemy_drop(self)
	armor = false
	_tele = null
	_tele2 = null
	_tele3 = null
	_arrive = -1.0
	if action != "":
		end_action()
		think_t = maxf(think_t, 0.35)
func _start(a: String) -> void:
	start_action(a)
	last = a
	_shots = 0
	_arrive = -1.0
	armor = a in ["domain", "world", "summon", "fuga"]
func _free(dt: float) -> void:
	if battle.mock_move(dt):
		return
	if player == null or not player.alive:
		rig.pose("spread", 6.0)
		rig.run_amt = 0.0
		return
	var d:= _td()
	var pref: float = [4.0, 3.5, 5.0][phase - 1] if player.infinity_on() else [9.0, 8.0, 10.0][phase - 1]
	if not player.is_gojo():
		pref = [5.0, 4.5, 6.0][phase - 1]
		if player.sword_t > 0.0:
			pref = 15.0
	var to_p:= flat_dir_to(_tp())
	strafe_t -= dt
	if strafe_t <= 0.0:
		strafe_dir = - strafe_dir
		strafe_t = rng.randf_range(1.2, 2.8)
	var mv:= Vector3(- to_p.z, 0, to_p.x) * strafe_dir * 0.75
	if d > pref + 1.5:
		mv += to_p * (2.4 if d > 9.0 else 1.25)
	elif d < pref - 2.0:
		mv -= to_p * 0.7
	if battle.tactic=="wait":
		rig.pose("guard",8)
		rig.run_amt = 0
		return
	if battle.signing() or battle.is_chanting() or battle.tactic=="rush" or (battle.tactic=="cleave" and d>3.4):
		if d>2.1:
			mv = to_p*3.0
		think_t = minf(think_t,0.08)
	elif battle.tactic=="retreat":
		mv = -to_p
	elif battle.tactic=="dismantle" and d<3:
		mv = -to_p
	var spd:= speed * pace_ratio * (1.15 if phase == 3 else 1.0) * (0.6 if battle.roster.slow_t > 0.0 else 1.0)
	if mv.length() > 0.05:
		position += mv.normalized() * spd * 0.8 * dt
	rig.run_amt = move_toward(rig.run_amt, clampf(mv.length(), 0.0, 1.0), dt * 6.0)
	rig.set_base("relaxed" if phase == 1 else "idle")
	rig.pose(rig.base_pose, 10.0)
	face_toward(_tp(), dt, 10.0)
	if player.sword_t > 0.0 and dist_to(player) < 5.5 and cd["dodge"] <= 0.0 and rng.randf() < 0.6:
		_start("dodge")
		return
	think_t -= dt
	if think_t <= 0.0:
		_think(d)
func _think(d: float) -> void:
	var w:= {}
	var agg: float = P["agg"]*clampf(1+(battle.anger-10)*0.007+(battle.respect-12)*0.004,0.85,1.85)
	var tech_ok: bool = brain<=0 and burnout <= 0.0 and battle.roster.confiscated <= 0.0
	var above:= player.position.y - position.y > 2.0
	if cd["rush"] <= 0.0 and d < 26.0 and (d > 2.4 or above or player.infinity_on() or not tech_ok):
		w["rush"] = 4.0 * agg * (1.5 if d > 6.0 else 1.0)
	if tech_ok and cd["cleave"] <= 0.0 and d < 3.8 and battle.player_exposed():
		w["cleave"] = 4.0
	var both_hands: bool = arm_hp["l"] > 0.0 and arm_hp["r"] > 0.0
	aim_hands = player.action in ["purple", "domain", "blue_max", "red_max"] or player.dom >= 100.0
	var dis_w:= {}
	if tech_ok and cd["dismantle"] <= 0.0 and d > 2.6:
		dis_w[1] = 2.8 + (2.5 if not battle._carry_bld.is_empty() else 0.0)
	if tech_ok and cd["dis2"] <= 0.0 and d > 6.0:
		dis_w[2] = 2.0
	if tech_ok and both_hands and cd["dis3"] <= 0.0 and d > 9.0:
		dis_w[3] = 1.4 + (1.5 if aim_hands else 0.0)
	if tech_ok and both_hands and cd["dis4"] <= 0.0 and d > 14.0:
		dis_w[4] = 0.8
	var best_v:= 0
	var best_w:= 0.0
	for v: int in dis_w:
		if dis_w[v] * rng.randf_range(0.6, 1.4) > best_w:
			best_w = dis_w[v]
			best_v = v
	if best_v > 0:
		dis_ver = best_v
		w["dismantle"] = best_w + (1.6 if d > 10.0 else 0.0)
	if tech_ok and both_hands and cd["grid"] <= 0.0 and d > 5.0 and d < 60.0:
		w["grid"] = 1.2 + (3.0 if not battle._carry_bld.is_empty() else 0.0) + (1.5 if battle.arena.find_building_near(player.position, 8.0) >= 0 else 0.0)
	var in_my_shrine: bool = battle.domain == "shrine" and not battle.shrine.is_empty()
	var shrine_dust: float = float(battle.shrine.get("dust", 0.0)) if in_my_shrine else 0.0
	if tech_ok and cd["fuga"] <= 0.0 and ((in_my_shrine and shrine_dust >= 40.0 and battle.in_shrine(player.position)) or (d > 6.0 and (phase >= 2 or hp < max_hp * 0.85))):
		w["fuga"] = (4.8 + 6.8 * (shrine_dust / 100.0)) if in_my_shrine else 1.6
	if tech_ok and ce>1.0 and pact.get("cost","")!="domain" and dom >= 100.0 and (not battle.domain_busy() or battle.domain == "pshrine") and (arm_hp["l"] > 0.0 or arm_hp["r"] > 0.0):
		w["domain"] = 9.0
	if brain<=0 and pact.get("cost","") not in ["rct","burnout"] and burnout > 0.35 and knows_repair and repair_rest <= 0.0 and battle.roster.rct_block <= 0.0 and battle.roster.confiscated <= 0.0:
		_start("repair")
		return
	if tech_ok and phase == 3 and cd["world"] <= 0.0 and d > 3.0:
		w["world"] = 3.6
	if ((hp < max_hp * 0.7 and hp < max_hp - soul - 60.0) or arm_hp["l"] <= 0.0 or arm_hp["r"] <= 0.0) and cd["rct"] <= 0.0 and battle.roster.rct_block <= 0.0:
		w["rct"] = 3.0 + (2.0 if arm_hp["l"] <= 0.0 or arm_hp["r"] <= 0.0 else 0.0)
	if cd["throw"] <= 0.0 and d > 6.0 and d < 40.0:
		_throw_target = battle.arena.find_throwable_near(position, 4.5)
		if _throw_target.is_empty() or rng.randf() < 0.5:
			var bi: int = battle.arena.find_building_near(position, 10.0, player.position)
			if bi >= 0:
				_throw_target = {"type": "building", "slot": bi, "key": battle.arena._b_key[bi]}
		if not _throw_target.is_empty():
			w["throw"] = (3.2 if not player.infinity_on() else 0.8) * (1.6 if player.position.y > 3.0 else 1.0)
	if player.action in ["heal", "repair", "purple", "blue_max", "red_max"]:
		for k in ["rush", "dismantle", "fuga"]:
			if w.has(k):
				w[k] *= 2.5
	if player.position.y > 2.0:
		w.erase("cleave")
		if w.has("rush"):
			w["rush"] *= 3.0
	if player.infinity_on():
		for k in ["dismantle", "fuga"]:
			if w.has(k):
				w[k] *= 0.3
		for k in ["rush", "cleave", "world"]:
			if w.has(k):
				w[k] *= 1.6
	elif not player.is_gojo():
		for k in ["dismantle", "fuga"]:
			if w.has(k):
				w[k] *= 1.4
		if player.sword_t > 0.0:
			for k in ["rush", "cleave"]:
				w.erase(k)
			if w.has("dismantle"):
				w["dismantle"] *= 2.0
		if battle.roster.hidden():
			for k in ["rush", "cleave", "grid", "throw"]:
				w.erase(k)
	else:
		for k in ["dismantle", "fuga"]:
			if w.has(k):
				w[k] *= 3.0
	if w.has(last):
		w[last] *= 0.45
	if (player.action in ["purple", "domain", "blue_max", "red_max"] or player.heal_t >= 0.0) and w.has("rush"):
		w["rush"] *= 3.0
	if pact.get("cost","")=="rct":
		w.erase("rct")
	if cd.rush<=0 and d<29 and not battle.roster.hidden() and (battle.signing() or battle.is_chanting() or battle.tactic=="rush"):
		w.rush = 36.0*agg
		aim_hands = true
	if battle.tactic!="" and battle.tactic in w and battle.tactic_left>0:
		_start(battle.tactic)
		battle.tactic = ""
		return
	if battle.tactic in ["retreat","cleave","dismantle"] and battle.tactic_left>0.7:
		think_t = 0.1
		return
	for key in ["fuga","world","domain","grid"]:
		if w.has(key):
			w[key] *= 1.0+battle.respect*0.011
	w["wait"] = (0.34+battle.playfulness*0.005) / agg
	var total:= 0.0
	for k: String in w:
		total += w[k]
	var r:= rng.randf() * total
	var pick:= "wait"
	for k: String in w:
		r -= w[k]
		if r <= 0.0:
			pick = k
			break
	if pick == "wait":
		think_t = 0.45
		return
	_start(pick)
func _after(cool_key: String, cool: float) -> void:
	if cool_key != "":
		cd[cool_key] = cool
	armor = false
	_tele = null
	_tele2 = null
	_tele3 = null
	end_action()
	var mul:= (1.12 if mahoraga_alive else 0.84) * (0.79 if phase == 3 else 1.0)
	think_t = P["think"] * rng.randf_range(0.7, 1.3) * mul
func _run(dt: float) -> void:
	action_t += dt
	rig.run_amt = move_toward(rig.run_amt, 0.0, dt * 8.0)
	match action:
		"dismantle":
			var spec: Array = DIS[dis_ver - 1]
			var wind: float = spec[0]
			if dis_ver == 1 or action_t < wind:
				face_toward(_tp(), dt, 40.0)
			if at(0.0):
				var aim_p: Vector3 = battle.roster.lost_pos + Vector3(0, 1.0, 0) if battle.roster.hidden() else player.center() + player.vel * 0.1
				_dis_dir = battle.roster.aim_error((aim_p - rig.hand_r.global_position).normalized(), self)
				battle.dismantle_tell(self, dis_ver)
			if action_t < wind:
				rig.pose(spec[3], 30.0)
			if at(wind, "fire"):
				rig.pose("flick2" if dis_ver % 2 == 0 else "flick", 50.0)
				battle.spawn_dismantle(self, dis_ver, Vector3.ZERO if dis_ver == 1 else _dis_dir)
			if action_t >= wind + 0.14:
				_after(spec[2], float(spec[1])*0.68)
		"cleave":
			face_toward(player.position, dt, 30.0)
			if action_t < 0.2:
				rig.pose("cleave_gather" if action_t < 0.08 else "cleave_wind", 30.0)
				if fmod(action_t, 0.06) < dt:
					battle.fx.flash(rig.hand_r.global_position, Color(1, 0.1, 0.15, 0.7), 0.3, 0.12)
			if at(0.1) and dist_to(player) > 2.0:
				vel += forward() * minf(12.0, (dist_to(player) - 1.4) * 6.0)
			if at(0.2):
				rig.pose("cleave", 50.0)
				battle.sukuna_cleave(self)
			if action_t >= 0.3 and action_t < 0.42:
				rig.pose("cleave_follow", 18.0)
			elif action_t >= 0.42:
				rig.pose(rig.base_pose, 8.0)
			if action_t >= 0.55:
				_after("cleave", 1.0)
		"rush":
			if action_t < 0.22:
				rig.pose("cleave_wind", 20.0)
				face_toward(player.position, dt, 20.0)
				if at(0.0):
					battle.fx.flash(center() + Vector3(0, 0.5, 0), Color(1, 0.15, 0.15, 0.8), 0.6, 0.25)
					Sfx.play("whoosh", -2.0, 0.7)
			elif _arrive < 0.0:
				rig.pose("dash", 20.0)
				face_toward(player.position, dt, 20.0)
				if player.position.y > 1.5 or position.y > 0.5:
					hover = true
					position.y = move_toward(position.y, player.position.y, 26.0 * dt)
				var d:= dist_to(player)
				var dy:= absf(player.position.y - position.y)
				position += flat_dir_to(player.position) * minf(28.0 * pace_ratio * dt, maxf(0.0, d - 1.6))
				if fmod(action_t, 0.06) < dt:
					battle.fx.flash(center(), Color(1, 0.4, 0.4, 0.25), 0.5, 0.2)
				if d < 1.9 and dy < 1.5:
					_arrive = action_t
				elif action_t > 1.6:
					_after("rush", 1.2)
					return
			else:
				var rt:= action_t - _arrive
				if rt < 0.52 and dist_to(player) > 1.8:
					position += flat_dir_to(player.position) * minf(7.8 * dt, dist_to(player) - 1.8)
				if rt<0.075:
					rig.pose("slip_right",53)
				elif rt>0.185 and rt<0.265:
					rig.pose("slip_left",58)
				elif rt>0.375 and rt<0.495:
					rig.pose("knee_drive",52)
				elif rt>=0.615 and rt<0.746:
					rig.pose("kick_recover",42)
				elif rt >= 0.746:
					rig.pose(rig.base_pose, 16.0)
				face_toward(player.position, dt, 16.0)
				for i in RUSH_HITS.size():
					var hh: Array = RUSH_HITS[i]
					if rt >= float(hh[0]) - 0.055 and rt < hh[0]:
						rig.pose(hh[1], 58.0)
					if rt >= hh[0] and not _action_flags.has("h%d" % i):
						_action_flags["h%d" % i] = true
						rig.pose(hh[1], 58.0)
						var mouth: bool = battle.is_chanting() and absf(position.y-player.position.y)<0.72 and i!=1
						battle.enemy_melee(self, {"dmg": hh[2],"mouth":mouth, "range": 2.4, "angle": 85.0, "kind": "melee", "knock": hh[3], "stun": 0.35 if i < 2 else 0.6})
				if rt >= 0.85:
					_after("rush", [2.9, 2.25, 1.85][battle.diff])
		"fuga":
			if action_t < 0.30:
				rig.pose("fuga_ignite", 22.0)
			elif action_t < 0.76:
				rig.pose("draw_fire", 18.0)
			elif action_t < 1.95:
				rig.pose("bow", 16.0)
			else:
				rig.pose("release_fire", 52.0)
			face_toward(player.position, dt, 10.0)
			if at(0.0):
				var in_sh0: bool = battle.domain == "shrine" and not battle.shrine.is_empty()
				battle.enemy_say("竈·「开」" if in_sh0 else "灶·「开」", 1.8)
				Sfx.play("fuga_charge")
			if action_t < 0.22 or at(0.01,"fuga_lock"):
				_fuga_point = _tp()
			if action_t < 1.95:
				var in_sh: bool = battle.domain == "shrine" and not battle.shrine.is_empty()
				var t_center: Vector3 = (battle.shrine["c"] as Vector3) if in_sh else _fuga_point
				var t_rad: float = maxf(30.0, float(battle.shrine.get("R", 30.0))) if in_sh else 30.0
				var t_col:= Color(1.0, 0.42, 0.08, 0.26) if in_sh else Color(1, 0.3, 0.05, 0.2)
				if _tele == null:
					_tele = battle.fx.telegraph_circle(t_center, t_rad, 0.25, t_col)
					_tele2 = battle.fx.telegraph_ring(t_center, t_rad, 0.25, Color(1.0, 0.78, 0.28, 0.95) if in_sh else Color(1, 0.85, 0.6, 0.9))
				else:
					_tele["t"] = 0.0
					_tele2["t"] = 0.0
					_tele["s0"] = Vector3(t_rad, 1.0, t_rad)
					_tele["s1"] = Vector3(t_rad, 1.0, t_rad)
					_tele2["s0"] = Vector3(t_rad, 1.0, t_rad)
					_tele2["s1"] = Vector3(t_rad, 1.0, t_rad)
					(_tele["mi"] as MeshInstance3D).global_position = Vector3(t_center.x, 0.05, t_center.z)
					(_tele2["mi"] as MeshInstance3D).global_position = Vector3(t_center.x, 0.08, t_center.z)
				if fmod(action_t, 0.028) < dt:
					var aim_d:= (_fuga_point + Vector3(0, 0.5, 0) - rig.hand_l.global_position).normalized()
					battle.fx.fuga_bow(rig.hand_l.global_position, rig.hand_r.global_position, aim_d, clampf(action_t / 1.55, 0.0, 1.0), action_t, phase == 3 or in_sh)
			if at(1.95):
				_tele = null
				_tele2 = null
				battle.spawn_fuga(self, _fuga_point)
			if action_t >= 2.4:
				_after("fuga", 9.0 if phase == 3 else 12.0)
		"domain":
			rig.pose("enmaten", 16.0)
			face_toward(player.position, dt, 8.0)
			if at(0.0):
				battle.enemy_domain_begin(self)
			if at(1.3):
				dom = 0.0
				battle.enemy_domain_cast(self)
			if action_t >= 1.6:
				_after("", 0.0)
		"world":
			face_toward(player.position, dt, 6.0 if action_t < 1.9 else 0.0)
			rig.pose("enmaten" if action_t < 0.72 else ("chant" if action_t < 1.9 else "world_point"), 16.0 if action_t < 1.9 else 46.0)
			if at(0.0):
				battle.world_chant_begin(self)
			if action_t < 1.9:
				_world_dir = flat_dir_to(player.position)
			if action_t < 2.25:
				var w: float = Battle.WORLD_HALF * 2.0
				if _tele == null or _tele2 == null or _tele3 == null:
					_tele = battle.fx.telegraph_line(position, _world_dir, 90.0, w, 0.25)
					_tele2 = battle.fx.telegraph_line(position, _world_dir, 90.0, 0.12, 0.25, Color(1, 0.9, 0.9, 0.9))
					_tele3 = battle.fx.telegraph_line(position, _world_dir, 90.0, 0.12, 0.25, Color(1, 0.9, 0.9, 0.9))
				var locked:= action_t >= 1.9
				var b:= Basis.looking_at(_world_dir, Vector3.UP)
				var side:= Vector3(- _world_dir.z, 0, _world_dir.x)
				var mid:= position + _world_dir * 45.0 + Vector3(0, 0.06, 0)
				for k in 3:
					var item: Dictionary = [_tele, _tele2, _tele3][k]
					item["t"] = 0.0
					var it: MeshInstance3D = item["mi"]
					var off:= [0.0, w * 0.5, - w * 0.5][k] as float
					it.global_transform = Transform3D(b, mid + side * off + Vector3(0, 0.01 * k, 0))
					it.scale = Vector3(w if k == 0 else 0.12, 0.02, 90.0)
				_tele["col"] = Color(1, 0.05, 0.05, 0.75) if locked else Color(1, 0.1, 0.1, 0.45)
			if at(2.25):
				_tele = null
				_tele2 = null
				_tele3 = null
				battle.world_slash(self, _world_dir)
			if action_t >= 2.8:
				_after("world", 11.0)
		"throw":
			face_toward(player.position, dt, 12.0)
			var big: bool = _throw_target.get("type", "") == "building"
			var t_wind:= 0.95 if big else 0.5
			var t_rel:= 1.25 if big else 0.72
			if action_t < t_wind:
				rig.pose("lift", 14.0)
			if at(0.12) and not battle.enemy_pickup(self, _throw_target):
				_after("throw", 2.0)
				return
			if action_t >= t_wind and action_t < t_rel:
				rig.pose("throw_wind", 20.0)
			if at(t_rel, "release"):
				rig.pose("throw", 40.0)
				battle.enemy_throw(self)
			if action_t >= t_rel + 0.28:
				_after("throw", 9.0 if big else 7.0)
		"dodge":
			if at(0.0):
				var to_p:= flat_dir_to(player.position)
				var side:= Vector3(- to_p.z, 0, to_p.x) * (1.0 if rng.randf() < 0.5 else -1.0)
				_dodge_left=side.dot(global_transform.basis.x)>0
				vel = side * 22.0
				invuln = 0.3
				battle.fx.flash(center(), Color(1, 0.6, 0.6, 0.4), 0.8, 0.25)
				Sfx.play("blink", -4.0, 0.8)
			rig.pose(("slip_left" if _dodge_left else "slip_right") if action_t<0.19 else "guard",45)
			if action_t >= 0.32:
				_after("dodge", 2.5)
		"summon":
			rig.pose("summon", 10.0)
			if action_t >= 2.4:
				_after("", 0.0)
		"rct":
			rig.pose("heal", 30.0)
			if at(0.1):
				if battle.roster.rct_block > 0.0:
					battle.hud.toast("宿傩的反转术式不起作用（灵魂受击中）")
				else:
					hp = maxf(hp, minf(max_hp - soul, hp + max_hp * 0.22))
				arm_hp = {"l": ARM_MAX, "r": ARM_MAX}
				cd["rct"] = RCT_CD
				battle.fx.burst(center(), Color(0.6, 1.0, 0.7, 0.6), 0.5, 2.0, 0.6)
			if action_t >= 0.25:
				_after("rct", RCT_CD)
		"repair":
			rig.pose("heal", 30.0)
			if at(0.12) and burnout > 0.0 and battle.roster.rct_block <= 0.0:
				burnout = 0.0
				repair_count += 1
				repair_rest = minf(12.0, 3.0 + 1.5 * repair_count)
				dom = maxf(dom, 40.0)
				battle.on_sukuna_repair(self)
			if action_t >= 0.3:
				_after("", 0.0)
		"grid":
			face_toward(player.position, dt, 20.0)
			rig.pose("hands_sign" if action_t < 0.35 else "spread", 18.0 if action_t < 0.35 else 40.0)
			if at(0.0):
				_grid_at = battle.grid_target(self)
				battle.grid_tell(self, _grid_at)
			if at(0.4):
				battle.grid_slash(self, _grid_at)
			if action_t >= 0.62:
				_after("grid", 6.0)
		"clash":
			rig.pose("hands_sign", 12.0)
		"counter":
			rig.pose("cleave_wind" if action_t < 0.22 else "spread", 30.0)
			if at(0.0):
				battle.fx.flash(center(), Color(1, 0.2, 0.2, 0.6), 1.2, 0.2)
			if at(0.22):
				battle.enemy_aoe(self, position, 3.0, {"dmg": 40.0, "kind": "melee", "knock": 13.0, "stun": 0.5})
			if action_t >= 0.6:
				_after("", 0.0)
		_:
			_after("", 0.0)
