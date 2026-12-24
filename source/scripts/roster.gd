class_name Roster
extends RefCounted
const ELEC:= Color(0.6, 0.88, 1.0)
const BLOOD:= Color(0.75, 0.03, 0.07)
const RIKA_COL:= Color(1.0, 0.62, 0.85)
const SOUL_COL:= Color(0.6, 0.4, 1.0)
const GOLD:= Color(1.0, 0.85, 0.45)
const COPY:= ["speech", "cleave", "jacob", "granite"]
const COPY_NAME:= {"speech": "复制 · 咒言「别动」", "cleave": "复制 · 「捌」", "jacob": "复制 · 雅各布的天梯", "granite": "复制 · 石流龙"}
var b: Node
var g: Gojo
var shots: Array[Dictionary] = []
var rika: Rika
var allies: Array[Rika] = []
var ps:= {}
var _ps_ring:= {}
var fires: Array[Dictionary] = []
var slow_t:= 0.0
var charge:= {}
var _charge_t:= {}
var confiscated:= 0.0
var court:= {}
var kd:= {}
var lost_pos:= Vector3.ZERO
var rct_block:= 0.0
var _delayed: Array[Dictionary] = []
var _iai_hit: Array = []
var _iai_from:= Vector3.ZERO
var _arc_t:= 0.0
var _said:= {}
var copy_i:= 0
var blood_orbs:= 0
var scale_left:= 0.0
var sky_left:= 0.0
var sky_bonus:= 0.0
var output:= 0.0
var offspring:= true
var infest:= {}
var eggs:= {}
func setup(battle: Node, player: Gojo) -> void:
	b = battle
	g = player
func clear_pshrine_ring() -> void:
	if not _ps_ring.is_empty() and _ps_ring.get("active", false) and _ps_ring.get("anim", "") == "keep":
		_ps_ring["life"] = 0.0
	_ps_ring = {}
func clear() -> void:
	for s in shots:
		_kill_vis(s)
	shots.clear()
	_delayed.clear()
	clear_pshrine_ring()
	infest.clear()
	eggs.clear()
func court_active() -> bool:
	return not court.is_empty() and b.domain == "court"
func hidden() -> bool:
	return g.hidden_t > 0.0
func tick(dt: float) -> void:
	if g.kit=="nanami":_nanami_tick(dt)
	if g.kit in Kits.SCHOOL:_school_tick(dt)
	confiscated = maxf(0.0, confiscated - dt)
	if confiscated <= 0.0 and _said.get("conf", false):
		_said["conf"] = false
		b.hud.toast("宿傩的术式回来了")
	rct_block = maxf(0.0, rct_block - dt)
	if g.kit in Kits.MIWA:
		b.fx.channel="slot_red"
		_miwa_guard(dt)
		b.fx.channel="other"
	if g.kit in Kits.SENDAI:
		_tick_sendai(dt)
	_tick_delayed(dt)
	_tick_shots(dt)
	_tick_charge(dt)
	if g.action == "iai":
		_iai_sweep()
	if rika != null and rika.mode == "beam" and g.action != "beam":
		rika.mode = "follow"
	for a: Rika in allies.duplicate():
		if a.kind in ["maho","agito"]:
			var near:= _nearest_enemy(a.position, INF)
			if not is_instance_valid(a.target) or not a.target.alive or (near and a.dist_to(near) + 4 < a.dist_to(a.target)):
				a.target = near
		else:
			a.target = _nearest_enemy(g.position, 60.0)
		if a.untamed and a.life == 0.0 and not a.get_meta("turned", false):
			a.set_meta("turned", true)
			_maho_turns(a)
		a.tick(dt)
		if b.domain == "kdomain" and g.kit == "megumi":
			a._swing_cd -= dt
		if a.leaving and a.fade <= 0.0:
			_free_ally(a)
	slow_t = maxf(0.0, slow_t - dt)
	_tick_fires(dt)
	if g.dispel_t > 0.0:
		_dispel_sweep(9.0)
	_arc_t -= dt
	if _arc_t <= 0.0:
		_arc_t = 0.12
		if g.amber_t > 0.0 and g.alive:
			var c:= g.center()
			for i in 2:
				var a:= Vector3(randf_range(-1, 1), randf_range(-0.8, 1.2), randf_range(-1, 1)).normalized()
				b.fx.bolt(c + a * 0.3, c + a * randf_range(0.9, 1.5), ELEC, 0.12, 0.6)
			g.rig.hit_flash(Color(0.4, 0.75, 1.0), 0.35)
		if g.sword_t > 0.0 and g.alive and g.rig.visible:
			b.fx.flash(g.rig.hand_r.global_position, Color(1.0, 0.9, 0.55, 0.5), 0.5, 0.15)
func _nearest_enemy(p: Vector3, reach: float) -> Fighter:
	var best: Fighter = null
	var bd:= reach
	for e: Fighter in b.enemies:
		if e.alive and e.position.distance_to(p) < bd:
			bd = e.position.distance_to(p)
			best = e
	return best
func _target(reach: float) -> Fighter:
	if g.aim_target != null and g.aim_target.alive and g.dist_to(g.aim_target) < reach:
		return g.aim_target
	var best: Fighter = null
	var bs:= INF
	for e: Fighter in b.enemies:
		if not e.alive or g.dist_to(e) > reach:
			continue
		var ang:= g.aim_dir().angle_to((e.center() - g.eye()).normalized())
		if ang < 0.9 and ang + g.dist_to(e) * 0.01 < bs:
			bs = ang + g.dist_to(e) * 0.01
			best = e
	return best
func _in_reach(e: Fighter, reach: float) -> bool:
	if not e.alive or not e.is_vulnerable():
		return false
	var d:= g.dist_to(e) - e.radius
	if d > reach or absf(e.position.y - g.position.y) > 2.6:
		return false
	return rad_to_deg(g.forward().angle_to(g.flat_dir_to(e.position))) <= 80.0 or d < 0.6
func deal(e: Fighter, dmg: float, cat: String, knock: Vector3, stun: float, soul:= -1.0, at:= Vector3.INF, tag:= "", phenomenon:= "") -> float:
	var move:= tech_label(cat, tag)
	return b._deal(e, dmg, cat, knock, stun, at, soul, move, move if phenomenon.is_empty() else phenomenon)
const MELEE_NAME:= {"nanami":"钝刀","mahoraga":"退魔之剑","miwa":"居合","miwa_grad":"居合","kurourushi":"烂生刀","yuta": "刀", "kashimo": "如意", "higuruma": "木槌", "maki": "释魂刀", "toji": "游云"}
func tech_label(cat: String, tag: String) -> String:
	if tag != "":
		return tag
	match cat:
		"melee":
			if g.weapon_kit() == "toji" and g.berserk_t > 0.0:
				return "游云 · 全力"
			return str(MELEE_NAME.get(g.weapon_kit(), "体术"))
		"throw":
			return "投掷"
		"domain":
			return domain_name()
	if g.is_gojo():
		return str(Mahoraga.CATS.get(cat, cat))
	var slot: Array = Kits.BTN[g.kit].get(cat, [cat])
	return str(slot[0])
func soul_frac(cat: String) -> float:
	match g.kit:
		"yuji":
			return 1.0 if cat in ["purple", "domain"] else (0.35 if cat in ["melee", "blue"] else 0.0)
		"maki":
			return 0.5 if cat in ["melee", "blue", "purple"] else 0.0
	return 0.0
func out_mult(cat: String) -> float:
	var m:= float(g.K.get("out", 1.0))
	if overtime>0:m*=1.25
	if g.kit=="utahime" and in_ward():m*=1.65 if ward_full else 1.3
	if scale_left>0 and cat=="melee":
		m *= 1.25
	if g.zone > 0.0:
		m *= 1.2
	if g.amber_t > 0.0 and cat == "melee":
		m *= 1.8
	if g.berserk_t > 0.0 and cat == "melee":
		m *= 1.6
	return m
func melee_mult(e: Fighter) -> float:
	if ratio_left>0 and ratio_target==e:return 2.0
	if g.kit == "maki" and (g.hidden_t > 0.0 or g.ambush_t > 0.0) and e == b.sukuna:
		return 2.5
	if g.kit == "angel" and e == b.mahoraga:
		return 2.0
	return 1.0
func after_melee(any: bool, hits: Array) -> void:
	if any and ratio_left>0 and ratio_target in hits:_break_ratio(ratio_target)
	if g.kit=="ryu" and any:
		output = minf(100,output+12)
	if g.kit == "maki" and any and (g.hidden_t > 0.0 or g.ambush_t > 0.0):
		for e: Fighter in hits:
			if e == b.sukuna:
				b.hud.announce("奇袭 · 释魂刀", Color(0.6, 1.0, 0.75), 56, 1.1)
				b.stats["ambush_hits"] = int(b.stats.get("ambush_hits", 0)) + 1
				g.ambush_t = 0.0
				hidden_end(true)
				break
	if g.kit == "kashimo":
		for e: Fighter in hits:
			add_charge(e, 15.0)
	if g.kit == "angel":
		for e: Fighter in hits:
			if e == b.sukuna and b.sukuna.action in ["dismantle", "cleave", "fuga", "grid", "world", "domain", "rct", "repair", "throw"]:
				b.sukuna._cancel()
				b.fx.ring(e.center(), Color(1, 0.97, 0.85, 0.9), 0.3, 2.2, 0.25, b.cam.global_position - e.center())
				b.hud.toast("消除：%s" % "宿傩的术式被打断")
				b.stats["extinguished"] = int(b.stats.get("extinguished", 0)) + 1
func sword_kill(e: Fighter) -> void:
	if court_active() or not e.alive:
		return
	b.hud.announce("处刑人之剑 · 死刑执行", GOLD, 64, 1.8)
	b.hud.screen_flash(Color(1, 0.95, 0.7, 0.6), 0.35)
	b.fx.slash(e.center(), g.forward().rotated(Vector3.UP, 1.3), Color(1, 0.95, 0.75, 1.0), 4.0, 0.25, 0.4)
	b.fx.burst(e.center(), Color(1, 0.85, 0.5, 0.7), 0.5, 3.0, 0.5)
	Sfx.play("break", 4.0, 0.8)
	b.stats["executed"] = int(b.stats.get("executed", 0)) + 1
	e.invuln = 0.0
	e.armor = false
	var left:= e.hp
	b.stats["dealt"] += left
	e.apply_damage(left + 1.0, g.forward() * 6.0, 1.0)
	e.hp = 0.0
	if e.alive:
		e.die()
	b.hud.damage_number(e.center() + Vector3(0, 0.6, 0), left, Color(1, 0.85, 0.4))
	if e == b.mahoraga:
		b._mahoraga_down("处刑人之剑")
func incoming(dmg: float, h: Dictionary, src: Fighter) -> float:
	var kind: String = h.get("kind", "")
	if g.is_gojo():
		return dmg
	if not h.get("raw", false):
		dmg *= float(g.K["dmg_in"])
		if g.recovery>0 and kind!="world":
			dmg *= 0.7
	if g.kit == "maki" and kind == "shrine":
		dmg *= 0.4
	if g.amber_t > 0.0 and kind != "world":
		dmg *= 0.7
	if g.action == "guard" and kind not in ["world", "shrine"] and src != null:
		var to:= g.flat_dir_to(src.position)
		if rad_to_deg(g.forward().angle_to(to)) < 100.0:
			g.guard_store = minf(700.0, g.guard_store + dmg * 0.75)
			b.fx.flash(g.eye() + to * 0.8, Color(0.9, 0.9, 0.75, 0.7), 0.6, 0.15)
			Sfx.play("block", 2.0, 0.8)
			dmg *= 0.25
	if g.kit == "toji" and kind == "shrine":
		dmg *= 0.3
	if g.dispel_t > 0.0 and kind == "shrine":
		dmg = 0.0
	if rika != null and not rika.leaving and kind not in ["world"]:
		rika.rig.hit_flash(Color(1, 0.7, 0.9), 0.8)
		dmg *= 0.65
	return dmg
func divergent(_g: Gojo) -> void:
	var force: float = b._imbue(g,40)
	var e:= _target(3.2)
	if e == null or not _in_reach(e, 2.9):
		Sfx.play("whoosh", -1.0, 0.8)
		return
	var p:= e.center() - g.forward() * 0.3
	deal(e, 40.0*force, "blue", g.forward() * 3.0, 0.4, -1.0, Vector3.INF, "迳庭拳")
	b.fx.flash(p, Color(0.7, 0.85, 1.0, 0.8), 0.6, 0.12)
	Sfx.play("hit", 0.0)
	_delayed.append({"t": 0.22, "kind": "divergent", "force":force, "e": e})
func _tick_delayed(dt: float) -> void:
	var keep: Array[Dictionary] = []
	for d in _delayed:
		d["t"] -= dt
		if d["t"] > 0.0:
			keep.append(d)
			continue
		var e: Fighter = d["e"]
		match d["kind"]:
			"elephant":
				_elephant_land(d["p"])
			"divergent":
				if is_instance_valid(e) and e.alive:
					var p:= e.center()
					deal(e, 120.0*d.get("force",1.0), "blue", g.flat_dir_to(e.position) * 10.0 + Vector3(0, 4, 0), 0.95, -1.0, Vector3.INF, "迳庭拳")
					b.fx.ring(p, Color(0.55, 0.75, 1.0, 0.9), 0.3, 2.6, 0.3, b.cam.global_position - p)
					b.fx.burst(p, Color(0.5, 0.7, 1.0, 0.5), 0.3, 2.0, 0.25)
					b.fx.sparks(p, Color(0.7, 0.85, 1.0), 1.4)
					Sfx.play("heavy", 2.0, 1.1)
					b.shake = maxf(b.shake, 0.5)
					if not _said.get("div", false):
						_said["div"] = true
						b.hud.announce("迳庭拳", Color(0.7, 0.85, 1.0), 48, 0.9)
	_delayed = keep
func blood_charge_fx(_g: Gojo) -> void:
	if fmod(g.action_t, 0.06) < 0.02:
		var p:= g.eye() + g.aim_dir() * 1.1 - Vector3(0, 0.3, 0)
		b.fx.flash(p, Color(0.9, 0.05, 0.1, 0.8), 0.04 + g.action_t * 0.12, 0.1)
func piercing_blood(_g: Gojo) -> void:
	var from:= g.eye() + g.aim_dir() * 1.4 - Vector3(0, 0.25, 0)
	var dir: Vector3 = b._aim(g)
	g.hp = maxf(1.0, g.hp - g.max_hp * 0.02)
	_shot("blood", from, dir * 220.0, 0.3, 120.0, 0.7, {})
	b.fx.flash(from, Color(1.0, 0.1, 0.12, 0.9), 0.12, 0.1)
	Sfx.play("blood", 2.0)
	if not _said.get("blood", false):
		_said["blood"] = true
		b.hud.announce("赤血操术 · 穿血", Color(1.0, 0.3, 0.3), 46, 1.0)
func yuji_dismantle(_g: Gojo) -> void:
	var lv: int = b._use_chant("slash")
	var from:= g.eye() + g.aim_dir() * 1.0 - Vector3(0, 0.2, 0)
	var dir: Vector3 = b._aim(g)
	var bas:= Basis.looking_at(dir, Vector3.UP, true) * Basis(Vector3.FORWARD, randf_range(-0.6, 0.6))
	var vis: Dictionary = b.fx.spawn(b.fx.mesh_crescent, Transform3D(bas, from), Color(0.85, 0.75, 1.0, 0.95), 2.0, "keep", Vector3(1.6, 1, 1.6), Vector3.ONE * 1.6)
	_shot("ydis", from, dir * 110.0, 0.8+lv*0.16, 380.0*Battle.chant_pow(lv), 1.4, {"lv":lv,"vis": vis, "basis": bas})
	b.hud.announce("御厨子 ·「解」", Color(0.85, 0.75, 1.0), 54, 1.0)
	Sfx.play("slash", 2.0, 0.9)
	b.stats["yuji_dis"] = int(b.stats.get("yuji_dis", 0)) + 1
func cursed_speech(_g: Gojo, recorded:= false) -> void:
	b.hud.subtitle("狗卷的录音「别动」" if recorded else "乙骨：「别动」", 1.2, Color(0.85, 0.75, 1.0))
	b.fx.ring(g.eye() + g.aim_dir() * 1.2, Color(0.8, 0.6, 1.0, 0.8), 0.3, 5.0, 0.4, g.aim_dir())
	Sfx.play("chant", 2.0, 1.4)
	if not recorded:
		g.hp = maxf(1.0, g.hp - g.max_hp * 0.04)
	var n:= 0
	for e: Fighter in b.enemies:
		if not e.alive or g.dist_to(e) > 40.0:
			continue
		if g.aim_dir().angle_to((e.center() - g.eye()).normalized()) > 1.2:
			continue
		if e == b.sukuna:
			if b.sukuna.recover_t > 0.0 or b.sukuna.action == "summon":
				continue
			b.sukuna._cancel()
			e.stunned = maxf(e.stunned, 1.65 if recorded else [1.1, 0.9, 0.7][b.diff])
		else:
			var factor: float = b.mahoraga.contact("咒言") if e==b.mahoraga else 1.0
			if factor <= 0.0:
				continue
			e.stunned = maxf(e.stunned, (1.3 if recorded else 0.6) * factor)
		b.fx.ring(e.center(), Color(0.8, 0.6, 1.0, 0.8), 0.4, 2.0, 0.3)
		n += 1
	if n > 0:
		b.hud.announce("咒言 · 定身", Color(0.85, 0.75, 1.0), 48, 0.9)
	b.stats["speech"] = int(b.stats.get("speech", 0)) + 1
func rika_summon(_g: Gojo) -> void:
	g.rika_t = 20.0
	if rika != null:
		rika.leaving = false
		return
	rika = Rika.new()
	rika.setup(b, g, "rika")
	_add_ally(rika)
	var back:= - Vector3(sin(g.look_yaw), 0, cos(g.look_yaw))
	rika.position = g.position + back * 2.0 + Vector3(0, 0.6, 0)
	rika.yaw = g.look_yaw
	b.hud.announce("里香 · 完全显现", RIKA_COL, 58, 1.4)
	b.hud.subtitle("乙骨：……里香！", 1.4, Color(1, 0.8, 0.9))
	b.fx.burst(rika.center(), Color(1, 0.6, 0.85, 0.6), 0.5, 4.0, 0.5)
	b.fx.ring(rika.position + Vector3(0, 0.2, 0), Color(1, 0.65, 0.9, 0.8), 0.5, 6.0, 0.6)
	Sfx.play("summon", 0.0, 1.3)
	b.shake = maxf(b.shake, 0.5)
	b.stats["rika"] = int(b.stats.get("rika", 0)) + 1
func rika_leave(quiet:= false) -> void:
	if rika != null:
		rika.leaving = true
		if not quiet:
			b.hud.toast("里香 退去（30 秒后可再显现）")
		b.fx.burst(rika.center(), Color(1, 0.6, 0.85, 0.5), 1.0, 3.0, 0.5)
func dismiss_rika() -> void:
	for a: Rika in allies.duplicate():
		_free_ally(a)
	rika = null
func _add_ally(a: Rika) -> void:
	if allies.size() >= 2:
		for o: Rika in allies:
			if o != rika and not (o.untamed and not o.get_meta("turned", false)):
				_free_ally(o)
				break
	b.add_child(a)
	b._add_shadow(a)
	allies.append(a)
func _free_ally(a: Rika) -> void:
	allies.erase(a)
	if a == rika:
		rika = null
	if is_instance_valid(a.shadow):
		a.shadow.queue_free()
	a.queue_free()
func ally_of(kind: String) -> Rika:
	for a: Rika in allies:
		if a.kind == kind and not a.leaving:
			return a
	return null
func ally_swing(a: Rika, e: Fighter) -> void:
	if not e.alive or a.position.distance_to(e.position) > a.radius + e.radius + 3.0 or court_active():
		return
	var dir:= a.flat_dir_to(e.position)
	var dmg:= float(a.S["dmg"])
	match a.kind:
		"nue":
			e.invuln = 0.0
			deal(e, dmg, "red", dir * 4.0, 0.45, -1.0, Vector3.INF, "鵺")
			b.fx.bolt(e.center() + Vector3(0, 4, 0), e.center(), ELEC, 0.25, 1.4)
			b.fx.burst(e.center(), Color(0.6, 0.8, 1.0, 0.6), 0.3, 2.0, 0.25)
			Sfx.play("zap", 2.0, 1.1)
			return
		"maho":
			deal(e, dmg, "red", dir * 12.0 + Vector3(0, 4, 0), 0.7, -1.0, Vector3.INF, "魔虚罗之剑")
			b.fx.slash(e.center(), dir.rotated(Vector3.UP, 1.3), Color(0.95, 0.97, 1.0, 1.0), 4.5, 0.16, 0.25)
			Sfx.play("cleave", 2.0, 0.8)
			return
		"dog", "dogb":
			deal(e, dmg, "blue", dir * 3.0, 0.3, -1.0, Vector3.INF, "玉犬")
			b.fx.sparks(e.center(), Color(0.85, 0.85, 0.95), 0.8)
			Sfx.play("hit", 0.0, 1.3)
			return
	deal(e, dmg, "red", dir * 8.0 + Vector3(0, 3, 0), 0.6, -1.0, Vector3.INF, "里香")
	for i in 3:
		b.fx.slash(e.center() + Vector3(0, 0.3 * i - 0.3, 0), dir.rotated(Vector3.UP, 1.4), Color(1, 0.7, 0.9, 0.9), 3.0, 0.1, 0.18, 0.4 * i)
	Sfx.play("slash", 0.0, 0.8)
func _maho_turns(a: Rika) -> void:
	if b.state != "fight" or not g.alive:
		return
	b.hud.announce("调伏失败 · 魔虚罗转向了你", Color(1, 0.75, 0.4), 50, 1.6)
	b.fx.slash(g.center(), g.forward().rotated(Vector3.UP, 1.2), Color(0.95, 0.97, 1.0, 1.0), 4.0, 0.2, 0.3)
	g.invuln = 0.0
	b._hit_player(a, {"dmg": g.max_hp * 0.5, "raw": true, "kind": "blade", "knock": 8.0, "stun": 0.5}, a.flat_dir_to(g.position))
	b.stats["maho_backlash"] = int(b.stats.get("maho_backlash", 0)) + 1
func beam_charge_fx(_g: Gojo, t: float, rail: bool) -> void:
	if rika != null and not rail:
		rika.mode = "beam"
	if fmod(t, 0.05) < 0.02:
		var p:= g.eye() + g.aim_dir() * 1.8 - Vector3(0, 0.25, 0)
		var col:= ELEC if rail else RIKA_COL
		b.fx.flash(p, Color(col.r, col.g, col.b, 0.6), 0.08 + t * (0.3 if rail else 0.22), 0.1)
		if rail:
			b.fx.bolt(p, p + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.6, ELEC, 0.08, 0.4)
		if rika != null and not rail:
			b.fx.flash(rika.center() + Vector3(0, 0.4, 0), Color(col.r, col.g, col.b, 0.5), 0.6 + t * 0.6, 0.1)
func pure_love(_g: Gojo) -> void:
	_beam(950.0, 2.4, RIKA_COL, "purple", {}, "纯爱炮")
	b.hud.announce("纯爱炮", RIKA_COL, 72, 1.4)
	b.hud.subtitle("乙骨：……一起去吧，里香。", 1.6, Color(1, 0.8, 0.9))
	if rika != null:
		rika.mode = "follow"
	b.stats["beam"] = int(b.stats.get("beam", 0)) + 1
func _beam(dmg: float, w: float, col: Color, cat: String, extra_on:= {}, tag:= "") -> void:
	var from:= g.eye() + g.aim_dir() * 1.0 - Vector3(0, 0.15, 0)
	var dir: Vector3 = b._aim(g)
	var length:= 140.0
	if dir.y < -0.02:
		length = minf(length, (from.y - 0.1) / - dir.y)
	var to:= from + dir * length
	var side:= Vector3(- dir.z, 0, dir.x).normalized() if absf(dir.y) < 0.99 else Vector3.RIGHT
	for bi in b.arena.buildings_along(from, to, w):
		b.arena.collapse(bi, side)
		b.stats["buildings"] = int(b.stats.get("buildings", 0)) + 1
	b.arena.pulverize_along(from, to, w)
	b.arena.wreck_props_along(from, to, w + 1.0)
	for e: Fighter in b.enemies:
		if g.kit=="ryu" and _sendai_domain():
			if _domain_target(e):
				_granite_line(from,e.center(),col,w)
				deal(e,dmg,cat,from.direction_to(e.center())*16+Vector3.UP*6,1.2,-1.0,Vector3.INF,tag)
			continue
		if not e.alive or not e.is_vulnerable():
			continue
		var cp:= Geometry3D.get_closest_point_to_segment(e.center(), from, to)
		if cp.distance_to(e.center()) < w + e.radius + 0.4:
			var dd:= dmg + float(extra_on.get(e, 0.0))
			deal(e, dd, cat, dir * 16.0 + Vector3(0, 6, 0), 1.2, -1.0, Vector3.INF, tag)
			b.fx.burst(e.center(), Color(col.r, col.g, col.b, 0.7), 0.5, 3.5, 0.4)
	var v0:= from + dir * minf(length * 0.5, w * 3.0)
	var c0:= from + dir * minf(length * 0.5, 1.5)
	b.fx.slash((v0 + to) * 0.5, dir, Color(col.r, col.g, col.b, 0.75), v0.distance_to(to), w * 2.2, 0.55)
	b.fx.slash((c0 + to) * 0.5, dir, Color(1, 1, 1, 0.95), c0.distance_to(to), w * 0.45, 0.4)
	b.fx.impact_star(c0, Color(1, 1, 1, 1.0), w * 1.4, 0.28)
	b.fx.ring(c0, Color(col.r, col.g, col.b, 0.9), 0.3, w * 2.2, 0.35, dir)
	b.fx.flash(c0, Color(col.r, col.g, col.b, 0.9), 0.35, 0.25)
	b.fx.burst(to, Color(col.r, col.g, col.b, 0.8), 1.0, w * 4.0, 0.5)
	b.fx.ring(to, Color(col.r, col.g, col.b, 0.9), 0.8, w * 3.8, 0.45)
	b.hud.screen_flash(Color(col.r, col.g, col.b, 0.4), 0.3)
	Sfx.play("beam", 6.0)
	b.shake = maxf(b.shake, 1.0)
	Settings.buzz(60)
func add_charge(e: Fighter, amt: float) -> void:
	if e == null or not e.alive:
		return
	var k:= 2.0 if g.amber_t > 0.0 else 1.0
	charge[e] = minf(100.0, float(charge.get(e, 0.0)) + amt * k)
	_charge_t[e] = 0.0
func _tick_charge(dt: float) -> void:
	for e: Fighter in charge.keys():
		if not is_instance_valid(e) or not e.alive:
			charge.erase(e)
			continue
		_charge_t[e] = float(_charge_t.get(e, 0.0)) + dt
		if float(_charge_t[e]) > 3.0:
			charge[e] = maxf(0.0, float(charge[e]) - 6.0 * dt)
		if float(charge[e]) > 1.0 and fmod(float(_charge_t[e]), 0.3) < dt:
			var c:= e.center()
			var a:= Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
			b.fx.bolt(c + a * 0.2, c + a * (0.5 + float(charge[e]) * 0.01), ELEC, 0.1, 0.4 + float(charge[e]) * 0.004)
func charge_of(e: Fighter) -> float:
	return float(charge.get(e, 0.0))
func discharge(_g: Gojo) -> void:
	var tgt: Fighter = null
	if g.aim_target != null and charge_of(g.aim_target) > 1.0 and g.dist_to(g.aim_target) < 70.0:
		tgt = g.aim_target
	else:
		var best:= 1.0
		for e: Fighter in b.enemies:
			if e.alive and charge_of(e) > best and g.dist_to(e) < 70.0:
				best = charge_of(e)
				tgt = e
	Sfx.play("zap", 3.0)
	if tgt == null:
		var c:= g.center()
		for i in 6:
			var a:= Vector3(randf_range(-1, 1), randf_range(-0.3, 0.6), randf_range(-1, 1)).normalized()
			b.fx.bolt(c, c + a * 4.0, ELEC, 0.18, 1.0)
		for e: Fighter in b.enemies:
			if e.alive and e.is_vulnerable() and e.position.distance_to(g.position) < 4.0 + e.radius:
				deal(e, 45.0, "blue", g.flat_dir_to(e.position) * 6.0, 0.3, -1.0, Vector3.INF, "放电")
				add_charge(e, 10.0)
		return
	var ch:= charge_of(tgt)
	var dmg:= (40.0 + 2.6 * ch) * (1.6 if g.amber_t > 0.0 else 1.0)
	var to:= tgt.center()
	var from:= g.rig.hand_r.global_position if g.rig.visible else g.eye() + g.aim_dir() * 0.6
	for i in 3:
		b.fx.bolt(from, to + Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), randf_range(-0.3, 0.3)), ELEC, 0.22, 1.4 + ch * 0.01)
	b.fx.bolt(to + Vector3(0, 30, 0), to, Color(0.85, 0.95, 1.0, 1.0), 0.25, 2.0)
	b.fx.impact_star(to, Color(0.85, 0.96, 1.0, 1.0), 1.3 + ch * 0.012, 0.22)
	b.fx.ring(to, ELEC, 0.3, 2.4 + ch * 0.02, 0.28, b.cam.global_position - to)
	b.fx.burst(to, Color(0.6, 0.85, 1.0, 0.7), 0.4, 2.0 + ch * 0.02, 0.3)
	tgt.invuln = 0.0
	deal(tgt, dmg, "blue", g.flat_dir_to(tgt.position) * 6.0, 0.5 if ch >= 60.0 else 0.0, -1.0, Vector3.INF, "放电")
	charge[tgt] = 0.0
	b.hud.announce("放电 · %d%%" % int(ch), ELEC, 46, 0.8)
	b.shake = maxf(b.shake, 0.4 + ch * 0.004)
	b.stats["discharge"] = int(b.stats.get("discharge", 0)) + 1
func lightning_bolt(_g: Gojo) -> void:
	var from:= g.eye() + g.aim_dir() * 0.7 - Vector3(0, 0.2, 0)
	var dir: Vector3 = b._aim(g)
	var vis: Dictionary = b.fx.spawn(b.fx.mesh_sphere, Transform3D(Basis(), from), Color(0.75, 0.92, 1.0, 0.95), 1.0, "keep", Vector3.ONE * 0.35, Vector3.ONE)
	_shot("kbolt", from, dir * 140.0, 0.5, 70.0, 0.8, {"vis": vis})
	Sfx.play("zap", 0.0, 1.3)
func amber_begin(_g: Gojo) -> void:
	b.hud.announce("幻兽琥珀", ELEC, 76, 1.6)
	b.hud.subtitle("鹿紫云：一生只能用一次的术式——就用在你身上。", 2.2, Color(0.7, 0.9, 1.0))
	b.hud.screen_flash(Color(0.6, 0.85, 1.0, 0.6), 0.4)
	var c:= g.center()
	for i in 8:
		var a:= Vector3(randf_range(-1, 1), randf_range(0.2, 1.0), randf_range(-1, 1)).normalized()
		b.fx.bolt(c, c + a * randf_range(3.0, 7.0), ELEC, 0.3, 1.4)
	b.fx.bolt(c + Vector3(0, 40, 0), c, Color(0.9, 0.97, 1.0, 1.0), 0.3, 3.0)
	b.fx.impact_star(c, Color(0.82, 0.96, 1.0, 1.0), 2.4, 0.35)
	b.fx.ring(g.position + Vector3(0, 0.15, 0), ELEC, 0.8, 7.5, 0.45)
	b.fx.burst(c, Color(0.5, 0.8, 1.0, 0.6), 0.5, 6.0, 0.5)
	Sfx.play("zap", 6.0, 0.7)
	Sfx.play("domain", 2.0, 1.4)
	b.shake = maxf(b.shake, 1.0)
func amber_on(_g: Gojo) -> void:
	b.hud.toast("幻兽琥珀：%d 秒后身体崩溃 —— 在那之前打倒他" % int(g.amber_t))
	b.hud.prompt("「琥珀」键 = 电磁炮", 2.0)
	b.stats["amber"] = 1
func amber_end(_g: Gojo) -> void:
	if b.state != "fight" or not g.alive:
		return
	b.hud.subtitle("幻兽琥珀结束——鹿紫云的身体崩溃了。", 3.0, Color(0.7, 0.9, 1.0))
	b.stats["death_cause"] = "amber"
	g.hp = 0.0
	g.die()
	b._on_player_killed("amber", null)
func railgun(_g: Gojo) -> void:
	var extra:= {}
	for e: Fighter in b.enemies:
		extra[e] = charge_of(e) * 3.0
		charge[e] = 0.0
	_beam(450.0, 1.4, ELEC, "purple", extra, "电磁炮")
	b.hud.announce("电磁炮", ELEC, 64, 1.0)
	b.stats["railgun"] = int(b.stats.get("railgun", 0)) + 1
func gavel_smash(_g: Gojo) -> void:
	var p:= g.position + g.forward() * 4.5
	p.y = g.position.y
	var by:= Basis(Vector3.UP, g.yaw)
	b.fx.spawn(b.fx.mesh_box, Transform3D(by, p + Vector3(0, 0.8, 0)), Color(0.5, 0.32, 0.17, 0.95), 0.35, "flash", Vector3(3.0, 1.5, 1.5), Vector3(3.0, 1.5, 1.5), false, true)
	b.fx.spawn(b.fx.mesh_box, Transform3D(by * Basis(Vector3.RIGHT, -0.55), p + Vector3(0, 2.0, 0) - g.forward() * 1.6), Color(0.42, 0.27, 0.14, 0.95), 0.35, "flash", Vector3(0.3, 0.3, 3.6), Vector3(0.3, 0.3, 3.6), false, true)
	b.fx.ring(p + Vector3(0, 0.2, 0), Color(1, 0.85, 0.5, 0.8), 0.6, 6.0, 0.4)
	b.fx.ring(p + Vector3(0, 0.3, 0), Color(1.0, 0.96, 0.78, 0.95), 0.3, 3.8, 0.28)
	b.fx.impact_star(p + Vector3(0, 0.7, 0), Color(1.0, 0.92, 0.62, 1.0), 1.8, 0.24)
	b.fx.dust(p + Vector3(0, 0.3, 0))
	b.fx.dust(p + Vector3(1.5, 0.3, 1.0))
	b.arena.damage_at(p + Vector3(0, 1.0, 0), 4.5, 700.0)
	Sfx.play("slam", 3.0, 1.1)
	Sfx.play("gavel", 2.0)
	b.shake = maxf(b.shake, 0.8)
	for e: Fighter in b.enemies:
		if not e.alive or not e.is_vulnerable():
			continue
		var d:= Vector2(e.position.x - p.x, e.position.z - p.z).length()
		if d < 4.2 + e.radius and absf(e.position.y - p.y) < 3.0:
			if g.sword_t > 0.0:
				sword_kill(e)
			else:
				deal(e, 170.0, "blue", g.flat_dir_to(e.position) * 10.0 + Vector3(0, 6, 0), 0.8, -1.0, Vector3.INF, "巨槌")
func gavel_throw(_g: Gojo) -> void:
	var from:= g.eye() + g.aim_dir() * 0.8 - Vector3(0, 0.2, 0)
	var dir: Vector3 = b._aim(g)
	var vis: Dictionary = b.fx.spawn(b.fx.mesh_box, Transform3D(Basis(), from), Color(0.55, 0.38, 0.2, 1.0), 1.4, "keep", Vector3(0.35, 0.35, 0.7), Vector3.ONE, false, true)
	_shot("gavel", from, dir * 55.0, 0.7, 95.0, 1.2, {"vis": vis})
	Sfx.play("whoosh", 2.0, 0.7)
func sword_end() -> void:
	if b.state == "fight":
		b.hud.toast("处刑人之剑 消失了")
func iai_begin(_g: Gojo) -> void:
	var f:= Vector3(sin(g.look_yaw), 0, cos(g.look_yaw))
	_iai_from = g.position
	_iai_hit = []
	g._dash_dir = f
	g._dash_v = 10.0 / 0.22
	g.dash_t = 0.22
	g.vel.x = 0.0
	g.vel.z = 0.0
	g.invuln = 0.3
	b.fx.flash(g.center(), Color(0.7, 1.0, 0.8, 0.6), 0.8, 0.15)
	Sfx.play("katana", 3.0, 0.9)
func _iai_sweep() -> void:
	for e: Fighter in b.enemies:
		if e in _iai_hit or not e.alive or not e.is_vulnerable():
			continue
		var cp:= Geometry3D.get_closest_point_to_segment(e.position, _iai_from, g.position)
		if Vector2(cp.x - e.position.x, cp.z - e.position.z).length() < 2.2 + e.radius and absf(e.position.y - g.position.y) < 2.6:
			_iai_hit.append(e)
			var mm:= melee_mult(e)
			deal(e, 150.0 * mm, "blue", g.forward() * 4.0, 0.6, -1.0, Vector3.INF, "居合")
			b.fx.slash(e.center(), g.forward().rotated(Vector3.UP, 0.4), Color(0.85, 1.0, 0.9, 1.0), 4.5, 0.14, 0.22)
			b.fx.slash(e.center(), g.forward().rotated(Vector3.UP, -0.5), Color(0.55, 1.0, 0.75, 0.9), 3.6, 0.10, 0.20, 0.7)
			b.fx.impact_star(e.center(), Color(0.82, 1.0, 0.9, 1.0), 1.15, 0.18)
			Sfx.play("katana", 4.0, 1.1)
			after_melee(true, [e])
func iai_end(_g: Gojo) -> void:
	b.fx.slash(g.center(), g.forward(), Color(0.85, 1.0, 0.9, 0.7), g.position.distance_to(_iai_from) + 1.0, 0.1, 0.25)
func dragon_bone_release(_g: Gojo) -> void:
	var stored:= g.guard_store
	g.guard_store = 0.0
	var e:= _target(4.2)
	var p:= g.eye() + g.aim_dir() * 1.6
	b.fx.burst(p, Color(0.95, 0.95, 0.8, 0.6), 0.3, 1.5 + stored * 0.004, 0.25)
	if e != null and _in_reach(e, 3.8):
		var dmg:= 60.0 + stored * 2.0
		deal(e, dmg * melee_mult(e), "red", g.forward() * (8.0 + stored * 0.02) + Vector3(0, 4, 0), 0.9, -1.0, Vector3.INF, "龙骨")
		after_melee(true, [e])
		Sfx.play("heavy", 4.0, 0.8)
		b.shake = maxf(b.shake, 0.4 + stored * 0.002)
		if stored > 40.0:
			b.hud.announce("龙骨 · 释放 %d" % int(stored * 2.0), Color(0.95, 0.95, 0.8), 46, 1.0)
	else:
		Sfx.play("whoosh", 0.0, 0.7)
func ambush(_g: Gojo) -> void:
	g.hidden_t = 5.0
	g.ambush_t = 0.0
	lost_pos = g.position
	b.fx.dust(g.position + Vector3(0, 0.3, 0), Color(0.5, 0.5, 0.5, 0.7))
	b.fx.flash(g.center(), Color(0.6, 0.9, 0.7, 0.4), 1.2, 0.2)
	b.hud.announce("零咒力 · 奇袭", Color(0.6, 1.0, 0.75), 54, 1.0)
	b.hud.prompt("宿傩感知不到你了：5 秒内的下一刀 ×2.5", 2.2)
	if b.sukuna.alive and b.sukuna.action in ["dismantle", "rush", "fuga", "grid"]:
		b.sukuna._cancel()
	b.stats["ambush"] = int(b.stats.get("ambush", 0)) + 1
func hidden_end(struck: bool) -> void:
	if g.hidden_t > 0.0 and not struck:
		g.ambush_t = 0.6
	g.hidden_t = 0.0
	if not struck and b.state == "fight":
		b.hud.toast("宿傩重新找到了你")
func _clap_fx(at: Vector3) -> void:
	b.fx.ring(at, Color(1, 0.9, 0.6, 0.9), 0.2, 1.6, 0.18, b.cam.global_position - at)
	b.fx.impact_star(at, Color(1.0, 0.94, 0.72, 1.0), 0.85, 0.16)
	Sfx.play("clap", 4.0)
func swap(_g: Gojo) -> void:
	var e: Fighter = g.aim_target if g.aim_target != null and g.aim_target.alive and g.dist_to(g.aim_target) < 60.0 else null
	if e == null and b.sukuna.alive and g.dist_to(b.sukuna) < 60.0:
		e = b.sukuna
	_clap_fx(g.eye() + g.aim_dir() * 0.5)
	if e == null:
		return
	var a:= g.position
	var c:= e.position
	b.fx.flash(g.center(), Color(1, 0.85, 0.5, 0.6), 1.0, 0.15)
	b.fx.flash(e.center(), Color(1, 0.85, 0.5, 0.6), 1.0, 0.15)
	g.position = c
	e.position = a
	g.vel = Vector3.ZERO
	e.vel = Vector3(0, minf(e.vel.y, 0.0), 0)
	g.invuln = maxf(g.invuln, 0.15)
	var to:= e.position - g.position
	g.look_yaw = atan2(to.x, to.z)
	g.yaw = g.look_yaw
	if e == b.sukuna:
		var sk: Sukuna = b.sukuna
		if sk.action not in ["summon", "world"] and sk.recover_t <= 0.0:
			sk._cancel()
		sk.hitstun = maxf(sk.hitstun, 0.25)
		sk.think_t = maxf(sk.think_t, 0.4)
	b.stats["swaps"] = int(b.stats.get("swaps", 0)) + 1
func feint(_g: Gojo) -> void:
	_clap_fx(g.eye() + g.aim_dir() * 0.5)
	var sk: Sukuna = b.sukuna
	g.feints += 1
	if not sk.alive or g.dist_to(sk) > 30.0 or sk.recover_t > 0.0 or sk.action in ["summon", "world"]:
		return
	var chance:= maxf(0.25, 0.95 - 0.2 * float(g.feints - 1))
	if b.hit_rng.randf() < chance:
		sk._cancel()
		sk.stunned = maxf(sk.stunned, 0.8)
		sk.yaw += PI
		sk.rotation.y = sk.yaw
		b.hud.announce("假拍 · 宿傩上当了", Color(1, 0.9, 0.6), 48, 1.0)
		b.stats["feints_ok"] = int(b.stats.get("feints_ok", 0)) + 1
	else:
		b.hud.announce("宿傩看穿了假拍", Color(1, 0.6, 0.5), 44, 1.0)
		sk.think_t = 0.0
func flurry_hit(_g: Gojo, i: int) -> void:
	var e: Fighter = b.sukuna if b.sukuna.alive and g.dist_to(b.sukuna) < 30.0 else _nearest_enemy(g.position, 30.0)
	_clap_fx(g.eye() + g.aim_dir() * 0.5)
	if e == null:
		return
	var ang:= float(i) * 2.39996 + 0.7
	var p:= e.position + Vector3(sin(ang), 0, cos(ang)) * (e.radius + 1.2)
	p = b.arena.push_out(p, 0.5)
	if Vector2(p.x - e.position.x, p.z - e.position.z).length() > e.radius + 2.2:
		return
	g.position = Vector3(p.x, maxf(0.0, e.position.y), p.z)
	g.vel = Vector3.ZERO
	var to:= e.position - g.position
	g.look_yaw = atan2(to.x, to.z)
	g.yaw = g.look_yaw
	g.invuln = maxf(g.invuln, 0.2)
	var last:= i == 6
	e.invuln = 0.0
	deal(e, (140.0 if last else 55.0)*b._imbue(g,60 if last else 35), "purple", g.flat_dir_to(e.position) * (14.0 if last else 3.0) + Vector3(0, 5.0 if last else 0.0, 0), 1.0 if last else 0.6, -1.0, Vector3.INF, "振动拍乱舞")
	if e == b.sukuna:
		e.stunned = maxf(e.stunned, 0.3)
	b.fx.flash(e.center(), Color(1, 0.8, 0.5, 0.8), 0.8, 0.12)
	b.fx.sparks(e.center(), Color(1, 0.85, 0.6), 1.0)
	Sfx.play("heavy" if last else "hit", 2.0)
	if last:
		b.hud.announce("振动拍 · 乱舞", Color(1, 0.75, 0.45), 54, 1.0)
		b.shake = maxf(b.shake, 0.7)
func domain_name() -> String:
	return "无量空处" if g.is_gojo() else str(g.K["domain"][0])
func domain_mode() -> String:
	if g.domain_awakened:return "tdomain"
	match g.kit:
		"uro":
			return "sky_domain"
		"ryu":
			return "granite_domain"
		"yuji":
			return "ydomain"
		"yuta":
			return "tdomain"
		"higuruma":
			return "court"
		"megumi":
			return "mdomain"
		"sukuna_yuji", "sukuna_megumi", "sukuna_true":
			return "shrine"
	return "void"
func is_sukuna() -> bool:
	return g.kit in ["sukuna_yuji", "sukuna_megumi", "sukuna_true"]
func domain_cast() -> void:
	if is_sukuna():
		b._domain_chant = 0
		if b.domain in ["shrine", "clash"]:
			open_clash(float(b.shrine.get("power", b.sukuna_domain_power())), false)
		else:
			_pshrine_open()
		return
	match g.kit:
		"higuruma":
			_court_open()
		_:
			kd = {"t": 0.0, "len": {"yuji": 6.0, "megumi": 7.0}.get(g.kit, 6.5), "tick": 0.3, "chant": b._domain_chant}
			kd["len"] = float(kd["len"]) + 1.0 * float(b._domain_chant)
			b._domain_chant = 0
			b.domain = "kdomain"
			b.domain_t = 0.0
			b.arena.set_mode(domain_mode())
			b.hud.announce(domain_name(), {"yuji": Color(1, 0.85, 0.7), "megumi": Color(0.6, 0.55, 0.9)}.get(g.kit, Color(0.95, 0.95, 1.0)), 74, 1.6)
			b.hud.screen_flash(Color(1, 1, 1, 0.5), 0.3)
			Sfx.play("domain", 4.0, 1.1)
			b.stats["pdomain"] = int(b.stats.get("pdomain", 0)) + 1
			if g.kit in ["uro","ryu"]:
				var tint:= Color("91f3ff") if g.kit=="uro" else Color("e9b4ff")
				b.fx.ring(g.center(),tint,0.6,28,0.78)
				for i in 8:
					var axis:= Vector3.FORWARD.rotated(Vector3.UP,TAU*i/8.0)
					var at:= g.center()+axis*9+Vector3.UP*(3+sin(i*2.0))
					if g.kit=="uro":
						b.fx.ring(at,tint,3.8,0.18,0.85,axis)
					else:
						b.fx.bolt(at+Vector3.UP*9,at-Vector3.UP*4,tint,0.5,1.4)
			if g.kit == "yuta":
				for i in 10:
					var a:= float(i) * TAU / 10.0
					var p:= g.position + Vector3(sin(a), 0, cos(a)) * randf_range(5.0, 12.0)
					var tilt:= Basis(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized(), randf_range(0.1, 0.35))
					b.fx.spawn(b.fx.mesh_box, Transform3D(tilt, p + Vector3(0, 0.6, 0)), Color(0.85, 0.88, 0.95, 0.95), float(kd["len"]), "keep", Vector3(0.05, 1.3, 0.12), Vector3(0.05, 1.3, 0.12), false, true)
func domain_tick(dt: float) -> void:
	if b.domain == "pshrine":
		_pshrine_tick(dt)
		return
	if b.domain == "court":
		_court_tick(dt)
		return
	if b.domain != "kdomain":
		kd = {}
		return
	if (g.domain_awakened or g.kit in ["uro","ryu"]) and g.burnout>0:
		var left:= g.burnout
		domain_end()
		g.burnout = maxf(g.burnout,left)
		return
	kd["t"] = float(kd["t"]) + dt
	b.domain_t = kd["t"]
	var sk: Sukuna = b.sukuna
	if g.kit == "yuji":
		rct_block = maxf(rct_block, 0.3)
	var mh: Mahoraga = b.mahoraga
	if mh != null and mh.alive and mh._rising <= 0.0 and mh.contact(domain_name(), "", true, 5.0) <= 0.0:
		b.hud.announce("魔虚罗 破坏了领域", Color(1, 0.85, 0.45), 44, 1.8)
		Sfx.play("break", 3.0)
		domain_end()
		return
	kd["tick"] = float(kd["tick"]) - dt
	if float(kd["tick"]) <= 0.0 and sk.alive:
		kd["tick"] = {"yuji": 0.6, "megumi": 0.8}.get(g.kit, 0.9)
		if g.domain_awakened:
			_awakened_pulse()
		elif g.kit in ["uro","ryu"]:
			kd.tick = 1.1
			for e: Fighter in b.enemies:
				if not _domain_target(e):
					continue
				if g.kit=="uro":
					_grab_sky(e,44.0,false)
				else:
					_granite_line(g.eye()+Vector3.UP*0.21,e.center(),Color("e7b4ff"),0.34)
					deal(e,55.0,"domain",Vector3.ZERO,0.19)
		elif g.kit == "megumi":
			sk.invuln = 0.0
			deal(sk, 45.0, "domain", Vector3.ZERO, 0.2)
			var sc:= sk.position
			b.fx.slash(sc + Vector3(randf_range(-0.6, 0.6), 0.4, randf_range(-0.6, 0.6)), Vector3(randf_range(-0.3, 0.3), 1, randf_range(-0.3, 0.3)), Color(0.15, 0.1, 0.3, 0.95), 2.6, 0.25, 0.3)
			b.fx.flash(sc + Vector3(0, 0.2, 0), Color(0.1, 0.05, 0.2, 0.7), 1.2, 0.2)
			slow_t = maxf(slow_t, 1.0)
		elif g.kit == "yuji":
			sk.invuln = 0.0
			deal(sk, 55.0, "domain", Vector3.ZERO, 0.3, 1.0)
			var c:= sk.center()
			b.fx.slash(c + Vector3(randf_range(-0.6, 0.6), randf_range(-0.4, 0.6), 0), Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)), SOUL_COL, 2.4, 0.1, 0.2)
			b.fx.flash(c, Color(0.6, 0.4, 1.0, 0.5), 0.8, 0.12)
			Sfx.play("hit", -2.0, 0.8)
		else:
			_copy_strike(sk)
	if float(kd["t"]) >= float(kd["len"]):
		domain_end()
func _copy_strike(sk: Sukuna) -> void:
	var tech: String = COPY[copy_i % COPY.size()]
	copy_i += 1
	b.hud.toast(COPY_NAME[tech])
	sk.invuln = 0.0
	var c:= sk.center()
	match tech:
		"speech":
			if sk.recover_t <= 0.0 and sk.action != "summon":
				sk._cancel()
				sk.stunned = maxf(sk.stunned, 0.6)
			b.fx.ring(c, Color(0.8, 0.6, 1.0, 0.8), 0.4, 2.2, 0.3)
			Sfx.play("chant", 0.0, 1.4)
		"cleave":
			deal(sk, sk.max_hp * 0.06, "domain", Vector3.ZERO, 0.4)
			for i in 3:
				b.fx.slash(c + Vector3(0, 0.3 * i - 0.3, 0), Vector3(1, 0, 0).rotated(Vector3.UP, randf() * PI), Color(1, 0.9, 0.9, 0.95), 3.0, 0.12, 0.2)
			Sfx.play("cleave", 2.0)
		"jacob":
			deal(sk, 220.0, "domain", Vector3.ZERO, 0.5)
			confiscated = maxf(confiscated, 1.5)
			b.fx.spawn(b.fx.mesh_box, Transform3D(Basis(), sk.position + Vector3(0, 15, 0)), Color(1, 0.98, 0.85, 0.7), 0.6, "flash", Vector3(2.4, 30, 2.4), Vector3(2.8, 30, 2.8), false, true)
			b.fx.ring(sk.position + Vector3(0, 0.2, 0), Color(1.0, 0.95, 0.68, 0.92), 0.6, 5.5, 0.48)
			b.fx.impact_star(c, Color(1.0, 0.96, 0.75, 1.0), 1.9, 0.30)
			b.fx.sparks(c, Color(1.0, 0.94, 0.65), 1.2)
			Sfx.play("perfect", 2.0, 0.8)
		"granite":
			deal(sk, 260.0, "domain", g.flat_dir_to(sk.position) * 8.0, 0.6)
			b.fx.slash((g.center() + c) * 0.5, c - g.center(), Color(0.8, 0.85, 1.0, 0.9), g.center().distance_to(c), 1.0, 0.35)
			Sfx.play("red_boom", 2.0, 1.2)
func _awakened_pulse()->void:
	var profile:Array=Gojo.LATENT_DOMAINS[g.kit]
	var tint:Color=profile[1]
	b.fx.ring(g.center(),tint,0.45,7.8,0.42)
	if g.kit=="utahime":g.ce=minf(g.max_ce,g.ce+2.5)
	for e:Fighter in b.enemies:
		if not _domain_target(e):continue
		var c:=e.center()
		var push:=Vector3.ZERO
		match g.kit:
			"angel","kashimo":
				b.fx.bolt(c+Vector3.UP*11,c,tint,0.32,1.2)
			"choso","mai","kurourushi":
				for i in 4:
					var offset:=Vector3.FORWARD.rotated(Vector3.UP,i*PI/2+float(kd.t))
					b.fx.bolt(c+offset*3.0+Vector3.UP,c,tint,0.14,0.45)
			"todo":
				push=g.flat_dir_to(c)*(-9.0 if g.dist_to(e)>3.0 else 4.0)
			"naoya":
				b.fx.slash(c,g.forward(),tint,3.2,0.12,0.2)
			_:
				b.fx.ring(c,tint,2.0,0.2,0.30)
		b.fx.sparks(c,tint,0.65)
		deal(e,float(profile[2]),"domain",push,float(profile[3]))

func domain_end() -> void:
	var was: String = b.domain
	b.domain = ""
	b.domain_t = 0.0
	kd = {}
	court = {}
	clear_pshrine_ring()
	ps = {}
	b.arena.set_mode("normal")
	b.hud.screen_flash(Color(1, 1, 1, 0.4), 0.25)
	for e: Fighter in b.enemies:
		if was == "court":
			e.stunned = 0.0
	if b.state == "fight" and g.alive and float(g.K["burnout"]) > 0.0:
		g.start_burnout()
		b.hud.announce("术式熔断", Color(1, 0.4, 0.3), 54, 1.4)
		b.hud.subtitle("领域结束：%d 秒内用不了术式和领域" % int(g.burnout), 2.4, Color(1, 0.75, 0.6))
func _court_open() -> void:
	b.domain = "court"
	b.domain_t = 0.0
	court = {"t": 0.0, "len": 3.8, "step": 0}
	b.arena.set_mode("court")
	b._clear_transients(false)
	for e: Fighter in b.enemies:
		if e.alive:
			if e == b.sukuna and b.sukuna.action != "summon":
				b.sukuna._cancel()
			e.stunned = 4.0 * (b.mahoraga.contact("诛伏赐死", "", false, 5.0) if e == b.mahoraga else 1.0)
	b.hud.announce("领域展开「诛伏赐死」", GOLD, 64, 1.4)
	b.hud.screen_flash(Color(1, 0.95, 0.8, 0.5), 0.3)
	Sfx.play("domain", 4.0, 0.9)
	Sfx.play("gavel", 4.0)
	b.stats["pdomain"] = int(b.stats.get("pdomain", 0)) + 1
	var fwd:= g.flat_dir_to(b.sukuna.position)
	var side:= Vector3(- fwd.z, 0, fwd.x)
	var by:= Basis.looking_at(- fwd, Vector3.UP)
	var jp: Vector3 = b.sukuna.position + fwd * 6.0 + Vector3(0, 2.6, 0)
	jp.y = maxf(jp.y, g.position.y + 2.6)
	court["judge"] = jp
	var L: float = court["len"]
	b.fx.spawn(b.fx.mesh_box, Transform3D(by, jp - Vector3(0, 1.6, 0)), Color(0.22, 0.16, 0.1, 0.95), L, "keep", Vector3(4.2, 3.4, 1.4), Vector3(4.2, 3.4, 1.4), false, true)
	b.fx.spawn(b.fx.mesh_box, Transform3D(by, jp + Vector3(0, 0.9, 0)), Color(0.05, 0.04, 0.07, 0.97), L, "keep", Vector3(1.9, 2.6, 1.1), Vector3(1.9, 2.6, 1.1), false, true)
	b.fx.spawn(b.fx.mesh_sphere, Transform3D(by, jp + Vector3(0, 2.6, 0)), Color(0.1, 0.08, 0.1, 0.97), L, "keep", Vector3(0.75, 0.85, 0.75), Vector3(0.75, 0.85, 0.75), false, true)
	for s in [-1.0, 1.0]:
		b.fx.spawn(b.fx.mesh_sphere, Transform3D(by, jp + Vector3(0, 2.62, 0) + side * 0.2 * s - fwd * 0.68), Color(1, 0.97, 0.85, 1.0), L, "keep", Vector3.ONE * 0.11, Vector3.ONE * 0.11)
	b.fx.spawn(b.fx.mesh_box, Transform3D(by, jp + Vector3(0, 1.6, 0) - fwd * 0.9), Color(0.85, 0.7, 0.3, 0.9), L, "keep", Vector3(1.2, 0.06, 0.06), Vector3(1.2, 0.06, 0.06))
	var mid: Vector3 = (g.position + b.sukuna.position) * 0.5
	b.fx.spawn(b.fx.mesh_box, Transform3D(by, mid + Vector3(0, 0.55, 0) + side * 2.5), Color(0.35, 0.22, 0.12, 0.95), L, "keep", Vector3(0.7, 1.1, 2.4), Vector3(0.7, 1.1, 2.4), false, true)
func _court_tick(dt: float) -> void:
	court["t"] = float(court["t"]) + dt
	b.domain_t = court["t"]
	var t: float = court["t"]
	var step: int = court["step"]
	if step == 0 and t >= 0.3:
		court["step"] = 1
		var n: int = int(b.stats.get("buildings", 0))
		var tail:= "，于%s毁坏建筑 %d 栋" % [("仙台" if b.arena.map_id=="sendai" else "新宿"),n] if n > 0 else ""
		b.hud.subtitle("式神·裁判：被告人两面宿傩，于涩谷大量杀人%s。" % tail, 1.9, GOLD)
	elif step == 1 and t >= 2.2:
		court["step"] = 2
		b.hud.subtitle("宿傩：……随你。", 1.0, Color(1, 0.6, 0.6))
	elif step == 2 and t >= 3.2:
		court["step"] = 3
		_verdict()
	if t >= float(court["len"]):
		domain_end()
func _verdict() -> void:
	var ev:= evidence()
	var p_death: float = [0.85, 0.7, 0.55][b.diff] * ev
	if b.rule_rng.randf() < p_death:
		g.sword_t = [12.0, 9.0, 7.0][b.diff]
		b.hud.announce("判决：死刑", Color(1, 0.3, 0.25), 72, 1.6)
		b.hud.subtitle("处刑人之剑：%d 秒内，砍中即死" % int(g.sword_t), 2.4, GOLD)
		b.stats["verdict"] = "死刑"
		Sfx.play("gavel", 6.0, 0.8)
	else:
		confiscated = 20.0
		_said["conf"] = true
		b.hud.announce("判决：没收术式", GOLD, 64, 1.6)
		b.hud.subtitle(("罪证还不足（%d%%）：" % int(ev * 100.0) if ev < 0.95 else "") + "20 秒内，宿傩不能使用任何术式（解、捌、开、领域、世界斩）", 2.4, GOLD)
		b.stats["verdict"] = "没收"
		Sfx.play("gavel", 6.0, 1.0)
	b.stats["verdicts"] = int(b.stats.get("verdicts", 0)) + 1
func evidence() -> float:
	return clampf(0.15 + float(b.stats.get("time", 0.0)) / 45.0 + float(b.stats.get("taken", 0.0)) / 700.0, 0.15, 1.0)
func on_jump(_g: Gojo) -> void:
	b.fx.dust(g.position + Vector3(0, 0.2, 0), Color(0.6, 0.58, 0.55, 0.5))
	Sfx.play("whoosh", -4.0, 1.3)
func on_dash(_g: Gojo, dir: Vector3) -> void:
	b.fx.dust(g.position + Vector3(0, 0.2, 0), Color(0.6, 0.58, 0.55, 0.6))
	b.fx.slash(g.center() + dir * 2.0, dir, Color(0.9, 0.95, 1.0, 0.35), 4.0, 0.3, 0.15)
	Sfx.play("whoosh", 0.0, 1.1)
	if g.amber_t > 0.0:
		b.fx.bolt(g.center(), g.center() + dir * 6.0, ELEC, 0.15, 0.8)
func _shot(kind: String, pos: Vector3, v: Vector3, r: float, dmg: float, life: float, extra: Dictionary) -> void:
	var s:= {"kind": kind, "pos": pos, "prev": pos, "vel": v, "r": r, "dmg": dmg, "life": life, "t": 0.0, "hit": []}
	s.merge(extra)
	s.channel=b.fx.channel
	shots.append(s)
func _kill_vis(s: Dictionary) -> void:
	if s.has("vis"):
		(s["vis"] as Dictionary)["life"] = 0.0
func _tick_shots(dt: float) -> void:
	var keep: Array[Dictionary] = []
	for s in shots:
		b.fx.channel="fuga" if s.kind=="pfuga" else s.get("channel","other")
		s["t"] = float(s["t"]) + dt
		if s.has("seek"):
			var target: Fighter = s.seek if is_instance_valid(s.seek) else null
			if target and target.alive:
				var v: Vector3 = s.vel
				var wish:= (target.center()-Vector3(s.pos)).normalized()
				if v.normalized().dot(wish)>0:
					s.vel = v.normalized().slerp(wish,minf(1.0,dt*float(s.turn)))*v.length()
		s["prev"] = s["pos"]
		s["pos"] = (s["pos"] as Vector3) + (s["vel"] as Vector3) * dt
		var pos: Vector3 = s["pos"]
		var prev: Vector3 = s["prev"]
		if s.kind=="pfuga" and fmod(s.t,0.055/b.deco)<dt:
			b.fx.vortex(pos,"fuga",0.76,s.t,s.vel)
		var dir:= (s["vel"] as Vector3).normalized()
		var done:= false
		if s.has("vis"):
			var vis: Dictionary = s["vis"]
			vis["t"] = 0.0
			var mi: MeshInstance3D = vis["mi"]
			mi.global_position = pos
			if s.has("basis"):
				mi.global_transform = Transform3D(s["basis"], pos)
				match s["kind"]:
					"pfuga":
						mi.global_transform = Transform3D((s["basis"] as Basis) * Basis(Vector3.FORWARD, float(s["t"]) * 15.0), pos)
						mi.scale = Vector3(1.22, 1.22, 1.72) if g.kit == "sukuna_true" else Vector3(1.12, 1.12, 1.58)
					"lance":
						mi.scale = Vector3(0.12, 0.12, 2.6)
					"pdis":
						mi.scale = Vector3.ONE * 1.2
					_:
						mi.scale = Vector3.ONE * 1.6
			elif s["kind"] == "gavel":
				mi.rotation = Vector3(float(s["t"]) * 14.0, 0, 0)
		match s["kind"]:
			"granite":
				b.fx.slash((prev+pos)*0.5,dir,Color("87baff"),prev.distance_to(pos)+0.5,0.94,0.12)
				b.fx.flash(pos,Color("dfedff"),0.62,0.09)
			"swarm":
				if fmod(s.t,0.055)<dt:
					_swarm_fx(pos,0.6)
			"blood":
				b.fx.slash((prev + pos) * 0.5, dir, Color(0.85, 0.05, 0.08, 0.9), prev.distance_to(pos) + 0.5, 0.12, 0.12)
			"kbolt":
				if fmod(float(s["t"]), 0.03) < dt:
					b.fx.bolt(prev, pos, ELEC, 0.1, 0.6)
			"pfuga":
				if fmod(float(s["t"]), 0.03) < dt:
					b.fx.flash(pos, Color(1, 0.45, 0.1, 0.6), 0.5, 0.2)
			"lance":
				var keep2: Array[Dictionary] = []
				for p2: Dictionary in b.projectiles:
					if int(p2.get("team", 1)) == 1 and (p2["pos"] as Vector3).distance_to(Geometry3D.get_closest_point_to_segment(p2["pos"], prev, pos)) < 1.6:
						(p2["vis"] as Dictionary)["life"] = 0.0
						b.fx.flash(p2["pos"], Color(1, 0.98, 0.85, 0.8), 0.6, 0.15)
						b.stats["dispelled"] = int(b.stats.get("dispelled", 0)) + 1
					else:
						keep2.append(p2)
				if keep2.size() != b.projectiles.size():
					b.projectiles = keep2
			"ydis", "pdis":
				var side:= Vector3(- dir.z, 0, dir.x)
				for bi in b.arena.buildings_along(prev, pos, float(s["r"])):
					b.arena.collapse(bi, side)
					b.stats["buildings"] = int(b.stats.get("buildings", 0)) + 1
				b.arena.wreck_props_along(prev, pos, float(s["r"]) + 1.0)
		var pierce: bool = s["kind"] in ["ydis", "pdis"]
		var wall:= false
		if not pierce:
			wall = not b.arena.buildings_along(prev, pos, 0.15).is_empty() or b.arena.building_at(pos, 0.2) >= 0
		for e: Fighter in b.enemies:
			if done or not e.alive or not e.is_vulnerable() or e in (s["hit"] as Array):
				continue
			if b._swept_hit(prev, pos, e, float(s["r"])):
				if wall and not b.arena.buildings_along(prev, Geometry3D.get_closest_point_to_segment(e.center(), prev, pos), 0.15).is_empty():
					continue
				(s["hit"] as Array).append(e)
				_shot_hit(s, e, dir)
				if not pierce:
					done = true
		if not done and not pierce:
			if pos.y < 0.05 or wall:
				if s["kind"] == "pfuga":
					_fuga_burst(pos)
				else:
					b.arena.damage_at(pos, 1.5, 400.0 if s.kind=="granite" else (160.0 if s["kind"] == "gavel" else 90.0))
					b.fx.burst(pos, Color(0.6, 0.55, 0.5, 0.5), 0.2, 1.0, 0.2)
				done = true
		if float(s["t"]) >= float(s["life"]):
			if not done and s["kind"] == "pfuga":
				_fuga_burst(s.get("target", pos))
			done = true
		if done:
			_kill_vis(s)
		else:
			keep.append(s)
	b.fx.channel="other"
	shots = keep
func _shot_hit(s: Dictionary, e: Fighter, dir: Vector3) -> void:
	var p:= e.center()
	match s["kind"]:
		"granite":
			if deal(e,s.dmg,"blue",dir*10.0,0.58,-1.0,p,"花岗岩爆射")>0:
				output = minf(100,output+35)
			b.fx.burst(p,Color("91c5ff"),0.45,3.1,0.32)
			Sfx.play("red_boom",1.0,1.14)
		"swarm":
			if deal(e,s.dmg,"blue",dir*2.0,0.19,-1.0,p,"蜚蠊群")>0 and e.alive:
				infest[e] = {"tick":0.6,"n":5}
			_swarm_fx(p,1.3)
		"blood":
			var landed:= deal(e, float(s["dmg"]), "blue" if g.kit=="choso" else "red", dir * 5.0, 0.4, -1.0, Vector3.INF, "穿血")
			if g.kit=="choso" and landed>0:
				blood_orbs = mini(3,blood_orbs+1)
			b.fx.burst(p, Color(0.8, 0.05, 0.08, 0.6), 0.2, 1.2, 0.2)
		"ydis":
			deal(e, float(s["dmg"]), "purple", dir * 6.0, 0.7, -1.0, Vector3.INF, ["解","咏唱 · 解","完全咏唱 · 解"][int(s.get("lv",0))],"解")
			b.fx.slash(p, dir.rotated(Vector3.UP, 1.4), Color(0.85, 0.75, 1.0, 1.0), 3.5, 0.2, 0.3)
		"kbolt":
			deal(e, float(s["dmg"]), "red", dir * 4.0, 0.3, -1.0, Vector3.INF, "雷击")
			add_charge(e, 40.0)
			b.fx.burst(p, Color(0.6, 0.85, 1.0, 0.6), 0.2, 1.4, 0.2)
		"gavel":
			if g.sword_t > 0.0:
				sword_kill(e)
			else:
				deal(e, float(s["dmg"]), "red", dir * 8.0 + Vector3(0, 3, 0), 0.6, -1.0, Vector3.INF, "掷槌")
			Sfx.play("gavel", 0.0, 1.2)
		"pdis":
			deal(e, float(s["dmg"]), "blue", dir * 4.0, 0.4, -1.0, Vector3.INF, ["解","咏唱 · 解","完全咏唱 · 解"][int(s.get("lv",0))],"解")
			b.fx.slash(p, dir.rotated(Vector3.UP, 1.4), Color(1, 0.9, 0.9, 1.0), 3.0, 0.15, 0.25)
		"pfuga":
			_fuga_burst(p)
		"lance":
			deal(e, float(s["dmg"]) * (2.0 if e == b.mahoraga else 1.0), "blue", dir * 4.0, 0.4, -1.0, Vector3.INF, "光枪")
			b.fx.burst(p, Color(1, 0.97, 0.8, 0.6), 0.2, 1.4, 0.2)
	b.fx.sparks(p, Color(1, 0.85, 0.8), 1.0)
func status() -> Array:
	if g.kit=="nanami":
		if g.burnout>0:return ["术式熔断 · %.1fs"%g.burnout,Color("ff9968")]
		var text:="7∶3 弱点 %.1fs"%ratio_left if ratio_left>0 else ("徒手" if g.debug_weapon=="empty" else "十划咒法")
		if overtime>0:text+=" · 加班 %.1fs"%overtime
		return [text,RATIO_COLOR]
	if g.kit in Kits.SCHOOL:return school_status()
	match g.kit:
		"choso":
			return ["百敛 %d/3   ·   赤鳞 %.1fs"%[blood_orbs,scale_left],Color("ff879b")]
		"uro":
			if g.burnout>0:
				return ["天空熔断 · %.1fs"%g.burnout,Color("ff9968")]
			return ["扭空 %.1fs"%sky_left if sky_left>0 else ("反击 %.1fs"%sky_bonus if sky_bonus>0 else ("熔断 · 点按跳跃" if g.burnout>0 else "操控天空 · 长按飞行")),Color("96eaff")]
		"ryu":
			return ["咒力输出 %d%%"%int(output),Color("bedfff")]
		"kurourushi":
			return ["虫群 %d   ·   %s"%[infest.size(),"分身待命" if offspring else "已再生"],Color("ffc07c")]
	if g.kit=="shoko":
		return ["再生 %.1f 秒"%g.recovery if g.recovery>0 else "反转术式 · 医师",Color("87efcc")]
	if g.kit=="inumaki":
		return ["失声 %.1f 秒 · 润喉"%g.silenced if g.silenced>0 else "喉咙负担 %d%%"%int(g.strain),Color("ffc09d") if g.strain>65 else Color("b5c9ff")]
	var sk: Sukuna = b.sukuna
	if g.burnout > 0.0:
		return ["术式熔断 %.1f" % g.burnout, Color(1, 0.45, 0.35)]
	match g.kit:
		"yuji":
			return ["灵魂伤 %d%%" % int(100.0 * sk.soul / sk.max_hp), Color(0.75, 0.65, 1.0)]
		"yuta":
			if g.rika_t > 0.0:
				return ["里香 %.0f 秒" % g.rika_t, RIKA_COL]
			return ["里香 · %s" % ("可显现" if g.cd.get("red", 0.0) <= 0.0 else "冷却 %.0f 秒" % g.cd["red"]), Color(0.9, 0.8, 0.9)]
		"kashimo":
			var s:= "宿傩电荷 %d%%" % int(charge_of(sk))
			if g.amber_t > 0.0:
				return ["琥珀 · 崩溃倒计时 %.1f" % g.amber_t, Color(0.6, 0.9, 1.0)]
			return [s, ELEC]
		"higuruma":
			if g.sword_t > 0.0:
				return ["处刑人之剑 %.1f 秒" % g.sword_t, GOLD]
			if confiscated > 0.0:
				return ["没收：宿傩无术式 %.0f 秒" % confiscated, GOLD]
			return ["领域槽 ×2.2", Color(0.95, 0.9, 0.75)]
		"maki":
			if g.hidden_t > 0.0:
				return ["奇袭中 %.1f" % g.hidden_t, Color(0.6, 1.0, 0.75)]
			if g.action == "guard":
				return ["龙骨 储存 %d" % int(g.guard_store), Color(0.95, 0.95, 0.8)]
			return ["零咒力 · 灵魂伤 %d%%" % int(100.0 * sk.soul / sk.max_hp), Color(0.7, 0.95, 0.8)]
		"todo":
			return ["假拍成功率 %d%%" % int(100.0 * maxf(0.25, 0.95 - 0.2 * float(g.feints))), Color(1, 0.85, 0.6)]
		"sukuna_yuji", "sukuna_megumi", "sukuna_true":
			if b.domain == "pshrine" and not ps.is_empty():
				if bool(ps.get("sealed", false)):
					return ["御厨子 · 结界密闭粉尘 · 竈「开」！", Color(1.0, 0.72, 0.28)]
				var dk:= roundi(float(ps.get("dust", 0.0)))
				var dtxt:= "粉尘满贯 · 可引爆「开」" if dk >= 95 and g.has_slot("purple") else "粉尘 %d%%" % dk
				return ["御厨子 · 咒力 %d · %d米 · %s" % [ceili(g.ce), int(ps["R"]), dtxt], Color(1.0, 0.68, 0.30) if dk >= 75 else Color(1, 0.45, 0.45)]
			var mh:= ally_of("maho")
			if mh != null:
				return ["魔虚罗 %.0f 秒" % mh.life, Color(1, 0.9, 0.6)]
			return [{"sukuna_yuji": "十五根手指", "sukuna_megumi": "二十根手指", "sukuna_true": "原身 · 四臂四眼"} [g.kit], Color(1, 0.6, 0.6)]
		"megumi":
			var parts:= []
			for a: Rika in allies:
				if not a.leaving:
					parts.append("%s %.0f" % [a.display_name, a.life])
			if parts.is_empty():
				return ["式神：无", Color(0.75, 0.75, 0.95)]
			var warn:= " · 未调伏！" if ally_of("maho") != null else ""
			return ["式神：" + "  ".join(parts) + warn, Color(0.8, 0.8, 1.0)]
		"angel":
			if g.dispel_t > 0.0:
				return ["消除之光 %.1f" % g.dispel_t, Color(1, 0.97, 0.85)]
			if confiscated > 0.0:
				return ["宿傩术式被封 %.0f 秒" % confiscated, Color(1, 0.92, 0.6)]
			return ["消除术式的光", Color(1, 0.95, 0.8)]
		"toji":
			if g.berserk_t > 0.0:
				return ["游云全力 %.1f" % g.berserk_t, Color(1, 0.8, 0.45)]
			if rct_block > 0.0:
				return ["天逆鉾：宿傩反转无效 %.1f" % rct_block, Color(0.85, 0.8, 1.0)]
			return ["零咒力 · 天与咒缚", Color(0.85, 0.85, 0.85)]
	return ["", Color.WHITE]
func aim_error(dir: Vector3, _s: Node) -> Vector3:
	if g.kit not in ["maki", "toji"]:
		return dir
	var mv:= g.move_world.length() + (1.0 if g.dash_t > 0.0 else 0.0)
	if mv < 0.2:
		return dir
	var err: float = b.hit_rng.randf_range(0.05, 0.11) * (1.0 if b.hit_rng.randf() < 0.5 else -1.0) * minf(mv, 1.5) * (1.5 if g.kit == "toji" else 1.0)
	return dir.rotated(Vector3.UP, err).normalized()
func _power() -> float:
	return float(g.K.get("shrine", 1.0))
func player_dismantle(_g: Gojo) -> void:
	var lv: int = b._use_chant("slash")
	var dir: Vector3 = b._aim(g)
	var n:= 2 if g.kit == "sukuna_true" else 1
	for i in n:
		var d:= dir if n == 1 else dir.rotated(Vector3.UP, 0.05 * (1.0 if i == 0 else -1.0))
		var from:= g.eye() + d * 1.0 - Vector3(0, 0.2 + 0.15 * i, 0)
		var bas:= Basis.looking_at(d, Vector3.UP, true) * Basis(Vector3.FORWARD, randf_range(-0.8, 0.8))
		var vis: Dictionary = b.fx.spawn(b.fx.mesh_crescent, Transform3D(bas, from), Color(1, 0.92, 0.92, 0.95), 2.0, "keep", Vector3(1.2, 1, 1.2), Vector3.ONE * 1.2)
		_shot("pdis", from, d * 110.0, 0.7+lv*0.16, (50.0 + 30.0 * _power())*Battle.chant_pow(lv), 1.4, {"lv":lv,"vis": vis, "basis": bas})
	Sfx.play("slash", 0.0, 1.05)
	b.stats["p_dis"] = int(b.stats.get("p_dis", 0)) + 1
	if b.domain == "pshrine" and not ps.is_empty():
		ps["dust"] = minf(100.0, float(ps.get("dust", 0.0)) + 12.0 * float(n))
func player_cleave(_g: Gojo) -> void:
	var f:= g.forward()
	var n: int = b.arena.slice_line(g.position, f, 7.5, 2.2)
	b.stats["buildings"] = int(b.stats.get("buildings", 0)) + n
	b.arena.wreck_props_along(g.position, g.position + f * 7.5, 2.5)
	if b.domain == "pshrine" and not ps.is_empty():
		ps["dust"] = minf(100.0, float(ps.get("dust", 0.0)) + 16.0)
	b.fx.slash(g.center() + f * 2.0, f.rotated(Vector3.UP, 1.2), Color(1, 0.85, 0.85, 0.9), 5.0, 0.12, 0.18)
	Sfx.play("cleave", 2.0)
	var hits:= 2 if g.kit == "sukuna_true" else 1
	for e: Fighter in b.enemies:
		if not _in_reach(e, 3.8):
			continue
		for i in hits:
			e.invuln = 0.0 if i > 0 else e.invuln
			deal(e, 50.0 + e.max_hp * 0.02 * _power(), "red", f * 6.0, 0.5, -1.0, Vector3.INF, "捌")
		b.fx.slash(e.center(), f.rotated(Vector3.UP, 1.4), Color(1, 0.3, 0.3, 0.95), 3.0, 0.12, 0.2)
func fuga_charge_fx(_g: Gojo, t: float) -> void:
	var prev_group:String=b.fx.channel
	b.fx.channel="fuga"
	fuga_charge_fx_run(_g,t)
	b.fx.channel=prev_group

func fuga_charge_fx_run(_g: Gojo, t: float) -> void:
	var in_dom: bool = b.domain == "pshrine" and not ps.is_empty()
	var big: bool = g.kit == "sukuna_true" or in_dom
	var prog:= clampf(t / 0.7, 0.0, 1.0)
	if fmod(t, 0.028) < 0.020 and g.rig != null and g.rig.hand_l != null and g.rig.hand_r != null:
		b.fx.fuga_bow(g.rig.hand_l.global_position, g.rig.hand_r.global_position, g.aim_dir(), prog, t, big)
	if g.at(0.0, "fuga_say"):
		if in_dom:
			ps["sealed"] = true
			b.hud.announce("结界密闭粉尘 · 竈「开」", Color(1.0, 0.68, 0.26), 50, 1.15)
			b.hud.subtitle("宿傩：竈 ·「开」—— 引爆御厨子粉尘！", 1.25, Color(1.0, 0.76, 0.36))
		else:
			b.hud.subtitle("宿傩：灶·「开」", 1.05, Color(1, 0.62, 0.28))
		Sfx.play("fuga_charge", 0.0)
func player_fuga(_g: Gojo) -> void:
	var prev_group:String=b.fx.channel
	b.fx.channel="fuga"
	player_fuga_run(_g)
	b.fx.channel=prev_group

func player_fuga_run(_g: Gojo) -> void:
	var in_dom: bool = b.domain == "pshrine" and not ps.is_empty()
	var big:= g.kit == "sukuna_true"
	var target: Vector3 = b._aim_point(g, 70.0, 0.4)
	if g.aim_target != null and g.aim_target.alive and g.dist_to(g.aim_target) < 70.0:
		target = g.aim_target.center()
	var from:= g.eye() + g.aim_dir() * 1.2 - Vector3(0, 0.2, 0)
	var dir:= (target - from).normalized()
	var bas:= Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.96 else Vector3.RIGHT)
	var sc:= Vector3(1.36, 1.36, 1.94) if in_dom else (Vector3(1.22, 1.22, 1.72) if big else Vector3(1.12, 1.12, 1.58))
	var vis: Dictionary = b.fx.spawn(b.fx.mesh_arrow, Transform3D(bas, from), Color(1.0, 0.72, 0.20, 1.0), 3.0, "keep", sc, Vector3.ONE)
	b.fx.ring(from, Color(1.0, 0.84, 0.38, 0.92), 0.32, 4.0 if in_dom else 3.0, 0.22, dir)
	b.fx.impact_star(from + dir * 0.4, Color(1.0, 0.95, 0.74, 0.95), 1.75 if in_dom else 1.35, 0.16)
	var spd:= 58.0 if in_dom else 40.0
	_shot("pfuga", from, dir * spd, 0.6, 0.0, from.distance_to(target) / spd + 0.05, {"vis": vis, "basis": bas, "target": target, "dom_fuga": in_dom})
	Sfx.play("whoosh", 3.0 if in_dom else 2.0, 0.7)
	b.stats["p_fuga"] = int(b.stats.get("p_fuga", 0)) + 1
func _fuga_base_dmg() -> float:
	# Calibrated so non-adapted enemy Mahoraga (P["mhp"]: 1800/2200/3000) is exact 1-shot for both sukuna_yuji (out=1.0) and sukuna_true (out=0.8)
	var mhp: float = float(b.P["mhp"])
	var out_base: float = float(g.K.get("out", 1.0))
	return mhp / (out_base * Battle.DMG_OUT) + 0.01
func _fuga_burst(pos: Vector3) -> void:
	var prev_group:String=b.fx.channel
	b.fx.channel="fuga"
	_fuga_burst_run(pos)
	b.fx.channel=prev_group

func _fuga_burst_run(pos: Vector3) -> void:
	var big:= g.kit == "sukuna_true"
	var r:= 38.0 if big else 32.0
	var base_fuga: float = _fuga_base_dmg()
	pos.y = maxf(0.3, pos.y)
	if b.domain == "pshrine" and not ps.is_empty():
		var sc_pos: Vector3 = ps["c"]
		var sr: float = maxf(r, float(ps.get("R", 50.0)))
		var dust_k: float = clampf(float(ps.get("dust", 40.0)) / 100.0, 0.25, 1.0)
		ps["dust"] = 0.0
		ps["sealed"] = false
		b.stats["p_domain_fuga"] = int(b.stats.get("p_domain_fuga", 0)) + 1
		var c_floor:= Vector3(sc_pos.x, 0.3, sc_pos.z)
		b.arena.damage_at(c_floor, sr, 950.0)
		b.fx.thermobaric_furnace(c_floor, pos, sr, dust_k)
		b.hud.announce("伏魔御厨子 · 竈「开」", Color(1.0, 0.70, 0.28), 64, 1.5)
		if not b.fx.muted.get("fuga",false):b.hud.screen_flash(Color(1.0, 0.92, 0.72, 0.56), 0.34)
		Sfx.play("fuga_boom", 5.0, 0.88)
		b.shake = maxf(b.shake, 1.35)
		Settings.buzz(75)
		var base_dmg: float = base_fuga * (1.18 + 0.37 * dust_k)
		for e: Fighter in b.enemies:
			if not e.alive or not e.is_vulnerable():
				continue
			var d_sh:= Vector2(e.position.x - sc_pos.x, e.position.z - sc_pos.z).length()
			var d_imp:= e.center().distance_to(pos)
			if (d_sh <= sr + e.radius or d_imp < r + e.radius) and e.position.y < 28.0:
				var p_from: Vector3 = c_floor if d_sh >= 1.0 else pos
				var k_dir:= Vector3(e.position.x - p_from.x, 0.0, e.position.z - p_from.z)
				k_dir = k_dir.normalized() if k_dir.length_squared() > 0.01 else g.forward()
				deal(e, base_dmg, "purple", k_dir * 18.0 + Vector3(0, 7.5, 0), 1.1, -1.0, Vector3.INF, "竈「开」", "开")
		var fire_r: float = sr * 0.92
		var glow_t: Dictionary = b.fx.spawn(b.fx.mesh_disc, Transform3D(Basis(), Vector3(sc_pos.x, 0.05, sc_pos.z)), Color(1, 0.38, 0.06, 0.34), 4.4, "keep", Vector3(fire_r, 1, fire_r), Vector3.ONE)
		fires.append({"pos": Vector3(sc_pos.x, 0.0, sc_pos.z), "r": fire_r, "t": 0.0, "life": 4.2, "tick": 0.3, "vis": glow_t})
		return
	b.arena.damage_at(pos, r, 700.0)
	b.fx.furnace(pos,r)
	b.fx.burst(pos, Color(1, 0.5, 0.1, 0.55), 1.0, r*0.6, 0.6)
	b.fx.burst(pos, Color(1, 0.85, 0.4, 0.8), 0.5, r * 0.5, 0.35)
	b.fx.ring(Vector3(pos.x, 0.3, pos.z), Color(1, 0.6, 0.2, 0.9), 1.0, r, 0.5)
	b.fx.sparks(pos, Color(1, 0.6, 0.2), 2.0)
	Sfx.play("fuga_boom", 3.0)
	b.shake = maxf(b.shake, 0.8)
	for e: Fighter in b.enemies:
		if e.alive and e.is_vulnerable() and e.center().distance_to(pos) < r + e.radius:
			deal(e, base_fuga, "purple", (e.position - pos).normalized() * 12.0 + Vector3(0, 5, 0), 0.8, -1.0, Vector3.INF, "开")
	var glow: Dictionary = b.fx.spawn(b.fx.mesh_disc, Transform3D(Basis(), Vector3(pos.x, 0.05, pos.z)), Color(1, 0.35, 0.05, 0.3), 3.2, "keep", Vector3(r * 0.8, 1, r * 0.8), Vector3.ONE)
	fires.append({"pos": Vector3(pos.x, 0.0, pos.z), "r": r * 0.8, "t": 0.0, "life": 3.0, "tick": 0.3, "vis": glow})
func _dot(e: Fighter, dmg: float, cat: String, tag:= "", phenomenon:= "") -> void:
	var sk:= e as Sukuna
	var lh: int = sk._light_hits if sk != null else 0
	e.invuln = 0.0
	deal(e, dmg, cat, Vector3.ZERO, 0.0, -1.0, Vector3.INF, tag, phenomenon)
	if sk != null:
		sk._light_hits = lh
func _tick_fires(dt: float) -> void:
	var prev_group:String=b.fx.channel
	b.fx.channel="fuga"
	_tick_fires_run(dt)
	b.fx.channel=prev_group

func _tick_fires_run(dt: float) -> void:
	var keep: Array[Dictionary] = []
	for f in fires:
		f["t"] = float(f["t"]) + dt
		f["tick"] = float(f["tick"]) - dt
		(f["vis"] as Dictionary)["t"] = 0.0
		if float(f["tick"]) <= 0.0:
			f["tick"] = 0.3
			for e: Fighter in b.enemies:
				var p: Vector3 = f["pos"]
				if e.alive and Vector2(e.position.x - p.x, e.position.z - p.z).length() < float(f["r"]) + e.radius and e.position.y < 3.0:
					_dot(e, 32.0, "purple", "开 · 火海", "开")
			b.fx.flash(f["pos"] + Vector3(randf_range(-2, 2), 0.6, randf_range(-2, 2)), Color(1, 0.45, 0.08, 0.6), 0.9, 0.3)
		if float(f["t"]) >= float(f["life"]):
			(f["vis"] as Dictionary)["life"] = 0.0
		else:
			keep.append(f)
	fires = keep
func world_chant(_g: Gojo) -> void:
	if g.kit == "sukuna_true":
		b.hud.subtitle("（另一张嘴）龙鳞、反发、成双之流星——", 0.8, Color(1, 0.6, 0.6))
	else:
		b.hud.subtitle("宿傩：龙鳞、反发、成双之流星——", 1.0, Color(1, 0.6, 0.6))
	Sfx.play("chant", 0.0, 0.9)
func player_world(_g: Gojo) -> void:
	var dir:= Vector3(sin(g.look_yaw), 0, cos(g.look_yaw))
	var origin:= Vector3(g.position.x, 0.0, g.position.z)
	var w: float = Battle.WORLD_HALF
	b.stats["buildings"] = int(b.stats.get("buildings", 0)) + int(b.arena.slice_line(origin, dir, 95.0, w))
	b.arena.pulverize_along(origin, origin + dir * 95.0, w)
	var mid:= origin + Vector3(0, 1.2, 0) + dir * 48.0
	b.fx.slash(mid, dir, Color(1, 1, 1, 1), 95.0, 1.6, 0.45)
	b.fx.slash(mid + Vector3(0, 0.05, 0), dir, Color(1, 0.2, 0.2, 0.9), 95.0, 3.0, 0.6)
	b.hud.announce("世界斩", Color(1, 0.95, 0.95), 70, 1.2)
	b.hud.screen_flash(Color(1, 1, 1, 0.45), 0.2)
	Sfx.play("world_slash", 4.0)
	b.shake = 1.2
	for e: Fighter in b.enemies:
		if not e.alive:
			continue
		var rel:= Vector3(e.position.x - origin.x, 0, e.position.z - origin.z)
		var along:= rel.dot(dir)
		if along > -1.0 and along < 96.0 and (rel - dir * along).length() < w + e.radius and e.position.y < 60.0:
			e.invuln = 0.0
			deal(e, e.max_hp * (0.3 if e == b.mahoraga else (0.12 if g.kit == "sukuna_true" else 0.15)), "purple", Vector3(- dir.z, 0, dir.x) * 6.0, 1.0, -1.0, Vector3.INF, "世界斩")
	b.stats["p_world"] = int(b.stats.get("p_world", 0)) + 1
func maho_chant(_g: Gojo) -> void:
	b.hud.subtitle(("伏黑" if g.kit == "megumi" else "宿傩") + "：布瑠部由良由良——", 1.4, Color(1, 0.85, 0.6))
	Sfx.play("chant")
var dogs_called:= 0
func next_dog() -> String:
	dogs_called += 1
	return "dog" if dogs_called % 2 == 1 else "dogb"
func summon_ally(_g: Gojo, kind: String) -> void:
	var a:= Rika.new()
	a.setup(b, g, kind)
	_add_ally(a)
	var back:= - Vector3(sin(g.look_yaw), 0, cos(g.look_yaw))
	a.position = g.position + back * 1.5 + Vector3(0, float(a.S["hover"]), 0)
	a.yaw = g.look_yaw
	match kind:
		"dog", "dogb":
			a.life = 15.0
			b.hud.announce("玉犬·白" if kind == "dog" else "玉犬·黑", Color(0.9, 0.9, 1.0), 48, 0.9)
			Sfx.play("summon", -2.0, 1.6)
		"nue":
			a.life = 3.0
			b.hud.toast("鵺")
			Sfx.play("whoosh", 2.0, 1.4)
		"maho":
			a.position = b.arena.push_out(g.position + g.forward().rotated(Vector3.UP,0.72)*3.6, a.radius)
			a.position.y = 0.0
			a.mode = "hunt"
			a.life = 20.0
			a.untamed = g.kit == "megumi"
			b.hud.announce("八握剑异戒神将 · 魔虚罗" + ("（未调伏）" if a.untamed else ""), Color(1, 0.9, 0.6), 48, 1.8)
			Sfx.play("summon", 3.0)
			b.shake = maxf(b.shake, 0.7)
	b.fx.spawn(b.fx.mesh_disc, Transform3D(Basis(), Vector3(a.position.x, 0.04, a.position.z)), Color(0.02, 0.0, 0.04, 0.9), 1.2, "flash", Vector3(2.5, 1, 2.5), Vector3(2.5, 1, 2.5), false, true)
	b.stats["summons"] = int(b.stats.get("summons", 0)) + 1
func max_elephant(_g: Gojo) -> void:
	var p: Vector3 = b._aim_point(g, 30.0, 0.5)
	if g.aim_target != null and g.aim_target.alive and g.dist_to(g.aim_target) < 30.0:
		p = g.aim_target.position
	p.y = 0.0
	b.fx.spawn(b.fx.mesh_sphere, Transform3D(Basis(), p + Vector3(0, 9.0, 0)), Color(0.55, 0.55, 0.6, 0.95), 0.4, "flash", Vector3(2.6, 2.2, 3.2), Vector3(2.6, 2.2, 3.2), false, true)
	_delayed.append({"t": 0.3, "kind": "elephant", "e": null, "p": p})
	Sfx.play("whoosh", 2.0, 0.5)
func _elephant_land(p: Vector3) -> void:
	b.fx.burst(p + Vector3(0, 1.0, 0), Color(0.5, 0.75, 1.0, 0.7), 1.0, 6.5, 0.5)
	b.fx.ring(p + Vector3(0, 0.2, 0), Color(0.6, 0.85, 1.0, 0.9), 1.0, 8.0, 0.5)
	for i in 4:
		b.fx.dust(p + Vector3(randf_range(-4, 4), 0.3, randf_range(-4, 4)), Color(0.6, 0.75, 0.9, 0.6))
	Sfx.play("slam", 2.0, 1.2)
	b.shake = maxf(b.shake, 0.7)
	for e: Fighter in b.enemies:
		if e.alive and e.is_vulnerable() and Vector2(e.position.x - p.x, e.position.z - p.z).length() < 6.0 + e.radius and e.position.y < 5.0:
			deal(e, 150.0, "purple", (e.position - p).normalized() * 6.0, 0.9, -1.0, Vector3.INF, "满象")
			if e == b.sukuna and b.sukuna.recover_t <= 0.0 and b.sukuna.action != "summon":
				b.sukuna._cancel()
				e.stunned = maxf(e.stunned, 0.8)
func light_lance(_g: Gojo) -> void:
	var from:= g.eye() + g.aim_dir() * 1.0 - Vector3(0, 0.15, 0)
	var dir: Vector3 = b._aim(g)
	var vis: Dictionary = b.fx.spawn(b.fx.mesh_box, Transform3D(Basis.looking_at(dir, Vector3.UP), from), Color(1, 0.97, 0.8, 1.0), 1.2, "keep", Vector3(0.12, 0.12, 2.6), Vector3.ONE)
	_shot("lance", from, dir * 120.0, 0.5, 100.0, 0.9, {"vis": vis, "basis": Basis.looking_at(dir, Vector3.UP)})
	Sfx.play("perfect", -2.0, 1.6)
func _dispel_sweep(r: float) -> void:
	var keep: Array[Dictionary] = []
	var n:= 0
	for p: Dictionary in b.projectiles:
		if int(p.get("team", 1)) == 1 and (p["pos"] as Vector3).distance_to(g.center()) < r:
			(p["vis"] as Dictionary)["life"] = 0.0
			b.fx.flash(p["pos"], Color(1, 0.98, 0.85, 0.8), 0.6, 0.15)
			n += 1
		else:
			keep.append(p)
	b.projectiles = keep
	var zk: Array[Dictionary] = []
	for z: Dictionary in b.zones:
		if z["kind"] == "fire" and (z["pos"] as Vector3).distance_to(g.position) < r:
			(z["core"] as Dictionary)["life"] = 0.0
			n += 1
		else:
			zk.append(z)
	b.zones = zk
	if n > 0:
		b.stats["dispelled"] = int(b.stats.get("dispelled", 0)) + n
func dispel(_g: Gojo) -> void:
	g.dispel_t = 1.5
	b.fx.burst(g.center(), Color(1, 0.98, 0.9, 0.35), 1.0, 9.0, 0.6)
	b.fx.ring(g.position + Vector3(0, 0.3, 0), Color(1, 0.97, 0.85, 0.9), 1.0, 9.0, 0.5)
	Sfx.play("perfect", 2.0, 0.9)
	_dispel_sweep(9.0)
	var sk: Sukuna = b.sukuna
	if sk.alive and sk.dist_to(g) < 9.0 and sk.action in ["dismantle", "cleave", "fuga", "grid", "world", "domain", "rct", "repair"]:
		sk._cancel()
		b.hud.announce("消除", Color(1, 0.97, 0.85), 44, 0.8)
func ladder_charge_fx(_g: Gojo, t: float) -> void:
	if fmod(t, 0.06) < 0.02:
		var p:= g.eye() + Vector3(0, 0.6, 0) + g.aim_dir() * 1.4
		b.fx.flash(p, Color(1, 0.95, 0.75, 0.6), 0.1 + t * 0.3, 0.1)
func jacobs_ladder(_g: Gojo) -> void:
	var sk: Sukuna = b.sukuna
	var tgt: Fighter = sk if sk.alive and g.dist_to(sk) < 80.0 else _target(80.0)
	b.hud.announce("雅各布的天梯", Color(1, 0.92, 0.6), 66, 1.6)
	b.hud.screen_flash(Color(1, 0.97, 0.85, 0.5), 0.35)
	Sfx.play("beam", 4.0, 1.3)
	b.shake = maxf(b.shake, 0.9)
	b.stats["ladder"] = int(b.stats.get("ladder", 0)) + 1
	if tgt == null:
		return
	var p:= tgt.position
	b.fx.spawn(b.fx.mesh_box, Transform3D(Basis(), p + Vector3(0, 30, 0)), Color(1, 0.97, 0.8, 0.75), 0.9, "flash", Vector3(5.0, 60, 5.0), Vector3(6.0, 60, 6.0), false, true)
	b.fx.ring(p + Vector3(0, 0.2, 0), Color(1, 0.95, 0.7, 0.9), 1.0, 10.0, 0.6)
	b.fx.ring(p + Vector3(0, 3.4, 0), Color(1.0, 0.96, 0.72, 0.95), 0.8, 6.8, 0.52)
	b.fx.impact_star(p + Vector3(0, 1.8, 0), Color(1.0, 0.97, 0.78, 1.0), 2.8, 0.36)
	b.fx.sparks(p + Vector3(0, 1.2, 0), Color(1.0, 0.94, 0.65), 1.6)
	for e: Fighter in b.enemies:
		if e.alive and Vector2(e.position.x - p.x, e.position.z - p.z).length() < 5.0 + e.radius:
			e.invuln = 0.0
			deal(e, 460.0 * (3.0 if e == b.mahoraga else 1.0), "purple", Vector3.ZERO, 1.0, -1.0, Vector3.INF, "雅各布的天梯")
	if b.domain in ["shrine", "clash"]:
		b.hud.subtitle("伏魔御厨子被消除了", 1.6, Color(1, 0.95, 0.75))
		b._end_domain()
	if sk.alive and tgt == sk:
		confiscated = maxf(confiscated, 4.0)
		_said["conf"] = true
		b.hud.toast("宿傩的术式被封住 4 秒")
func inverted_spear(_g: Gojo) -> void:
	g._dash_dir = g.forward()
	g._dash_v = 3.0 / 0.12
	g.dash_t = 0.12
	g.invuln = maxf(g.invuln, 0.15)
	var e:= _target(4.5)
	Sfx.play("katana", 2.0, 0.8)
	if e == null or not _in_reach(e, 4.2):
		return
	deal(e, 90.0, "blue", g.forward() * 5.0, 0.5, -1.0, Vector3.INF, "天逆鉾")
	b.fx.slash(e.center(), g.forward(), Color(0.85, 0.8, 1.0, 1.0), 3.0, 0.08, 0.25)
	b.fx.ring(e.center(), Color(0.75, 0.7, 1.0, 0.9), 0.3, 2.4, 0.3, b.cam.global_position - e.center())
	if e == b.sukuna:
		var sk: Sukuna = b.sukuna
		if sk.action not in ["summon"] and sk.recover_t <= 0.0:
			sk._cancel()
		rct_block = maxf(rct_block, 4.0)
		confiscated = maxf(confiscated, 1.5)
		if b.domain in ["shrine", "clash"]:
			b.hud.subtitle("天逆鉾：伏魔御厨子被强制解除", 1.8, Color(0.85, 0.8, 1.0))
			b._end_domain()
		b.hud.announce("天逆鉾", Color(0.85, 0.8, 1.0), 46, 0.8)
	b.stats["spear"] = int(b.stats.get("spear", 0)) + 1
func chain(_g: Gojo) -> void:
	var e:= _target(24.0)
	var from:= g.eye() - Vector3(0, 0.3, 0)
	var to:= from + g.aim_dir() * 22.0
	if e != null and g.dist_to(e) < 24.0:
		to = e.center()
	var steps:= int(from.distance_to(to) / 0.8)
	for i in steps:
		var a:= from.lerp(to, float(i) / float(maxi(steps, 1)))
		b.fx.flash(a, Color(0.75, 0.75, 0.8, 0.8), 0.12, 0.25)
	Sfx.play("whoosh", 2.0, 1.2)
	if e == null or not e.is_vulnerable():
		return
	if deal(e, 60.0, "red", Vector3.ZERO, 0.4, -1.0, Vector3.INF, "万里锁") <= 0.0:
		return
	var p: Vector3 = b.arena.push_out(g.position + g.forward() * (2.4 + e.radius), e.radius)
	e.position = Vector3(p.x, e.position.y, p.z)
	e.vel = Vector3.ZERO
	if e == b.sukuna and b.sukuna.action in ["dismantle", "fuga", "grid"]:
		b.sukuna._cancel()
	Sfx.play("heavy", 0.0, 0.8)
	b.stats["chain"] = int(b.stats.get("chain", 0)) + 1
func berserk(_g: Gojo) -> void:
	g.berserk_t = 8.0
	b.hud.announce("游云 · 全力", Color(1, 0.8, 0.45), 54, 1.0)
	b.fx.burst(g.center(), Color(1, 0.8, 0.5, 0.4), 0.5, 2.5, 0.3)
	Sfx.play("heavy", 2.0, 0.6)
	b.stats["berserk"] = int(b.stats.get("berserk", 0)) + 1
func _pshrine_open() -> void:
	var c:= Vector3(g.position.x, 0.0, g.position.z)
	var face: Vector3 = g.flat_dir_to(b.sukuna.position) if b.sukuna.alive else g.forward()
	var pr:= 30.0 + 20.0 * _power()
	ps = {"c": c, "R": pr, "power": _power(), "t": 0.0, "tick": 0.0, "dust": 0.0, "sealed": false, "step": 0}
	b.domain = "pshrine"
	b.domain_t = 0.0
	b.arena.set_mode("shrine", c - face * 4.0, face)
	clear_pshrine_ring()
	_ps_ring = b.fx.spawn(b.fx.mesh_ring, Transform3D(Basis(), c + Vector3(0, 0.3, 0)), Battle.SHRINE_RING_COL, 99.0, "keep", Vector3(pr, 1.0, pr), Vector3(pr, 1.0, pr))
	b.hud.announce("领域展开「伏魔御厨子」", Color(1, 0.3, 0.3), 66, 1.6)
	b.hud.screen_flash(Color(0.6, 0.0, 0.0, 0.5), 0.3)
	Sfx.play("domain", 4.0, 0.85)
	b.shake = 0.8
	b.stats["pdomain"] = int(b.stats.get("pdomain", 0)) + 1
func _pshrine_tick(dt: float) -> void:
	ps["t"] = float(ps["t"]) + dt
	b.domain_t = ps["t"]
	var c: Vector3 = ps["c"]
	var pr: float = float(ps["R"])
	var drawing_fuga: bool = g.action == "sfuga"
	ps["sealed"] = drawing_fuga
	if not _ps_ring.is_empty() and _ps_ring.get("active", false) and _ps_ring.get("anim", "") == "keep":
		_ps_ring["t"] = 0.0
		var rm: MeshInstance3D = _ps_ring["mi"]
		rm.global_position = c + Vector3(0, 0.3, 0)
		rm.scale = Vector3(pr, 1.0, pr)
		(_ps_ring["mat"] as StandardMaterial3D).albedo_color = Color(1.0, 0.64, 0.20, 0.88) if drawing_fuga else Battle.SHRINE_RING_COL
	if drawing_fuga:
		if fmod(float(ps["t"]), 0.11) < dt:
			b.fx.shrine_dust(c, pr, maxf(0.35, float(ps.get("dust", 0.0)) / 100.0), float(ps["t"]), true)
	else:
		ps["tick"] = float(ps["tick"]) - dt
		if float(ps["tick"]) <= 0.0:
			ps["tick"] = 0.22
			var step_i: int = int(ps.get("step", 0)) + 1
			ps["step"] = step_i
			var crushed:= 0
			if step_i % 3 == 0:
				var ang:= randf_range(0.0, TAU)
				var rr:= randf_range(3.0, pr * 0.78)
				crushed = b.arena.damage_at(c + Vector3(cos(ang) * rr, 0.4, sin(ang) * rr), 9.0, 460.0)
			var hit_any:= false
			for e: Fighter in b.enemies:
				if e.alive and Vector2(e.position.x - c.x, e.position.z - c.z).length() <= pr:
					hit_any = true
					_dot(e, 9.0 * float(ps["power"]), "domain", "伏魔御厨子")
					var ec:= e.center()
					for i in 2:
						b.fx.slash(ec + Vector3(randf_range(-1, 1), randf_range(-0.6, 1.0), randf_range(-1, 1)), Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)), Color(1, 0.85, 0.85, 0.95), 3.0, 0.12, 0.16)
			ps["dust"] = clampf(float(ps.get("dust", 0.0)) + 9.0 * float(ps["power"]) + 6.0 * float(mini(crushed, 2)) + (3.5 if hit_any else 0.0), 0.0, 100.0)
			b.fx.shrine_dust(c, pr, float(ps["dust"]) / 100.0, float(ps["t"]), false)
			Sfx.play("shrine", -4.0, 1.0, 0.1)
	g.spend(6.5*dt)
	if g.ce<=0:
		domain_end()
func open_clash(ai_power: float, player_was_first: bool) -> void:
	var mine:= _power()
	b.hud.announce("领域对决 · 开放式对开放式", Color(1, 0.8, 0.8), 54, 1.4)
	Sfx.play("domain", 4.0, 1.0)
	b.shake = 0.8
	b.stats["clash"] = int(b.stats.get("clash", 0)) + 1
	if mine > ai_power + 0.01:
		b.hud.subtitle("你的伏魔御厨子压过了他的", 2.0, Color(1, 0.75, 0.75))
		if player_was_first:
			b.sukuna.start_burnout(8.0)
		else:
			b._end_domain()
			_pshrine_open()
	elif mine < ai_power - 0.01:
		b.hud.subtitle("十五根手指的伏魔御厨子，压不过他的", 2.0, Color(1, 0.6, 0.6))
		if player_was_first:
			clear_pshrine_ring()
			ps = {}
			b.domain = ""
			b.arena.set_mode("normal")
			b._start_shrine(b.sukuna, ai_power)
		g.start_burnout()
		b.stats["clash_lost"] = int(b.stats.get("clash_lost", 0)) + 1
	else:
		b.hud.subtitle("同样的领域相互抵消，两边一起崩溃", 2.0, Color(1, 0.75, 0.75))
		if player_was_first:
			clear_pshrine_ring()
			ps = {}
			b.domain = ""
			b.arena.set_mode("normal")
			b.sukuna.start_burnout(8.0)
		else:
			b._end_domain()
		g.start_burnout()

func assist_cast(slot: String) -> void:
	var medic:= g.kit=="shoko"
	var full:= slot=="purple"
	var tint:= Color("69f3cc") if medic else Color("b5a2ff")
	if slot=="sdomain":
		g.strain = 0
		g.silenced = 0
		g.ce = minf(g.max_ce, g.ce+24)
		b.hud.toast("润喉 · 负担清除，咒力 +24")
		Sfx.play("heal")
		return
	var title:= str(Kits.BTN[g.kit][slot][0])
	if medic:
		if slot=="red":
			g.recovery = 5.0
			b.fx.ring(g.center(),tint,0.25,2.4,0.6)
			b.hud.toast("再生 · 持续治疗，减伤 30%")
			Sfx.play("heal")
			return
		if full:
			g.hp = minf(g.max_hp,g.hp+g.max_hp*0.4)
			g.arm_hp = {"l":Gojo.ARM_MAX,"r":Gojo.ARM_MAX}
			b.on_player_healed()
		title = "反转术式 · 全开" if full else "正能量输出"
	else:
		g.strain += float({"blue":28,"red":22,"purple":54}[slot])
		if g.strain>=100:
			g.silenced = 4.0
			g.strain = 92
			g.hp = maxf(1,g.hp-g.max_hp*0.045)
			b.hud.toast("咒言反噬 · 按润喉解除失声")
		title = "咒言「"+title+"」"
	var reach:= (17.0 if full else 13.0) if medic else 38.0
	b.hud.announce(title,tint,48,0.9)
	Sfx.play("heal" if medic else "chant",1,0.92 if full else 1.25)
	for i in 3:
		b.fx.ring(g.eye()+g.aim_dir()*(1.4+1.4*i),tint,0.1,1.2+i*0.6,0.25+i*0.09,g.aim_dir())
	if medic and full:
		b.fx.ring(g.position+Vector3.UP*0.3,tint,0.2,reach,0.5)
	for e: Fighter in b.enemies:
		if not e.alive or not e.is_vulnerable() or g.dist_to(e)>reach:
			continue
		var dir:= g.flat_dir_to(e.position)
		if not (medic and full) and g.aim_dir().angle_to((e.center()-g.eye()).normalized())>(0.68 if medic else 1.05):
			continue
		if medic:
			var power:= 465.0 if full else (175.0 if g.dist_to(e)<5 else 118.0)
			deal(e,power,slot,dir*(14.0 if full else 4.0),0.95 if full else 0.42,-1.0,Vector3.INF,title)
			b.fx.bolt(g.eye()+g.aim_dir(),e.center(),tint,0.23,1.3)
		elif slot=="blue":
			var factor:= 1.0
			if e==b.mahoraga:
				factor = b.mahoraga.contact("咒言")
			if factor>0 and e.action!="summon" and e.action!="clash":
				if e==b.sukuna:
					b.sukuna._cancel()
				e.stunned = maxf(e.stunned,1.8*factor)
		else:
			var power:= (590.0 if full else 155.0)*(1.15 if e.stunned>0 else 1.0)
			deal(e,power,slot,Vector3.DOWN*5 if full else dir*22+Vector3.UP*4,1.1 if full else 0.7,-1.0,Vector3.INF,title,"咒言")
		b.fx.ring(e.center(),tint,0.1,2.6,0.32)
		b.fx.burst(e.center(),tint,0.2,2.0 if full else 1.0,0.28)
	b.stats[g.kit+"_"+slot] = int(b.stats.get(g.kit+"_"+slot,0))+1


# All damage enters Battle._deal so that difficulty, vows, adaptation, hit
# feedback and replay events see the same resolved move.
func _tick_sendai(dt: float) -> void:
	scale_left = maxf(0,scale_left-dt)
	sky_left = maxf(0,sky_left-dt)
	sky_bonus = maxf(0,sky_bonus-dt)
	if not g.alive or b.state!="fight":
		return
	if sky_left>0 and fmod(sky_left,0.16)<dt:
		b.fx.ring(g.center()+g.forward(),Color(0.42,0.93,1,0.52),0.4,1.3,0.23,g.forward())
	if scale_left>0 and fmod(scale_left,0.28)<dt:
		b.fx.ring(g.center(),Color(0.95,0.09,0.14,0.6),0.36,0.85,0.19)
	for e in infest.keys():
		if not is_instance_valid(e) or not e.alive:
			infest.erase(e)
			continue
		var state: Dictionary = infest[e]
		state.tick -= dt
		while state.tick<=0 and state.n>0 and e.alive:
			state.tick += 0.6
			state.n -= 1
			_swarm_fx(e.center(),0.64)
			if e.is_vulnerable():
				deal(e,17.0,"blue",Vector3.ZERO,0.0,-1.0,e.center(),"啃噬","蜚蠊群")
		if state.n==0:
			infest.erase(e)
	for e in eggs.keys():
		if not is_instance_valid(e) or not e.alive:
			eggs.erase(e)
			continue
		eggs[e] -= dt
		if eggs[e]<=0:
			eggs.erase(e)
			_swarm_fx(e.center(),1.35)
			deal(e,92,"red",Vector3.UP*3.0,0.32,-1.0,e.center(),"烂生刀 · 孵化","烂生刀")

func _swarm_fx(p: Vector3, radius: float) -> void:
	var phase:= float(b.stats.time)*9.0
	for i in (4 if b.deco<0.75 else 8):
		var dir:= Vector3(cos(phase+i*2.4),sin(phase+i*1.75)*0.8,sin(phase+i*2.4))
		var at:= p+dir*radius
		b.fx.slash(at,dir.rotated(Vector3.UP,1.3),Color("56242c"),0.38,0.15,0.15)
		b.fx.flash(at+dir*0.07,Color("ffa34a"),0.06,0.12)

func rebirth() -> bool:
	if not offspring or b.state!="fight":
		return false
	offspring = false
	g.hp = g.max_hp*0.22
	g.invuln = 0.75
	g.vel = Vector3.ZERO
	g.arm_hp = {"l":Gojo.ARM_MAX,"r":Gojo.ARM_MAX}
	b.stats["rebirth"] = 1
	_swarm_fx(g.center(),1.85)
	b.fx.burst(g.center(),Color("bc4e25"),0.3,2.2,0.52)
	b.hud.announce("黑沐死 · 单性生殖",Color("ffb272"),44,1.2)
	Sfx.play("heal",0.0,0.65)
	return true

# Closed domains in this arena cover the field. Bypass dodge frames, not the
# spawn sequence, death or the adaptation check in Battle._deal.
func _sendai_domain() -> bool:
	return g.kit in ["uro","ryu"] and b.domain=="kdomain" and not kd.is_empty() and g.burnout<=0

func _domain_target(e: Fighter) -> bool:
	if not e.alive or (e==b.mahoraga and b.mahoraga._rising>0):
		return false
	e.invuln = 0.0
	return e.is_vulnerable()

func _grab_sky(e: Fighter,dmg: float,active: bool) -> void:
	var at:= e.center()
	var norm:= g.flat_dir_to(e.position)
	var tint:= Color("91f3ff")
	b.fx.ring(at,tint,2.1,0.1,0.3,norm)
	b.fx.ring(at,tint,1.6,0.12,0.26,Vector3.UP)
	b.fx.slash(at,Vector3(0.4,1,-0.3),tint,2.7,0.2,0.22)
	deal(e,dmg,"blue" if active else "domain",-norm*(8.0 if active else 1.6),0.52 if active else 0.16,-1.0,at,"扭空" if active else domain_name())

func _granite_line(origin: Vector3,at: Vector3,tint: Color,width: float) -> void:
	var ray:= at-origin
	if ray.length_squared()>0.01:
		b.fx.slash((origin+at)*0.5,ray.normalized(),tint,ray.length(),width,0.26)
		b.fx.slash((origin+at)*0.5,ray.normalized(),Color.WHITE,ray.length(),width*0.32,0.18)
	b.fx.impact_star(at,tint,width+0.6,0.24)

func bend_sky(src: Fighter, hit: Dictionary) -> bool:
	if g.burnout>0 or sky_left<=0 or not is_instance_valid(src) or not src.alive:
		return false
	if hit.get("raw",false) or hit.get("dot",false) or hit.kind not in ["melee","cleave","counter","dismantle","blade","throw"]:
		return false
	var normal:= g.flat_dir_to(src.position)
	if g.forward().dot(normal)<0.15:
		return false
	sky_left = 0
	sky_bonus = 5
	b.stats["bends"] = int(b.stats.get("bends",0))+1
	if hit.kind in ["dismantle","throw"]:
		var from:= g.center()+normal
		b.fx.bolt(from,src.center(),Color("94eaff"),0.27,1.3)
		deal(src,minf(155,hit.dmg*0.7),"blue",normal*6,0.3,-1.0,src.center(),"扭空 · 反弹")
	b.hud.toast("扭空成功 · 下次折面或宇守罗弹强化")
	return true

func sendai_cast(slot: String) -> void:
	if g.burnout>0:
		return
	if g.kit=="nanami":
		_nanami_cast(slot)
		return
	if g.kit in Kits.SCHOOL:
		_school_cast(slot)
		return
	if g.kit in Kits.MIWA:
		_miwa_cast(slot)
		return
	var sure:= _sendai_domain()
	var origin:= g.center()
	var dir: Vector3 = b._aim(g)
	var muzzle:= g.eye()+dir*0.8
	var tint: Color = Kits.BTN[g.kit][slot][1]
	var full:= slot=="purple"
	var key:= g.kit+"_"+slot
	if g.kit=="uro" and g.rig and g.rig.sky_effect:
		g.rig.sky_effect.cast(slot)
	b.stats[key] = int(b.stats.get(key,0))+1
	if full:
		b.hud.announce(str(Kits.BTN[g.kit].purple[0]),tint,48,0.95)
		b.shake = maxf(b.shake,0.65)
	match key:
		"choso_blue":
			_shot("blood",muzzle,dir*228,0.34,131,0.62,{})
			b.fx.flash(muzzle,tint,0.24,0.12)
			Sfx.play("blood",2.0)
			return
		"choso_red":
			scale_left = 5
			b.fx.burst(origin,BLOOD,0.2,1.7,0.3)
			Sfx.play("blood",0,0.72)
			b.hud.toast("赤鳞跃动 · 移速和近战强化")
			return
		"uro_blue":
			sky_left = 1.2
			if sure:
				for target: Fighter in b.enemies:
					if _domain_target(target):
						_grab_sky(target,88.0,true)
			b.fx.ring(origin+dir,tint,0.15,1.44,0.24,dir)
			Sfx.play("whoosh")
			return
		"ryu_blue":
			var from:= g.eye()+Vector3.UP*0.21+dir*0.75
			if sure:
				for target: Fighter in b.enemies:
					if _domain_target(target):
						_granite_line(from,target.center(),tint,1.2)
						_shot_hit({"kind":"granite","dmg":212.0},target,from.direction_to(target.center()))
			else:
				_shot("granite",from,dir*83,0.72,212,1.35,{"seek":_target(64),"turn":6.0})
			b.fx.ring(from,tint,0.12,1.64,0.25,dir)
			Sfx.play("red_boom",1,1.25)
			return
		"ryu_purple":
			var power:= output/100.0
			output = 0
			_beam(370+180*power,1.5+power,tint,"purple",{},"花岗岩爆射 · 极射")
			return
		"kurourushi_blue":
			_shot("swarm",muzzle,dir*29,0.85,72,1.8,{"seek":_target(41),"turn":9.0})
			Sfx.play("whoosh",1,0.66)
			return
	var reach: float = {"choso_purple":13.0,"uro_red":8.0,"uro_purple":14.0,
		"ryu_red":5.2,"kurourushi_red":5.4,"kurourushi_purple":16.0}[key]
	var bonus:= sky_bonus>0
	var orbs:= blood_orbs
	if g.kit=="choso":
		blood_orbs = 0
		for i in 24:
			var ray:= Vector3(sin(TAU*i/24),0.13*sin(i*2.1),cos(TAU*i/24)).normalized()
			b.fx.slash(origin+ray*reach*0.5,ray,BLOOD,reach,0.08+orbs*0.025,0.21)
	if g.kit=="uro":
		sky_bonus = 0
		for i in 6:
			var normal:= dir.rotated(Vector3.UP,(i-2.5)*0.26)
			b.fx.ring(origin+normal*(1+i*0.55),tint,0.25,1.15+i*0.32,0.24,normal)
	var radial:= g.kit=="choso" or key=="kurourushi_purple"
	if radial:
		b.fx.ring(origin,tint,0.3,reach,0.35)
	else:
		b.fx.impact_star(muzzle,tint,1.9,0.21)
	Sfx.play("katana" if key=="kurourushi_red" else ("red_boom" if full else "hit"),1.0)
	var punched:= false
	for e: Fighter in b.enemies:
		if sure:
			if not _domain_target(e):
				continue
			if g.kit=="ryu":
				_granite_line(muzzle,e.center(),tint,0.72)
		else:
			if not e.alive or not e.is_vulnerable() or origin.distance_to(e.center())>reach+e.radius:
				continue
			if not radial and dir.dot((e.center()-g.eye()).normalized())<0.38:
				continue
			if not b.arena.buildings_along(origin,e.center(),0.06).is_empty():
				continue
		var knock:= g.flat_dir_to(e.position)
		var pos:= e.center()
		match g.kit:
			"choso":
				deal(e,305+55*orbs,slot,knock*12,0.74)
				b.fx.burst(pos,BLOOD,0.4,1.9,0.28)
			"uro":
				var damage:= (397.0 if full else 127.0)*(1.26 if bonus else 1.0)
				deal(e,damage,slot,knock*(17 if full else 8)+Vector3.UP*5,0.95 if full else 0.45)
				for i in 5:
					var a:= TAU*i/5.0
					b.fx.bolt(pos,pos+Vector3(cos(a),sin(a),0.36)*2.2,tint,0.22,0.6)
			"ryu":
				if deal(e,138,slot,knock*14+Vector3.UP*3,0.65)>0 and not punched:
					punched = true
					output = minf(100,output+30)
				b.fx.burst(pos,tint,0.4,2.45,0.22)
			"kurourushi":
				if full:
					var left:= int(infest.get(e,{}).get("n",0))
					infest.erase(e)
					deal(e,322+left*35,slot,knock*10,0.82)
					_swarm_fx(pos,1.8)
				elif deal(e,103,slot,knock*4,0.44)>0 and e.alive:
					eggs[e] = 0.88
					b.fx.slash(pos,g.forward().cross(Vector3.UP),tint,3.4,0.14,0.24)

# New Shadow Style. The entry trigger is edge-based: a stationary dummy is
# struck once, and can be struck again after leaving and entering the circle.
const MIWA_RADIUS:=2.21
var miwa_origin:=Vector3.ZERO
var miwa_time:=0.0
var miwa_inside:={}
var miwa_parry:=0.0

func end_miwa() -> void:
	miwa_time=0
	miwa_inside.clear()
	miwa_parry=0
	if g.sd>0:
		g.sd=0
		b.on_simple_domain(false)

func _miwa_cut(e:Fighter,damage:float,label:String,col:Color) -> void:
	var dir:=g.flat_dir_to(e.position)
	b.fx.slash(e.center(),dir,col,3.3,0.077,0.16,0.38)
	if deal(e,damage,"melee",dir*4,0.49,-1,Vector3.INF,label)>0:
		b.fx.sparks(e.center(),col,1.0)

func _miwa_guard(dt:float) -> void:
	if miwa_time<=0:return
	if g.kit=="miwa_grad":miwa_origin=g.position
	miwa_time-=dt
	miwa_parry=maxf(0,miwa_parry-dt)
	if miwa_time<=0 or g.sd<=0 or g.burnout>0 or not g.alive or g.position.distance_to(miwa_origin)>0.30:
		end_miwa()
		return
	for e:Fighter in b.enemies:
		var id:=e.get_instance_id()
		if not e.alive or e.position.distance_to(miwa_origin)>MIWA_RADIUS:
			miwa_inside.erase(id)
		elif not miwa_inside.has(id):
			miwa_inside[id]=true
			miwa_parry=0.21
			_miwa_cut(e,102,"简易领域 · 自动迎击",Color("a1eaff"))
			g._hold_pose("iai_slash",0.22)
			Sfx.play("katana",0)
			b.stats.miwa_counter=int(b.stats.get("miwa_counter",0))+1

func miwa_block(src:Fighter,hit:Dictionary) -> bool:
	if g.kit=="miwa_grad":miwa_origin=g.position
	if miwa_time<=0 or g.sd<=0 or g.burnout>0 or g.position.distance_to(miwa_origin)>0.30:return false
	if hit.get("kind","") not in ["melee","dismantle","counter","cleave","throw"] or hit.get("raw",false):return false
	if hit.kind not in ["dismantle","throw"] and (not src or src.position.distance_to(miwa_origin)>MIWA_RADIUS):return false
	if miwa_parry<=0 and src and src.position.distance_to(miwa_origin)<=MIWA_RADIUS:
		_miwa_cut(src,66,"新阴流 · 反击",Color("bbecff"))
	g._hold_pose("iai_slash",0.21)
	b.fx.ring(g.center(),Color("bbecff"),0.3,MIWA_RADIUS,0.15)
	b.sd_wear(34.0)
	return true

func _miwa_cast(slot:String) -> void:
	if g.debug_weapon=="empty":return
	var key:=g.kit+"_"+slot
	b.stats[key]=int(b.stats.get(key,0))+1
	if slot=="red":
		end_miwa()
		miwa_origin=g.position
		miwa_time=5.0
		g.sd=100.0
		b.on_simple_domain(true)
		_miwa_guard(0)
		return
	var full:=slot=="purple"
	var start:=g.position
	var dir:=g.forward()
	var tint:=Color("ffdea3" if full else "9decff")
	var tip:=start+dir*(9.2 if full else 4.4)
	if full:
		if g.kit=="miwa":end_miwa()
		b.hud.announce("新阴流 · 一闪",tint,46,0.9)
		g.position=tip
		if g.kit=="miwa_grad":miwa_origin=tip
		g.invuln=maxf(g.invuln,0.23)
		b.fx.slash(start+dir*4.6+Vector3.UP,dir,tint,10.0,0.16,0.24)
	else:
		b.fx.slash(g.center()+dir*1.7,dir,tint,4.2,0.08,0.19,-0.25)
	g._hold_pose("iai_slash",0.24)
	Sfx.play("katana",1)
	for e:Fighter in b.enemies:
		if not e.alive or absf(e.position.y-start.y)>2.1:continue
		var offset:=e.position-start
		var hit:=Geometry3D.get_closest_point_to_segment(e.position,start,tip).distance_to(e.position)<1.7+e.radius
		if not full:hit=offset.length()<=4.4+e.radius and offset.normalized().dot(dir)>0.35
		if hit:_miwa_cut(e,248.0 if full else 87.0,"一闪" if full else "拔刀",tint)

# State belongs to a battle, including one-shot construction and projected frames.
var rounds:=6
var constructed:=false
var ward_time:=0.0
var ward_pos:=Vector3.ZERO
var ward_radius:=0.0
var ward_full:=false
var projected:=0
var chain_t:=0.0
var projection:={}
var pull:={}
var petals:=0.0
var petal_cd:=0.0

func ammo_ready(slot:String) -> bool:
	match slot:
		"blue":return rounds>0
		"red":return rounds<6
		"purple":return rounds==0 and (not constructed or (b.lab and b.lab.instant))
	return true
func ammo_hint(slot:String) -> String:
	match slot:
		"blue":return "弹巢已空，装填或构筑"
		"red":return "弹巢已满"
	return "本场已构筑" if constructed and not (b.lab and b.lab.instant) else "先打空六发"
func in_ward() -> bool:
	return ward_time>0 and g.burnout<=0 and g.position.distance_to(ward_pos)<=ward_radius
func school_status() -> Array:
	if g.burnout>0:return ["熔断 %.1fs"%g.burnout,Color("ffa36b")]
	match g.kit:
		"mai":return ["弹巢 %d/6 · %s"%[rounds,"已构筑" if constructed and not (b.lab and b.lab.instant) else "构筑就绪"],Color("ffda93")]
		"naoya":return ["投射 %d/3  %.1fs"%[projected,chain_t],Color("ffda93")]
		"utahime":return [("增幅 " if in_ward() else "阵外 ")+("%.1fs"%ward_time) if ward_time>0 else "单独禁区",Color("ffb0b5")]
	return ["落花 %.1fs"%petals if petals>0 else "术式顺转 · 苍",Color("a1eaff")]

func falling_guard(src:Fighter,h:Dictionary) -> bool:
	if petals<=0 or g.burnout>0 or h.kind not in ["melee","shrine","cleave","dismantle","counter","throw","spear"]:return false
	if g.ce<1.5:
		petals=0
		return false
	g.spend(1.5)
	if petal_cd<=0:
		petal_cd=0.26
		b.fx.channel="slot_sdomain"
		b.fx.ring(g.center(),Color("ffc3d6"),0.42,1.58,0.25,g.forward())
		b.fx.sparks(g.center(),Color("ffd7eb"),1.1)
		if src and src.alive and src.dist_to(g)<3.85:
			deal(src,42,"melee",g.flat_dir_to(src.position)*5,0.28,-1,src.center(),"落花之情")
		b.fx.channel="other"
	b.stats.petal_blocks=int(b.stats.get("petal_blocks",0))+1
	return true

func _school_cast(slot:String) -> void:
	var label:=g.kit+"_"+slot
	b.stats[label]=int(b.stats.get(label,0))+1
	var tint:Color=Kits.BTN[g.kit][slot][1]
	var foe:=_target(74)
	var dir:=g.flat_dir_to(foe.position) if foe else g.forward()
	var ultimate:=slot=="purple"
	b.fx.channel="slot_"+slot
	match g.kit:
		"mai":
			if slot=="red":
				rounds=6
				b.hud.toast("装填完成 · 6/6")
				b.fx.ring(g.center()+dir*0.45,tint,0.12,0.43,0.23,dir)
			else:
				if ultimate:
					constructed=true
					b.hud.announce("构筑术式 · 第七弹",tint,43,1.1)
				else:rounds-=1
				var p:=g.eye()+dir*0.64-Vector3.UP*0.29
				var to:Vector3=foe.center() if foe else p+b._aim(g)*70
				b.fx.flash(p,tint,0.33,0.095)
				b.fx.bolt(p,to,tint,0.14,1.8 if ultimate else 0.54)
				b.fx.sparks(to,tint,1.25 if ultimate else 0.47)
				if foe: deal(foe,235 if ultimate else 56,slot,dir*(8 if ultimate else 1.8),0.65 if ultimate else 0.15,-1,to,"第七弹" if ultimate else "左轮枪击")
		"utahime":
			if slot=="red":
				var reach:=12.0 if in_ward() else 8.0
				b.fx.ring(g.center(),tint,0.22,reach,0.32)
				for e:Fighter in b.enemies:
					if e.alive and g.dist_to(e)<reach:
						deal(e,85,"red",g.flat_dir_to(e.position)*11,0.43,-1,e.center(),"击掌")
			else:
				ward_pos=g.position
				ward_full=ultimate
				ward_radius=18.0 if ultimate else 10.0
				ward_time=11.0 if ultimate else 7.0
				b.fx.ring(ward_pos+Vector3.UP*0.08,tint,0.1,ward_radius,0.61)
				b.hud.announce("单独禁区 · 完整仪式" if ultimate else "单独禁区",tint,42,1.1)
		"naoya":
			if slot=="red":
				for e:Fighter in b.enemies:
					if e.alive and _in_reach(e,3.0):
						deal(e,46,slot,Vector3.ZERO,0.12,-1,e.center(),"触帧")
						e.stunned=maxf(e.stunned,1.0)
						b.fx.ring(e.center(),tint,1.4,0.37,1.0,dir)
			elif ultimate:
				for e:Fighter in b.enemies:
					if e.alive and _in_reach(e,9.0):
						g.position+=g.flat_dir_to(e.position)*maxf(0,g.dist_to(e)-1.7)
						for i in 8:b.fx.slash(e.center()+Vector3.UP*(i-3.5)*0.16,dir,tint,2.4,0.08,0.16+i*0.04,(-1 if i%2 else 1)*0.61)
						deal(e,175+projected*47,slot,dir*13,0.8,-1,e.center(),"高速连打")
				projected=0
				chain_t=0.0
				projection.clear()
			else:
				projected=mini(3,projected+1)
				chain_t=5.2
				projection={"step":0,"clock":0.0,"dir":dir,"speed":11.0+4.0*projected}
		"gojo_school":
			if slot=="blue":
				var point:=g.center()+dir*12
				if foe and g.dist_to(foe)<=32:point=foe.center()-dir*minf(g.dist_to(foe)*0.55,5.8)
				pull={"p":point,"t":0.83}
				b.fx.bolt(g.eye()+dir*0.53,point,tint,0.24,1.1)
			else:
				petals=2.4
				petal_cd=0.0
				b.fx.ring(g.center(),tint,0.1,1.53,0.34)
	b.fx.channel="other"

func _school_tick(dt:float) -> void:
	if g.burnout>0 or g.fists_only or not g.alive:
		petals=0.0
		ward_time=0.0
		projected=0
		projection.clear()
		pull.clear()
		return
	chain_t=maxf(0,chain_t-dt)
	if chain_t==0:projected=0
	if not projection.is_empty():
		b.fx.channel="slot_blue"
		projection.clock+=dt
		while projection.clock>=1.0/24:
			projection.clock-=1.0/24
			projection.step+=1
			var d:Vector3=projection.dir
			if int(projection.step)%3==1:b.fx.ring(g.center(),Color("9ae3ff"),0.31,1.0,0.21,d)
			var e:=_nearest_enemy(g.position,2.65)
			if e and g.flat_dir_to(e.position).dot(d)>0.25:
				deal(e,55+projected*12,"blue",d*3.0,0.23,-1,e.center(),"投射咒法")
				projection.clear()
				break
			g.position+=d*float(projection.speed)/24
			if projection.step>=24:
				projection.clear()
				break
	if ward_time>0:
		ward_time=maxf(0,ward_time-dt)
		if in_ward():g.ce=minf(g.max_ce,g.ce+dt*(10 if ward_full else 5))
		if fmod(ward_time,0.28)<dt:
			b.fx.channel="slot_purple" if ward_full else "slot_blue"
			b.fx.ring(ward_pos+Vector3.UP*0.09,Color("ffd59f" if ward_full else "ff9ca9"),ward_radius*0.93,ward_radius,0.51)
	if petals>0:
		petals=maxf(0,petals-dt)
		petal_cd=maxf(0,petal_cd-dt)
		if fmod(petals,0.16)<dt:
			b.fx.channel="slot_sdomain"
			b.fx.ring(g.center(),Color("ffd3e7"),0.73,1.0,0.26,Vector3(sin(8*petals),0.6,cos(8*petals)))
	if not pull.is_empty():
		b.fx.channel="slot_blue"
		pull.t-=dt
		var at:Vector3=pull.p
		if fmod(maxf(0,pull.t),0.07)<dt:
			b.fx.burst(at,Color("3180ff"),1.03,0.37,0.16)
			b.fx.ring(at,Color("a1f0ff"),3.1,0.12,0.2,g.forward())
		for e:Fighter in b.enemies:
			var delta:=at-e.center()
			if not e.alive or delta.length()>8.2:continue
			e.position+=delta*(1.0-exp(-dt*7.4))
			e.vel*=exp(-dt*14)
			if pull.t<=0:
				deal(e,114,"blue",Vector3.ZERO,0.42,-1,at,"术式顺转 · 苍")
		if pull.t<=0:pull.clear()
	b.fx.channel="other"

# One target, one follow-up. A fresh hit moves the mark. Only a successful
# hit spends it, and the timed bonus lives on this battle's roster.
const RATIO_COLOR:=Color("ffdb78")
var ratio_target:Fighter
var ratio_left:=0.0
var overtime:=0.0

func _nanami_tick(dt:float)->void:
	overtime=maxf(0,overtime-dt)
	ratio_left=maxf(0,ratio_left-dt)
	if g.burnout>0 or g.fists_only:
		overtime=0.0
		ratio_left=0.0
	if ratio_left<=0 or not is_instance_valid(ratio_target) or not ratio_target.alive or g.debug_weapon=="empty":
		ratio_target=null
		ratio_left=0.0

func _break_ratio(e:Fighter)->void:
	ratio_target=null
	ratio_left=0.0
	b.stats["nanami_breaks"]=int(b.stats.get("nanami_breaks",0))+1
	var weak:=e.position+Vector3.UP*e.height*0.7
	b.fx.sparks(weak,RATIO_COLOR,1.5)
	b.fx.flash(weak,Color.WHITE,0.58,0.2)
	b.hud.announce("七比三 · 弱点击破",RATIO_COLOR,40,0.72)

func _nanami_cast(slot:String)->void:
	var key:="nanami_"+slot
	if g.fists_only or (g.debug_weapon=="empty" and slot!="purple"):return
	b.stats[key]=int(b.stats.get(key,0))+1
	var dir:=g.forward()
	match slot:
		"blue":
			g._hold_pose("sword_follow",0.2)
			b.fx.slash(g.center()+dir*1.65,dir,RATIO_COLOR,4.8,0.092,0.23,-0.67)
			var e:=_target(4.8)
			if e==null or not _in_reach(e,4.6):return
			var weak:=e.position+Vector3.UP*e.height*0.7
			if deal(e,98,"blue",dir*1.6,0.29,-1,weak,"十划咒法")<=0 or not e.alive:return
			ratio_target=e
			ratio_left=4.0
			var across:=dir.cross(Vector3.UP).normalized()
			b.fx.slash(e.center(),Vector3.UP,RATIO_COLOR,e.height,0.035,0.4)
			for i in 11:
				var tick:=e.position+Vector3.UP*e.height*i/10.0-dir*e.radius
				b.fx.slash(tick,across,Color.WHITE if i==7 else RATIO_COLOR,0.72 if i==7 else 0.25,0.044,0.46)
			b.fx.ring(weak,RATIO_COLOR,0.45,0.12,0.62,dir)
		"red":
			g._hold_pose("slam",0.27)
			var impact:=g.position+dir*3.0+Vector3.UP*0.13
			b.fx.dust(impact)
			b.fx.ring(impact,RATIO_COLOR,0.24,4.8,0.52)
			for i in 9:
				var v:=dir.rotated(Vector3.UP,TAU*i/9.0)
				b.fx.slash(impact+v*2.0,v,RATIO_COLOR,4.0,0.11,0.32)
			for e:Fighter in b.enemies:
				if not e.alive or absf(e.position.y-impact.y)>2.1 or e.position.distance_to(impact)>4.8+e.radius:continue
				var marked:=e==ratio_target and ratio_left>0
				var launch:=(e.position-impact).normalized()*6+Vector3.UP*4
				if deal(e,180 if marked else 120,"red",launch,0.51,-1,Vector3.INF,"十划咒法 · 瓦落")>0 and marked:
					_break_ratio(e)
		"purple":
			overtime=12.0
			b.hud.announce("时间外劳动 · 加班",RATIO_COLOR,43,0.86)
			b.fx.ring(g.position+Vector3.UP*0.16,RATIO_COLOR,0.2,3.2,0.6)
			b.fx.sparks(g.center(),RATIO_COLOR,1.1)

