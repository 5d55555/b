class_name Fighter
extends Node3D
var battle: Node
var rig: Rig
var display_name:= ""
var team:= 0
var max_hp:= 1000.0
var hp:= 1000.0
var radius:= 0.45
var height:= 1.85
var speed:= 6.0
var vel:= Vector3.ZERO
var yaw:= 0.0
var alive:= true
var hitstun:= 0.0
var invuln:= 0.0
var stunned:= 0.0
var armor:= false
var hover:= false
# Includes aerial pursuit and hovering summons.
const AIR_LIMIT_SCALE:=3.0
var hover_ceiling:=24.0*AIR_LIMIT_SCALE
var supported:= false
var action:= ""
var action_t:= 0.0
var _action_flags:= {}
var dmg_taken_mult:= 1.0
var shadow: MeshInstance3D
func setup_common(b: Node, r: Rig) -> void:
	battle = b
	rig = r
	add_child(rig)
func center() -> Vector3:
	return position + Vector3(0, height * 0.55, 0)
func forward() -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))
func flat_dir_to(p: Vector3) -> Vector3:
	var d:= Vector3(p.x - position.x, 0, p.z - position.z)
	return d.normalized() if d.length_squared() > 0.0001 else forward()
func dist_to(f: Fighter) -> float:
	return Vector2(f.position.x - position.x, f.position.z - position.z).length()
func face_toward(p: Vector3, dt: float, rate:= 14.0) -> void:
	var d:= flat_dir_to(p)
	var target:= atan2(d.x, d.z)
	yaw = lerp_angle(yaw, target, 1.0 - exp(- rate * dt))
func face_now(p: Vector3) -> void:
	var d:= flat_dir_to(p)
	yaw = atan2(d.x, d.z)
func can_act() -> bool:
	return alive and hitstun <= 0.0 and stunned <= 0.0 and action == ""
func start_action(name: String) -> void:
	action = name
	action_t = 0.0
	_action_flags = {}
func end_action() -> void:
	action = ""
	action_t = 0.0
	_action_flags = {}
func at(t_mark: float, key:= "") -> bool:
	var k:= key if key != "" else str(t_mark)
	if action_t >= t_mark and not _action_flags.has(k):
		_action_flags[k] = true
		return true
	return false
func physics(dt: float) -> void:
	position += Vector3(vel.x, 0, vel.z) * dt
	if hover:
		position.y = clampf(position.y + vel.y * dt, 0.0, hover_ceiling)
	elif position.y > 0.0 or vel.y > 0.0:
		vel.y -= 24.0 * dt
		position.y += vel.y * dt
		if position.y <= 0.0:
			position.y = 0.0
			if vel.y < -8.0 and alive:
				battle.fx.dust(position + Vector3(0, 0.2, 0))
			vel.y = 0.0
	var grounded:= position.y <= 0.001 or supported
	var fr:= 7.0 if grounded else 1.2
	var hv:= Vector2(vel.x, vel.z)
	hv = hv.move_toward(Vector2.ZERO, fr * dt * maxf(hv.length(), 4.0))
	vel.x = hv.x
	vel.z = hv.y
	rotation.y = yaw
	if shadow:
		shadow.global_position = Vector3(position.x, 0.03, position.z)
		var s:= clampf(1.0 - position.y * 0.12, 0.4, 1.0) * radius * 2.6
		shadow.scale = Vector3(s, 1, s)
func timers(dt: float) -> void:
	hitstun = maxf(0.0, hitstun - dt)
	invuln = maxf(0.0, invuln - dt)
	if stunned > 0.0:
		stunned = maxf(0.0, stunned - dt)
func apply_damage(dmg: float, knock: Vector3, stun: float) -> bool:
	hp = maxf(0.0, hp - dmg)
	rig.hit_flash(Color(1, 0.85, 0.8), 0.9)
	rig.flinch(knock.normalized() if knock.length() > 0.1 else - forward(), clampf(dmg / 90.0, 0.25, 1.2))
	var interrupted:= false
	if not armor or stun >= 0.9:
		if stun > 0.0:
			hitstun = maxf(hitstun, stun)
			interrupted = true
		vel += knock
	if hp <= 0.0 and alive:
		die()
	return interrupted
func die() -> void:
	alive = false
	end_action()
	rig.pose("down", 8.0)
func is_vulnerable() -> bool:
	return alive and invuln <= 0.0
