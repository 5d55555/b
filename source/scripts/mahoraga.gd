class_name Mahoraga
extends Fighter
const CATS:= {"melee": "体术", "blue": "苍", "red": "赫", "purple": "茈", "throw": "投掷"}
var cd:= {"swing": 0.0, "slam": 3.0, "charge": 2.0}
var think_t:= 1.5
var rng:= RandomNumberGenerator.new()
var player: Gojo
var P: Dictionary
# Each phenomenon owns its own clock. Only simulation time advances a turn.
const COMPLEXITY:= {
	"melee": 2.35, "throw": 2.8, "speed": 3.4, "blue": 4.8, "red": 5.1,
	"purple": 8.0, "infinity": 6.0, "无量空处": 6.5, "世界斩": 8.5,
	"雅各布的天梯": 7.0, "伏魔御厨子": 5.8, "黑闪": 5.0, "捌": 4.2,
	"放电": 3.4, "电磁炮": 5.8, "咒言": 4.0, "开": 5.5, "纯爱炮": 5.6,
	"游云": 2.6, "刀": 2.6, "木槌": 2.6, "如意": 2.8, "玉犬": 2.7
}
var adapt:= {}
var adapt_lv:= {}
var adapt_name:= {}
var recent: Array[String] = []
var _last_target:= Vector3.INF
var _pursuit:= 0.0
var _chase_open:= false
var _turn_glow:= 0.0
var _shown_turn:= 0.0
var inf_adapted:= false
var wheel_turns:= 0
var _wheel_target:= 0.0
var _charge_hit:= false
var _tele = null
func end_action() -> void:
	super()
	_tele = null
	hover = false
var _slam_at:= Vector3.ZERO
var _rising:= 0.0
func setup(b: Node, params: Dictionary, seed_value: int) -> void:
	setup_common(b, Rig.build_mahoraga(Settings.effective_quality() == 0))
	display_name = "魔虚罗"
	team = 1
	P = params
	max_hp = P["mhp"]
	hp = max_hp
	radius = 0.9
	height = 3.1
	speed = 5.4
	rng.seed = seed_value
	_rising = 1.2
	position.y = -3.2
func apply_damage(dmg: float, knock: Vector3, stun: float) -> bool:
	if stun < 0.6 and stunned <= 0.0:
		super.apply_damage(dmg, knock * 0.15, 0.0)
		return false
	var interrupted:= super.apply_damage(dmg, knock * 0.5, stun)
	if interrupted:
		hitstun *= 0.6
		if action != "":
			armor = false
			_tele = null
			end_action()
			think_t = maxf(think_t, 0.4)
	return interrupted
func adapt_mult(cat: String) -> float:
	return maxf(0.0, 1.0 - 0.25 * int(adapt_lv.get(cat, 0)))

func adapt_label(k: String) -> String:
	return str(adapt_name.get(k, CATS.get(k, k)))

func _remember(k: String) -> void:
	if not recent.is_empty() and recent[0] == k:
		return
	recent.erase(k)
	recent.push_front(k)

func contact(k: String, label:= "", sustained:= false, complexity:= 0.0) -> float:
	if not alive or k.is_empty():
		return 1.0
	if not adapt.has(k):
		adapt[k] = {"work": 0.0, "rate": 0.0, "touch": 0.0, "gap": 10.0,
			"period": float(COMPLEXITY.get(k, complexity if complexity > 0.0 else 3.9))}
		adapt_lv[k] = 0
		if label != "":
			adapt_name[k] = label
	var a: Dictionary = adapt[k]
	# Pulses increase the subsequent rate, never the progress. Coalesce same-frame hits.
	if not sustained and float(a.gap) >= 0.075:
		a.rate = minf(2.8, float(a.rate) + 0.58)
		a.gap = 0.0
	a.touch = maxf(float(a.touch), 0.09 if sustained else 0.42)
	_remember(k)
	return adapt_mult(k)

func register_hit(cat: String) -> void:
	contact(cat)

func register_block() -> void:
	contact("infinity", "无下限")

func _analyse(dt: float) -> void:
	if not alive or dt <= 0.0:
		return
	for k: String in adapt:
		var a: Dictionary = adapt[k]
		a.gap += dt
		var held:= minf(dt, float(a.touch))
		a.touch = maxf(0.0, float(a.touch) - dt)
		# A single real encounter starts background analysis. Pursuit and post-immunity
		# refinements require continued exposure, so idle time cannot farm healing.
		var live:= held if k == "speed" or adapt_mult(k) <= 0.0 else dt
		a.rate *= exp(-dt * 0.72)
		if live <= 0.0:
			continue
		a.work += (live * (1.0 + float(a.rate)) + held * 1.6) / float(a.period)
		if float(a.work) >= 1.0:
			a.work -= 1.0
			adapt_lv[k] += 1
			_adapt_turn(k)

func _adapt_turn(k: String) -> void:
	_turn()
	_remember(k)
	var before:= hp
	hp = minf(max_hp, hp + max_hp * 0.085)
	var value:= "%d%%" % int(round(100.0 * (1.0 - adapt_mult(k))))
	if k == "speed":
		speed += 3.2
		value = "%.1f m/s" % speed
	elif adapt_mult(k) <= 0.0:
		value = "完全适应" if int(adapt_lv[k]) == 4 else "再适应"
		if k == "infinity":
			inf_adapted = true
		if k == "无量空处" and battle.domain == "void":
			stunned = 0.0
	_turn_glow = 0.5
	rig.hit_flash(Color(0.45, 1.0, 0.72), 0.75)
	battle.fx.burst(center(), Color(0.48, 1, 0.73, 0.65), 0.35, 2.1, 0.48)
	battle.hud.toast("法轮 · %s %s   再生 +%d" % [adapt_label(k), value, roundi(hp - before)])

func wheel_status() -> String:
	var rows: Array[String] = []
	for i in mini(2, recent.size()):
		var k:= recent[i]
		var pct:= clampi(int(100.0 * float(adapt[k].work)), 0, 99)
		var state:= "减伤 %d%%" % int(100 * (1.0 - adapt_mult(k)))
		if k == "speed":
			state = "%.1f m/s" % speed
		elif adapt_mult(k) <= 0.0:
			state = "完全适应"
		elif k == "infinity" or k == "无量空处" or k == "咒言":
			state = "适应 %d%%" % int(100 * (1.0 - adapt_mult(k)))
		rows.append("%s  ·  %s  ·  解析 %d%%" % [adapt_label(k), state, pct])
	return "\n".join(rows) if not rows.is_empty() else "法轮 · 等待接触"

func _track_pursuit(dt: float) -> void:
	if not player or not player.alive or battle.state != "fight":
		return
	var target:= player.position
	if _last_target != Vector3.INF and dt > 0.0:
		var motion:= target - _last_target
		var dist:= dist_to(player)
		var chasing:= (action == "" or action == "charge" or action == "swing") and stunned <= 0.0 and hitstun <= 0.0
		var escaping:= motion.length() > 1.8 * dt and (motion.dot(flat_dir_to(target)) > -0.12 * motion.length() or motion.length() > 3.0)
		var unreachable:= dist > 4.0 or target.y - position.y > 3.5
		if chasing and unreachable and escaping:
			_pursuit += dt + (0.3 if motion.length() > 3.0 else 0.0)
			if _pursuit >= 0.28:
				contact("speed", "追击", _chase_open)
				_chase_open = true
		else:
			_pursuit = maxf(0.0, _pursuit - 2.0 * dt)
			_chase_open = false
	_last_target = target

func _turn() -> void:
	wheel_turns += 1
	_wheel_target = wheel_turns * PI / 4.0
	Sfx.play("wheel", 2.0)
	battle.fx.ring(rig.extras["wheel"].global_position, Color(1, 0.85, 0.4, 0.9), 0.4, 2.0, 0.5, Vector3.UP)
func tick(dt: float) -> void:
	timers(dt)
	for k: String in cd:
		cd[k] = maxf(0.0, cd[k] - dt)
	var wheel: Node3D = rig.extras["wheel"]
	_shown_turn = move_toward(_shown_turn, _wheel_target, dt * 4.6)
	wheel.rotation.y = _shown_turn
	_turn_glow = maxf(0.0, _turn_glow - dt)
	wheel.scale = Vector3.ONE * (1.0 + 0.12 * sin(_turn_glow * TAU))
	if _rising > 0.0:
		_rising -= dt
		position.y = minf(0.0, position.y + 3.2 * dt / 1.2)
		rig.pose("slam_wind", 6.0)
		rig.animate(dt)
		rotation.y = yaw
		if shadow:
			shadow.global_position = Vector3(position.x, 0.03, position.z)
		return
	if not alive:
		rig.lying = move_toward(rig.lying, 1.0, dt * 2.0)
		physics(dt)
		rig.animate(dt)
		return
	if battle.state == "fight":
		if order!="pause":
			_track_pursuit(dt)
		_analyse(dt)
	if stunned > 0.0:
		armor = false
		_tele = null
		end_action()
		rig.pose("stun", 10.0)
		physics(dt)
		rig.animate(dt)
		return
	if hitstun > 0.0 and action == "":
		rig.pose("hit", 16.0)
		physics(dt)
		rig.animate(dt)
		return
	if action == "" and commanded(dt):
		pass
	elif action == "":
		_free(dt)
	else:
		_run(dt)
	physics(dt)
	rig.animate(dt)
func _free(dt: float) -> void:
	if player == null or not player.alive:
		rig.pose(rig.base_pose, 6.0)
		rig.run_amt = 0.0
		return
	var d:= dist_to(player)
	var to_p:= flat_dir_to(player.position)
	if d > 3.2:
		position += to_p * minf(speed * dt, d - 2.5)
		rig.run_amt = move_toward(rig.run_amt, 0.8, dt * 4.0)
	else:
		rig.run_amt = move_toward(rig.run_amt, 0.0, dt * 4.0)
	rig.run_freq = 7.0 + minf(8.0, (speed - 5.4) * 0.52)
	rig.pose(rig.base_pose, 8.0)
	face_toward(player.position, dt, 6.0)
	think_t -= dt
	if think_t <= 0.0:
		var w:= {}
		if cd["swing"] <= 0.0 and d < 4.6:
			w["swing"] = 4.0
		if cd["slam"] <= 0.0 and d < 7.0:
			w["slam"] = 2.0
		if cd["charge"] <= 0.0 and d > 6.0 and d < 20.0:
			w["charge"] = 2.5
		if w.is_empty():
			think_t = 0.3
			return
		var total:= 0.0
		for k: String in w:
			total += w[k]
		var r:= rng.randf() * total
		for k: String in w:
			r -= w[k]
			if r <= 0.0:
				start_action(k)
				_charge_hit = false
				armor = true
				break
func _done(key: String, cool: float) -> void:
	cd[key] = cool
	hover = false
	armor = false
	_tele = null
	end_action()
	think_t = P["think"] * 1.05 * rng.randf_range(0.8, 1.2)
func _run(dt: float) -> void:
	action_t += dt
	rig.run_amt = move_toward(rig.run_amt, 0.0, dt * 6.0)
	var pierce:= inf_adapted
	match action:
		"swing":
			if action_t < 0.68 and (player.position.y > 1.5 or position.y > 0.5 or speed > 5.4):
				hover = true
				position.y = move_toward(position.y, player.position.y, 34.0 * dt)
				position += flat_dir_to(player.position) * minf((5.0 + speed) * dt, maxf(0.0, dist_to(player) - 2.0))
			face_toward(player.position, dt, 5.0 if action_t < 0.6 else 0.0)
			if action_t < 0.38:
				rig.pose("wheel_brace" if action_t<0.19 else "sword_sink", 18.0)
			elif action_t < 0.7:
				rig.pose("sword_wind", 10.0)
			elif action_t < 0.86:
				rig.pose("sword", 36.0)
			elif action_t < 1.05:
				rig.pose("sword_follow", 12.0)
			else:
				rig.pose(rig.base_pose, 5.0)
			if action_t < 0.7 and fmod(action_t, 0.12) < dt:
				battle.fx.flash(rig.hand_r.global_position, Color(1, 1, 1, 0.6) if not pierce else Color(1, 0.2, 0.2, 0.8), 0.4, 0.2)
			if action_t < 0.7:
				var front:= position + forward() * 2.2
				if _tele == null:
					_tele = battle.fx.telegraph_circle(front, 2.4, 0.2, Color(1, 0.75, 0.2, 0.4) if not pierce else Color(1, 0.1, 0.1, 0.45))
				else:
					_tele["t"] = 0.0
					(_tele["mi"] as MeshInstance3D).global_position = front + Vector3(0, 0.05, 0)
			if at(0.7):
				if dist_to(player) > 4.0 + player.radius:
					contact("speed", "追击")
				battle.enemy_melee(self, {"dmg": 90.0, "range": 4.0, "angle": 130.0, "kind": "blade", "knock": 11.0, "stun": 0.6, "pierce": pierce})
			if action_t >= 1.3:
				_done("swing", 2.6)
		"slam":
			if at(0.0):
				vel.y = 9.0
				var jump:= minf(12.0, dist_to(player) * 1.6)
				vel += flat_dir_to(player.position) * jump
				_slam_at = position + flat_dir_to(player.position) * minf(dist_to(player), jump * 0.55)
				_tele = battle.fx.telegraph_circle(_slam_at, 4.6, 0.2, Color(1, 0.75, 0.2, 0.4))
			if action_t < 0.78 and _tele != null:
				_tele["t"] = 0.0
			if action_t<0.26:
				rig.pose("ascend",18)
			elif action_t<0.67:
				rig.pose("slam_wind",16)
			elif action_t<0.93:
				rig.pose("slam",39)
			else:
				rig.pose("wheel_rise" if action_t<1.18 else rig.base_pose,14)
			if at(0.78):
				battle.enemy_aoe(self, position, 4.6, {"dmg": 75.0, "kind": "slam", "knock": 8.0, "stun": 0.8, "pierce": pierce})
			if action_t >= 1.4:
				_done("slam", 6.0)
		"charge":
			if action_t < 0.5:
				face_toward(player.position, dt, 10.0)
				rig.pose("wheel_brace",14.0)
			elif action_t < 1.4:
				rig.pose("dash", 20.0)
				if speed > 5.4:
					face_toward(player.position, dt, 5.0)
				position += forward() * minf((9.6 + speed) * dt, maxf(0.0, dist_to(player) - 1.3))
				if not _charge_hit and dist_to(player) < radius + player.radius + 0.6:
					_charge_hit = true
					battle.enemy_melee(self, {"dmg": 70.0, "range": 3.0, "angle": 180.0, "kind": "charge", "knock": 13.0, "stun": 0.7, "pierce": pierce})
				if fmod(action_t, 0.08) < dt:
					battle.fx.dust(position + Vector3(0, 0.3, 0))
			if action_t >= 1.7:
				_done("charge", 5.0)
		_:
			_done("swing", 1.0)

var _last_chaser:= Vector3.ZERO
var order:= ""
var order_left:= 0.0
func command(key: String,seconds: float) -> bool:
	if not alive or key not in ["pause","resume","pursue","charge","slam","swing"]:
		return false
	order = "" if key=="resume" else key
	order_left = 0 if order=="" else clampf(seconds,0.5,12)
	think_t = 0
	if key!="resume":
		armor = false
		hover = false
		_tele = null
		end_action()
		vel.x = 0
		vel.z = 0
	return true
func commanded(dt: float) -> bool:
	if order=="":
		return false
	order_left -= dt
	if order_left<=0.0:
		order = ""
		return false
	rig.run_amt = 0
	rig.pose(rig.base_pose,9)
	face_toward(player.position,dt,6)
	if order=="pause":
		return true
	var d:= dist_to(player)
	if order=="pursue" and d<=3.4:
		order = ""
		return false
	var reach:= float({"pursue":3.4,"swing":4.2,"slam":6.7,"charge":20.0}[order])
	if d>reach:
		position += flat_dir_to(player.position)*minf(speed*dt,d-2.65)
		rig.run_amt = 0.9
	elif cd.get(order,0)<=0:
		start_action(order)
		_charge_hit = false
		armor = true
		order = ""
	return true

