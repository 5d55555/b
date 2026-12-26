class_name Gojo
extends Fighter
const MELEE:= [
	{"dur": 0.3, "hit": 0.11, "dmg": 16.0, "range": 2.4, "knock": 2.0, "stun": 0.34},
	{"dur": 0.3, "hit": 0.11, "dmg": 18.0, "range": 2.4, "knock": 2.0, "stun": 0.34},
	{"dur": 0.38, "hit": 0.15, "dmg": 22.0, "range": 2.6, "knock": 3.0, "stun": 0.38},
	{"dur": 0.52, "hit": 0.2, "dmg": 38.0, "range": 2.7, "knock": 11.0, "stun": 0.65},
]
const COST:= {"blue": 1.0, "red": 1.0, "purple": 1.0, "purple120": 1.0, "blink": 1.0, "heal": 1.0, "domain": 1.0, "repair": 1.0, "sdomain": 1.0}
const COOLDOWN:= {"blue": 5.0, "red": 7.0, "blink": 0.225, "heal": 5.0, "sdomain": 3.0}
const BLINK_DIST:= 9.0
const HEAL_TIME:= 0.1
const REPAIR_TIME:= 0.1
const FLY_MAX:= 22.0*Fighter.AIR_LIMIT_SCALE
const AIR_TAP_TIME:=0.17
const RISE_V:= 8.0
const HOLD:= 0.28
const BURNOUT:= 15.0
const PIERCE:= ["melee", "counter", "shrine", "world"]
const TECHNIQUES:= ["blue", "red", "purple", "domain", "blink"]
const REPAIR_HOLD:= 0.15
const PICK_HOLD:= 0.3
const THROW_MULT:= 20.0
const PURPLE_CHARGE:= 1.2
const PURPLE_FULL:= 2.0
const PURPLE_AUTO:= 2.6
const ARM_MAX:= 150.0
const PURPLE_RECOVER:= 0.15
const DOMAIN_CAST:= 0.5
var ce:= 100.0
var max_ce:= 100.0
var ce_delay:= 0.0
var tech:= 0.0
var dom:= 0.0
var cd:= {"blue": 0.0, "red": 0.0, "blink": 0.0, "heal": 0.0, "sdomain": 0.0}
var combo:= 0
var _combo_gap:= 0.0
var _queued:= false
var _queued_bf:= false
var _pressed_early:= false
var bf_window:= 0.0
var bf_armed:= false
var zone:= 0.0
var look_yaw:= PI
var look_pitch:= 0.0
var move_world:= Vector3.ZERO
var burnout:= 0.0:
	set(value):
		if lab_burn<0: value=0.0
		if lab_burn>0: value=10.0
		var changed:= (burnout>0.0)!=(value>0.0)
		burnout = maxf(0.0,value)
		if changed and kit=="uro":
			if rig and rig.sky_effect:
				rig.sky_effect.set_enabled(burnout<=0.0)
			if burnout>0:
				if _rise_t>0 and vel.y>0:vel.y=0
				_clear_flight()
				if battle and battle.roster:
					battle.roster.sky_left = 0.0
					battle.roster.sky_bonus = 0.0
var repair_streak:= 0
var bf_count:= 0
var blocked_count:= 0
var purple120:= false
var aim_target: Fighter
var _blink_side:= 1.0
var _atk_hold:= 0.0
var chant:= {}
var flying:= false
var thrusting:= false
var _rise_t:= 0.0
var flight_hold:=false
var _flight_down:=false
var _flight_press:=-1.0
var _held_before_press:=false
var heal_t:= -1.0
var arm_hp:= {"l": ARM_MAX, "r": ARM_MAX}
var _last_pos:= Vector3.INF
var _run:= 0.0
var pose_throw:= 0.0
var _pose_after:= ""
var _pose_after_t:= 0.0
var clash_hold:= ""
var sd:= 0.0
var repair_t:= -1.0
var _heal_req:= 0.0
var _buf:= {}
var carrying:= {}
var _pick_tried:= false
var kit:= "gojo"
var K: Dictionary = Kits.DEF["gojo"]
var dash_t:= -1.0
var _dash_dir:= Vector3.ZERO
var _dash_v:= 0.0
var bf_chain:= 0
var seal:= false
var rct_focus:= 0.0
var chant_time:= 0.0
var mute_time:= 0.0
var pact:= {}
var pact_time:= 0.0
var last_skill:= "待机"
var last_skill_at:= 0.0
var power_ratio:= 1.0
var pace_ratio:= 1.0
var seal_break:= 0.0
var _bf_last:= -99.0
var rika_t:= 0.0
var amber_t:= -1.0
var sword_t:= 0.0
var guard_store:= 0.0
var hidden_t:= 0.0
var ambush_t:= 0.0
var feints:= 0
var _feint_t:= -99.0
var _flurry_i:= 0
var techs_used:= {}
var berserk_t:= 0.0
var dispel_t:= 0.0
func setup(b: Node, kit_name:= "gojo") -> void:
	hover_ceiling=FLY_MAX
	kit = kit_name if Kits.DEF.has(kit_name) else "gojo"
	K = Kits.DEF[kit].duplicate(true)
	setup_common(b, Rig.build_player(kit, Settings.effective_quality() == 0))
	display_name = str(K["name"])
	team = 0
	max_hp = float(K["hp"])
	hp = max_hp
	speed = float(K["speed"])
	height = float(K["height"])
	if not K["ce"]:
		ce = 0.0
		max_ce = 0.0
	if kit != "gojo":
		for k: String in ["blue", "red", "purple", "domain", "blink"]:
			if not cd.has(k):
				cd[k] = 0.0
		for rk: String in K.get("ready", []):
			if rk == "purple":
				tech = 100.0
			elif rk == "domain":
				dom = 100.0
var debug_weapon:="default"
var fists_only:=false
var lab_burn:=0
var free_ce:=false

func weapon_kit() -> String:
	if debug_weapon=="default":return kit
	return "yuji" if debug_weapon=="empty" else debug_weapon

func attack_style() -> String:
	if debug_weapon=="mahoraga":return "blade"
	return Kits.STYLE.get(weapon_kit(),"fist")

func melee_hit(i: int) -> Dictionary:
	if debug_weapon!="default":return Kits.hit(weapon_kit(),i)
	if kit == "gojo":
		return MELEE[i]
	return Kits.hit(kit, i)
func is_gojo() -> bool:
	return kit in ["gojo", "yutajo"]
func is_sukuna() -> bool:
	return kit in ["sukuna_yuji", "sukuna_megumi", "sukuna_true"]
func can_repair() -> bool:
	return lab_burn<=0 and (is_gojo() or is_sukuna()) and pact.get("cost","") not in ["rct","burnout"]
func repair_cost() -> float:
	return (12.0 + minf(12.0, 3.0 * repair_streak)) if is_sukuna() else COST["repair"]
func base_cost(skill: String) -> float:
	if is_gojo():
		return COST.get(skill, 0.0)
	if skill == "heal":
		return float(K["heal"][2]) if not (K["heal"] as Array).is_empty() else 0.0
	if skill == "domain":
		return float(K["domain"][1]) if not (K["domain"] as Array).is_empty() else 0.0
	if skill == "blink":
		return float(K["dash"][2])
	if skill == "sdomain":
		return float((K["cost"] as Dictionary).get("sdomain", COST["sdomain"]))
	return float((K["cost"] as Dictionary).get(skill, 0.0))
func cd_max(skill: String) -> float:
	if kit == "yutajo" and skill == "sdomain":
		return float(K["cd"]["sdomain"])
	if is_gojo():
		return COOLDOWN.get(skill, 1.0)
	if skill == "sdomain" and K.get("x4", false):
		return float((K["cd"] as Dictionary).get("sdomain", 10.0))
	match skill:
		"blink":
			return float(K["dash"][1]) * (0.6 if amber_t > 0.0 else 1.0)
		"heal":
			return float(K["heal"][1]) if not (K["heal"] as Array).is_empty() else 1.0
		"sdomain":
			return COOLDOWN["sdomain"]
	return float((K["cd"] as Dictionary).get(skill, 1.0))
func has_slot(slot: String) -> bool:
	return (slot == "domain" and domain_awakened) or (slot == "heal" and awakened) or (Kits.BTN.get(kit, {}) as Dictionary).has(slot)
func techniques() -> Array:
	if kit=="gojo_school":return ["blue","sdomain"]
	if is_gojo():
		return TECHNIQUES
	if K.get("x4", false) and kit != "sukuna_true":
		return ["blue", "red", "purple", "domain", "sdomain"]
	return ["blue", "red", "purple", "domain"]
func eye() -> Vector3:
	return position + Vector3(0, 2.79 if kit=="mahoraga" else (2.04 if kit=="sukuna_true" else 1.74), 0)
func aim_dir() -> Vector3:
	return Vector3(sin(look_yaw) * cos(look_pitch), sin(look_pitch), cos(look_yaw) * cos(look_pitch))
func infinity_on() -> bool:
	return alive and not immobile and burnout <= 0.0 and is_gojo()
func repair_death_chance() -> float:
	return minf(1.0, 0.25 + 0.1 * repair_streak)
func bf_timing_window() -> float:
	var w: float = [0.16, 0.12, 0.09][battle.diff] * float(K["bf"])
	if amber_t > 0.0:
		w *= 1.3
	return w * (1.6 if zone > 0.0 else 1.0)
func gain(t_amt: float, d_amt: float) -> void:
	var tk:= 1.0 if kit == "gojo" else (1.35 if kit == "yutajo" else (3.8 if kit=="yuji" else 2.5))
	if amber_t > 0.0:
		tk = 0.0
	tech = minf(100.0, tech + t_amt * tk)
	var dk:= 1.0
	if kit != "gojo":
		dk = 0.0 if (K["domain"] as Array).is_empty() else float(K["domain"][3])
	dom = minf(100.0, dom + d_amt * dk)
func spend(cost: float) -> void:
	if free_ce:return
	if not K["ce"]:
		return
	ce = maxf(0.0, ce - cost)
	ce_delay = 0.7
func rule_factor(key: String) -> float:
	if not pact.has("vm"):
		return 1.0
	var change:= float(pact.vm.mods.get(key,0))
	return clampf(1.0+0.01*change,0.0,10.0 if key=="speed" else 1000.0)
func ready_for(skill: String) -> bool:
	if kit=="nanami":
		if debug_weapon=="empty" and skill in ["blue","red"]:return false
		if skill=="purple" and battle and battle.roster and battle.roster.overtime>0:return false
	if kit=="gojo_school" and skill in ["red","purple","domain","heal","seal"]:return false
	if kit=="mai" and skill in ["blue","red","purple"]:
		if debug_weapon=="empty":return false
		if battle and battle.roster and not battle.roster.ammo_ready(skill):return false
	if fists_only and skill not in ["jump","blink","atk"]:return false
	if kit in Kits.MIWA and debug_weapon=="empty" and skill in ["blue","red","purple"]:return false
	if skill=="domain" and battle and battle.vow_delay>0:
		return false
	if bound_spell(skill) and mute_time>0:
		return false
	if kit=="shoko" and skill in ["red","purple"] and pact.get("cost","")=="rct":
		return false
	if (skill=="domain" and pact.get("cost","")=="domain") or (skill=="heal" and pact.get("cost","")=="rct"):
		return false
	if immobile or (kit=="inumaki" and skill in ["blue","red","purple"] and silenced>0):
		return false
	if not is_gojo():
		return _kit_ready(skill)
	if burnout > 0.0 and skill in TECHNIQUES:
		return false
	match skill:
		"purple":
			return tech >= 100.0 and ce >= cost_of("purple")
		"domain":
			return dom >= 100.0 and ce >= COST["domain"] and hands_ok() and (battle == null or battle.domain not in ["clash", "void"])
		_:
			return cd.get(skill, 0.0) <= 0.0 and _spendable() >= cost_of(skill)
func _kit_ready(skill: String) -> bool:
	if not has_slot(skill) and skill != "heal":
		return false
	if burnout > 0.0 and skill in ["blue", "red", "purple", "domain"]:
		return false
	if skill == "sdomain" and K.get("x4", false):
		if burnout > 0.0 and kit != "sukuna_true":
			return false
		if kit == "sukuna_megumi" and battle != null and battle.roster.ally_of("maho") != null:
			return false
		return cd.get("sdomain", 0.0) <= 0.0 and ((not K["ce"]) or ce >= cost_of("sdomain"))
	var c:= cost_of(skill)
	var ce_ok: bool = (not K["ce"]) or ce >= c
	match skill:
		"heal":
			return not (K["heal"] as Array).is_empty() and cd.get("heal", 0.0) <= 0.0 and ce_ok
		"domain":
			return dom >= 100.0 and ce_ok and hands_ok() and (battle == null or battle.domain not in ["clash", "void", "kdomain", "court", "pshrine"])
		"purple":
			match kit:
				"yuta":
					return tech >= 100.0 and rika_t > 0.0 and ce_ok
				"megumi":
					return tech >= 100.0 and (battle == null or battle.roster.ally_of("maho") == null)
				"kashimo":
					if amber_t > 0.0:
						return cd.get("purple", 0.0) <= 0.0
					return amber_t == -1.0 and tech >= 100.0
			return tech >= 100.0 and ce_ok
		"red":
			if kit == "maki":
				return cd.get("red", 0.0) <= 0.0
			if kit == "yuta" and rika_t > 0.0:
				return false
	return cd.get(skill, 0.0) <= 0.0 and ce_ok
func why_not(skill: String) -> String:
	if kit=="mai" and skill in ["blue","red","purple"]:
		if debug_weapon=="empty": return "需要装备武器"
		if not battle.roster.ammo_ready(skill):return battle.roster.ammo_hint(skill)
	if burnout > 0.0 and skill in techniques() and not (skill == "sdomain" and kit == "sukuna_true"):
		return "术式熔断中（%.0f 秒）" % burnout
	match skill:
		"purple":
			if kit == "kashimo" and amber_t < -1.5:
				return "一生只能用一次，已经用过了"
			if kit == "kashimo" and amber_t > 0.0:
				return "冷却中（%.1f 秒）" % cd.get("purple", 0.0)
			if kit == "yuta" and rika_t <= 0.0:
				return "需要先让里香显现"
			if kit == "megumi" and battle != null and battle.roster.ally_of("maho") != null:
				return "魔虚罗已经在场"
			if tech < 100.0:
				return "紫槽未满（%d%%）" % int(tech)
		"domain":
			if (K["domain"] as Array).is_empty():
				return ""
			if dom < 100.0:
				return "领域槽未满（%d%%）" % int(dom)
			if not hands_ok():
				return "双手受伤，结不了印"
			if battle != null and battle.domain != "":
				return "已经有领域展开着"
		"sdomain":
			if kit == "sukuna_megumi" and battle != null and battle.roster.ally_of("maho") != null:
				return "魔虚罗已经在场"
		"red":
			if kit == "yuta" and rika_t > 0.0:
				return "里香已经在场（%.0f 秒）" % rika_t
	if cd.get(skill, 0.0) > 0.0:
		return "冷却中（%.1f 秒）" % cd.get(skill, 0.0)
	if K["ce"] and ce < cost_of(skill):
		return "咒力不足（要 %d）" % int(cost_of(skill))
	return ""
func hands_ok() -> bool:
	return arm_hp["l"] > 0.0 or arm_hp["r"] > 0.0
func arm_wounded(side: String) -> bool:
	return arm_hp[side] <= 0.0
func break_sign() -> String:
	if action=="vow_chant":
		end_action()
		return "束缚咏唱"
	if action == "purple" and not _action_flags.has("fired"):
		purple120 = false
		battle._clear_purple_charge()
		end_action()
		return "茈"
	if action in ["blue_max", "red_max"]:
		var k:= "苍" if action == "blue_max" else "赫"
		battle.max_cancel(self)
		end_action()
		return k + "·最大输出"
	if action == "domain":
		end_action()
		return "领域展开"
	if action in ["beam", "railgun"] and not _action_flags.has("fired"):
		end_action()
		return "纯爱炮" if kit == "yuta" else "电磁炮"
	return ""
func _spendable() -> float:
	if action == "purple" and not _action_flags.has("fired"):
		return ce - (cost_of("purple120" if purple120 else "purple"))
	return ce
func add_chant(tech: String, lv: int) -> void:
	if kit=="mahoraga":
		return
	var cur: Dictionary = chant.get(tech, {"lv": 0, "t": 0.0})
	chant[tech] = {"lv": maxi(lv, int(cur["lv"])), "t": 15.0}
func take_chant(tech: String) -> int:
	if not chant.has(tech):
		return 0
	var lv: int = chant[tech]["lv"]
	chant.erase(tech)
	return lv
func start_burnout() -> void:
	burnout = BURNOUT if is_gojo() else float(K["burnout"])
func tick(dt: float, inp: Dictionary) -> void:
	timers(dt)
	rct_focus = maxf(0,rct_focus-dt)
	seal_break = maxf(0,seal_break-dt)
	chant_time = maxf(0,chant_time-dt)
	mute_time = maxf(0,mute_time-dt)
	if not alive or immobile or not hands_ok():
		seal = false
	if alive and battle.state=="fight":
		inp = inp.duplicate()
		battle.blue_command(inp,dt)
		if seal and is_gojo() and inp.get("domain",false) and ready_for("domain") and action not in ["","blink","atk","carry","domain"]:
			break_sign()
			if action in ["blue","red"]:
				end_action()
		if is_gojo() and not immobile and inp.get("seal",false) and hands_ok() and seal_break<=0:
			seal = not seal
			battle.hud.prompt("帝释天印 · 点领域瞬发，近战防守受限" if seal else "解除结印",1.45)
		if battle.domain=="pshrine" and inp.get("domain",false):
			battle.roster.domain_end()
			inp.domain = false
		if kit=="yutajo" and float(battle.stats.time)>=299.99999:
			five_minutes()
			rig.animate(dt)
			return
		if kit in ["sukuna_yuji","sukuna_megumi"] and inp.get("reform",false) and battle.restart_body(true):
			return
		if recovery > 0:
			hp = minf(max_hp,hp+max_hp*0.045*minf(recovery,dt))
			recovery = maxf(0.0,recovery-dt)
		strain = maxf(0.0,strain-dt*4)
		silenced = maxf(0.0,silenced-dt)
	for k: String in cd:
		cd[k] = maxf(0.0, cd[k] - dt*rule_factor("haste"))
	zone = maxf(0.0, zone - dt)
	if zone <= 0.0:
		bf_chain = 0
	if not is_gojo():
		_kit_timers(dt)
	for k: String in chant.keys():
		chant[k]["t"] -= dt
		if chant[k]["t"] <= 0.0:
			chant.erase(k)
	bf_window = maxf(0.0, bf_window - dt)
	_combo_gap += dt
	if burnout > 0.0:
		burnout -= dt
		if burnout <= 0.0:
			burnout = 0.0
			repair_streak = 0
			repair_t = -1.0
			battle.on_burnout_end(false)
	ce_delay = maxf(0,ce_delay-dt)
	if alive and max_ce>0 and battle.state=="fight":
		var rate:= (15.0 if zone>0 else 9.0) if is_gojo() else float(K.regen)*(1.6 if zone>0 else 1.0)
		if ce_delay>0 or (is_gojo() and battle.blue_active()) or battle.domain=="pshrine" or (battle.domain=="clash" and is_sukuna()):
			rate *= 0.25
		var prev:= ce
		ce = minf(max_ce,ce+rate*dt*rule_factor("regen"))
		recovered_ce += ce-prev
	if is_gojo():
		dom = minf(100.0, dom + 0.6 * dt * float(K["domain"][3]))
	elif not (K["domain"] as Array).is_empty():
		dom = minf(100.0, dom + 0.6 * dt * float(K["domain"][3]))
	var look: Vector2 = inp.get("look", Vector2.ZERO)
	look_yaw -= look.x
	look_pitch = clampf(look_pitch - look.y, -1.25, 1.25)
	yaw = look_yaw
	if not alive:
		flying = false
		_clear_flight()
		heal_t = -1.0
		repair_t = -1.0
		_body_release()
		physics(dt)
		rig.animate(dt)
		return
	hitstun = 0.0
	stunned = 0.0
	_atk_hold = _atk_hold + dt if inp.get("atk_held", false) else 0.0
	if can_fly():
		_flight(dt, inp)
	else:
		_jump(dt, inp)
	battle.fx.channel=effect_channel(action)
	_control(dt, inp)
	battle.fx.channel="other"
	physics(dt)
	if battle.state == "fight" and alive:
		_body_pose(dt)
	else:
		_body_release()
	rig.animate(dt)
func _body_release() -> void:
	if _last_pos == Vector3.INF and _run == 0.0:
		return
	_run = 0.0
	_last_pos = Vector3.INF
	rig.run_amt = 0.0
	rig.look_w = 0.0
func _hold_pose(p: String, dur: float) -> void:
	_pose_after = p
	_pose_after_t = dur
var air_last:=false
var land_left:=0.0
var fall_peak:=0.0
func _body_pose(dt: float) -> void:
	var air_now:=position.y>0.05 and not supported
	land_left=maxf(0.0,land_left-dt)
	if air_now:
		fall_peak=maxf(fall_peak,-vel.y)
	elif air_last:
		land_left=0.17 if fall_peak>4.0 else 0.0
		fall_peak=0.0
	air_last=air_now
	if action=="vow_chant":
		rig.pose("chant",18)
		return
	if seal and action in ["","blink"]:
		rig.pose("sign",24.0)
		return
	if action.begins_with("sendai_"):
		var cast: Array = Kits.CASTS[kit][action.trim_prefix("sendai_")]
		if kit=="nanami" and _action_flags.has("fired"):
			rig.pose("sword_follow" if action=="sendai_blue" else ("slam" if action=="sendai_red" else "cross_block"),32)
			return
		rig.pose(("iai_slash" if kit in Kits.MIWA and action!="sendai_red" else "palm_recoil") if _action_flags.has("fired") else cast[1],32)
		return
	if action.begins_with("wheel_"):
		if action=="wheel_blue":
			rig.pose("wheel_brace" if action_t<0.09 else ("sword_wind" if action_t<0.155 else ("sword" if action_t<0.26 else "sword_follow")),52)
		else:
			var drop_at:=0.44 if action=="wheel_purple" else 0.29
			rig.pose("slam_wind" if action_t<drop_at-0.07 else ("slam" if action_t<drop_at+0.11 else "wheel_rise"),46)
		return
	if action.begins_with("assist_"):
		rig.pose("heal" if action=="assist_sdomain" or (kit=="shoko" and action=="assist_red") else (("voice_focus" if action_t<(0.32 if action=="assist_purple" else 0.14) else "voice_burst") if kit=="inumaki" else "palm"),24)
		return
	if dt <= 0.0:
		return
	_pose_after_t = maxf(0.0, _pose_after_t - dt)
	var hv:= 0.0
	if _last_pos != Vector3.INF:
		var d:= Vector2(position.x - _last_pos.x, position.z - _last_pos.z).length() / dt
		if d < 45.0:
			hv = d
	_last_pos = position
	var air: bool = position.y > 0.05 and not supported
	_run = lerpf(_run, 0.0 if air else clampf(hv / maxf(speed, 1.0), 0.0, 1.0), 1.0 - exp(-12.0 * dt))
	rig.run_amt = _run
	rig.run_freq = 9.0 + 5.0 * _run
	rig.look_at_pos = eye() + aim_dir() * 10.0
	rig.look_w = 1.0
	pose_throw = maxf(0.0, pose_throw - dt)
	var t:= action_t
	match action:
		"atk":
			var hit: float = melee_hit(combo)["hit"]
			var style: String = attack_style()
			if style == "fist":
				if t < hit * 0.35:
					rig.pose(["coil_r", "coil_l", "slip_right", "brace"][combo], 68.0)
				elif t < hit + 0.053:
					rig.pose(["punch_r", "punch_l", "rising_strike" if kit in ["yuji","todo","sukuna_yuji"] else "body_hook", "palm"][combo], 85.0)
				elif t < hit + 0.125:
					rig.pose(["slip_left","slip_right","cleave_follow","palm_recoil"][combo], 37.0)
				else:
					rig.pose("guard", 16.0)
			elif style == "gavel":
				rig.pose("slam_wind" if t < hit * 0.48 else ("slam" if t < hit + 0.12 else "guard"), 52.0)
			else:
				if t < hit * 0.42:
					rig.pose("sword_wind" if combo % 2 == 0 else "cleave_wind", 50.0)
				elif t < hit + 0.08:
					rig.pose("sword" if combo % 2 == 0 else "cleave", 70.0)
				else:
					rig.pose("sword_follow" if combo % 2 == 0 else "cleave_follow", 20.0)
			return
		"divergent", "flurry":
			if action=="divergent":
				rig.pose("coil_r" if t<0.07 else ("rising_strike" if t<0.22 else "guard"),60)
			else:
				var n:=mini(6,int(t/0.19))
				var phase:=t-n*0.19
				var windup:="coil_r" if n%2==0 else "coil_l"
				var strike:="rising_strike" if n==6 else ("punch_r" if n%2==0 else "punch_l")
				rig.pose(windup if phase<0.027 else (strike if phase<0.124 else "guard"),82)
			return
		"blood":
			rig.pose(("iai_slash" if kit in Kits.MIWA and action!="sendai_red" else "palm_recoil") if _action_flags.has("fired") else "piercing_blood", 36.0)
			return
		"speech":
			rig.pose("voice_burst" if _action_flags.has("fired") else "voice_focus", 34.0)
			return
		"zap", "bolt", "railgun", "beam":
			var st_k: String = attack_style()
			rig.pose("spear_thrust" if (st_k == "staff" and _action_flags.has("fired")) else ("fire" if _action_flags.has("fired") else "charge"), 32.0)
			return
		"ydis", "gavel_throw":
			rig.pose("flick" if t < 0.3 else "flick2", 50.0)
			return
		"gavel_big":
			rig.pose("slam_wind" if t < 0.35 else "slam", 40.0)
			return
		"swap", "feint":
			rig.pose("boogie_clap", 48.0)
			return
		"rika", "amber", "ambush":
			rig.pose("sign" if action in ["rika", "amber"] else "hands_sign", 30.0)
			return
		"iai":
			rig.pose("iai_draw" if t < 0.08 else "iai_slash", 58.0)
			return
		"spear":
			rig.pose("spear_thrust", 56.0)
			return
		"sdis":
			rig.pose("flick", 60.0)
			return
		"scleave":
			rig.pose("cleave_wind" if t < 0.1 else "cleave", 60.0)
			return
		"sfuga":
			rig.pose("fuga_ignite" if t < 0.08 else ("draw_fire" if t < 0.24 else ("bow" if t < 0.70 else "release_fire")), 34.0 if t < 0.70 else 55.0)
			return
		"sworld":
			rig.pose("enmaten" if t < 0.14 else ("chant" if not _action_flags.has("fired") else "world_point"), 34.0)
			return
		"ladder":
			rig.pose("trumpet_call" if not _action_flags.has("fired") else "spread", 30.0)
			return
		"smaho", "mahoraga":
			rig.pose("summon", 24.0)
			return
		"dogs":
			rig.pose("shadow_dog", 40.0)
			return
		"nue":
			rig.pose("shadow_bird", 40.0)
			return
		"elephant":
			rig.pose("shadow_elephant", 40.0)
			return
		"berserk":
			rig.pose("spread" if t < 0.18 else "guard", 42.0)
			return
		"chain":
			rig.pose("spear_thrust", 52.0)
			return
		"lance":
			rig.pose("cast_r" if t < 0.12 else "throw", 50.0)
			return
		"dispel":
			rig.pose("block", 50.0)
			return
		"guard":
			rig.pose("block", 40.0)
			return
		"blue", "blue_max":
			rig.pose("pull_blue" if action=="blue_max" or t<0.1 else "cast_l",33.0)
			return
		"red", "red_max":
			rig.pose("prime_red" if action=="red_max" or t<0.1 else "cast_r",33.0)
			return
		"purple":
			var fired:= _action_flags.has("fired")
			rig.pose(("fire" if t<PURPLE_CHARGE+0.15 else "palm_recoil") if fired else ("dual_orbit" if t<PURPLE_CHARGE*0.56 else "converge"), 57.0 if fired else 19.0)
			return
		"domain":
			if kit == "higuruma":
				rig.pose("gavel_raise" if t < 0.18 else "gavel_court", 36.0)
			elif kit in ["gojo", "yutajo"]:
				rig.pose("sign", 30.0)
			elif kit.begins_with("sukuna"):
				rig.pose("enmaten", 30.0)
			elif kit == "megumi":
				rig.pose("shadow_dog", 30.0)
			else:
				rig.pose("hands_sign", 30.0)
			return
		"blink":
			rig.pose("dash", 60.0)
			return
		"carry":
			rig.pose("lift", 18.0)
			return
	if pose_throw > 0.0:
		rig.pose("throw", 50.0)
	elif _pose_after_t > 0.0:
		rig.pose(_pose_after, 40.0)
	elif clash_hold != "":
		rig.pose("gavel_court" if kit == "higuruma" else ("enmaten" if kit.begins_with("sukuna") else ("sign" if kit in ["gojo", "yutajo"] else "hands_sign")), 24.0)
	elif repair_t >= 0.0:
		rig.pose("temple", 30.0)
	elif heal_t >= 0.0:
		rig.pose("heal", 40.0)
	elif air:
		rig.pose("ascend" if thrusting or flight_hold or vel.y>2.0 else ("drop" if vel.y< -3.0 else "float"),21.0)
	elif land_left>0.0:
		rig.pose("touchdown",44.0)
	elif aim_target != null and aim_target.dist_to(self) < 9.0:
		rig.pose("guard", 10.0)
	else:
		rig.pose("relaxed", 6.0)
func apply_damage(dmg: float, knock: Vector3, _stun: float) -> bool:
	hp = maxf(0.0, hp - dmg)
	vel += knock
	rig.hit_flash(Color(1, 0.85, 0.8), 0.9)
	var kd:= Vector3(knock.x, 0.0, knock.z)
	if kd.length() < 0.1:
		kd = - forward()
	rig.flinch(kd.normalized(), clampf(dmg / 80.0, 0.25, 1.0))
	if hp <= 0.0 and alive:
		if kit=="kurourushi" and battle and battle.roster and battle.roster.rebirth():
			return false
		die()
	return false
func _find_aim_target() -> void:
	aim_target = null
	var best:= 0.45
	var dir:= aim_dir()
	for e: Fighter in battle.enemies:
		if not e.alive:
			continue
		var to:= e.center() - eye()
		var d:= to.length()
		if d > 40.0:
			continue
		var score:= dir.angle_to(to) + d * 0.004
		if score < best:
			best = score
			aim_target = e
func end_action() -> void:
	if action == "carry" and not carrying.is_empty() and battle:
		pose_throw = 0.35
		battle.player_throw(self)
	super()
func _control(dt: float, inp: Dictionary) -> void:
	_find_aim_target()
	var mv: Vector2 = inp.get("move", Vector2.ZERO)
	var move_yaw: float = battle.observer_yaw if battle.view_mode==Battle.View.SECOND else look_yaw
	var fwd:= Vector3(sin(move_yaw), 0, cos(move_yaw))
	var right:= Vector3(-cos(move_yaw), 0, sin(move_yaw))
	move_world = right * mv.x + fwd * - mv.y
	if move_world.length() > 1.0:
		move_world = move_world.normalized()
	var held:= {"blue": inp.get("blue_held", false), "red": inp.get("red_held", false), "purple": inp.get("purple_held", false)}
	clash_hold = ""
	if battle.domain == "clash" and inp.get("domain_held", false):
		clash_hold = "ball" if inp.get("atk_held", false) else "sign"
		if clash_hold == "ball":
			_pick_tried = true
	_heal_req = maxf(0.0, _heal_req - dt)
	if inp.get("heal", false) and burnout > 0.0:
		_heal_req = 0.35
	var heal_down: bool = burnout > 0.0 and (inp.get("heal_held", false) or _heal_req > 0.0) and can_repair()
	if burnout > 0.0 and repair_t < 0.0 and _atk_hold >= REPAIR_HOLD and heal_down and ce >= repair_cost():
		if heal_t >= 0.0:
			ce = minf(max_ce, ce + cost_of("heal"))
			cd["heal"] = 0.0
			heal_t = -1.0
		repair_t = 0.0
		spend(repair_cost())
		_heal_req = 0.0
		_pick_tried = true
		battle.on_repair_begin(self)
	elif inp.get("heal", false) and heal_t < 0.0 and repair_t < 0.0 and ready_for("heal") and hp < max_hp and _spendable() >= cost_of("heal") and not (burnout > 0.0 and inp.get("atk_held", false) and can_repair()):
		heal_t = 0.0
		spend(cost_of("heal"))
		cd["heal"] = cd_max("heal") * (0.72 if rct_focus>0 else 1.0)
		Sfx.play("heal")
	if heal_t >= 0.0:
		heal_t += dt
		if heal_t >= HEAL_TIME:
			heal_t = -1.0
			hp = minf(max_hp, hp + max_hp * (0.22 if is_gojo() else float(K["heal"][0])) * (1.35 if rct_focus>0 else 1.0))
			arm_hp = {"l": ARM_MAX, "r": ARM_MAX}
			battle.on_player_healed()
	if repair_t >= 0.0:
		repair_t += dt
		if repair_t >= REPAIR_TIME:
			battle.on_repair_roll(self)
			repair_t = -1.0
	if not inp.get("atk_held", false):
		_pick_tried = false
		if action == "carry":
			pose_throw = 0.35
			battle.player_throw(self)
			end_action()
	elif action in ["", "atk"] and not _pick_tried and _atk_hold >= PICK_HOLD and repair_t < 0.0 and not (burnout > 0.0 and heal_down) and clash_hold == "":
		_pick_tried = true
		if battle.player_pickup(self):
			if action != "":
				end_action()
			start_action("carry")
	if kit == "yutajo" and inp.get("sdomain", false) and ready_for("sdomain"):
		cd["sdomain"] = cd_max("sdomain")
		spend(cost_of("sdomain"))
		battle.roster.cursed_speech(self, true)
		battle.vm.gesture("block")
	if not fists_only and inp.get("sdomain", false) and K["sd"]:
		if sd > 0.0:
			sd = 0.0
			cd["sdomain"] = 0.5
			battle.on_simple_domain(false)
		elif cd.get("sdomain", 0.0) <= 0.0 and ce >= cost_of("sdomain"):
			sd = 100.0
			spend(cost_of("sdomain"))
			battle.on_simple_domain(true)
	if action!="vow_chant" and inp.get("blink", false) and ready_for("blink") and action not in ["clash", "victory"]:
		if is_gojo():
			_blink()
		else:
			_dash()
	for k: String in _buf.keys():
		_buf[k] -= dt
		if _buf[k] <= 0.0:
			_buf.erase(k)
	for k: String in (["domain", "purple", "red", "blue", "sdomain"] if K.get("x4", false) else ["domain", "purple", "red", "blue"]):
		if inp.get(k, false) and action not in ["", "atk", "blink"]:
			_buf[k] = 0.4
	if not is_gojo():
		if action in ["", "atk", "blink"]:
			_kit_choose(inp)
	elif action in ["", "atk", "blink"]:
		var want:= ""
		var asked:= func (k: String) -> bool: return inp.get(k, false) or _buf.has(k)
		if asked.call("domain") and ready_for("domain"):
			want = "domain"
		elif asked.call("purple") and ready_for("purple"):
			want = "purple"
		elif asked.call("red") and ready_for("red"):
			want = "red"
		elif asked.call("blue") and ready_for("blue"):
			want = "blue"
		if want != "":
			_buf.erase(want)
		if want != "" and action != "":
			end_action()
		if want!="" and bound_spell(want):
			start_reading(want,held[want])
			want = "reading"
		match want:
			"reading":
				pass
			"domain":
				start_action("domain")
				spend(COST["domain"])
			"purple":
				start_action("purple")
				purple120 = false
				Sfx.play("purple_charge", 2.0)
			"red":
				start_action("red"); spend(cost_of("red")); cd["red"] = COOLDOWN["red"]
			"blue":
				start_action("blue"); spend(cost_of("blue")); cd["blue"] = COOLDOWN["blue"]
			_:
				if action in ["", "blink"] and inp.get("atk", false):
					if action == "blink":
						end_action()
					if _combo_gap > 0.6:
						combo = 0
					_start_melee(combo, false)
	if action == "atk" and inp.get("atk", false) and action_t > 0.0:
		_queued = true
		if action_t < float(melee_hit(combo)["hit"]):
			_pressed_early = true
		elif bf_window > 0.0 and not _pressed_early:
			_queued_bf = true
	var spd:= speed
	match action:
		"vow_chant":
			spd *= 0.62
			advance_reading(dt,held)
		"atk":
			_melee(dt)
		"blue", "red":
			action_t += dt
			var key:= action
			if action_t >= HOLD and held[key]:
				start_action(key + "_max")
				battle.max_begin(self, key)
			elif not held[key] or action_t >= 0.6:
				if key == "blue":
					battle.spawn_blue(self)
					_hold_pose("cast_l", 0.35)
				else:
					battle.spawn_red(self)
					_hold_pose("cast_r", 0.35)
				end_action()
		"blue_max", "red_max":
			action_t += dt
			var key2:= "blue" if action == "blue_max" else "red"
			if not held[key2] or action_t > 7.0:
				battle.max_release(self)
				end_action()
		"purple":
			_purple(dt, held["purple"])
		"domain":
			if seal and is_gojo():
				action_t = DOMAIN_CAST
				seal = false
			action_t += dt
			if at(0.05):
				battle.player_domain_begin()
			if at(DOMAIN_CAST if is_gojo() else float(K["domain"][2])):
				dom = 0.0
				battle.player_domain_cast()
				if action == "domain":
					end_action()
		"blink":
			action_t += dt
			if action_t >= 0.12:
				end_action()
		"carry":
			action_t += dt
		"clash", "victory":
			spd = 0.0
		_:
			if not is_gojo() and action != "":
				spd = _kit_run(dt, inp, spd)
	if kit=="choso" and battle.roster.scale_left>0:
		spd *= 1.18
	if amber_t > 0.0:
		spd *= 1.45
	position += move_world * spd * pace_ratio * (0.84 if seal else 1.0) * dt
	if dash_t > 0.0:
		var step:= minf(dt, dash_t)
		position += _dash_dir * _dash_v * step
		dash_t -= dt
func can_fly() -> bool:
	return is_gojo() or (K.get("fly",false) and (kit!="uro" or burnout<=0.0))

func _clear_flight() -> void:
	flight_hold=false
	_flight_press=-1.0
	_held_before_press=false
	_flight_down=false
	_rise_t=0.0
	thrusting=false
	hover=false

func _flight(dt: float, inp: Dictionary) -> void:
	var down:bool=inp.get("jump_held",false) or inp.get("jump",false)
	var airborne:=position.y>0.05 and not supported
	if not can_fly() or action in ["clash","victory"] or immobile or not alive:
		if thrusting and vel.y>0:vel.y=0
		_clear_flight()
		flying=airborne
		return
	if not airborne:
		flight_hold=false
		_flight_press=-1.0
	# Catch the altitude on contact. The same finger can then hold to climb.
	elif down and (not _flight_down or inp.get("jump_again",false)):
		_held_before_press=flight_hold
		_flight_press=0.0
		flight_hold=true
	if _flight_press>=0.0:
		if not down:
			flight_hold=not _held_before_press
			_flight_press=-1.0
		else:
			_flight_press+=dt
			if _flight_press>=AIR_TAP_TIME:
				flight_hold=false
				_flight_press=-1.0
	_flight_down=down
	thrusting=down and not flight_hold
	hover=flight_hold or thrusting
	if thrusting:
		vel.y=RISE_V if position.y<FLY_MAX else 0.0
		_rise_t+=dt
		if _rise_t-dt<0.35 and _rise_t>=0.35:
			battle.on_takeoff(self)
	else:
		if flight_hold or (_rise_t>0.0 and vel.y>0.0):
			vel.y=0.0
		_rise_t=0.0
	flying=airborne or thrusting

func _start_melee(step: int, bf: bool) -> void:
	start_action("atk")
	combo = step
	bf_armed = bf
	_queued = false
	_queued_bf = false
	_pressed_early = false
	Sfx.play("whoosh", -2.0)
func _melee(dt: float) -> void:
	action_t += dt * (1.25 if amber_t > 0.0 else 1.0) * (1.35 if berserk_t > 0.0 else 1.0)
	var m: Dictionary = melee_hit(combo)
	if at(m["hit"]):
		var any: bool = battle.punch(self, m, bf_armed)
		if any and float(K["bf"]) > 0.0:
			bf_window = bf_timing_window()
		_combo_gap = 0.0
	var early: float = m["hit"] + 0.08
	if (_queued and action_t >= early) or action_t >= m["dur"]:
		_combo_gap = 0.0
		if _queued:
			_start_melee((combo + 1) % MELEE.size(), _queued_bf)
		else:
			combo = (combo + 1) % MELEE.size()
			end_action()
func _purple(dt: float, held: bool) -> void:
	action_t += dt
	if not _action_flags.has("fired"):
		battle.purple_charge_fx(self, action_t)
	if action_t >= PURPLE_CHARGE and not _action_flags.has("fired"):
		var can120:= ce >= cost_of("purple120")
		if action_t >= PURPLE_FULL and not purple120 and held and can120:
			purple120 = true
			battle.on_purple120_ready()
		var fire:= false
		if purple120:
			fire = not held or action_t >= PURPLE_AUTO
		else:
			fire = not (held and can120) or action_t >= PURPLE_AUTO
		if fire:
			fire_purple()
	if _action_flags.has("fired") and action_t - float(_action_flags["fired"]) >= PURPLE_RECOVER:
		purple120 = false
		end_action()
func fire_purple() -> void:
	if action != "purple" or _action_flags.has("fired"):
		return
	_action_flags["fired"] = action_t
	tech = 0.0
	spend(cost_of("purple120" if purple120 else "purple"))
	battle.spawn_purple(self, false, purple120)
	_hold_pose("fire", 0.5)
func _blink() -> void:
	var dir:= move_world
	if dir.length() < 0.2:
		var f:= Vector3(sin(look_yaw), 0, cos(look_yaw))
		dir = Vector3(- f.z, 0, f.x) * _blink_side
		_blink_side = - _blink_side
	dir = Vector3(dir.x, 0, dir.z).normalized()
	var from:= position
	position += dir * BLINK_DIST
	vel.x = 0.0
	vel.z = 0.0
	invuln = 0.18
	spend(COST["blink"])
	cd["blink"] = COOLDOWN["blink"]
	if action in ["", "blink"]:
		start_action("blink")
	_hold_pose("dash", 0.18)
	battle.on_blink(from, position)
func defend(h: Dictionary) -> Dictionary:
	if invuln > 0.0:
		return {"result": "dodge", "dmg": 0.0}
	var kind: String = h.get("kind", "")
	var pierce: bool = h.get("pierce", false) or kind in PIERCE
	if infinity_on() and not pierce:
		blocked_count += 1
		return {"result": "blocked", "dmg": 0.0}
	return {"result": "hit", "dmg": float(h["dmg"])}
const DASH_T:= 0.12
const AMBER_T:= [26.0, 22.0, 19.0]
const TECH_PASSIVE:= 1.6
func _kit_timers(dt: float) -> void:
	if amber_t <= 0.0 and battle != null and battle.state == "fight":
		tech = minf(100.0, tech + (3.2 if kit=="yuji" else TECH_PASSIVE) * dt)
	if rika_t > 0.0:
		rika_t -= dt
		if rika_t <= 0.0:
			rika_t = 0.0
			cd["red"] = cd_max("red")
			battle.roster.rika_leave()
	if amber_t > 0.0:
		amber_t -= dt
		if amber_t <= 0.0:
			amber_t = -2.0
			battle.roster.amber_end(self)
	if sword_t > 0.0:
		sword_t -= dt
		if sword_t <= 0.0:
			sword_t = 0.0
			battle.roster.sword_end()
	if hidden_t > 0.0:
		hidden_t -= dt
		if hidden_t <= 0.0:
			hidden_t = 0.0
			battle.roster.hidden_end(false)
	ambush_t = maxf(0.0, ambush_t - dt)
	berserk_t = maxf(0.0, berserk_t - dt)
	dispel_t = maxf(0.0, dispel_t - dt)
func _jump(_dt: float, inp: Dictionary) -> void:
	_clear_flight()
	var grounded:= position.y <= 0.05 or supported
	if inp.get("jump", false) and grounded and alive and action not in ["clash", "victory"]:
		vel.y = float(K["jump"]) * (1.15 if amber_t > 0.0 else 1.0)
		position.y += 0.03
		supported = false
		battle.roster.on_jump(self)
	flying = position.y > 0.05 and not supported
func _dash() -> void:
	var dir:= move_world
	if dir.length() < 0.2:
		var f:= Vector3(sin(look_yaw), 0, cos(look_yaw))
		dir = Vector3(- f.z, 0, f.x) * _blink_side
		_blink_side = - _blink_side
	dir = Vector3(dir.x, 0, dir.z).normalized()
	var dist:= float(K["dash"][0]) * (1.3 if amber_t > 0.0 else 1.0) * (1.8 if kit == "megumi" and battle.domain == "kdomain" else 1.0)
	_dash_dir = dir
	_dash_v = dist / DASH_T
	dash_t = DASH_T
	vel.x = 0.0
	vel.z = 0.0
	invuln = 0.2
	spend(cost_of("blink"))
	cd["blink"] = cd_max("blink")
	_hold_pose("dash", 0.2)
	battle.roster.on_dash(self, dir)
func _kit_choose(inp: Dictionary) -> void:
	var want:= ""
	var slots:= ["domain", "purple", "sdomain", "red", "blue"] if K.get("x4", false) else ["domain", "purple", "red", "blue"]
	for k: String in slots:
		if (inp.get(k, false) or _buf.has(k)) and has_slot(k) and ready_for(k):
			want = k
			break
	for k2: String in slots:
		if inp.get(k2, false) and k2 != want and has_slot(k2) and not ready_for(k2) and battle != null:
			var why:= why_not(k2)
			if why != "":
				battle.hud.prompt("%s：%s" % [skill_label(k2), why], 1.1)
			break
	if want != "":
		_buf.erase(want)
		if action != "":
			end_action()
		if bound_spell(want):
			start_reading(want,inp.get(want+"_held",false))
		else:
			_kit_start(want)
	elif action in ["", "blink"] and inp.get("atk", false):
		if action == "blink":
			end_action()
		if _combo_gap > 0.6:
			combo = 0
		_start_melee(combo, false)
var cast_action:=""
var cast_channel:="other"

func effect_channel(act:String) -> String:
	if act=="sfuga":return "fuga"
	if is_gojo() and act in ["blue","blue_max","red","red_max","purple"]:
		return "blue" if act.begins_with("blue") else ("slot_red" if act.begins_with("red") else "slot_purple")
	if act!="" and act==cast_action:return cast_channel
	return "other"

func _kit_start(want: String) -> void:
	var old_channel:String=battle.fx.channel
	battle.fx.channel="slot_"+want if want in ["blue","red","purple"] else "other"
	_begin_kit_action(want)
	cast_channel=battle.fx.channel
	cast_action=action
	battle.fx.channel=old_channel

func _begin_kit_action(want: String) -> void:
	techs_used[want] = int(techs_used.get(want, 0)) + 1
	var c:= cost_of(want)
	if want == "domain":
		start_action("domain")
		spend(c)
		return
	if kit in Kits.CASTS:
		start_action("sendai_"+want)
		spend(c)
		if want=="purple":
			tech = 0
		else:
			cd[want] = cd_max(want)
		return
	match kit + ":" + want:
		"mahoraga:blue","mahoraga:red","mahoraga:purple":
			start_action("wheel_"+want)
			if want=="purple":
				tech = 0
		"shoko:blue","shoko:red","shoko:purple","inumaki:blue","inumaki:red","inumaki:purple","inumaki:sdomain":
			start_action("assist_"+want)
			if want=="purple":
				tech = 0
		"yuji:blue":
			start_action("divergent")
		"yuji:red":
			start_action("blood")
		"yuji:purple":
			start_action("ydis")
			tech = 0.0
		"yuta:blue":
			start_action("speech")
		"yuta:red":
			start_action("rika")
		"yuta:purple":
			start_action("beam")
			tech = 0.0
			Sfx.play("purple_charge", 2.0, 1.2)
		"kashimo:blue":
			start_action("zap")
		"kashimo:red":
			start_action("bolt")
		"kashimo:purple":
			if amber_t > 0.0:
				start_action("railgun")
				cd["purple"] = cd_max("purple")
				Sfx.play("purple_charge", 0.0, 1.6)
			else:
				start_action("amber")
				tech = 0.0
			return
		"higuruma:blue":
			start_action("gavel_big")
		"higuruma:red":
			start_action("gavel_throw")
		"maki:blue":
			start_action("iai")
		"maki:red":
			start_action("guard")
			guard_store = 0.0
		"maki:purple":
			start_action("ambush")
			tech = 0.0
		"todo:blue":
			start_action("swap")
		"todo:red":
			start_action("feint")
		"todo:purple":
			start_action("flurry")
			_flurry_i = 0
			tech = 0.0
		"sukuna_yuji:blue", "sukuna_megumi:blue", "sukuna_true:blue":
			start_action("sdis")
		"sukuna_yuji:red", "sukuna_megumi:red", "sukuna_true:red":
			start_action("scleave")
		"sukuna_yuji:purple", "sukuna_true:purple":
			start_action("sfuga")
			tech = 0.0
		"sukuna_megumi:purple":
			start_action("sworld")
			tech = 0.0
		"sukuna_true:sdomain":
			start_action("sworld")
		"sukuna_megumi:sdomain":
			start_action("smaho")
		"megumi:blue":
			start_action("dogs")
		"megumi:red":
			start_action("nue")
		"megumi:purple":
			start_action("mahoraga")
			tech = 0.0
		"megumi:sdomain":
			start_action("elephant")
		"angel:blue":
			start_action("lance")
		"angel:red":
			start_action("dispel")
		"angel:purple":
			start_action("ladder")
			tech = 0.0
		"toji:blue":
			start_action("spear")
		"toji:red":
			start_action("chain")
		"toji:purple":
			start_action("berserk")
			tech = 0.0
	spend(c)
	if (K["cd"] as Dictionary).has(want) and want != "purple":
		cd[want] = cd_max(want)
func _kit_run(dt: float, inp: Dictionary, spd: float) -> float:
	action_t += dt
	var fired:= _action_flags.has("fired")
	match action:
		"sendai_blue","sendai_red","sendai_purple","sendai_sdomain":
			var slot:= action.trim_prefix("sendai_")
			var wind: float = Kits.CASTS[kit][slot][0]
			spd *= 0.55 if kit=="ryu" else 0.82
			if not fired and slot=="purple" and fmod(action_t,0.08)<dt:
				battle.fx.flash(eye()+aim_dir()*1.2,Kits.BTN[kit][slot][1],0.14+action_t*0.42,0.12)
			if at(wind,"fired"):
				battle.roster.sendai_cast(slot)
			if action_t>=wind+0.23:
				end_action()
		"wheel_blue","wheel_red","wheel_purple":
			var slot:= action.trim_prefix("wheel_")
			var wind:= 0.19 if slot=="blue" else (0.29 if slot=="red" else 0.44)
			if slot=="blue" and action_t<=wind:
				position += forward()*minf(dt*26.0,maxf(0,dist_to(battle.sukuna)-2.4))
			if at(wind):
				battle.wheel_cast(slot)
			if action_t>=wind+0.29:
				end_action()
		"assist_blue","assist_red","assist_purple","assist_sdomain":
			var slot:= action.trim_prefix("assist_")
			var wind:= 0.32 if slot=="purple" else 0.14
			if at(wind):
				battle.roster.assist_cast(slot)
				_hold_pose("heal" if slot=="sdomain" else "palm",0.25)
			if action_t>=wind+0.24:
				end_action()
		"divergent":
			if at(0.14):
				battle.roster.divergent(self)
			if action_t >= 0.42:
				end_action()
		"blood":
			if not fired:
				battle.roster.blood_charge_fx(self)
			if at(0.22, "fired"):
				battle.roster.piercing_blood(self)
				_hold_pose("fire", 0.3)
			if action_t >= 0.36:
				end_action()
		"ydis":
			if at(0.28):
				battle.roster.yuji_dismantle(self)
				_hold_pose("flick2", 0.3)
			if action_t >= 0.45:
				end_action()
		"speech":
			if at(0.18):
				battle.roster.cursed_speech(self)
			if action_t >= 0.35:
				end_action()
		"rika":
			if at(0.35):
				battle.roster.rika_summon(self)
			if action_t >= 0.5:
				end_action()
		"beam":
			if not fired:
				battle.roster.beam_charge_fx(self, action_t, false)
			if at(0.8, "fired"):
				battle.roster.pure_love(self)
				_hold_pose("fire", 0.4)
			if action_t >= 1.15:
				end_action()
		"zap":
			if at(0.1):
				battle.roster.discharge(self)
			if action_t >= 0.25:
				end_action()
		"bolt":
			if at(0.15):
				battle.roster.lightning_bolt(self)
			if action_t >= 0.3:
				end_action()
		"amber":
			if at(0.05):
				battle.roster.amber_begin(self)
			if at(0.9):
				amber_t = AMBER_T[battle.diff]
				battle.roster.amber_on(self)
			if action_t >= 1.0:
				end_action()
		"railgun":
			if not fired:
				battle.roster.beam_charge_fx(self, action_t, true)
			if at(0.4, "fired"):
				battle.roster.railgun(self)
				_hold_pose("fire", 0.3)
			if action_t >= 0.6:
				end_action()
		"gavel_big":
			if at(0.42):
				battle.roster.gavel_smash(self)
			if action_t >= 0.62:
				end_action()
		"gavel_throw":
			if at(0.18):
				battle.roster.gavel_throw(self)
			if action_t >= 0.32:
				end_action()
		"iai":
			if at(0.0):
				battle.roster.iai_begin(self)
			if action_t >= 0.26:
				battle.roster.iai_end(self)
				end_action()
		"guard":
			if not inp.get("red_held", false) or action_t >= 2.0:
				battle.roster.dragon_bone_release(self)
				cd["red"] = cd_max("red")
				end_action()
		"ambush":
			if at(0.12):
				battle.roster.ambush(self)
			if action_t >= 0.3:
				end_action()
		"swap":
			if at(0.0):
				battle.roster.swap(self)
			if action_t >= 0.15:
				end_action()
		"feint":
			if at(0.0):
				battle.roster.feint(self)
			if action_t >= 0.15:
				end_action()
		"flurry":
			while _flurry_i < 7 and action_t >= 0.08 + _flurry_i * 0.19:
				battle.roster.flurry_hit(self, _flurry_i)
				_flurry_i += 1
			if action_t >= 1.5:
				end_action()
		"sdis":
			if at(0.06):
				battle.roster.player_dismantle(self)
			if action_t >= 0.22:
				end_action()
		"scleave":
			if at(0.12):
				battle.roster.player_cleave(self)
			if action_t >= 0.32:
				end_action()
		"sfuga":
			if not fired:
				battle.roster.fuga_charge_fx(self, action_t)
			if at(0.7, "fired"):
				battle.roster.player_fuga(self)
				_hold_pose("release_fire", 0.3)
			if action_t >= 0.95:
				end_action()
		"sworld":
			var wind:= 0.3 if kit == "sukuna_true" else 1.0
			if at(0.0):
				battle.roster.world_chant(self)
			if at(wind, "fired"):
				battle.roster.player_world(self)
				_hold_pose("world_point", 0.3)
			if action_t >= wind + 0.3:
				end_action()
		"smaho", "mahoraga":
			if at(0.05):
				battle.roster.maho_chant(self)
			if at(1.0 if action == "mahoraga" else 0.6, "fired"):
				battle.roster.summon_ally(self, "maho")
			if action_t >= (1.2 if action == "mahoraga" else 0.8):
				end_action()
		"dogs":
			if at(0.3):
				battle.roster.summon_ally(self, battle.roster.next_dog())
			if action_t >= 0.45:
				end_action()
		"nue":
			if at(0.2):
				battle.roster.summon_ally(self, "nue")
			if action_t >= 0.35:
				end_action()
		"elephant":
			if at(0.25):
				battle.roster.max_elephant(self)
			if action_t >= 0.4:
				end_action()
		"lance":
			if at(0.15):
				battle.roster.light_lance(self)
			if action_t >= 0.3:
				end_action()
		"dispel":
			if at(0.0):
				battle.roster.dispel(self)
			if action_t >= 0.2:
				end_action()
		"ladder":
			if not fired:
				battle.roster.ladder_charge_fx(self, action_t)
			if at(0.8, "fired"):
				battle.roster.jacobs_ladder(self)
			if action_t >= 1.1:
				end_action()
		"spear":
			if at(0.12):
				battle.roster.inverted_spear(self)
			if action_t >= 0.32:
				end_action()
		"chain":
			if at(0.15):
				battle.roster.chain(self)
			if action_t >= 0.35:
				end_action()
		"berserk":
			if at(0.1):
				battle.roster.berserk(self)
			if action_t >= 0.3:
				end_action()
		_:
			end_action()
	return spd

var immobile:= false
var still_at:= Vector3.ZERO
var strain:= 0.0
var recovery:= 0.0
var silenced:= 0.0
# Only innate techniques with a playable, latent expansion. Simple Domain,
# healing, shikigami and the restricted school preset don't grant eligibility.
# name, signature colour, damage per pulse, stagger
const LATENT_DOMAINS:={
	"nanami":["刻度回廊",Color("ffdb86"),52.0,0.2],
	"mai":["万造弹庭",Color("f7db96"),59.0,0.13],
	"utahime":["神乐祭坛",Color("ffa7b3"),38.0,0.12],
	"naoya":["二十四刻",Color("afffff"),42.0,0.39],
	"choso":["赤血回廊",Color("ff6988"),54.0,0.16],
	"kurourushi":["万虫蚀界",Color("b6d370"),51.0,0.16],
	"inumaki":["言灵回响",Color("c0baff"),38.0,0.45],
	"kashimo":["鸣雷天狱",Color("8ceaff"),58.0,0.12],
	"todo":["掌中交响",Color("ffd688"),46.0,0.20],
	"angel":["天光圣所",Color("fff2be"),48.0,0.20]
}
var domain_awakened:=false
func skill_label(slot:String)->String:
	if slot=="domain" and domain_awakened:return str(K.domain[0])
	return str(Kits.BTN[kit].get(slot,[slot])[0])

func domain_chance()->float:
	if domain_awakened or bf_chain<4 or not K.ce or max_ce<=0.0 or not K.domain.is_empty():
		return 0.0
	if not LATENT_DOMAINS.has(kit):return 0.0
	return minf(0.40,0.08*float(bf_chain-3))

func try_awaken_domain(roll:float)->bool:
	var chance:=domain_chance()
	if chance<=0.0 or roll<0.0 or roll>=chance:return false
	var entry:Array=LATENT_DOMAINS[kit]
	domain_awakened=true
	K["domain"]=[entry[0],40.0,0.6,1.0]
	if float(K.burnout)<=0.0:K.burnout=10.0
	dom=100.0
	battle.stats["domain_awakened"]=bf_chain
	battle.hud.apply_kit(kit)
	battle.hud.subtitle("连续黑闪 × %d · 觉醒领域「%s」"%[bf_chain,entry[0]],3.0,entry[1])
	battle.fx.ring(center(),entry[1],0.15,4.8,0.68)
	return true

var awakened:= false
func awaken_chance() -> float:
	if kit=="kurourushi" or bf_chain<2 or not K.ce or max_ce<=0 or not K.heal.is_empty():
		return 0.0
	return minf(0.88,0.36+0.17*(bf_chain-2))
func try_awaken(roll: float) -> void:
	if kit=="gojo_school":return
	if roll >= awaken_chance():
		return
	awakened = true
	K["heal"] = [0.19,6.0,18.0]
	cd.heal = 0.0
	battle.hud.apply_kit(kit)
	battle.stats["awakened"] = true
	battle.hud.subtitle("连续黑闪 · 领悟反转术式！按「反转」恢复体力",3.0,Color("7dffbd"))
	battle.fx.ring(center(),Color("79ffc2"),0.1,2.4,0.5)
	Sfx.play("heal",2.0)
func five_minutes() -> void:
	if not immobile:
		seal = false
		immobile = true
		still_at = position
		still_at.y = 0
		battle._clear_purple_charge()
		for zone_fx in battle.zones:
			if zone_fx.get("held",false):
				zone_fx["cancel"] = true
				zone_fx["life"] = 0.0
		if battle.domain=="void":
			battle._end_domain()
		if not carrying.is_empty():
			battle._release_hand()
		end_action()
		_buf.clear()
		heal_t = -1
		repair_t = -1
		flying = false
		_clear_flight()
		sd = 0
		invuln = 0
		battle.hud.announce("术式时限已到",Color("c3a8ff"),54,2.0)
		battle.hud.subtitle("乙骨悟 · 五分钟结束，身体失去行动能力",4.0)
	position = still_at
	vel = Vector3.ZERO
	rig.pose("down",9)


func start_action(name_: String) -> void:
	super(name_)
	if battle and battle.state=="fight" and name_ not in ["","clash","victory"]:
		last_skill = battle.action_label(name_)
		last_skill_at = battle.stats.time

func vow_spells() -> Dictionary:
	var result:= {}
	if kit=="mahoraga" or not K.ce:
		return result
	for key: String in ["blue","red","purple"]:
		if has_slot(key) and base_cost(key)>0:
			result[key] = {"招式":str(Kits.BTN[kit][key][0]),"启动咒力":base_cost(key),"持续扣费":key=="blue" and is_gojo()}
	return result

func bound_spell(key: String) -> bool:
	return pact.get("cost")=="chant" and pact.get("slot")==key and pact.get("kit")==kit

func spell_rate(key: String) -> float:
	return 1.0-float(pact.amount)*0.01 if bound_spell(key) else 1.0

func cost_of(skill: String) -> float:
	return base_cost(skill)*spell_rate("purple" if skill=="purple120" else skill)

var vow_key:= ""
var vow_hold:= 0.0
var vow_down:= false
var vow_beat:= -1
var recovered_ce:= 0.0
func start_reading(slot: String,down: bool) -> void:
	vow_key = slot
	vow_down = down
	vow_beat = -1
	vow_hold = 0
	start_action("vow_chant")
	Sfx.play("chant",0.5)
func advance_reading(dt: float,held: Dictionary) -> void:
	if not bound_spell(vow_key) or burnout>0 or mute_time>0 or immobile or not alive:
		end_action()
		return
	action_t += dt
	vow_down = vow_down and bool(held.get(vow_key,false))
	if vow_down:
		vow_hold += dt
	var wind:= float(pact.wind)
	var words: Array = Voice.CHANTS[vow_key] if is_gojo() else ["咒力凝聚","术式解放",Kits.BTN[kit][vow_key][0]]
	var idx:= mini(words.size()-1,int(words.size()*action_t/wind))
	if idx!=vow_beat:
		vow_beat = idx
		battle.hud.prompt("咏唱「%s」 %d/%d   %s"%[Kits.BTN[kit][vow_key][0],idx+1,words.size(),words[idx]],wind/words.size()+0.12)
		battle.fx.ring(center(),Color("a7d6ff"),1.2,0.25,wind/words.size())
	if action_t+0.00001<wind:
		return
	var key:= vow_key
	var boosted:= vow_hold>=HOLD
	end_action()
	if not ready_for(key):
		battle.hud.prompt("咏唱结束 · 招式当前无法发动",1.1)
		return
	if not is_gojo():
		_kit_start(key)
	elif key=="purple":
		start_action("purple")
		purple120 = false
		Sfx.play("purple_charge",2.0)
	else:
		spend(cost_of(key))
		cd[key] = COOLDOWN[key]
		if boosted:
			start_action(key+"_max")
			battle.max_begin(self,key)
			if not held[key]:
				battle.max_release(self)
				end_action()
		else:
			if key=="blue":
				battle.spawn_blue(self)
			else:
				battle.spawn_red(self)
			_hold_pose("cast_l" if key=="blue" else "cast_r",0.35)

