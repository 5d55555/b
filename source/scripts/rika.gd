class_name Rika
extends Fighter
const SPEC:= {
	"agito":{"speed":16.5,"height":2.35,"hover":0.25,"radius":0.8},
	"rika": {"reach": 16.0, "cd": 1.7, "dmg": 85.0, "speed": 34.0, "ret": 30.0, "hover": 0.6, "back": 2.4, "side": 1.6, "radius": 0.9, "height": 3.4},
	"dog": {"reach": 18.0, "cd": 1.2, "dmg": 56.0, "speed": 30.0, "hover": 0.0, "back": 1.2, "side": 1.8, "radius": 0.6, "height": 1.2},
	"dogb": {"reach": 18.0, "cd": 1.2, "dmg": 56.0, "speed": 30.0, "hover": 0.0, "back": 1.2, "side": -1.8, "radius": 0.6, "height": 1.2},
	"nue": {"reach": 80.0, "cd": 99.0, "dmg": 120.0, "speed": 46.0, "hover": 7.0, "back": 1.0, "side": 0.0, "radius": 0.8, "height": 1.6},
	"maho": {"reach": 18.0, "cd": 2.2, "dmg": 140.0, "speed": 22.0, "hover": 0.0, "back": 3.2, "side": -2.2, "radius": 1.0, "height": 4.0},
}
var owner_g: Fighter
var target: Fighter
var kind:= "rika"
var S: Dictionary = SPEC["rika"]
var mode:= "follow"
var _t:= 0.0
var _swing_cd:= 1.0
var _hit:= false
var _bob:= 0.0
var fade:= 0.0
var leaving:= false
var life:= -1.0
var untamed:= false
var struck:= false
func setup(b: Node, g: Fighter, kind_name:= "rika") -> void:
	kind = kind_name if SPEC.has(kind_name) else "rika"
	S = SPEC[kind]
	var lite:= Settings.effective_quality() == 0
	setup_common(b, Rig.build_mahoraga(lite) if kind == "maho" else Rig.build_ally(kind, lite))
	display_name = {"agito":"颚吐","rika": "里香", "dog": "玉犬·白", "dogb": "玉犬·黑", "nue": "鵺", "maho": "魔虚罗"} [kind]
	team = 0
	owner_g = g
	max_hp = 1.0
	hp = 1.0
	radius = float(S["radius"])
	height = float(S["height"])
	speed = float(S.get("ret", S["speed"]))
	hover = true
	_swing_cd = 0.6 if kind in ["dog", "dogb"] else 1.0
func center() -> Vector3:
	return position + Vector3(0, 2.0 if kind == "rika" else height * 0.55, 0)
func tick(dt: float) -> void:
	timers(dt)
	_t += dt
	_bob += dt
	if life > 0.0:
		life -= dt
		if life <= 0.0:
			life = 0.0
			leaving = true
	fade = move_toward(fade, 0.0 if leaving else 1.0, dt * 3.0)
	scale = Vector3.ONE * (0.4 + 0.6 * fade)
	_swing_cd -= dt
	if kind=="agito":
		agito_tick(dt)
		return
	if kind == "maho":
		_guardian(dt)
		return
	var g:= owner_g
	var yaw_g: float = (g as Gojo).look_yaw
	var side:= Vector3(- cos(yaw_g), 0, sin(yaw_g))
	var back:= - Vector3(sin(yaw_g), 0, cos(yaw_g))
	var hv:= float(S["hover"])
	var home:= g.position + back * float(S["back"]) - side * float(S["side"]) + Vector3(0, hv + (0.25 * sin(_bob * 2.2) if hv > 0.0 else 0.0), 0)
	if hv <= 0.0:
		home.y = maxf(0.0, g.position.y if (g as Gojo).supported else 0.0)
	match mode:
		"follow":
			var was:= position
			position = position.lerp(home, 1.0 - exp(-6.0 * dt))
			yaw = lerp_angle(yaw, yaw_g, 1.0 - exp(-6.0 * dt))
			rig.run_amt = clampf(was.distance_to(position) / maxf(dt, 0.001) / 8.0, 0.0, 1.0) if hv <= 0.0 else 0.0
			rig.pose(_idle_pose(), 12.0 if kind == "nue" else 6.0)
			if target != null and target.alive and _swing_cd <= 0.0 and not leaving and target.dist_to(g) < float(S["reach"]) and battle.state == "fight" and not battle.roster.court_active() and not (kind == "nue" and struck):
				mode = "lunge"
				_t = 0.0
				_hit = false
		"lunge":
			if target == null or not target.alive:
				mode = "back"
				_t = 0.0
			else:
				face_toward(target.position, dt, 18.0)
				var to:= target.position - position
				var want:= target.position - Vector3(to.x, 0, to.z).normalized() * (2.2 if kind == "rika" else radius + target.radius + 0.6)
				want.y = target.position.y + (0.2 if kind != "nue" else 0.6)
				position = position.move_toward(want, float(S["speed"]) * dt)
				rig.run_amt = 1.0 if kind in ["dog", "dogb", "maho"] else 0.0
				rig.pose(_attack_pose(_t < 0.25), 40.0)
				if not _hit and (position.distance_to(want) < 0.6 or _t > (1.4 if kind == "nue" else 0.45)):
					_hit = true
					battle.roster.ally_swing(self, target)
					if kind == "nue":
						struck = true
						leaving = true
				if _t > float({"maho": 0.9, "nue": 1.6}.get(kind, 0.6)):
					mode = "back"
					_t = 0.0
					_swing_cd = float(S["cd"])
		"back":
			position = position.move_toward(home, float(S.get("ret", S["speed"])) * dt)
			rig.run_amt = 0.8 if hv <= 0.0 else 0.0
			rig.pose(_idle_pose(), 10.0)
			if position.distance_to(home) < 0.8 or _t > 0.8:
				mode = "follow"
		"beam":
			position = position.lerp(g.position + back * 1.6 + Vector3(0, 1.0, 0), 1.0 - exp(-10.0 * dt))
			yaw = lerp_angle(yaw, yaw_g, 1.0 - exp(-12.0 * dt))
			rig.pose("fire", 20.0)
	rotation.y = yaw
	rig.animate(dt)
	if shadow:
		shadow.global_position = Vector3(position.x, 0.03, position.z)
		shadow.scale = Vector3.ONE * (1.8 if kind in ["rika", "maho"] else 1.0) * fade
func _idle_pose() -> String:
	match kind:
		"dog", "dogb":
			return "crawl"
		"nue":
			return "wings_up" if fmod(_bob, 0.56) < 0.28 else "wings"
		"maho":
			return "maho_idle"
	return "idle"
func _attack_pose(wind: bool) -> String:
	match kind:
		"dog", "dogb":
			return "crawl_bite" if not wind else "crawl"
		"nue":
			return "wings_dive"
		"maho":
			return "sword_wind" if wind else "sword"
	return "cleave_wind" if wind else "cleave"

var _flank:= 1.0
var _pivot:= 0.0
var _step_phase:= 0.0
func _guardian(dt: float) -> void:
	var wheel: Node3D = rig.extras["wheel"]
	wheel.rotation.y = lerp_angle(wheel.rotation.y, _step_phase, 1.0-exp(-8.0*dt))
	var start:= position
	if leaving or not is_instance_valid(target) or not target.alive or battle.roster.court_active():
		mode = "hunt"
		rig.pose("maho_idle", 6)
	elif mode == "strike":
		face_toward(target.position,dt,10 if _t < 0.32 else 2)
		rig.pose("sword_sink" if _t<0.14 else ("sword_wind" if _t<0.36 else ("sword" if _t<0.56 else "maho_idle")),22)
		if _t >= 0.38 and not _hit:
			_hit = true
			if forward().dot(flat_dir_to(target.position)) > 0.25 and dist_to(target)<4.25:
				battle.roster.ally_swing(self,target)
				_step_phase += PI/4.0
		if _t >= 0.83:
			mode = "hunt"
			_flank *= -1.0
			_swing_cd = 1.2
			_t = 0.0
	else:
		face_toward(target.position,dt,9.0)
		var d:= dist_to(target)
		var axis:= flat_dir_to(target.position)
		var side:= Vector3(axis.z,0,-axis.x)*_flank
		var delta:= Vector3.ZERO
		if d > 3.45:
			delta = axis * minf(d-2.8, (14.5 if d>8 else 9.0)*dt)
		elif _swing_cd<=0 and forward().dot(axis)>0.78:
			mode = "strike"
			_hit = false
			_t = 0
		elif d < 2.15:
			delta = -axis * minf(2.2-d,6.0*dt)
		else:
			delta = side*dt*2.1
		if dist_to(owner_g)<2.5:
			delta -= flat_dir_to(owner_g.position)*dt*6.0
		_pivot = maxf(0.0,_pivot-dt)
		var next: Vector3 = battle.arena.push_out(position+delta,radius)
		if d>3.45 and ((next-position).dot(axis)<delta.length()*0.3 or _pivot>0):
			if _pivot<=0:
				_pivot = 0.45
			next = battle.arena.push_out(position+(side+axis*0.25)*dt*10.0,radius)
			if next.distance_to(position)<dt:
				_flank *= -1
		position = position.move_toward(next,15.0*dt)
		rig.pose("maho_idle",9)
	position.y = move_toward(position.y,clampf(target.position.y,0,18) if is_instance_valid(target) and dist_to(target)<5 else 0.0,dt*13)
	rig.run_amt = move_toward(rig.run_amt,clampf(position.distance_to(start)/(dt*9+0.0001),0,1),9*dt)
	rig.run_freq = 8.0+rig.run_amt*3
	rotation.y = yaw
	rig.animate(dt)
	if shadow:
		shadow.global_position = Vector3(position.x,0.03,position.z)
		shadow.scale = Vector3(2.1,1,2.1)*fade


# Independent shikigami. All ranges and action timers use battle space/time.
var mend_cd:= 3.5
var cast_t:= 0.0
var spell:= ""
var strikes:= 0
var dealt:= 0.0
var healed:= 0.0
func agito_tick(dt: float) -> void:
	mend_cd = maxf(0,mend_cd-dt)
	if not owner_g.alive or (team==1 and battle.sukuna.reformed) or (team==0 and battle.gojo.kit!="sukuna_megumi"):
		leaving = true
	if not alive or leaving:
		leaving = true
		if fade<=0.0:
			visible = false
			if shadow:
				shadow.hide()
		return
	var moving:= false
	var hurt:= hitstun>0 or stunned>0
	if not hurt and battle.state=="fight" and not battle.roster.court_active():
		if hp<max_hp and _t>1.0:
			hp = minf(max_hp,hp+dt*max_hp*0.047)
		var dest:= target
		var can_mend: bool = owner_g.hp<owner_g.max_hp*0.89 and mend_cd<=0 and not (team==1 and battle.roster.rct_block>0)
		if spell=="mend" or (spell=="" and can_mend):
			dest = owner_g
		if is_instance_valid(dest) and dest.alive:
			var d:= center().distance_to(dest.center())
			var in_heal:= dest==owner_g
			face_toward(dest.position,dt,9.0)
			if spell!="":
				cast_t -= dt
				if cast_t<=0:
					if in_heal:
						if d<5 and can_mend:
							var cap:= owner_g.max_hp
							if team==1:
								cap -= battle.sukuna.soul
							var gain:= maxf(0,minf(cap-owner_g.hp,owner_g.max_hp*0.045))
							owner_g.hp += gain
							healed += gain
							battle.fx.bolt(center(),owner_g.center(),Color("91ffde"),0.22,1.0)
							battle.fx.ring(owner_g.center(),Color("74ffb2"),0.18,2.1,0.5)
							battle.hud.toast("颚吐 · 反转输出 +%d"%roundi(gain))
						mend_cd = 7
					else:
						agito_strike(dest,d)
						_swing_cd = 1.9
					spell = ""
					action = ""
			elif d>(3.7 if in_heal else 3.0) and (in_heal or d>15.0 or strikes%3!=0 or _swing_cd>0):
				var follow:= dest.position-flat_dir_to(dest.position)*2.4
				follow.y = maxf(0.18,dest.position.y+0.22)
				position = position.move_toward(follow,dt*speed)
				moving = true
			elif in_heal or _swing_cd<=0:
				spell = "mend" if in_heal else ("bolt" if strikes%3==0 else "tail")
				cast_t = 0.55 if spell!="tail" else 0.34
				action = spell
				battle.fx.ring(dest.position+Vector3.UP*0.08,Color("81ffbd") if in_heal else Color("a48cff"),1.7,0.18,cast_t)
	elif hurt:
		if spell!="":
			_swing_cd = 0.6
			spell = ""
			action = ""
		_t = 0
	rig.run_amt = move_toward(rig.run_amt,0.8 if moving else 0.0,4.0*dt)
	rig.pose("hit" if hurt else ("sword" if spell=="tail" else "wings"),12)
	if rig.extras.has("serpent"):
		rig.extras.serpent.rotation.y = sin(_bob*3.0)*0.4 if spell!="tail" else -1.4+clampf(1.0-cast_t/0.34,0,1)*3.2
	physics(dt)
	rig.animate(dt)
func agito_strike(dest: Fighter,d: float) -> void:
	strikes += 1
	var spark:= spell=="bolt"
	if d>(17.5 if spark else 4.6):
		return
	var col:= Color("bea4ff")
	if spark:
		battle.fx.bolt(center(),dest.center(),col,0.18,1.8)
		battle.fx.bolt(dest.center()+Vector3.UP*6,dest.center(),Color("ede2ff"),0.22,1.2)
		battle.fx.sparks(dest.center(),col,1.1)
	else:
		battle.fx.slash(center()+forward()*1.5,forward(),col,4.4,0.18,0.28,0.22)
	var hp0:= dest.hp
	var dir:= flat_dir_to(dest.position)
	if team==0:
		battle._deal(dest,102 if spark else 72,"blue",dir*5,0.28,Vector3.INF,0,"颚吐·雷击" if spark else "颚吐·尾击","雷击" if spark else "尾击")
	else:
		battle._hit_player(self,{"kind":"雷击" if spark else "尾击","dmg":50 if spark else 36,"knock":4,"stun":0.22},dir)
	dealt += maxf(0,hp0-dest.hp)

