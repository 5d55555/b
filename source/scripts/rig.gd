class_name Rig
extends Node3D
const UroForm:= preload("res://scripts/uro_form.gd")
const UroSky:= preload("res://scripts/uro_sky.gd")
const Nanami=preload("res://scripts/nanami.gd")
const Miwa=preload("res://scripts/miwa.gd")
var garment:={}
var gear_nodes: Array[Node3D]=[]
var sky_effect: UroSky
var _hair_time:=0.0
var _hair_flow:=Vector3.ZERO
var _hair_origin:=Vector3.INF

# Use actual world displacement, including strafing, knockback and vertical
# motion. Ignore spawn / replay cuts. Project drag onto each animated parent.
func _hair_motion(dt:float)->void:
	if dt<=0 or not is_inside_tree():return
	_hair_time+=dt
	var pos:=global_position
	if _hair_origin==Vector3.INF or dt>0.20 or pos.distance_squared_to(_hair_origin)>16.0:
		_hair_flow=Vector3.ZERO
	else:
		var travel:=((pos-_hair_origin)/dt).limit_length(32.0)
		_hair_flow=_hair_flow.lerp(travel,1.0-exp(-11.0*dt))
	_hair_origin=pos

func _drag(local:Vector3,phase:float)->Vector2:
	var speed:=minf(1.0,local.length()/17.0)
	var angle:=Vector2(local.z,-local.x)*0.028
	var flutter:=Vector2(sin(12.1*_hair_time+phase),cos(9.9*_hair_time+phase))
	# Falling lifts the tips, rising stretches the hair below its roots.
	angle*=clampf(1.0-local.y*0.018,0.65,1.4)
	angle.x+=clampf(-local.y*0.014,-0.055,0.31)
	return angle+flutter*speed*0.047

const JOINTS:= ["hips", "spine", "head", "sh_l", "el_l", "sh_r", "el_r", "hip_l", "kn_l", "hip_r", "kn_r"]
const POSES:= {
	"slip_left": {"hips": Vector3(0, 16, -5), "spine": Vector3(18, -30, -13), "head": Vector3(-14, 12, 10), "sh_l": Vector3(-48, -13, 23), "el_l": Vector3(-107, 0, 0), "sh_r": Vector3(-32, 18, -18), "el_r": Vector3(-124, 0, 0), "hip_l": Vector3(-34, 0, 10), "kn_l": Vector3(36, 0, 0), "hip_r": Vector3(5, 0, -8), "kn_r": Vector3(22, 0, 0)},
	"slip_right": {"hips": Vector3(0, -16, 5), "spine": Vector3(18, 30, 13), "head": Vector3(-14, -12, -10), "sh_l": Vector3(-32, -18, 18), "el_l": Vector3(-124, 0, 0), "sh_r": Vector3(-48, 13, -23), "el_r": Vector3(-107, 0, 0), "hip_l": Vector3(5, 0, 8), "kn_l": Vector3(22, 0, 0), "hip_r": Vector3(-34, 0, -10), "kn_r": Vector3(36, 0, 0)},
	"body_hook": {"hips": Vector3(0, 24, 3), "spine": Vector3(19, 34, -12), "head": Vector3(-11, -39, 10), "sh_l": Vector3(-46, -17, 23), "el_l": Vector3(-104, 0, 0), "sh_r": Vector3(-65, -7, -28), "el_r": Vector3(-46, 36, 10), "hip_l": Vector3(-43, 0, 12), "kn_l": Vector3(39, 0, 0), "hip_r": Vector3(14, 0, -10), "kn_r": Vector3(21, 0, 0)},
	"rising_strike": {"hips": Vector3(0, 19, 3), "spine": Vector3(-9, 22, -8), "head": Vector3(1, -33, 3), "sh_l": Vector3(-37, -5, 16), "el_l": Vector3(-103, 0, 0), "sh_r": Vector3(-101, 5, -16), "el_r": Vector3(-55, 11, 1), "hip_l": Vector3(-31, 0, 7), "kn_l": Vector3(27, 0, 0), "hip_r": Vector3(17, 0, -8), "kn_r": Vector3(13, 0, 0)},
	"palm_recoil": {"hips": Vector3(0, 5, 0), "spine": Vector3(-5, -9, 2), "head": Vector3(6, 8, 0), "sh_l": Vector3(-65, -8, 25), "el_l": Vector3(-42, 0, 0), "sh_r": Vector3(-62, 0, -26), "el_r": Vector3(-53, 0, 0), "hip_l": Vector3(-38, 0, 8), "kn_l": Vector3(42, 0, 0), "hip_r": Vector3(3, 0, -8), "kn_r": Vector3(19, 0, 0)},
	"knee_drive": {"hips": Vector3(0, -11, -4), "spine": Vector3(-6, 21, 4), "head": Vector3(6, -10, -4), "sh_l": Vector3(-42, -16, 27), "el_l": Vector3(-108, 0, 0), "sh_r": Vector3(-32, 4, -43), "el_r": Vector3(-87, 0, 0), "hip_l": Vector3(0, 0, 4), "kn_l": Vector3(18, 0, 0), "hip_r": Vector3(-107, 0, -14), "kn_r": Vector3(112, 0, 0)},
	"kick_recover": {"hips": Vector3(0, 7, 3), "spine": Vector3(13, -16, 3), "head": Vector3(-10, 11, 3), "sh_l": Vector3(-49, 3, 14), "el_l": Vector3(-86, 0, 0), "sh_r": Vector3(-19, 0, -27), "el_r": Vector3(-71, 0, 0), "hip_l": Vector3(-20, 0, 7), "kn_l": Vector3(32, 0, 0), "hip_r": Vector3(-62, 7, -14), "kn_r": Vector3(69, 0, 0)},
	"cross_block": {"hips": Vector3(0, -13, 1), "spine": Vector3(8, 18, 0), "head": Vector3(-3, 0, 0), "sh_l": Vector3(-67, -6, -23), "el_l": Vector3(-74, -8, 8), "sh_r": Vector3(-53, 7, 29), "el_r": Vector3(-99, 10, 6), "hip_l": Vector3(-35, 0, 8), "kn_l": Vector3(46, 0, 0), "hip_r": Vector3(8, 0, -8), "kn_r": Vector3(20, 0, 0)},
	"ascend": {"hips": Vector3(0, 14, -6), "spine": Vector3(13, -26, 6), "head": Vector3(-23, 8, 0), "sh_l": Vector3(-129, 0, 35), "el_l": Vector3(-20, 0, 0), "sh_r": Vector3(28, 0, -31), "el_r": Vector3(-51, 0, 0), "hip_l": Vector3(-72, 0, 10), "kn_l": Vector3(84, 0, 0), "hip_r": Vector3(28, 0, -5), "kn_r": Vector3(26, 0, 0)},
	"drop": {"hips": Vector3(0, -9, 3), "spine": Vector3(15, 21, -5), "head": Vector3(7, -12, 0), "sh_l": Vector3(-23, 0, 69), "el_l": Vector3(-18, 0, 0), "sh_r": Vector3(13, 0, -74), "el_r": Vector3(-22, 0, 0), "hip_l": Vector3(-20, 0, 8), "kn_l": Vector3(28, 0, 0), "hip_r": Vector3(-47, 0, -12), "kn_r": Vector3(67, 0, 0)},
	"touchdown": {"hips": Vector3(0, 11, 0), "spine": Vector3(30, -24, -12), "head": Vector3(-15, 14, 6), "sh_l": Vector3(-31, 0, 51), "el_l": Vector3(-32, 0, 0), "sh_r": Vector3(9, 0, -11), "el_r": Vector3(-17, 0, 0), "hip_l": Vector3(-60, 0, 10), "kn_l": Vector3(69, 0, 0), "hip_r": Vector3(-29, 0, -13), "kn_r": Vector3(72, 0, 0)},
	"pull_blue": {"hips": Vector3(0, -14, 0), "spine": Vector3(4, -19, 8), "head": Vector3(-6, 25, -4), "sh_l": Vector3(-58, -14, 14), "el_l": Vector3(-71, -18, 4), "sh_r": Vector3(-22, 6, -19), "el_r": Vector3(-88, 0, 0), "hip_l": Vector3(-28, 0, 12), "kn_l": Vector3(30, 0, 0), "hip_r": Vector3(18, 0, -8), "kn_r": Vector3(11, 0, 0)},
	"prime_red": {"hips": Vector3(0, -20, -2), "spine": Vector3(-2, -17, 6), "head": Vector3(-3, 31, -3), "sh_l": Vector3(-66, 0, 28), "el_l": Vector3(-44, 0, 0), "sh_r": Vector3(-37, 5, -33), "el_r": Vector3(-99, 0, 0), "hip_l": Vector3(6, 0, 8), "kn_l": Vector3(17, 0, 0), "hip_r": Vector3(-25, 0, -8), "kn_r": Vector3(25, 0, 0)},
	"dual_orbit": {"hips": Vector3(0, 12, 0), "spine": Vector3(-6, -23, 0), "head": Vector3(-8, 11, 0), "sh_l": Vector3(-69, -11, 54), "el_l": Vector3(-41, 0, 0), "sh_r": Vector3(-54, 6, -55), "el_r": Vector3(-65, 0, 0), "hip_l": Vector3(-25, 0, 9), "kn_l": Vector3(31, 0, 0), "hip_r": Vector3(0, 0, -8), "kn_r": Vector3(12, 0, 0)},
	"converge": {"hips": Vector3(0, -6, 0), "spine": Vector3(14, 11, -3), "head": Vector3(-13, -5, 0), "sh_l": Vector3(-56, -10, -11), "el_l": Vector3(-52, 0, 0), "sh_r": Vector3(-66, 12, 17), "el_r": Vector3(-36, 0, 0), "hip_l": Vector3(-38, 0, 10), "kn_l": Vector3(41, 0, 0), "hip_r": Vector3(11, 0, -8), "kn_r": Vector3(12, 0, 0)},
	"fuga_ignite": {"hips": Vector3(0, -6, 0), "spine": Vector3(7, -6, 0), "head": Vector3(9, 12, -2), "sh_l": Vector3(-56, 0, -30), "el_l": Vector3(-68, 0, 0), "sh_r": Vector3(-72, 0, 30), "el_r": Vector3(-66, 0, 0), "hip_l": Vector3(-16, 0, 9), "kn_l": Vector3(22, 0, 0), "hip_r": Vector3(10, 0, -9), "kn_r": Vector3(16, 0, 0)},
	"draw_fire": {"hips": Vector3(0, -22, -2), "spine": Vector3(-2, -32, 3), "head": Vector3(0, 54, -3), "sh_l": Vector3(-84, 38, 0), "el_l": Vector3(-22, 0, 0), "sh_r": Vector3(-22, 42, -82), "el_r": Vector3(-126, 0, 0), "hip_l": Vector3(-28, 16, 12), "kn_l": Vector3(32, 0, 0), "hip_r": Vector3(16, -10, -12), "kn_r": Vector3(20, 0, 0)},
	"release_fire": {"hips": Vector3(0, -26, -2), "spine": Vector3(-5, -40, 4), "head": Vector3(0, 66, -4), "sh_l": Vector3(-95, 56, 4), "el_l": Vector3(-3, 0, 0), "sh_r": Vector3(-8, -12, -94), "el_r": Vector3(-44, 0, 0), "hip_l": Vector3(-30, 18, 13), "kn_l": Vector3(30, 0, 0), "hip_r": Vector3(20, -10, -13), "kn_r": Vector3(18, 0, 0)},
	"enmaten": {"hips": Vector3(0, -4, 0), "spine": Vector3(-3, 4, 0), "head": Vector3(-6, 0, 0), "sh_l": Vector3(-64, 0, -32), "el_l": Vector3(-74, 0, 0), "sh_r": Vector3(-64, 0, 32), "el_r": Vector3(-74, 0, 0), "hip_l": Vector3(-10, 0, 10), "kn_l": Vector3(14, 0, 0), "hip_r": Vector3(8, 0, -10), "kn_r": Vector3(12, 0, 0)},
	"world_point": {"hips": Vector3(0, -18, 0), "spine": Vector3(6, -24, 3), "head": Vector3(-4, 22, 0), "sh_r": Vector3(-90, -6, 6), "el_r": Vector3(-4, 0, 0), "sh_l": Vector3(-52, 0, -24), "el_l": Vector3(-86, 0, 0), "hip_l": Vector3(-24, 0, 9), "kn_l": Vector3(26, 0, 0), "hip_r": Vector3(16, 0, -9), "kn_r": Vector3(14, 0, 0)},
	"gavel_raise": {"hips": Vector3(0, 10, 0), "spine": Vector3(-12, 16, -3), "head": Vector3(-8, -12, 0), "sh_r": Vector3(-158, 0, -14), "el_r": Vector3(-28, 0, 0), "sh_l": Vector3(-18, 0, 18), "el_l": Vector3(-42, 0, 0), "hip_l": Vector3(-18, 0, 7), "kn_l": Vector3(22, 0, 0), "hip_r": Vector3(10, 0, -7), "kn_r": Vector3(16, 0, 0)},
	"gavel_court": {"hips": Vector3(0, -12, 0), "spine": Vector3(22, -16, 3), "head": Vector3(-6, 12, 0), "sh_r": Vector3(-68, 0, 10), "el_r": Vector3(-18, 0, 0), "sh_l": Vector3(-14, 0, 26), "el_l": Vector3(-36, 0, 0), "hip_l": Vector3(-32, 0, 8), "kn_l": Vector3(36, 0, 0), "hip_r": Vector3(18, 0, -8), "kn_r": Vector3(16, 0, 0)},
	"trumpet_call": {"hips": Vector3(0, -4, 0), "spine": Vector3(-10, 4, 0), "head": Vector3(-16, 0, 0), "sh_l": Vector3(-98, 0, -26), "el_l": Vector3(-96, 0, 0), "sh_r": Vector3(-104, 0, 26), "el_r": Vector3(-102, 0, 0), "hip_l": Vector3(-14, 0, 6), "kn_l": Vector3(24, 0, 0), "hip_r": Vector3(-6, 0, -6), "kn_r": Vector3(18, 0, 0)},
	"boogie_clap": {"hips": Vector3(0, -10, 0), "spine": Vector3(8, 14, -4), "head": Vector3(-4, -10, 3), "sh_l": Vector3(-70, 0, -24), "el_l": Vector3(-68, 0, 0), "sh_r": Vector3(-74, 0, 34), "el_r": Vector3(-64, 0, 0), "hip_l": Vector3(-26, 0, 14), "kn_l": Vector3(34, 0, 0), "hip_r": Vector3(12, 0, -14), "kn_r": Vector3(24, 0, 0)},
	"piercing_blood": {"hips": Vector3(0, -8, 0), "spine": Vector3(12, 8, 0), "head": Vector3(-8, 0, 0), "sh_l": Vector3(-86, 0, -15), "el_l": Vector3(-8, 0, 0), "sh_r": Vector3(-86, 0, 15), "el_r": Vector3(-8, 0, 0), "hip_l": Vector3(-32, 0, 10), "kn_l": Vector3(34, 0, 0), "hip_r": Vector3(20, 0, -10), "kn_r": Vector3(16, 0, 0)},
	"iai_draw": {"hips": Vector3(0, 26, -4), "spine": Vector3(26, 36, -8), "head": Vector3(-16, -48, 6), "sh_r": Vector3(-34, 18, 36), "el_r": Vector3(-92, 0, 0), "sh_l": Vector3(-42, 0, 24), "el_l": Vector3(-78, 0, 0), "hip_l": Vector3(-46, 0, 12), "kn_l": Vector3(58, 0, 0), "hip_r": Vector3(12, 0, -12), "kn_r": Vector3(44, 0, 0)},
	"iai_slash": {"hips": Vector3(0, -28, 4), "spine": Vector3(18, -44, 6), "head": Vector3(-8, 38, -4), "sh_r": Vector3(-74, -22, -62), "el_r": Vector3(-10, 0, 0), "sh_l": Vector3(-18, 0, 48), "el_l": Vector3(-44, 0, 0), "hip_l": Vector3(-52, 0, 12), "kn_l": Vector3(52, 0, 0), "hip_r": Vector3(28, 0, -12), "kn_r": Vector3(22, 0, 0)},
	"spear_thrust": {"hips": Vector3(0, -20, 0), "spine": Vector3(22, -28, 4), "head": Vector3(-12, 24, 0), "sh_r": Vector3(-94, -8, 4), "el_r": Vector3(-4, 0, 0), "sh_l": Vector3(24, 0, 34), "el_l": Vector3(-52, 0, 0), "hip_l": Vector3(28, 0, 8), "kn_l": Vector3(18, 0, 0), "hip_r": Vector3(-46, 0, -8), "kn_r": Vector3(48, 0, 0)},
	"shadow_dog": {"hips": Vector3(0, -6, 0), "spine": Vector3(6, 6, 0), "head": Vector3(4, -4, 0), "sh_l": Vector3(-66, 0, -28), "el_l": Vector3(-72, 0, 0), "sh_r": Vector3(-66, 0, 28), "el_r": Vector3(-72, 0, 0), "hip_l": Vector3(-16, 0, 10), "kn_l": Vector3(22, 0, 0), "hip_r": Vector3(10, 0, -10), "kn_r": Vector3(16, 0, 0)},
	"shadow_bird": {"hips": Vector3(0, -4, 0), "spine": Vector3(-4, 4, 0), "head": Vector3(-6, -3, 0), "sh_l": Vector3(-82, -12, -36), "el_l": Vector3(-64, 0, 0), "sh_r": Vector3(-82, 12, 36), "el_r": Vector3(-64, 0, 0), "hip_l": Vector3(-14, 0, 9), "kn_l": Vector3(18, 0, 0), "hip_r": Vector3(8, 0, -9), "kn_r": Vector3(14, 0, 0)},
	"shadow_elephant": {"hips": Vector3(0, -8, 0), "spine": Vector3(10, 8, 0), "head": Vector3(8, -6, 0), "sh_l": Vector3(-62, 0, -24), "el_l": Vector3(-56, 0, 0), "sh_r": Vector3(-74, 0, 28), "el_r": Vector3(-62, 0, 0), "hip_l": Vector3(-22, 0, 11), "kn_l": Vector3(28, 0, 0), "hip_r": Vector3(12, 0, -11), "kn_r": Vector3(18, 0, 0)},
	"wheel_brace": {"hips": Vector3(0, -20, -5), "spine": Vector3(28, 34, 8), "head": Vector3(-15, -15, 1), "sh_l": Vector3(-86, 0, 12), "el_l": Vector3(-62, 0, 0), "sh_r": Vector3(34, 0, -60), "el_r": Vector3(-52, 0, 0), "hip_l": Vector3(-48, 0, 15), "kn_l": Vector3(54, 0, 0), "hip_r": Vector3(2, 0, -15), "kn_r": Vector3(30, 0, 0)},
	"wheel_rise": {"hips": Vector3(0, 12, 0), "spine": Vector3(24, -25, -8), "head": Vector3(-17, 12, 0), "sh_l": Vector3(-56, -2, 25), "el_l": Vector3(-49, 0, 0), "sh_r": Vector3(-11, -4, -26), "el_r": Vector3(-28, 0, 0), "hip_l": Vector3(6, 0, 13), "kn_l": Vector3(22, 0, 0), "hip_r": Vector3(-41, 0, -12), "kn_r": Vector3(45, 0, 0)},
	"voice_focus": {"hips": Vector3(0, 10, 0), "spine": Vector3(-8, -15, 4), "head": Vector3(-3, 8, 0), "sh_l": Vector3(-21, 0, 18), "el_l": Vector3(-58, 0, 0), "sh_r": Vector3(-50, 15, 21), "el_r": Vector3(-96, 18, 0), "hip_l": Vector3(-14, 0, 5), "kn_l": Vector3(16, 0, 0), "hip_r": Vector3(5, 0, -6), "kn_r": Vector3(7, 0, 0)},
	"voice_burst": {"hips": Vector3(0, 12, 0), "spine": Vector3(19, 11, 2), "head": Vector3(-20, -15, -2), "sh_l": Vector3(5, 0, 37), "el_l": Vector3(-19, 0, 0), "sh_r": Vector3(-17, 0, -53), "el_r": Vector3(-25, 0, 0), "hip_l": Vector3(-28, 0, 10), "kn_l": Vector3(30, 0, 0), "hip_r": Vector3(14, 0, -8), "kn_r": Vector3(15, 0, 0)},
	"coil_r": {"hips": Vector3(0, 18, 0), "spine": Vector3(12, 16, -7), "sh_r": Vector3(-6, -12, -32), "el_r": Vector3(-110, 0, 0), "sh_l": Vector3(-62, 6, 20), "el_l": Vector3(-108, 0, 0), "hip_l": Vector3(-14, 0, 8), "kn_l": Vector3(24, 0, 0), "hip_r": Vector3(8, 0, -8), "kn_r": Vector3(32, 0, 0), "head": Vector3(-8, -28, 0)},
	"coil_l": {"hips": Vector3(0, -18, 0), "spine": Vector3(12, -16, 7), "sh_l": Vector3(-6, 12, 32), "el_l": Vector3(-110, 0, 0), "sh_r": Vector3(-62, -6, -20), "el_r": Vector3(-108, 0, 0), "hip_r": Vector3(-14, 0, -8), "kn_r": Vector3(24, 0, 0), "hip_l": Vector3(8, 0, 8), "kn_l": Vector3(32, 0, 0), "head": Vector3(-8, 28, 0)},
	"hook": {"hips": Vector3(0, 22, 0), "spine": Vector3(13, 24, 9), "sh_r": Vector3(-86, 28, -22), "el_r": Vector3(-24, 52, 8), "sh_l": Vector3(-56, 0, 22), "el_l": Vector3(-108, 0, 0), "hip_l": Vector3(-24, 0, 12), "kn_l": Vector3(32, 0, 0), "hip_r": Vector3(14, 0, -10), "kn_r": Vector3(18, 0, 0), "head": Vector3(-6, -34, 0)},
	"brace": {"hips": Vector3(0, -4, 0), "spine": Vector3(-15, 4, 0), "sh_r": Vector3(-18, 0, -32), "sh_l": Vector3(-18, 0, 32), "el_r": Vector3(-118, 0, 0), "el_l": Vector3(-118, 0, 0), "hip_l": Vector3(-46, 0, 10), "kn_l": Vector3(64, 0, 0), "hip_r": Vector3(-10, 0, -10), "kn_r": Vector3(36, 0, 0), "head": Vector3(8, 0, 0)},
	"idle": {"hips": Vector3(0, -8, 0), "spine": Vector3(4, 10, 0), "sh_l": Vector3(-28, 4, 14), "el_l": Vector3(-82, 0, 0), "sh_r": Vector3(-34, -4, -14), "el_r": Vector3(-86, 0, 0), "hip_l": Vector3(-10, 0, 5), "kn_l": Vector3(16, 0, 0), "hip_r": Vector3(8, 0, -5), "kn_r": Vector3(12, 0, 0), "head": Vector3(-3, -6, 0)},
	"pocket": {"hips": Vector3(0, -6, 0), "spine": Vector3(-2, 6, -2), "sh_l": Vector3(15, 0, 11), "el_l": Vector3(-32, 0, 0), "sh_r": Vector3(15, 0, -11), "el_r": Vector3(-32, 0, 0), "head": Vector3(-5, -4, 2), "hip_l": Vector3(-4, 0, 4), "kn_l": Vector3(6, 0, 0), "hip_r": Vector3(4, 0, -4)},
	"relaxed": {"hips": Vector3(0, -5, 0), "spine": Vector3(1, 5, 0), "sh_l": Vector3(-7, 0, 16), "el_l": Vector3(-22, 0, 0), "sh_r": Vector3(-7, 0, -16), "el_r": Vector3(-22, 0, 0), "head": Vector3(-5, -3, 0), "hip_l": Vector3(-5, 0, 6), "kn_l": Vector3(8, 0, 0), "hip_r": Vector3(5, 0, -6), "kn_r": Vector3(6, 0, 0)},
	"punch_r": {"hips": Vector3(0, 16, 0), "spine": Vector3(11, 28, 4), "head": Vector3(-7, -34, 0), "sh_r": Vector3(-92, 4, 0), "el_r": Vector3(-3, 0, 0), "sh_l": Vector3(-42, 0, 22), "el_l": Vector3(-102, 0, 0), "hip_l": Vector3(-30, 0, 4), "kn_l": Vector3(26, 0, 0), "hip_r": Vector3(22, 0, -4), "kn_r": Vector3(10, 0, 0)},
	"punch_l": {"hips": Vector3(0, -16, 0), "spine": Vector3(11, -28, -4), "head": Vector3(-7, 34, 0), "sh_l": Vector3(-92, -4, 0), "el_l": Vector3(-3, 0, 0), "sh_r": Vector3(-42, 0, -22), "el_r": Vector3(-102, 0, 0), "hip_r": Vector3(-30, 0, -4), "kn_r": Vector3(26, 0, 0), "hip_l": Vector3(22, 0, 4), "kn_l": Vector3(10, 0, 0)},
	"kick": {"hips": Vector3(0, -14, -8), "spine": Vector3(-18, 12, 8), "head": Vector3(6, -10, -4), "hip_r": Vector3(-102, 0, -6), "kn_r": Vector3(4, 0, 0), "hip_l": Vector3(12, 0, 6), "kn_l": Vector3(22, 0, 0), "sh_l": Vector3(-34, 0, 60), "sh_r": Vector3(-22, 0, -58), "el_l": Vector3(-46, 0, 0), "el_r": Vector3(-46, 0, 0)},
	"palm": {"hips": Vector3(0, -4, 0), "spine": Vector3(19, 4, 0), "head": Vector3(-10, 0, 0), "sh_l": Vector3(-86, 0, -9), "el_l": Vector3(-5, 0, 0), "sh_r": Vector3(-86, 0, 9), "el_r": Vector3(-5, 0, 0), "hip_l": Vector3(-36, 0, 6), "kn_l": Vector3(32, 0, 0), "hip_r": Vector3(24, 0, -6), "kn_r": Vector3(14, 0, 0)},
	"cast_r": {"hips": Vector3(0, -8, 0), "spine": Vector3(5, -18, 0), "sh_r": Vector3(-88, 0, 7), "el_r": Vector3(-5, 0, 0), "sh_l": Vector3(10, 0, 14), "el_l": Vector3(-24, 0, 0), "head": Vector3(-5, 16, 0), "hip_l": Vector3(-12, 0, 5), "kn_l": Vector3(16, 0, 0), "hip_r": Vector3(8, 0, -5)},
	"charge": {"spine": Vector3(-8, 0, 0), "sh_l": Vector3(-74, 0, 48), "el_l": Vector3(-28, 0, 0), "sh_r": Vector3(-74, 0, -48), "el_r": Vector3(-28, 0, 0), "head": Vector3(-10, 0, 0), "hip_l": Vector3(-15, 0, 11), "hip_r": Vector3(14, 0, -11), "kn_l": Vector3(22, 0, 0), "kn_r": Vector3(14, 0, 0)},
	"fire": {"spine": Vector3(15, 0, 0), "head": Vector3(-8, 0, 0), "sh_l": Vector3(-88, 0, -13), "el_l": Vector3(-2, 0, 0), "sh_r": Vector3(-88, 0, 13), "el_r": Vector3(-2, 0, 0), "hip_l": Vector3(-34, 0, 6), "kn_l": Vector3(30, 0, 0), "hip_r": Vector3(26, 0, -6), "kn_r": Vector3(12, 0, 0)},
	"sign": {"hips": Vector3(0, -6, 0), "spine": Vector3(-3, 6, 0), "sh_r": Vector3(-66, 0, -28), "el_r": Vector3(-104, 0, 0), "sh_l": Vector3(6, 0, 10), "el_l": Vector3(-18, 0, 0), "head": Vector3(-7, -4, 0)},
	"hands_sign": {"spine": Vector3(4, 0, 0), "sh_l": Vector3(-68, 0, -30), "el_l": Vector3(-66, 0, 0), "sh_r": Vector3(-68, 0, 30), "el_r": Vector3(-66, 0, 0), "head": Vector3(6, 0, 0), "hip_l": Vector3(-8, 0, 9), "kn_l": Vector3(12, 0, 0), "hip_r": Vector3(8, 0, -9), "kn_r": Vector3(10, 0, 0)},
	"block": {"sh_r": Vector3(-94, 0, -8), "el_r": Vector3(-30, 0, 0), "sh_l": Vector3(8, 0, 12), "el_l": Vector3(-28, 0, 0), "spine": Vector3(4, -14, 0), "head": Vector3(-4, 12, 0), "hip_l": Vector3(-12, 0, 6), "kn_l": Vector3(18, 0, 0)},
	"heal": {"sh_l": Vector3(-22, 0, 44), "el_l": Vector3(-34, 0, 0), "sh_r": Vector3(-22, 0, -44), "el_r": Vector3(-34, 0, 0), "head": Vector3(-20, 0, 0), "spine": Vector3(-10, 0, 0), "kn_l": Vector3(10, 0, 0), "kn_r": Vector3(10, 0, 0)},
	"hit": {"spine": Vector3(-26, 0, 4), "head": Vector3(20, 0, -4), "sh_l": Vector3(-38, 0, 52), "sh_r": Vector3(-32, 0, -54), "el_l": Vector3(-34, 0, 0), "el_r": Vector3(-34, 0, 0), "hip_l": Vector3(-24, 0, 4), "kn_l": Vector3(34, 0, 0), "hip_r": Vector3(10, 0, -4), "kn_r": Vector3(18, 0, 0)},
	"stun": {"spine": Vector3(-12, 0, 0), "head": Vector3(-30, 0, 4), "sh_l": Vector3(6, 0, 10), "sh_r": Vector3(6, 0, -10), "el_l": Vector3(-10, 0, 0), "el_r": Vector3(-10, 0, 0), "kn_l": Vector3(18, 0, 0), "kn_r": Vector3(18, 0, 0)},
	"dash": {"spine": Vector3(32, 0, 0), "head": Vector3(-18, 0, 0), "sh_l": Vector3(40, 0, 16), "sh_r": Vector3(40, 0, -16), "el_l": Vector3(-60, 0, 0), "el_r": Vector3(-60, 0, 0), "hip_l": Vector3(-44, 0, 4), "kn_l": Vector3(56, 0, 0), "hip_r": Vector3(28, 0, -4), "kn_r": Vector3(44, 0, 0)},
	"flick": {"hips": Vector3(0, 10, 0), "spine": Vector3(7, 34, 0), "head": Vector3(-4, -32, 0), "sh_r": Vector3(-80, 0, -70), "el_r": Vector3(-6, 0, 0), "sh_l": Vector3(-12, 0, 22), "el_l": Vector3(-44, 0, 0)},
	"flick2": {"hips": Vector3(0, -10, 0), "spine": Vector3(7, -34, 0), "head": Vector3(-4, 32, 0), "sh_r": Vector3(-82, 0, 32), "el_r": Vector3(-5, 0, 0), "sh_l": Vector3(-12, 0, 22), "el_l": Vector3(-44, 0, 0)},
	"cleave_gather": {"hips": Vector3(0, 10, 0), "spine": Vector3(8, 12, 0), "sh_r": Vector3(-38, 0, -26), "el_r": Vector3(-84, 0, 0), "sh_l": Vector3(-38, 0, 26), "el_l": Vector3(-76, 0, 0), "head": Vector3(6, -10, 0), "hip_l": Vector3(-20, 0, 9), "kn_l": Vector3(28, 0, 0), "hip_r": Vector3(10, 0, -9), "kn_r": Vector3(24, 0, 0)},
	"cleave_wind": {"hips": Vector3(0, 18, 0), "spine": Vector3(-10, 28, -4), "sh_r": Vector3(-156, 0, -46), "el_r": Vector3(-104, 0, 0), "sh_l": Vector3(-58, 0, 34), "el_l": Vector3(-66, 0, 0), "head": Vector3(-2, -28, 0), "hip_l": Vector3(-34, 0, 13), "kn_l": Vector3(32, 0, 0), "hip_r": Vector3(16, 0, -14), "kn_r": Vector3(28, 0, 0)},
	"cleave": {"hips": Vector3(0, -20, 0), "spine": Vector3(18, -32, 4), "sh_r": Vector3(-70, 0, 44), "el_r": Vector3(-20, 0, 0), "sh_l": Vector3(-16, 0, 54), "el_l": Vector3(-50, 0, 0), "head": Vector3(-2, 28, 0), "hip_l": Vector3(-48, 0, 14), "kn_l": Vector3(46, 0, 0), "hip_r": Vector3(28, 0, -14), "kn_r": Vector3(14, 0, 0)},
	"cleave_follow": {"hips": Vector3(0, -26, 0), "spine": Vector3(22, -38, 5), "sh_r": Vector3(-44, 0, 68), "el_r": Vector3(-16, 0, 0), "sh_l": Vector3(-8, 0, 46), "el_l": Vector3(-42, 0, 0), "head": Vector3(-2, 30, 0), "hip_l": Vector3(-42, 0, 13), "kn_l": Vector3(48, 0, 0), "hip_r": Vector3(24, 0, -13), "kn_r": Vector3(18, 0, 0)},
	"bow": {"hips": Vector3(0, -28, -3), "spine": Vector3(-3, -42, 4), "head": Vector3(2, 70, -4), "sh_l": Vector3(-90, 58, 0), "el_l": Vector3(-2, 0, 0), "sh_r": Vector3(-12, 48, -86), "el_r": Vector3(-142, 0, 0), "hip_l": Vector3(-32, 20, 14), "kn_l": Vector3(34, 0, 0), "hip_r": Vector3(18, -12, -14), "kn_r": Vector3(22, 0, 0)},
	"summon": {"sh_l": Vector3(-84, 0, -18), "el_l": Vector3(-24, 0, 0), "sh_r": Vector3(-84, 0, 18), "el_r": Vector3(-24, 0, 0), "head": Vector3(10, 0, 0), "spine": Vector3(8, 0, 0), "hip_l": Vector3(-14, 0, 9), "kn_l": Vector3(18, 0, 0), "hip_r": Vector3(10, 0, -9), "kn_r": Vector3(16, 0, 0)},
	"chant": {"sh_r": Vector3(-74, 0, -12), "el_r": Vector3(-76, 0, 0), "sh_l": Vector3(-12, 0, 34), "el_l": Vector3(-34, 0, 0), "head": Vector3(-12, 0, 0), "spine": Vector3(-8, 0, 0)},
	"maho_idle": {"hips": Vector3(0, -6, 0), "spine": Vector3(10, 6, 0), "head": Vector3(-6, -4, 0), "sh_l": Vector3(-20, 0, 26), "el_l": Vector3(-42, 0, 0), "sh_r": Vector3(-24, 0, -26), "el_r": Vector3(-32, 0, 0), "hip_l": Vector3(-14, 0, 9), "kn_l": Vector3(18, 0, 0), "hip_r": Vector3(-10, 0, -9), "kn_r": Vector3(16, 0, 0)},
	"sword_sink": {"hips": Vector3(0, 12, 0), "spine": Vector3(8, 22, 0), "sh_r": Vector3(-48, 0, -46), "el_r": Vector3(-62, 0, 0), "sh_l": Vector3(-34, 0, 34), "el_l": Vector3(-56, 0, 0), "head": Vector3(0, -12, 0), "hip_l": Vector3(-32, 0, 9), "kn_l": Vector3(36, 0, 0), "hip_r": Vector3(-18, 0, -9), "kn_r": Vector3(34, 0, 0)},
	"sword_wind": {"hips": Vector3(0, 24, 0), "spine": Vector3(-10, 40, -4), "sh_r": Vector3(-156, 0, -52), "el_r": Vector3(-28, 0, 0), "sh_l": Vector3(-48, 0, 40), "el_l": Vector3(-58, 0, 0), "head": Vector3(-2, -24, 0), "hip_l": Vector3(-32, 0, 11), "kn_l": Vector3(34, 0, 0), "hip_r": Vector3(-12, 0, -11), "kn_r": Vector3(28, 0, 0)},
	"sword": {"hips": Vector3(0, -24, 0), "spine": Vector3(22, -44, 4), "sh_r": Vector3(-56, 0, 44), "el_r": Vector3(-4, 0, 0), "sh_l": Vector3(-26, 0, 50), "el_l": Vector3(-44, 0, 0), "head": Vector3(-2, 28, 0), "hip_l": Vector3(-48, 0, 11), "kn_l": Vector3(48, 0, 0), "hip_r": Vector3(26, 0, -11), "kn_r": Vector3(32, 0, 0)},
	"sword_follow": {"hips": Vector3(0, -30, 0), "spine": Vector3(24, -50, 5), "sh_r": Vector3(-36, 0, 66), "el_r": Vector3(-10, 0, 0), "sh_l": Vector3(-18, 0, 44), "el_l": Vector3(-42, 0, 0), "head": Vector3(-2, 32, 0), "hip_l": Vector3(-44, 0, 11), "kn_l": Vector3(50, 0, 0), "hip_r": Vector3(24, 0, -11), "kn_r": Vector3(34, 0, 0)},
	"slam_wind": {"spine": Vector3(-20, 0, 0), "head": Vector3(-12, 0, 0), "sh_l": Vector3(-176, 0, 12), "sh_r": Vector3(-176, 0, -12), "el_l": Vector3(-24, 0, 0), "el_r": Vector3(-24, 0, 0), "kn_l": Vector3(36, 0, 0), "kn_r": Vector3(36, 0, 0), "hip_l": Vector3(-24, 0, 6), "hip_r": Vector3(-24, 0, -6)},
	"slam": {"spine": Vector3(40, 0, 0), "head": Vector3(14, 0, 0), "sh_l": Vector3(-58, 0, 12), "sh_r": Vector3(-58, 0, -12), "el_l": Vector3(-8, 0, 0), "el_r": Vector3(-8, 0, 0), "kn_l": Vector3(66, 0, 0), "kn_r": Vector3(66, 0, 0), "hip_l": Vector3(-64, 0, 8), "hip_r": Vector3(-64, 0, -8)},
	"victory": {"hips": Vector3(0, -6, 0), "spine": Vector3(-4, 6, 0), "sh_r": Vector3(-172, 0, -16), "el_r": Vector3(-10, 0, 0), "sh_l": Vector3(15, 0, 11), "el_l": Vector3(-30, 0, 0), "head": Vector3(-15, -4, 0)},
	"spread": {"sh_l": Vector3(-32, 0, 74), "sh_r": Vector3(-32, 0, -74), "el_l": Vector3(-10, 0, 0), "el_r": Vector3(-10, 0, 0), "head": Vector3(-18, 0, 0), "spine": Vector3(-12, 0, 0)},
	"lift": {"sh_l": Vector3(-170, 0, 18), "el_l": Vector3(-30, 0, 0), "sh_r": Vector3(-170, 0, -18), "el_r": Vector3(-30, 0, 0), "spine": Vector3(-10, 0, 0), "head": Vector3(-12, 0, 0), "hip_l": Vector3(-12, 0, 8), "kn_l": Vector3(18, 0, 0), "hip_r": Vector3(10, 0, -8), "kn_r": Vector3(16, 0, 0)},
	"throw_wind": {"sh_l": Vector3(-194, 0, 16), "el_l": Vector3(-48, 0, 0), "sh_r": Vector3(-194, 0, -16), "el_r": Vector3(-48, 0, 0), "spine": Vector3(-24, 0, 0), "head": Vector3(-8, 0, 0), "hip_l": Vector3(-28, 0, 0), "kn_l": Vector3(30, 0, 0), "hip_r": Vector3(18, 0, 0)},
	"throw": {"sh_l": Vector3(-68, 0, -6), "el_l": Vector3(-5, 0, 0), "sh_r": Vector3(-68, 0, 6), "el_r": Vector3(-5, 0, 0), "spine": Vector3(34, 0, 0), "head": Vector3(12, 0, 0), "hip_l": Vector3(-46, 0, 0), "kn_l": Vector3(38, 0, 0), "hip_r": Vector3(28, 0, 0), "kn_r": Vector3(12, 0, 0)},
	"guard": {"hips": Vector3(0, -10, 0), "spine": Vector3(8, 16, 0), "sh_l": Vector3(-58, 0, 20), "el_l": Vector3(-114, 0, 0), "sh_r": Vector3(-48, 0, -20), "el_r": Vector3(-118, 0, 0), "head": Vector3(-5, -10, 0), "hip_l": Vector3(-16, 0, 7), "kn_l": Vector3(22, 0, 0), "hip_r": Vector3(12, 0, -7), "kn_r": Vector3(18, 0, 0)},
	"cast_l": {"hips": Vector3(0, 8, 0), "spine": Vector3(5, 18, 0), "sh_l": Vector3(-88, 0, -7), "el_l": Vector3(-5, 0, 0), "sh_r": Vector3(10, 0, -14), "el_r": Vector3(-24, 0, 0), "head": Vector3(-5, -16, 0), "hip_r": Vector3(-12, 0, -5), "kn_r": Vector3(16, 0, 0), "hip_l": Vector3(8, 0, 5)},
	"temple": {"sh_r": Vector3(-95, 0, -55), "el_r": Vector3(-125, 0, 0), "sh_l": Vector3(-6, 0, 16), "el_l": Vector3(-20, 0, 0), "head": Vector3(8, -10, 0), "spine": Vector3(4, 0, 0)},
	"float": {"spine": Vector3(5, 0, 0), "sh_l": Vector3(-14, 0, 32), "el_l": Vector3(-28, 0, 0), "sh_r": Vector3(-14, 0, -32), "el_r": Vector3(-28, 0, 0), "hip_l": Vector3(-28, 0, 5), "kn_l": Vector3(48, 0, 0), "hip_r": Vector3(-10, 0, -5), "kn_r": Vector3(22, 0, 0)},
	"down": {"sh_l": Vector3(-10, 0, 60), "sh_r": Vector3(-10, 0, -60), "el_l": Vector3(-20, 0, 0), "el_r": Vector3(-20, 0, 0), "hip_l": Vector3(-10, 0, 10), "hip_r": Vector3(-6, 0, -12), "kn_l": Vector3(20, 0, 0), "kn_r": Vector3(8, 0, 0), "head": Vector3(-10, 0, 0)},
	"crawl": {"hips": Vector3(0, 0, 0), "spine": Vector3(88, 0, 0), "head": Vector3(-96, 0, 0), "sh_l": Vector3(-88, 0, 0), "el_l": Vector3(4, 0, 0), "sh_r": Vector3(-88, 0, 0), "el_r": Vector3(4, 0, 0), "hip_l": Vector3(-26, 0, 0), "kn_l": Vector3(46, 0, 0), "hip_r": Vector3(-26, 0, 0), "kn_r": Vector3(46, 0, 0)},
	"crawl_bite": {"hips": Vector3(0, 0, 0), "spine": Vector3(74, 0, 0), "head": Vector3(-70, 0, 0), "sh_l": Vector3(-150, 0, 0), "el_l": Vector3(-10, 0, 0), "sh_r": Vector3(-150, 0, 0), "el_r": Vector3(-10, 0, 0), "hip_l": Vector3(10, 0, 0), "kn_l": Vector3(30, 0, 0), "hip_r": Vector3(10, 0, 0), "kn_r": Vector3(30, 0, 0)},
	"wings": {"hips": Vector3(0, 0, 0), "spine": Vector3(80, 0, 0), "head": Vector3(-84, 0, 0), "sh_l": Vector3(0, -22, 90), "el_l": Vector3(0, -10, 0), "sh_r": Vector3(0, 22, -90), "el_r": Vector3(0, 10, 0), "hip_l": Vector3(64, 0, 0), "kn_l": Vector3(30, 0, 0), "hip_r": Vector3(64, 0, 0), "kn_r": Vector3(30, 0, 0)},
	"wings_up": {"hips": Vector3(0, 0, 0), "spine": Vector3(76, 0, 0), "head": Vector3(-80, 0, 0), "sh_l": Vector3(0, 48, 90), "el_l": Vector3(0, 16, 0), "sh_r": Vector3(0, -48, -90), "el_r": Vector3(0, -16, 0), "hip_l": Vector3(64, 0, 0), "kn_l": Vector3(30, 0, 0), "hip_r": Vector3(64, 0, 0), "kn_r": Vector3(30, 0, 0)},
	"wings_dive": {"hips": Vector3(0, 0, 0), "spine": Vector3(125, 0, 0), "head": Vector3(-115, 0, 0), "sh_l": Vector3(0, 10, 28), "el_l": Vector3(0, 0, 0), "sh_r": Vector3(0, -10, -28), "el_r": Vector3(0, 0, 0), "hip_l": Vector3(-80, 0, 0), "kn_l": Vector3(20, 0, 0), "hip_r": Vector3(-80, 0, 0), "kn_r": Vector3(20, 0, 0)},
}
var joints:= {}
var _cur:= {}
var _target:= {}
var _base:= {}
var body: Node3D
var mat: Material
var outline_w:= 0.0048
var look_at_pos:= Vector3.INF
var look_w:= 0.0
var _look_cur:= Vector2.ZERO
var _vel:= {}
var _flinch:= Vector3.ZERO
var _flinch_v:= Vector3.ZERO
var _sway:= 0.0
var _flash_on:= false
var hand_r: Node3D
var hand_l: Node3D
var head_tip: Node3D
var extras:= {}
var run_amt:= 0.0
var run_phase:= 0.0
var run_freq:= 11.0
var lean:= 0.0
var lying:= 0.0
var blend_speed:= 18.0
var flash:= 0.0
var flash_color:= Color.WHITE
var base_pose:= "idle"
var _breath:= 0.0
var _pose_cache:= {}
var active_pose:=""
var parry_left:=0.0
var _motion:= Vector3.ZERO
var _load:= Vector3.ZERO
var dangles: Array[Dictionary] = []
var lids: Array[MeshInstance3D] = []
var mouth_node: MeshInstance3D
var _mouth:= 0.0
var _mouth_target:= 0.0
var _blink_wait:= 2.5
var _blink_t:= -1.0
var _hands:= {}
var cosmetic:= RandomNumberGenerator.new()
var grip_r:= false
var mirrors: Array[Dictionary] = []
const POSE_HANDS:= {
	"slip_left": {"l": "fist", "r": "fist"},
	"slip_right": {"l": "fist", "r": "fist"},
	"body_hook": {"l": "fist", "r": "fist"},
	"rising_strike": {"l": "fist", "r": "fist"},
	"knee_drive": {"l": "fist", "r": "fist"},
	"kick_recover": {"l": "fist", "r": "fist"},
	"cross_block": {"l": "fist", "r": "fist"},
	"ascend": {"r": "fist"},
	"touchdown": {"r": "fist"},
	"pull_blue": {"r": "fist"},
	"prime_red": {"l": "fist"},
	"fuga_ignite": {},
	"draw_fire": {"r": "fist"},
	"bow": {"r": "fist"},
	"release_fire": {},
	"enmaten": {},
	"world_point": {"l": "fist"},
	"gavel_raise": {"l": "fist", "r": "fist"},
	"gavel_court": {"l": "fist", "r": "fist"},
	"trumpet_call": {},
	"boogie_clap": {},
	"piercing_blood": {},
	"iai_draw": {"l": "fist", "r": "fist"},
	"iai_slash": {"l": "fist", "r": "fist"},
	"spear_thrust": {"l": "fist", "r": "fist"},
	"shadow_dog": {},
	"shadow_bird": {},
	"shadow_elephant": {},
	"summon": {"l": "fist", "r": "fist"},
	"wheel_brace": {"l": "fist", "r": "fist"},
	"wheel_rise": {"l": "fist", "r": "fist"},
	"voice_focus": {"l": "fist"},
	"coil_l": {"l": "fist", "r": "fist"}, "coil_r": {"l": "fist", "r": "fist"}, "hook": {"l": "fist", "r": "fist"},
	"punch_r": {"l": "fist", "r": "fist"}, "punch_l": {"l": "fist", "r": "fist"}, "kick": {"l": "fist", "r": "fist"},
	"dash": {"l": "fist", "r": "fist"}, "cleave_gather": {"l": "fist"}, "cleave_wind": {"l": "fist"}, "cleave": {"l": "fist"},
	"cleave_follow": {"l": "fist"}, "slam_wind": {"l": "fist", "r": "fist"}, "slam": {"l": "fist", "r": "fist"},
	"maho_idle": {"l": "fist", "r": "fist"}, "idle": {"l": "fist", "r": "fist"}, "sword_sink": {"l": "fist", "r": "fist"},
	"sword_wind": {"l": "fist", "r": "fist"}, "sword": {"l": "fist", "r": "fist"}, "sword_follow": {"l": "fist", "r": "fist"},
	"hit": {}, "block": {"l": "fist"}, "charge": {}, "fire": {}, "guard": {"l": "fist", "r": "fist"},
}
const POSE_MOUTH:= {"voice_burst":1.0,"fuga_ignite":0.35,"bow":0.35,"release_fire":0.72,"enmaten":0.35,"world_point":0.55,"trumpet_call":0.5,"gavel_court":0.6,"boogie_clap":0.5,"iai_slash":0.55,"spear_thrust":0.6,"rising_strike":0.56,"cleave": 1.0, "cleave_follow": 0.6, "punch_r": 0.6, "punch_l": 0.6, "kick": 0.8, "slam": 1.0,
	"throw": 0.9, "summon": 0.45, "chant": 0.45, "hit": 0.7, "dash": 0.3, "spread": 0.5}
func _init() -> void:
	for p: String in POSES:
		var d:= {}
		for j: String in POSES[p]:
			var dv: Vector3 = POSES[p][j]
			d[j] = Vector3(deg_to_rad(dv.x), deg_to_rad(dv.y), deg_to_rad(dv.z))
		_pose_cache[p] = d
func build(parts: Dictionary, s: float, material: Material) -> void:
	mat = material
	scale = Vector3.ONE * s
	body = Node3D.new()
	add_child(body)
	var layout:= {
		"hips": ["", Vector3(0, 0.95, 0)], "spine": ["hips", Vector3(0, 0.08, 0)], "head": ["spine", Vector3(0, 0.55, 0)],
		"sh_l": ["spine", Vector3(0.21, 0.46, 0)], "el_l": ["sh_l", Vector3(0, -0.3, 0)],
		"sh_r": ["spine", Vector3(-0.21, 0.46, 0)], "el_r": ["sh_r", Vector3(0, -0.3, 0)],
		"hip_l": ["hips", Vector3(0.095, -0.05, 0)], "kn_l": ["hip_l", Vector3(0, -0.45, 0)],
		"hip_r": ["hips", Vector3(-0.095, -0.05, 0)], "kn_r": ["hip_r", Vector3(0, -0.45, 0)],
	}
	for j: String in JOINTS:
		var node:= Node3D.new()
		node.name = j
		node.position = layout[j][1]
		var parent: Node3D = body if layout[j][0] == "" else joints[layout[j][0]]
		parent.add_child(node)
		joints[j] = node
		_cur[j] = Vector3.ZERO
		_target[j] = Vector3.ZERO
		_vel[j] = Vector3.ZERO
		if parts.has(j):
			var mi:= MeshInstance3D.new()
			mi.mesh = parts[j] if parts[j] is Mesh else (parts[j] as MeshKit).commit()
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			node.add_child(mi)
			if j!="head": garment[j]=mi
	hand_r = Node3D.new(); hand_r.position = Vector3(0, -0.3, 0.02); joints["el_r"].add_child(hand_r)
	hand_l = Node3D.new(); hand_l.position = Vector3(0, -0.3, 0.02); joints["el_l"].add_child(hand_l)
	head_tip = Node3D.new(); head_tip.position = Vector3(0, 0.36, 0); joints["head"].add_child(head_tip)
	set_base("idle")
	snap()
func set_base(p: String) -> void:
	base_pose = p
	_base = _pose_cache.get(p, {})
func pose(p: String, speed:= 18.0) -> void:
	active_pose=p
	blend_speed = speed
	_load = Vector3.ZERO
	match p:
		"slip_left": _load = Vector3(0.075, -0.07, -0.025)
		"slip_right": _load = Vector3(-0.075, -0.07, -0.025)
		"body_hook": _load = Vector3(-0.046, -0.1, 0.066)
		"rising_strike": _load = Vector3(0.034, -0.012, 0.104)
		"palm_recoil": _load = Vector3(0, -0.06, -0.052)
		"knee_drive": _load = Vector3(0.044, -0.042, 0.034)
		"kick_recover": _load = Vector3(0.05, -0.076, -0.014)
		"cross_block": _load = Vector3(0, -0.08, -0.045)
		"ascend": _load = Vector3(0, 0.012, 0.02)
		"drop": _load = Vector3(0, 0, 0.018)
		"touchdown": _load = Vector3(0, -0.157, 0.039)
		"pull_blue": _load = Vector3(0.056, -0.05, -0.023)
		"prime_red": _load = Vector3(-0.04, -0.032, -0.058)
		"dual_orbit": _load = Vector3(0, -0.053, -0.04)
		"converge": _load = Vector3(0.01, -0.085, 0.032)
		"fuga_ignite": _load = Vector3(0.0, -0.028, 0.018)
		"draw_fire": _load = Vector3(0.022, -0.058, -0.024)
		"release_fire": _load = Vector3(0.035, -0.026, 0.048)
		"enmaten", "shadow_dog", "shadow_bird", "shadow_elephant":
			_load = Vector3(0, -0.024, 0.018)
		"world_point", "piercing_blood":
			_load = Vector3(0.018, -0.042, 0.068)
		"gavel_raise": _load = Vector3(-0.018, 0.016, -0.026)
		"gavel_court": _load = Vector3(0.016, -0.072, 0.058)
		"trumpet_call": _load = Vector3(0.0, -0.016, -0.022)
		"boogie_clap": _load = Vector3(0.018, -0.065, 0.024)
		"iai_draw": _load = Vector3(-0.052, -0.135, -0.048)
		"iai_slash": _load = Vector3(0.064, -0.082, 0.112)
		"spear_thrust": _load = Vector3(0.028, -0.074, 0.126)
		"wheel_brace": _load = Vector3(0.04, -0.116, 0.032)
		"wheel_rise": _load = Vector3(-0.03, -0.079, 0.046)
		"voice_focus": _load = Vector3(0.02, -0.016, -0.018)
		"voice_burst": _load = Vector3(0, -0.04, 0.071)
		"coil_l", "coil_r", "brace", "sword_sink", "cleave_gather":
			_load = Vector3(0.038 if p == "coil_l" else -0.038, -0.062, -0.052)
		"cleave_wind", "sword_wind", "slam_wind", "throw_wind":
			_load = Vector3(-0.032, -0.048, -0.064)
		"bow":
			_load = Vector3(0.028, -0.068, -0.034)
		"punch_l", "punch_r", "hook", "cleave", "palm", "sword", "fire", "throw":
			_load = Vector3(-0.046 if p == "punch_l" else 0.046, -0.026, 0.116)
		"slam", "sword_follow", "cleave_follow":
			_load = Vector3(0, -0.095, 0.088)
		"kick":
			_load = Vector3(0.086, 0.018, 0.058)
		"dash":
			_load = Vector3(0, -0.046, 0.075)
		"hit":
			_load = Vector3(0, -0.036, -0.072)
		"hands_sign", "sign":
			_load = Vector3(0, -0.018, 0.016)
	var d: Dictionary = _pose_cache.get(p, {})
	for j: String in JOINTS:
		_target[j] = d.get(j, _base.get(j, Vector3.ZERO))
	var hs: Dictionary = POSE_HANDS.get(p, {})
	_set_hand("l", hs.get("l", "open"))
	_set_hand("r", "fist" if grip_r else hs.get("r", "open"))
	_mouth_target = float(POSE_MOUTH.get(p, 0.0))
func _set_hand(side: String, shape: String) -> void:
	var hs: Dictionary = _hands.get(side, {})
	if hs.is_empty() or not hs.has(shape):
		return
	for k: String in hs:
		(hs[k] as MeshInstance3D).visible = k == shape
func equip_blade(parts:Dictionary) -> void:
	for item in gear_nodes:
		item.free()
	gear_nodes.clear()
	for key:String in ["weapon","sheath"]:
		if not parts.has(key): continue
		var item:=_mesh_node(parts[key])
		item.name=key
		joints["hips" if key=="sheath" else "el_r"].add_child(item)
		gear_nodes.append(item)

func attach_extras(parts: Dictionary, spec: Dictionary) -> void:
	if parts.has("weapon"): equip_blade(parts)
	if parts.has("crown"):
		var crown:=_mesh_node(parts.crown)
		crown.name="Crown"
		joints.head.add_child(crown)
	for side: String in ["l", "r"]:
		var hn: Node3D = hand_l if side == "l" else hand_r
		var d:= {}
		for shape: String in ["open", "fist"]:
			var key:= "hand_%s_%s" % [side, shape]
			if parts.has(key):
				var mi:= _mesh_node(parts[key])
				mi.position = Vector3(0, 0.3, -0.02)
				mi.visible = shape == "open"
				hn.add_child(mi)
				d[shape] = mi
		if not d.is_empty():
			_hands[side] = d
	for dg: Array in spec.get("dangles", []):
		var dg_name:= str(dg[0])
		var key2:= "dg_" + dg_name
		if not parts.has(key2):
			continue
		var piv:= Node3D.new()
		piv.position = dg[2]
		var rest: Vector3 = dg[3]
		rest = Vector3(deg_to_rad(rest.x), deg_to_rad(rest.y), deg_to_rad(rest.z))
		piv.rotation = rest
		(joints[dg[1]] as Node3D).add_child(piv)
		piv.add_child(_mesh_node(parts[key2]))
		var w:= TAU * float(dg[5])
		dangles.append({"name": dg_name, "n": piv, "rest": rest, "hang": float(dg[4]), "k": w * w, "c": 2.0 * float(dg[6]) * w, "cap": deg_to_rad(float(dg[7])),
			"gain": float(dg[8]), "rot": Vector2.ZERO, "vel": Vector2.ZERO, "lp": Vector3.INF, "lv": Vector3.ZERO})
	if parts.has("lid"):
		for e: Vector3 in spec.get("eyes", []):
			var lid:= _mesh_node(parts["lid"])
			lid.position = e
			lid.set_meta("base", e)
			lid.visible = false
			(joints["head"] as Node3D).add_child(lid)
			lids.append(lid)
	if parts.has("mouth") and spec.has("mouth"):
		mouth_node = _mesh_node(parts["mouth"])
		mouth_node.position = spec["mouth"]
		mouth_node.visible = false
		(joints["head"] as Node3D).add_child(mouth_node)
func _mesh_node(m: Variant) -> MeshInstance3D:
	var mi:= MeshInstance3D.new()
	mi.mesh = m if m is Mesh else (m as MeshKit).commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi
func _secondary(dt: float) -> void:
	if not lids.is_empty():
		var kk:= 0.0
		if _blink_t < 0.0:
			_blink_wait -= dt
			if _blink_wait <= 0.0:
				_blink_t = 0.0
		else:
			_blink_t += dt
			kk = clampf(_blink_t / 0.06, 0.0, 1.0) if _blink_t < 0.06 else (1.0 if _blink_t < 0.09 else clampf(1.0 - (_blink_t - 0.09) / 0.1, 0.0, 1.0))
			if _blink_t >= 0.19:
				_blink_t = -1.0
				_blink_wait = cosmetic.randf_range(2.0, 5.0)
		if lying > 0.5:
			kk = 1.0
		for lid in lids:
			lid.visible = kk > 0.03
			var b: Vector3 = lid.get_meta("base")
			lid.scale = Vector3(1.0, maxf(0.05, kk), 1.0)
			lid.position = b + Vector3(0, (1.0 - kk) * 0.009, 0)
	if mouth_node:
		_mouth += (_mouth_target - _mouth) * minf(1.0, dt * 14.0)
		mouth_node.visible = _mouth > 0.06
		mouth_node.scale = Vector3(1.0, maxf(0.05, _mouth), 1.0)
	if dt <= 0.0:
		return
	for d in dangles:
		var n: Node3D = d["n"]
		var gp:= n.global_position
		var a:= Vector3.ZERO
		if d["lp"] != Vector3.INF:
			var v:= (gp - (d["lp"] as Vector3)) / dt
			a = ((v - (d["lv"] as Vector3)) / dt).limit_length(40.0)
			d["lv"] = v
		d["lp"] = gp
		var pb:= (n.get_parent() as Node3D).global_transform.basis.orthonormalized().inverse()
		var g:= pb * Vector3.DOWN
		var al:= pb * a
		var hang: float = d["hang"]
		var gain: float = d["gain"]
		var cap: float = d["cap"]
		var rest: Vector3 = d["rest"]
		var gx:= atan2(- g.z, - g.y) - rest.x
		var gz:= atan2(g.x, sqrt(g.y * g.y + g.z * g.z)) - rest.z
		var drag:=Vector2.ZERO
		var lock_name:String=d.get("name","")
		if lock_name.begins_with("hair"):
			var phase:=float(lock_name.hash()%211)*0.19
			drag=_drag(pb*_hair_flow,phase)*minf(1.0,cap/0.42)
			cap*=1.0+0.40*minf(1.0,_hair_flow.length()/16.0)
		var tx:=clampf(wrapf(gx,-PI,PI)*hang+al.z*gain+drag.x,-cap,cap)
		var tz:=clampf(wrapf(gz,-PI,PI)*hang-al.x*gain+drag.y,-cap,cap)
		var rot: Vector2 = d["rot"]
		var vel: Vector2 = d["vel"]
		var total:= minf(dt, 0.1)
		var steps:= maxi(1, ceili(total * 90.0))
		var h:= total / float(steps)
		for st in steps:
			vel += ((Vector2(tx, tz) - rot) * float(d["k"]) - vel * float(d["c"])) * h
			rot += vel * h
		var lim:= cap * 1.2
		if absf(rot.x) > lim:
			rot.x = signf(rot.x) * lim
			vel.x = 0.0
		if absf(rot.y) > lim:
			rot.y = signf(rot.y) * lim
			vel.y = 0.0
		d["rot"] = rot
		d["vel"] = vel
		var wing_y:= 0.0
		var dname: String = d.get("name", "")
		if dname.begins_with("wing_"):
			var wsd:= 1.0 if dname.begins_with("wing_l") else -1.0
			var ph:= 0.45 if dname.ends_with("2") else 0.0
			wing_y = wsd * sin(_breath * 1.25 - ph) * (0.14 + 0.12 * run_amt)
		n.rotation = Vector3(rest.x + rot.x, rest.y + wing_y, rest.z + rot.y)
func sync_mirrors() -> void:
	if extras.has("lower_rig"):
		UroForm.sync_lower(self)
	# Lower arms protect the body during strikes, form lower Enmaten mudra during chants/domain, and brace the Furnace seal during Fuga.
	for m in mirrors:
		var src: String = m["src"]
		var kk:= float(m["k"])
		var sd:= 1.0 if src == "l" else -1.0
		var br:= sin(_breath * 0.9 + (0.6 if sd > 0.0 else 0.0)) * 0.045
		var sub_arm: Node3D = m["sh"]
		var sub_el: Node3D = m["el"]
		if active_pose in ["enmaten", "hands_sign", "chant", "world_point"]:
			sub_arm.rotation = Vector3(-0.92 + br * 0.4, 0.0, -sd * 0.44)
			sub_el.rotation = Vector3(-1.14, 0.0, 0.0)
			continue
		if active_pose in ["fuga_ignite", "draw_fire", "bow", "release_fire"]:
			sub_arm.rotation = Vector3(-0.78 + br * 0.4, 0.18 * sd, -sd * 0.34)
			sub_el.rotation = Vector3(-1.18, 0.0, 0.0)
			continue
		sub_arm.rotation = (joints["sh_" + src] as Node3D).rotation * kk + (m["off"] as Vector3) + Vector3(br, 0.0, sd * br * 0.6)
		sub_el.rotation = (joints["el_" + src] as Node3D).rotation * kk + Vector3(-0.08 + br * 0.5, 0.0, 0.0)
		var reach:=smoothstep(0.75,1.43,-float(joints["sh_"+src].rotation.x))
		sub_arm.rotation=sub_arm.rotation.lerp(Vector3(-0.48,-sd*0.26,sd*0.40),reach*0.64)
		sub_el.rotation=sub_el.rotation.lerp(Vector3(-1.53,-sd*0.24,0.02),reach*0.7)
func snap() -> void:
	for j: String in JOINTS:
		_cur[j] = _target[j]
		_vel[j] = Vector3.ZERO
func flinch(world_dir: Vector3, amount: float) -> void:
	var l:= (global_transform.basis.inverse() * world_dir).normalized()
	_flinch_v += Vector3(- l.z * 7.5, 0.0, l.x * 6.5) * clampf(amount, 0.0, 1.5)
func set_quality(per_vertex: bool) -> void:
	if joints.has("head") and joints.head.has_node("Crown"):
		mat.next_pass=null if per_vertex else outline_material(0.0022)
		return
	if sky_effect:
		sky_effect.set_quality(per_vertex)
		mat.next_pass=null if per_vertex else outline_material(0.00255)
		return
	var want_shader:= not per_vertex
	if (mat is ShaderMaterial) == want_shader:
		return
	mat = make_material(per_vertex, outline_w)
	_apply_mat(body)
func _apply_mat(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and not c.has_meta("uro_sky"):
			(c as MeshInstance3D).material_override = mat
		_apply_mat(c)
func _set_flash(c: Color) -> void:
	if mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("flash", c)
	else:
		(mat as StandardMaterial3D).emission = c
func hit_flash(col:= Color.WHITE, amount:= 1.0) -> void:
	flash = maxf(flash, amount)
	flash_color = col
func animate(dt: float) -> void:
	_hair_motion(dt)
	if sky_effect:
		sky_effect.advance(dt,active_pose,run_amt)
		var t:=_hair_time
		var sway:=0.024+0.045*sky_effect.strength+0.035*run_amt
		# Relaxed below the crown in every state. A small trailing rotation
		# compensates head pitch and lets the ends follow motion and casts.
		var pitch:=clampf(-joints.head.rotation.x*0.74,-0.12,0.55)
		var target:=Vector3(pitch+0.14*run_amt+sway*sin(2.4*t),0.036*sin(1.2*t),sway*sin(1.8*t))
		var flow:=_drag(joints.head.global_basis.orthonormalized().inverse()*_hair_flow,0.2)
		target.x+=clampf(flow.x,-0.28,0.43)
		target.z+=clampf(flow.y,-0.36,0.36)
		var hair: Node3D = extras.uro_hair
		hair.rotation=hair.rotation.lerp(target,1.0-exp(-10.0*dt))
	if parry_left>0.0:
		parry_left=maxf(0.0,parry_left-dt)
		if lying<0.1 and active_pose not in ["down","hit","stun"]:
			pose("cross_block",65.0)
	var omega:= blend_speed * 0.65
	var x:= omega * dt
	var ex:= 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var snappy:= blend_speed >= 26.0
	_motion = _motion.lerp(_load, 1.0 - exp(-minf(38.0, blend_speed) * dt))
	var stride:=0.0 if active_pose in ["touchdown","ascend","drop","wheel_brace","wheel_rise","knee_drive","kick","fuga_ignite","draw_fire","bow","release_fire","iai_draw","iai_slash"] else run_amt
	var r:= stride * (1.0 - clampf(_motion.length() * 7.0, 0.0, 0.86))
	run_phase += dt * run_freq * (0.5 + 0.5 * r)
	_breath += dt * 2.2
	_sway += dt * 0.72
	var s:= sin(run_phase)
	var c:= cos(run_phase)
	_flinch_v += (- _flinch * 150.0 - _flinch_v * 15.5) * dt
	_flinch += _flinch_v * dt
	var look_tgt:= Vector2.ZERO
	if look_w > 0.001 and look_at_pos != Vector3.INF and lying < 0.1:
		var hp: Vector3 = (joints["head"] as Node3D).global_position
		var d:= (global_transform.basis.inverse() * (look_at_pos - hp))
		look_tgt = Vector2(clampf(atan2(d.x, d.z), -0.95, 0.95), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.5)) * look_w
	_look_cur = _look_cur.lerp(look_tgt, 1.0 - exp(-12.0 * dt))
	var look:= _look_cur
	for j: String in JOINTS:
		var cv: Vector3 = _cur[j]
		var tv: Vector3 = _target[j]
		var vv: Vector3 = _vel[j]
		if snappy:
			var rate:=omega*(1.15 if j=="hips" or j=="spine" else (0.93 if j=="el_l" or j=="el_r" else 1.0))
			var damping:=0.81*rate
			var wd:=0.58643*rate
			var a:=exp(-damping*dt)
			var co:=cos(wd*dt)
			var si:=sin(wd*dt)/wd
			var diff:=cv-tv
			cv=tv+a*(diff*co+(vv+damping*diff)*si)
			vv=a*(vv*co-(damping*vv+rate*rate*diff)*si)
		else:
			var change:= cv - tv
			var tmp:= (vv + omega * change) * dt
			vv = (vv - omega * tmp) * ex
			cv = tv + (change + tmp) * ex
		_cur[j] = cv
		_vel[j] = vv
		var add:= Vector3.ZERO
		if r > 0.01:
			match j:
				"hips": add = Vector3(0.03 * absf(c), -0.18 * s, 0.072 * c) * r
				"hip_l": add.x = -0.84 * s * r
				"hip_r": add.x = 0.84 * s * r
				"kn_l": add.x = (0.32 + 0.58 * (1.0 + c)) * r
				"kn_r": add.x = (0.32 + 0.58 * (1.0 - c)) * r
				"sh_l": add = Vector3(0.66 * s, 0.0, 0.05 * c) * r
				"sh_r": add = Vector3(-0.66 * s, 0.0, -0.05 * c) * r
				"el_l": add.x = - (0.74 + 0.38 * maxf(0.0, - s)) * r
				"el_r": add.x = - (0.74 + 0.38 * maxf(0.0, s)) * r
				"spine": add = Vector3(0.04 * absf(s), 0.24 * s, -0.04 * c) * r
				"head": add = Vector3(-0.04 * absf(s), -0.16 * s, 0.0) * r
		match j:
			"spine":
				add.x += sin(_breath) * 0.030 + _flinch.x
				add.z += _flinch.z + sin(_sway) * 0.014 * (1.0 - r)
				add.y += look.x * 0.3
			"head":
				add.x += _flinch.x * 0.6 - look.y - sin(_breath) * 0.015
				add.y += look.x * 0.7
			"sh_l":
				add.z += sin(_breath) * 0.028 * (1.0 - r)
				add.x -= cos(_breath) * 0.016 * (1.0 - r)
			"sh_r":
				add.z -= sin(_breath) * 0.028 * (1.0 - r)
				add.x -= cos(_breath) * 0.016 * (1.0 - r)
		(joints[j] as Node3D).rotation = cv + add
	sync_mirrors()
	if extras.has("serpent"):
		var serp: Node3D = extras["serpent"]
		serp.rotation = Vector3(sin(_breath * 1.4) * 0.14, sin(_breath * 1.85) * 0.34, cos(_breath * 1.4) * 0.12)
	body.rotation = Vector3(lean + 0.25 * r - lying * PI * 0.5, 0, sin(_sway) * 0.02 * (1.0 - r) + s * 0.055 * r)
	body.position = _motion + Vector3(0.024 * c * r, (-0.042 * cos(2.0 * run_phase) - 0.014) * r + lying * 0.16, 0)
	if flash > 0.0:
		flash = maxf(0.0, flash - dt * 5.0)
		_set_flash(flash_color * flash)
		_flash_on = true
	elif _flash_on:
		_flash_on = false
		_set_flash(Color.BLACK)
	_secondary(dt)
static func _baked_parts(key: String) -> Dictionary:
	var parts:= MeshKit.group("body_"+key)
	if parts.is_empty():
		return {}
	var spec:= "gojo" if key=="yutajo" else ("yuta" if key in ["shoko","inumaki"] else key)
	for j: String in JOINTS + (EXTRAS.get(spec,[]) as Array):
		if not (parts.get(j) is ArrayMesh):
			return {}
	return parts
static func _bake_parts(key: String, parts: Dictionary) -> Dictionary:
	var out:= {}
	for j: String in parts:
		if parts[j] is ArrayMesh:
			out[j]=parts[j]
			continue
		var mesh:=(parts[j] as MeshKit).commit()
		if MeshKit.bake_mode and mesh.get_surface_count()>0:
			var tool:=SurfaceTool.new()
			tool.create_from(mesh,0)
			tool.index()
			mesh=tool.commit()
		out[j] = mesh
	MeshKit.bake_group("body_"+key,out)
	return out
const EXTRAS:= {
	"choso":["hand_l_open","hand_l_fist","hand_r_open","hand_r_fist","lid","mouth","dg_hem_b","dg_hem_fl","dg_hem_fr"],
	"uro":["hair","hand_l_open","hand_l_fist","hand_r_open","hand_r_fist","lid","mouth"],
	"ryu":["hand_l_open","hand_l_fist","hand_r_open","hand_r_fist","lid","mouth"],
	"kurourushi":["hand_l_open","hand_l_fist","hand_r_open","hand_r_fist"],
	"gojo": ["hand_l_open", "hand_l_fist", "hand_r_open", "hand_r_fist", "dg_hem_b", "dg_hem_fl", "dg_hem_fr", "dg_hair_1", "dg_hair_2", "dg_hair_3", "lid", "mouth"],
	"sukuna": ["hand_l_open", "hand_l_fist", "hand_r_open", "hand_r_fist", "dg_sleeve_l", "dg_sleeve_r", "dg_sash_1", "dg_sash_2", "dg_hakama_l", "dg_hakama_r", "dg_hair_1", "dg_hair_2", "lid", "mouth"],
	"mahoraga": ["hand_l_open", "hand_l_fist", "hand_r_open", "hand_r_fist", "dg_cloth_f", "dg_cloth_b"],
	"yuji": ["hand_l_open", "hand_l_fist", "hand_r_open", "hand_r_fist", "dg_hood", "dg_hem_b", "dg_hair_1", "dg_hair_2", "lid", "mouth"],
	"yuta": ["hand_l_open", "hand_l_fist", "hand_r_open", "hand_r_fist", "dg_hem_b", "dg_hem_fl", "dg_hem_fr", "dg_hair_1", "dg_hair_2", "lid", "mouth"],
	"kashimo": ["hand_l_open", "hand_l_fist", "hand_r_open", "hand_r_fist", "dg_sash_1", "dg_sash_2", "dg_hakama_l", "dg_hakama_r", "dg_hair_1", "lid", "mouth"],
	"higuruma": ["hand_l_open", "hand_l_fist", "hand_r_open", "hand_r_fist", "dg_tie", "dg_hem_b", "dg_hair_1", "lid", "mouth"],
	"maki": ["hand_l_open", "hand_l_fist", "hand_r_open", "hand_r_fist", "dg_tail", "dg_hair_1", "dg_hair_2", "lid", "mouth"],
	"todo": ["hand_r_open", "hand_r_fist", "dg_tail", "lid", "mouth"],
	"rika": ["hand_l_open", "hand_l_fist", "hand_r_open", "hand_r_fist", "dg_hair_1", "dg_hair_2", "dg_hair_3", "dg_hair_4"],
	"sukuna_yuji": ["hand_l_open", "hand_l_fist", "hand_r_open", "hand_r_fist", "dg_hood", "dg_hem_b", "dg_hair_1", "dg_hair_2", "lid", "mouth"],
	"sukuna_true": ["hand_l_open", "hand_l_fist", "hand_r_open", "hand_r_fist", "xsh_l", "xel_l", "xsh_r", "xel_r", "dg_robe_f", "dg_robe_b", "dg_hakama_l", "dg_hakama_r", "dg_hair_1", "dg_hair_2", "lid", "mouth"],
	"megumi": ["hand_l_open", "hand_l_fist", "hand_r_open", "hand_r_fist", "dg_hem_b", "dg_hair_1", "dg_hair_2", "lid", "mouth"],
	"angel": ["hand_l_open", "hand_l_fist", "hand_r_open", "hand_r_fist", "dg_wing_l1", "dg_wing_r1", "dg_wing_l2", "dg_wing_r2", "dg_hem_b", "dg_hem_fl", "dg_hem_fr", "dg_hair_1", "dg_hair_2", "lid", "mouth"],
	"toji": ["hand_l_open", "hand_l_fist", "hand_r_open", "hand_r_fist", "dg_hair_1", "lid", "mouth"],
	"dog": ["dg_tail"],
	"dogb": ["dg_tail"],
	"nue": ["dg_tail"],
}
const EYES:= [Vector3(0.038, 0.148, 0.0965), Vector3(-0.038, 0.148, 0.0965)]
const SPEC_GOJO:= {"eyes": EYES, "mouth": Vector3(0, 0.08, 0.097), "dangles": [
	["hem_b", "hips", Vector3(0, -0.105, -0.115), Vector3(0, 0, 0), 0.5, 2.8, 0.55, 25.0, 0.012],
	["hem_fl", "hips", Vector3(0.083, -0.103, 0.112), Vector3(0, 0, 0), 0.5, 2.8, 0.55, 25.0, 0.012],
	["hem_fr", "hips", Vector3(-0.083, -0.103, 0.112), Vector3(0, 0, 0), 0.5, 2.8, 0.55, 25.0, 0.012],
	["hair_1", "head", Vector3(0, 0.2, -0.1), Vector3(52, 0, 0), 0.25, 6.0, 0.65, 10.0, 0.004],
	["hair_2", "head", Vector3(0.06, 0.17, -0.085), Vector3(48, 0, 16), 0.25, 6.0, 0.65, 10.0, 0.004],
	["hair_3", "head", Vector3(-0.06, 0.17, -0.085), Vector3(48, 0, -16), 0.25, 6.0, 0.65, 10.0, 0.004]]}
const SPEC_SUKUNA:= {"eyes": EYES, "mouth": Vector3(0.003, 0.079, 0.097), "dangles": [
	["sleeve_l", "el_l", Vector3(0, -0.04, -0.07), Vector3(0, 0, 0), 0.95, 2.4, 0.5, 110.0, 0.02],
	["sleeve_r", "el_r", Vector3(0, -0.04, -0.07), Vector3(0, 0, 0), 0.95, 2.4, 0.5, 110.0, 0.02],
	["sash_1", "hips", Vector3(0.085, 0.04, 0.13), Vector3(0, 0, 8), 1.0, 2.0, 0.45, 70.0, 0.03],
	["sash_2", "hips", Vector3(0.108, 0.035, 0.125), Vector3(0, 0, 14), 1.0, 2.3, 0.45, 70.0, 0.03],
	["hakama_l", "kn_l", Vector3(0.02, -0.02, -0.085), Vector3(0, 0, 0), 0.6, 2.6, 0.55, 35.0, 0.012],
	["hakama_r", "kn_r", Vector3(-0.02, -0.02, -0.085), Vector3(0, 0, 0), 0.6, 2.6, 0.55, 35.0, 0.012],
	["hair_1", "head", Vector3(0.05, 0.17, -0.09), Vector3(46, 0, 14), 0.25, 6.0, 0.65, 10.0, 0.004],
	["hair_2", "head", Vector3(-0.05, 0.17, -0.09), Vector3(46, 0, -14), 0.25, 6.0, 0.65, 10.0, 0.004]]}
const SPEC_MAHORAGA:= {"dangles": [
	["cloth_f", "hips", Vector3(0, -0.03, 0.15), Vector3(-6, 0, 0), 0.9, 2.1, 0.5, 55.0, 0.02],
	["cloth_b", "hips", Vector3(0, -0.03, -0.15), Vector3(6, 0, 0), 0.9, 2.1, 0.5, 55.0, 0.02]]}
static func _panel(w: float, l: float, t: float, col: Color, hem: Color, flare:= 1.15) -> MeshKit:
	var k:= _k()
	var rx0:= w * 0.5
	var rx1:= rx0 * flare
	var rz0:= maxf(0.008, t * 0.52)
	var rz1:= maxf(0.007, t * 0.44)
	var mid_c:= col.lerp(hem, 0.42)
	k.loft(Transform3D(), [
		[-l, rx1, rz1, 0.008, hem],
		[-l * 0.68, lerpf(rx0, rx1, 0.72), lerpf(rz0, rz1, 0.7), 0.004, mid_c],
		[-l * 0.32, lerpf(rx0, rx1, 0.32), lerpf(rz0, rz1, 0.3), -0.002, col],
		[0.012, rx0, rz0, 0.0, col],
	], 8, true)
	return k
# Sample the baked torso envelope in local XY. All trim is part of its parent mesh.
static func _front(v: PackedVector3Array, x:float, y:float) -> float:
	var depth:=-1.0
	for i in range(0,v.size(),3):
		var a:=v[i]
		var b:=v[i+1]
		var d:=v[i+2]
		if y<minf(a.y,minf(b.y,d.y)) or y>maxf(a.y,maxf(b.y,d.y)) or x<minf(a.x,minf(b.x,d.x)) or x>maxf(a.x,maxf(b.x,d.x)):
			continue
		var u:=b-a
		var w:=d-a
		var det:=u.x*w.y-u.y*w.x
		if absf(det)<0.00000001:
			continue
		var h:=((x-a.x)*w.y-(y-a.y)*w.x)/det
		var j:=(u.x*(y-a.y)-u.y*(x-a.x))/det
		if minf(h,j)>=-0.0001 and h+j<=1.0001:
			depth=maxf(depth,a.z+u.z*h+w.z*j)
	return depth

static func _trim(k:MeshKit, v:PackedVector3Array, a:Vector2, b:Vector2, bend:Vector2, wa:float, wb:float, ink:Color, lift:=0.0022, steps:=16, rounded:=false) -> void:
	var last:Array[Vector3]=[]
	var bands:=4 if rounded else 2
	var col:=Color(ink.r,ink.g,ink.b,0)
	for i in steps+1:
		var t:=float(i)/steps
		var p:=a.lerp(b,t)+bend*sin(t*PI)
		var side:=(b-a+bend*PI*cos(t*PI)).normalized().orthogonal()
		var row:Array[Vector3]=[]
		for j in bands+1:
			var q:=j*2.0/bands-1.0
			var xy:=p+side*q*lerpf(wa,wb,t)
			var z:=_front(v,xy.x,xy.y)
			if z<0:return
			row.append(Vector3(xy.x,xy.y,z+lift+(0.0045 if rounded else 0.00045)*(1.0-q*q)))
		if i>0:
			for j in bands:
				var c:=col.darkened(0.15 if rounded and j==0 else 0.0)
				k._quad(last[j],row[j],row[j+1],last[j+1],Vector3.BACK,c)
		last=row

static func _lips(k:MeshKit, ink:Color, smile:float, span:float) -> void:
	# Slight cupid's bow and tapered corners, leave clearance for animated mouth.
	for side in [-1.0,1.0]:
		var last:=Vector3(0,0.0825,0.1008)
		for i in range(1,7):
			var t:=i/6.0
			var p:=Vector3(t*span*side,0.0825+smile*t*t+0.0006*sin(2.0*PI*t),0.1008-0.0016*t*t)
			_seg(k,last,p,lerpf(0.0017,0.00055,(i-1)/6.0),lerpf(0.0017,0.00055,t),6,Color(ink.r,ink.g,ink.b,0),false)
			last=p
	_seg(k,Vector3(-0.007,0.077,0.098),Vector3(0.006,0.077,0.098),0.0008,0.0005,6,Color(0.99,0.75,0.68,0),false)

# Diagonal pinch folds around elbows, knees and the boot shaft.
static func _fold(k:MeshKit, y:float, radius:float, z:float, height:float, skew:float, col:Color, phase:float) -> void:
	var prev:Array[Vector3]=[]
	for i in 37:
		var th:=TAU*i/36.0
		var edge:=cos(2.0*th+phase)
		var dy:=skew*cos(th+phase)+height*0.28*edge
		var row:Array[Vector3]=[]
		for j in 6:
			var r:=radius+height*float([-0.26,0.08,0.32,0.45,0.19,-0.14][j])*(1.0+0.46*edge)
			row.append(Vector3(r*cos(th),y+dy+height*float([-1.0,-0.53,-0.27,0.08,0.39,0.72][j]),z+r*sin(th)))
		if i>0:
			for j in 5:
				var shade:=col.darkened(0.16) if j==0 else (col.lightened(0.055) if j==2 else col)
				k._quad(prev[j],row[j],row[j+1],prev[j+1],Vector3(cos(th),0,sin(th)),shade)
		prev=row

static func _shoe(k:MeshKit, shoe:Color, sole:Color, w:float, sd:float) -> void:
	# Contoured heel, instep and rounded toe share a bevelled sole.
	var rows:=[[ -0.497,0.94,sole.darkened(0.38)],[-0.492,1.0,sole.darkened(0.3)],[-0.485,1.0,sole],[-0.476,0.985,sole],[-0.472,0.94,shoe.darkened(0.25)],[-0.459,0.95,shoe],[-0.438,0.83,shoe.lightened(0.055)],[-0.429,0.53,shoe]]
	var prev:Array[Vector3]=[]
	for j in rows.size():
		var row:Array[Vector3]=[]
		for i in 48:
			var a:=i*TAU/48.0
			var f:=sin(a)
			var rad:float=rows[j][1]
			var dx:=0.052*w*rad*cos(a)*(1.0+0.12*f+0.09*f*f)
			var dz:=(0.055+0.137*rad*f)*w
			var dy:float=rows[j][0]+0.009*pow(maxf(0.0,f),4.0)+(0.017*(1.0-f) if j>=6 else 0.0)
			row.append(Vector3(dx-0.005*sd*f*f,dy,dz))
		if j>0:
			for i in 48:
				var l:=(i+1)%48
				k._quad(prev[i],prev[l],row[l],row[i],row[i]-Vector3(0,-0.457,0.055*w),rows[j][2])
		if j==0 or j==rows.size()-1:
			for i in 48:
				k._tri(Vector3(0,float(rows[j][0])+(0.018 if j>0 else 0.0),0.055*w),row[i],row[(i+1)%48],Vector3.DOWN if j==0 else Vector3.UP,rows[j][2])
		prev=row
	# Stitched toe and tied laces on the rising tongue.
	var lace:=shoe.lightened(0.16)
	# Raised welt follows the outer edge. Shallow traction bars sit flush
	# with the heel and toe instead of intersecting the ground.
	for i in 10:
		var z:=(-0.052+0.022*i)*w
		var f:=(z/w-0.055)/0.137
		var width:=0.086*w*sqrt(maxf(0,1-f*f))
		k.box(MeshKit.t(Vector3(0,-0.497+0.009*pow(maxf(f,0),4),z),Vector3(0,sd*0.13,0)),Vector3(width,0.0032,0.009),sole.darkened(0.22))
	for i in 4:
		var z:=(0.052+0.017*i)*w
		var y:=-0.406-i*0.0042
		for side in [-1.0,1.0]:
			k.sphere(MeshKit.t(Vector3(side*0.023*w,y-0.001,z)),0.0048,7,4,shoe.lightened(0.28),Vector3(1,0.52,1))
			_seg(k,Vector3(-0.023*w*side,y,z),Vector3(0.024*w*side,y-0.003,z+0.014*w),0.0027,0.0025,6,lace,false)
	_fold(k,-0.393,0.047*w,-0.004,0.011,0.004,shoe,sd)

static func _fist(k: MeshKit, at: Vector3, skin_in: Color, nail_in: Color, w: float, side: float) -> void:
	var skin:= Color(skin_in.r, skin_in.g, skin_in.b, 0.3)
	var nail:= Color(nail_in.r, nail_in.g, nail_in.b, 0.3)
	var pn:= Vector3(- side, 0.0, 0.25).normalized()
	k.sphere(MeshKit.t(at + Vector3(0, -0.047 * w, 0)), 0.041 * w, 15, 10, skin, Vector3(0.66, 1.0, 0.98))
	for f in 4:
		var z:= (0.021 - f * 0.014) * w
		var kn:= at + Vector3(- side * 0.002 * w, -0.084 * w, z)
		k.sphere(MeshKit.t(kn), 0.0112 * w, 12, 7, skin)
		var mid:= kn + (pn * 0.75 + Vector3.UP * 0.35).normalized() * 0.021 * w
		_seg(k, kn, mid, 0.0102 * w, 0.009 * w, 6, skin, true, nail)
		k.sphere(MeshKit.t(mid),0.0092*w,9,6,skin)
		_seg(k,mid,mid+Vector3(0,0.020,-0.002),0.009*w,0.006*w,7,skin,true,nail)
	var tb:= at + Vector3(- side * 0.016 * w, -0.042 * w, 0.03 * w)
	var tt:= at + Vector3(- side * 0.024 * w, -0.074 * w, 0.004 * w)
	_seg(k, tb, tt, 0.011 * w, 0.0088 * w, 6, skin, true, nail)
const CEL_SHADER:= "\nshader_type spatial;\nrender_mode cull_back, specular_disabled, ambient_light_disabled;\nuniform vec3 shade : source_color = vec3(0.52, 0.54, 0.78);\nuniform float shade_amount = 0.52;\nuniform float fill = 0.14;\nuniform float rim_amount = 0.28;\nuniform vec3 rim_color : source_color = vec3(1.0, 0.91, 0.84);\nuniform vec3 flash : source_color = vec3(0.0);\nuniform float wound = 0.0;\nvarying vec3 vcol;\nvoid vertex() {\n\tvcol = COLOR.rgb;\n}\nvoid fragment() {\n\tvec3 c = mix(vcol, vcol * vec3(0.76, 0.2, 0.18), wound);\n\tALBEDO = c;\n\tROUGHNESS = 1.0;\n\tfloat fres = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);\n\tvec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;\n\tfloat hemi = clamp(wn.y * 0.5 + 0.5, 0.0, 1.0);\n\tvec3 amb = mix(vec3(0.78, 0.82, 1.02), vec3(1.05, 1.01, 0.97), hemi);\n\tfloat rim = smoothstep(0.62, 0.86, fres) * rim_amount * (0.65 + 0.35 * hemi);\n\tEMISSION = flash + c * (fill * amb + rim_color * rim);\n}\nvoid light() {\n\tfloat ndl = dot(NORMAL, LIGHT);\n\tfloat step1 = smoothstep(-0.10, 0.06, ndl);\n\tfloat step2 = smoothstep(0.36, 0.78, ndl);\n\tfloat lit = (0.70 * step1 + 0.30 * step2) * ATTENUATION;\n\tfloat edge = (ndl + 0.02) / 0.15; float term = exp(-edge*edge) * ATTENUATION * 0.12;\n\tvec3 h = normalize(LIGHT + VIEW);\n\tfloat spec = smoothstep(0.935, 0.975, dot(NORMAL, h)) * ATTENUATION * 0.18;\n\tvec3 warm_edge = vec3(1.05, 0.76, 0.66) * term;\n\tDIFFUSE_LIGHT += LIGHT_COLOR / PI * (mix(shade * shade_amount, vec3(0.74), lit) + warm_edge + vec3(spec));\n}\n"
static var _cel_shader: Shader
static func make_material(per_vertex: bool, outline_w:= 0.0048) -> Material:
	if per_vertex:
		var m:= StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.emission_enabled = true
		m.emission = Color.BLACK
		m.roughness = 0.85
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		return m
	if _cel_shader == null:
		_cel_shader = Shader.new()
		_cel_shader.code = CEL_SHADER
	var sm:= ShaderMaterial.new()
	sm.shader = _cel_shader
	if outline_w > 0.0:
		sm.next_pass = outline_material(outline_w)
	return sm
const OUTLINE_SHADER:= "\nshader_type spatial;\nrender_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled, fog_disabled;\nuniform float width = 0.011;\nuniform vec4 line_color : source_color = vec4(0.06, 0.05, 0.08, 1.0);\nvoid vertex() {\n\tfloat dist = max(1.0, -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z);\n\tfloat sc = clamp(dist * 0.24, 0.75, 1.85);\n\tVERTEX += NORMAL * width * sc * COLOR.a;\n}\nvoid fragment() {\n\tALBEDO = line_color.rgb;\n}\n"
static var _outline_shader: Shader
static func outline_material(w: float) -> ShaderMaterial:
	if _outline_shader == null:
		_outline_shader = Shader.new()
		_outline_shader.code = OUTLINE_SHADER
	var m:= ShaderMaterial.new()
	m.shader = _outline_shader
	m.set_shader_parameter("width", w)
	return m
static func _k() -> MeshKit:
	return MeshKit.character()
static func _seg(k: MeshKit, a: Vector3, b: Vector3, ra: float, rb: float, seg: int, col: Color, caps:= true, col_b:= Color(0, 0, 0, 0), flat:= 1.0) -> void:
	var d:= b - a
	var l:= d.length()
	if l < 1e-05:
		return
	var y:= d / l
	var ref:= Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x:= y.cross(ref).normalized()
	var z:= x.cross(y).normalized()
	k.cyl(Transform3D(Basis(x, y, z * flat), a), ra, rb, l, seg, col, caps, col_b)
static func _hand(k: MeshKit, at: Vector3, skin_in: Color, nail_in: Color, w: float, side: float) -> void:
	var skin:= Color(skin_in.r, skin_in.g, skin_in.b, 0.3)
	var shade:= Color(skin_in.r * 0.91, skin_in.g * 0.87, skin_in.b * 0.86, 0.3)
	var nail:= Color(nail_in.r, nail_in.g, nail_in.b, 0.3)
	var pn:= Vector3(- side, 0.0, 0.25).normalized()
	k.sphere(MeshKit.t(at + Vector3(0, -0.04 * w, 0)), 0.041 * w, 14, 9, skin, Vector3(0.46, 1.16, 0.88))
	# Palm heel & knuckle ridge
	k.sphere(MeshKit.t(at + Vector3(-side * 0.008 * w, -0.03 * w, 0.014 * w)), 0.022 * w, 10, 7, shade, Vector3(0.75, 1.05, 0.9))
	for f in 4:
		var z:= (0.022 - f * 0.0145) * w
		var base:= at + Vector3(- side * 0.004 * w, -0.08 * w, z)
		var l1:= (0.031 if f in [1, 2] else 0.026) * w
		var mid:= base + (Vector3.DOWN * 0.75 + pn * 0.35).normalized() * l1
		var distal:=mid+(Vector3.DOWN*0.54+pn*0.7).normalized()*l1*0.49
		var tip:=distal+(Vector3.DOWN*0.23+pn*0.9).normalized()*l1*0.43
		k.sphere(MeshKit.t(base), 0.009 * w, 8, 6, skin)
		_seg(k, base, mid, 0.0085 * w, 0.0076 * w, 6, skin, false, shade)
		_seg(k,mid,distal,0.0076*w,0.0066*w,8,skin,false,shade)
		k.sphere(MeshKit.t(distal),0.0067*w,8,5,skin)
		_seg(k,distal,tip,0.0066*w,0.0053*w,8,skin,false)
		var bed:=distal.lerp(tip,0.69)+Vector3(0.0014*side,-0.0054,0)*w
		k.sphere(MeshKit.t(bed,Vector3(0,0,side*0.26)),0.0048*w,10,5,nail,Vector3(1.31,0.27,0.86))
		k.sphere(MeshKit.t(mid),0.0077*w,8,5,skin)
		k.sphere(MeshKit.t(tip),0.0054*w,7,5,skin)
	var tb:= at + Vector3(- side * 0.012 * w, -0.035 * w, 0.03 * w)
	var tm:= tb + Vector3(- side * 0.25, -0.75, 0.6).normalized() * 0.03 * w
	_seg(k, tb, tm, 0.0096 * w, 0.008 * w, 6, skin, false, shade)
	_seg(k, tm, tm + (Vector3(- side * 0.6, -0.6, 0.4)).normalized() * 0.022 * w, 0.008 * w, 0.0056 * w, 6, skin, true, nail)
static func _arms(parts: Dictionary, upper: Color, fore: Color, skin: Color, nail: Color, w:= 1.0, cuff:= Color(0, 0, 0, 0)) -> void:
	var upper_sh:= upper.darkened(0.08)
	var fore_sh:= fore.darkened(0.08)
	for side: String in ["l", "r"]:
		var sd:= 1.0 if side == "l" else -1.0
		var ua:= _k()
		# Sculpted deltoid cap + anatomical bicep/tricep loft
		ua.sphere(MeshKit.t(Vector3(0.004 * sd * w, -0.014, 0)), 0.066 * w, 20, 12, upper, Vector3(1.06, 1.08, 0.98))
		ua.loft(Transform3D(), [
			[-0.295, 0.048 * w, 0.047 * w, 0.005, upper_sh],
			[-0.26, 0.051*w, 0.053*w, 0.009, upper_sh],
			[-0.215, 0.059 * w, 0.056 * w, 0.008, upper],
			[-0.17, 0.066*w, 0.069*w, 0.012, upper],
			[-0.125, 0.067 * w, 0.065 * w, 0.006, upper],
			[-0.030, 0.066 * w, 0.063 * w, 0.000, upper],
		], 20, false)
		ua.sphere(MeshKit.t(Vector3(0, -0.30, 0.005)), 0.049 * w, 16, 10, upper_sh, Vector3(0.98, 0.96, 1.02))
		parts["sh_" + side] = ua
		var fa:= _k()
		# Sculpted forearm brachioradialis taper + wrist fold
		fa.loft(Transform3D(), [
			[-0.245, 0.032 * w, 0.030 * w, 0.000, fore_sh],
			[-0.203, 0.036*w, 0.034*w, 0.002, fore],
			[-0.155, 0.043 * w, 0.041 * w, 0.003, fore],
			[-0.10, 0.050*w, 0.047*w, 0.006, fore],
			[-0.065, 0.052 * w, 0.050 * w, 0.006, fore],
			[0.002,  0.049 * w, 0.048 * w, 0.005, fore_sh],
		], 20, false)
		if cuff.a > 0.0:
			_seg(fa, Vector3(0, -0.195, 0), Vector3(0, -0.248, 0), 0.044 * w, 0.041 * w, 14, cuff, true, cuff.darkened(0.14))
			_seg(fa, Vector3(0, -0.242, 0), Vector3(0, -0.249, 0), 0.042 * w, 0.042 * w, 14, cuff.lightened(0.12), false)
		fa.sphere(MeshKit.t(Vector3(0, -0.252, 0)), 0.032 * w, 14, 8, skin, Vector3(1.0, 0.72, 0.92))
		if upper==skin:
			ua.sphere(MeshKit.t(Vector3(0.006*sd,-0.162,0.042*w),Vector3(-0.06,0,0.04*sd)),0.043*w,14,10,upper.lightened(0.028),Vector3(0.94,2.34,0.92))
		elif upper==fore:
			_fold(ua,-0.245,0.055*w,0.008,0.012,0.017,upper,sd)
			_fold(ua,-0.211,0.058*w,0.008,0.009,-0.013,upper,sd+1.2)
		if fore!=skin:
			_fold(fa,-0.048,0.052*w,0.006,0.012,-0.012,fore,sd)
		parts["el_" + side] = fa
		var ho:= _k()
		_hand(ho, Vector3(0, -0.255, 0.0), skin, nail, w, sd)
		parts["hand_%s_open" % side] = ho
		var hf:= _k()
		_fist(hf, Vector3(0, -0.255, 0.0), skin, nail, w, sd)
		parts["hand_%s_fist" % side] = hf
static func _legs(parts: Dictionary, thigh: Color, shin: Color, shoe: Color, w:= 1.0, wide:= 1.0, sole:= Color(0, 0, 0, 0), barefoot:= false) -> void:
	var th_sh:= thigh.darkened(0.08)
	var sh_sh:= shin.darkened(0.09)
	var sole_c:= sole if sole.a > 0.0 else shoe.darkened(0.35)
	var shoe_hi:= shoe.lightened(0.12)
	for side: String in ["l", "r"]:
		var th:= _k()
		th.sphere(MeshKit.t(Vector3(0, 0.0, 0)), 0.084 * w * wide, 18, 11, thigh)
		# Sculpted quad & hamstring contour
		th.loft(Transform3D(), [
			[-0.445, 0.060 * w * wide, 0.060 * w * wide, 0.008, th_sh],
			[-0.392,0.064*w*wide,0.063*w*wide,0.01,thigh],
			[-0.310, 0.072 * w * wide, 0.074 * w * wide, 0.011, thigh],
			[-0.150, 0.086 * w * wide, 0.088 * w * wide, 0.006, thigh],
			[-0.015, 0.085 * w * wide, 0.085 * w * wide, 0.000, thigh],
		], 20, false)
		th.sphere(MeshKit.t(Vector3(0, -0.45, 0.009)), 0.060 * w * wide, 16, 10, th_sh, Vector3(0.98, 1.0, 1.04))
		parts["hip_" + side] = th
		var sh:= _k()
		var ankle_w:= 0.044 * w * (1.0 + (wide - 1.0) * 1.18)
		var calf_w:= 0.063 * w * (1.0 + (wide - 1.0) * 1.06)
		sh.loft(Transform3D(), [
			[-0.415, ankle_w, ankle_w * 1.02, -0.004, sh_sh],
			[-0.275, ankle_w * 1.12, ankle_w * 1.16, -0.008, shin],
			[-0.195,calf_w*0.94,calf_w,-0.012,shin],
			[-0.125, calf_w, calf_w * 1.06, -0.006, shin],
			[0.002,  0.060 * w * wide, 0.060 * w * wide, 0.008, sh_sh],
		], 20, false)
		if w<1.34 and not barefoot:
			_fold(th,-0.388,0.064*w*wide,0.01,0.014,0.018,thigh,0.6)
			_fold(sh,-0.039,0.062*w*wide,0.003,0.011,-0.016,shin,0.9)
			_fold(sh,-0.337,ankle_w*1.08,-0.005,0.012,0.009,shin,1.4)
		sh.sphere(MeshKit.t(Vector3(0,-0.414,-0.002)),0.048*w,14,8,shoe,Vector3(0.98,0.92,1.1))
		if barefoot:
			var mirror:= 1.0 if side=="l" else -1.0
			sh.sphere(MeshKit.t(Vector3(0,-0.445,0.045),Vector3(0.14,0,0)),0.052,14,8,shoe,Vector3(0.91,0.75,1.91))
			for j in 5:
				var at:= Vector3(mirror*(-0.035+0.018*j),-0.466,0.141-j*0.006)
				sh.sphere(MeshKit.t(at),0.012-j*0.00085,7,5,shoe,Vector3(0.98,0.95,1.65))
		else:
			_shoe(sh,shoe,sole_c,w,1.0 if side=="l" else -1.0)
		if not barefoot and w<1.34:
			_fold(th,-0.354,0.068*w*wide,0.011,0.011,-0.024,thigh,1.15)
			_fold(sh,-0.29,ankle_w*1.14,-0.008,0.009,-0.018,shin,0.25)
		parts["kn_" + side] = sh
static func _traps(k: MeshKit, col: Color, w: float) -> void:
	for s in [-1.0, 1.0]:
		_seg(k, Vector3(0.05 * s, 0.475, -0.01), Vector3(0.205 * s * w, 0.445, 0.0), 0.076 * w, 0.066 * w, 14, col, true, col.darkened(0.06), 0.85)
static func _lid(skin: Color) -> MeshKit:
	var k:= _k()
	k.sphere(MeshKit.t(Vector3(0, -0.0005, 0.0)), 0.0235, 10, 6, Color(skin.r * 0.96, skin.g * 0.92, skin.b * 0.9, 0.0), Vector3(1.06, 0.56, 0.38))
	k.box(MeshKit.t(Vector3(0, -0.011, 0.006)), Vector3(0.046, 0.0036, 0.004), Color(0.1, 0.07, 0.07, 0.0))
	return k
static func _mouth_mesh() -> MeshKit:
	var k:= _k()
	k.sphere(MeshKit.t(Vector3.ZERO), 0.0128, 10, 6, Color(0.24, 0.06, 0.08, 0.0), Vector3(1.48, 0.92, 0.35))
	k.box(MeshKit.t(Vector3(0, 0.0075, 0.0025)), Vector3(0.028, 0.0042, 0.003), Color(0.96, 0.94, 0.91, 0.0))
	return k
static func _head_base(skin_in: Color, shade: Color, w:= 1.0) -> MeshKit:
	var skin:= Color(skin_in.r, skin_in.g, skin_in.b, 0.7)
	var neck_sh:= Color(shade.r, shade.g, shade.b, 0.65)
	var k:= _k()
	_seg(k, Vector3(0, -0.072, 0), Vector3(0, 0.072, 0.005), 0.055 * w, 0.047 * w, 18, skin, false, neck_sh)
	# Subtle sternocleidomastoid neck tendons
	for s in [-1.0, 1.0]:
		_seg(k, Vector3(0.036 * s * w, 0.045, -0.004), Vector3(0.012 * s * w, -0.055, 0.044 * w), 0.012 * w, 0.008 * w, 6, Color(shade.r, shade.g, shade.b, 0.0))
	# Continuous anime jaw, cheek and brow sections with sculpted chin taper & flattened facial plane.
	var rings:= [[0.034, 0.010, 0.046, 0.036], [0.037, 0.021, 0.038, 0.050], [0.045, 0.034, 0.029, 0.062],
		[0.054, 0.046, 0.023, 0.070], [0.064, 0.056, 0.020, 0.075], [0.076, 0.066, 0.015, 0.082], [0.088, 0.074, 0.009, 0.089],
		[0.103, 0.082, 0.004, 0.096], [0.120, 0.089, 0.000, 0.101], [0.134, 0.092, -0.003, 0.101], [0.147, 0.095, -0.005, 0.102],
		[0.162, 0.096, -0.006, 0.104], [0.176, 0.096, -0.006, 0.105], [0.205, 0.091, -0.009, 0.100],
		[0.232, 0.078, -0.012, 0.086], [0.254, 0.051, -0.012, 0.060], [0.267, 0.001, -0.012, 0.001]]
	var last: Array[Vector3] = []
	for row: Array in rings:
		var ring: Array[Vector3] = []
		for i in 68:
			var a:= TAU * i / 68.0
			var front:= cos(a)
			var z:= pow(front, 0.73) if front > 0.0 else front
			var x:float = sin(a)*row[1]*w
			var y:float = row[0]
			var depth:float = row[2]+row[3]*z
			if front>0.0:
				# Round the cheeks below the eye line, taper into the temples,
				# and blend a raised nasal bridge into the existing tip.
				var cheek:= exp(-pow((absf(x)-0.049)/0.026,2)-pow((y-0.119)/0.021,2))
				var bridge:= exp(-pow(x/0.010,2)-pow((y-0.129)/0.028,2))
				var orbit:= exp(-pow((absf(x)-0.038)/0.020,2)-pow((y-0.148)/0.010,2))
				depth += front*(0.0031*cheek+0.006*bridge-0.0018*orbit)
			ring.append(Vector3(x,y,depth))
		if not last.is_empty():
			for i in 68:
				var j:= (i+1)%68
				var normal:= (ring[i]+ring[j])*0.5 - Vector3(0,0.15,-0.01)
				var tint:= skin.lerp(neck_sh, 0.58 if row[0] < 0.068 else (0.14 if row[0] < 0.095 else 0.04))
				k._quad(last[i],last[j],ring[j],ring[i],normal,tint)
		last = ring
	# Sculpted ears with inner concha shadow
	for s in [-1.0, 1.0]:
		k.sphere(MeshKit.t(Vector3(0.095 * s * w, 0.142, -0.004)), 0.023 * w, 16, 10, Color(skin.r * 0.96, skin.g * 0.94, skin.b * 0.93, 0.4), Vector3(0.42, 1.04, 0.78))
		k.sphere(MeshKit.t(Vector3(0.099 * s * w, 0.141, 0.001)), 0.012 * w, 12, 7, Color(shade.r * 0.9, shade.g * 0.85, shade.b * 0.85, 0.0), Vector3(0.32, 0.85, 0.55))
		var ear:=Color(skin.r,skin.g*0.93,skin.b*0.93,0.08)
		var p:=Vector3(0.098*s*w,0.126,0.002)
		for j in 11:
			var a:=-1.28+0.432*(j+1)
			var v:=Vector3((0.098+0.006*cos(a))*s*w,0.141+0.018*sin(a),0.007+0.004*cos(a))
			_seg(k,p,v,0.0028,0.0025,7,ear,false)
			p=v
	# Crisp anime nose bridge + subtle underside shadow
	_seg(k, Vector3(0, 0.154, 0.094), Vector3(0, 0.115, 0.112), 0.004 * w, 0.0034 * w, 12, Color(skin_in.r * 0.97, skin_in.g * 0.94, skin_in.b * 0.93, 0.0))
	k.sphere(MeshKit.t(Vector3(0, 0.112, 0.107)), 0.005 * w, 6, 4, Color(shade.r * 0.88, shade.g * 0.82, shade.b * 0.82, 0.0), Vector3(1.2, 0.5, 0.6))
	return k
static func _eyes(k: MeshKit, iris_in: Color, lash_in: Color, brow_in: Color, brow_tilt: float, glow:= 1.0, narrow:= 1.0, lid_skin:= Color(0, 0, 0, 0)) -> void:
	var iris:= Color(iris_in.r * glow, iris_in.g * glow, iris_in.b * glow, 0.0)
	var limbal:= Color(iris_in.r * 0.45, iris_in.g * 0.45, iris_in.b * 0.52, 0.0)
	var lash:= Color(lash_in.r, lash_in.g, lash_in.b, 0.0)
	var brow:= Color(brow_in.r, brow_in.g, brow_in.b, 0.0)
	for s in [-1.0, 1.0]:
		var e:= Vector3(0.038 * s, 0.148, 0.093)
		# Sclera + subtle upper shadow rim
		k.sphere(MeshKit.t(e), 0.0225, 16, 10, Color(0.95, 0.95, 0.98, 0.0), Vector3(1.0, 0.49 * narrow, 0.32))
		k.sphere(MeshKit.t(e + Vector3(0, 0.0038 * narrow, 0.002)), 0.020, 12, 6, Color(0.76, 0.78, 0.88, 0.0), Vector3(0.96, 0.22 * narrow, 0.25))
		# Outer limbal ring -> rich iris -> luminous lower crescent -> crisp pupil
		k.sphere(MeshKit.t(e + Vector3(0, -0.0014, 0.0050)), 0.0114, 16, 9, limbal, Vector3(0.92, 1.02 * narrow, 0.38))
		k.sphere(MeshKit.t(e + Vector3(0, -0.0016, 0.0062)), 0.0098, 16, 9, iris, Vector3(0.90, 0.98 * narrow, 0.38))
		k.sphere(MeshKit.t(e + Vector3(0, -0.0032 * narrow, 0.0078)), 0.0066, 10, 6, Color(minf(1.25, iris.r * 1.48 + 0.14), minf(1.25, iris.g * 1.38 + 0.14), minf(1.25, iris.b * 1.32 + 0.14), 0.0), Vector3(0.88, 0.72 * narrow, 0.36))
		k.sphere(MeshKit.t(e + Vector3(0, -0.0015, 0.0094)), 0.0038, 12, 7, Color(0.03, 0.03, 0.05, 0.0), Vector3(1.0, narrow, 0.4))
		# Dual anime catchlights (primary upper + secondary lower sparkle)
		k.sphere(MeshKit.t(e + Vector3(-0.0042 * s, 0.0032 * narrow, 0.0110)), 0.0029, 8, 5, Color(1.05, 1.05, 1.08, 0.0), Vector3(1.0, 1.0, 0.5))
		k.sphere(MeshKit.t(e + Vector3(0.0034 * s, -0.0038 * narrow, 0.0108)), 0.0015, 6, 4, Color(1.0, 1.0, 1.0, 0.0), Vector3(1.0, 1.0, 0.5))
		var crease:=Color(0.43,0.24,0.22,0)
		var prev:=e+Vector3(-0.021*s,-0.003*narrow,0.006)
		for j in range(1,10):
			var f:=j/9.0
			var p:=e+Vector3(s*(f*0.048-0.021),(-0.003+0.004*f-0.009*sin(f*PI))*narrow,0.0065+0.001*sin(f*PI)-0.004*f)
			_seg(k,prev,p,0.00058,0.00062,6,crease,false)
			prev=p
		_seg(k,e+Vector3(0.020*s,0.010*narrow,0.005),e+Vector3(0.033*s,0.016*narrow,0.001),0.0016,0.00022,6,lash)
		var line:= Color(0.11, 0.08, 0.12, 0.0)
		var inner:= e + Vector3(-0.024 * s, 0.002, 0.0075)
		var peak:= e + Vector3(0.006 * s, 0.0085 * narrow, 0.0092)
		var outer:= e + Vector3(0.031 * s, 0.0115 * narrow, 0.001)
		_seg(k, inner, peak, 0.0009, 0.0026, 6, line)
		_seg(k, peak, outer, 0.0027, 0.0004, 6, line)
		_seg(k, peak + Vector3(0, 0.0026, 0), outer + Vector3(0.002 * s, 0.0015, 0), 0.0018, 0.0003, 5, lash)
		_seg(k, e + Vector3(-0.012 * s, -0.009 * narrow, 0.005), e + Vector3(0.022 * s, -0.005 * narrow, 0.004), 0.0004, 0.0011, 5, Color(0.32, 0.19, 0.18, 0.0))
		if lid_skin.a > 0.0:
			var shade:= Color(lid_skin.r * 0.82, lid_skin.g * 0.74, lid_skin.b * 0.76, 0.0)
			_seg(k, inner + Vector3(0, 0.0072, -0.002), peak + Vector3(0, 0.0065, -0.003), 0.0003, 0.0009, 5, shade)
			_seg(k, peak + Vector3(0, 0.0065, -0.003), outer + Vector3(0, 0.0052, -0.004), 0.0009, 0.0002, 5, shade)
		_seg(k, Vector3(0.019 * s, 0.181 - brow_tilt * 0.012, 0.099), Vector3(0.067 * s, 0.184 + brow_tilt * 0.012, 0.092), 0.0044, 0.001, 7, brow, true, brow, 0.58)
static func _lock(k: MeshKit, root: Vector3, end: Vector3, width: float, bend: Vector3, col: Color, tip: Color) -> void:
	var axis:= (end - root).normalized()
	var side:= axis.cross(Vector3.FORWARD)
	if side.length_squared() < 0.01:
		side = axis.cross(Vector3.UP)
	side = side.normalized()
	var normal:= side.cross(axis).normalized()
	var sheen:= col.lerp(tip, 0.45).lightened(0.14)
	var last: Array[Vector3] = []
	var facets:= 8 if width<0.021 else 10
	var spans:= 8 if width<0.025 else 10
	for i in spans+1:
		var t:=float(i)/spans
		var mid:= root.lerp(end, t) + bend * sin(t * PI)
		var size:= width*(0.8+0.48*sin(PI*t))*(1.0-0.992*pow(t,1.54))
		var tangent:= (end-root+bend*(PI*cos(t*PI))).normalized()
		var across:= (side-tangent*side.dot(tangent)).normalized()
		var depth:= across.cross(tangent).normalized()
		if across.length_squared()<0.5:
			across = side
			depth = normal
		var ring: Array[Vector3] = []
		for j in facets:
			var a:= TAU * j / facets
			ring.append(mid + (across*cos(a)+depth*sin(a)*(0.47+0.08*cos(a*3))) * size)
		if i > 0:
			var base_tone:= col.lerp(tip,t*0.9).lerp(sheen,0.65*exp(-pow((t-0.47)/0.124,2)))
			for j in facets:
				var u:= (j + 1) % facets
				var tone:= base_tone.darkened(0.12 if j>=facets/2 else 0.0)
				k._quad(last[j], last[u], ring[u], ring[j], (ring[j] + ring[u]) * 0.5 - mid, tone)
		last = ring

static func _hair(k: MeshKit, col: Color, tip: Color, seed_v: int, n: int, up: float, length: float, bangs: Array) -> void:
	var r:= RandomNumberGenerator.new()
	r.seed = seed_v
	col = Color(col.r, col.g, col.b, 0.6)
	tip = Color(tip.r, tip.g, tip.b, 0.6)
	var root_sh:= Color(col.r * 0.82, col.g * 0.82, col.b * 0.85, 0.6)
	k.sphere(MeshKit.t(Vector3(0, 0.206, -0.032)), 0.114, 16, 10, col, Vector3(1.01, 0.81, 1.03))
	k.sphere(MeshKit.t(Vector3(0, 0.15, -0.056)), 0.111, 16, 10, root_sh, Vector3(1.03, 0.92, 0.96))
	for i in n:
		var layer:= i % 3
		var a:= float(i) * 2.39996 + r.randf_range(-0.25, 0.25)
		var el: float = [r.randf_range(0.05, 0.4), r.randf_range(0.45, 0.8), r.randf_range(0.9, 1.3)][layer]
		var dir:= Vector3(cos(a) * cos(el), sin(el) * up + 0.15, sin(a) * cos(el) - 0.4).normalized()
		if dir.z > 0.25:
			dir.z *= 0.35
			dir = dir.normalized()
		var base:= Vector3(0, 0.193, -0.03) + Vector3(dir.x, dir.y * 0.75, dir.z) * 0.08
		var l:= r.randf_range(0.62, 1.04) * length * 0.80 * (0.92 if layer == 0 else 1.0)
		_lock(k, base, base + dir * l, 0.032, Vector3(0.011, 0.014, 0.006), col, tip)
		if i % 2 == 0:
			_lock(k, base, base + dir * l * 1.18 + Vector3(0.022, 0.009, -0.013), 0.018, Vector3(-0.012, 0.013, 0.004), col, tip)
	for i in 10:
		var sd:= -1.0 if i % 2 == 0 else 1.0
		var nape:= i >= 4
		var base3:= Vector3(sd * (0.048 if nape else 0.094), 0.155 if nape else 0.172, -0.072 if nape else -0.015)
		var dir3:= Vector3(sd * (0.28 if nape else 0.22), -0.78, -0.56 if nape else -0.18).normalized()
		_lock(k, base3, base3 + dir3 * length * r.randf_range(0.48, 0.68), 0.023, Vector3(0.006 * sd, -0.008, -0.008), root_sh, tip)
	for b: Array in bangs:
		var base2:= Vector3(b[0], 0.244, 0.074)
		var tipp:= base2 + Vector3(b[2],-minf(float(b[1])*(1.13 if seed_v==5 else 1.0),0.085),0.038)
		_lock(k, base2, tipp, 0.023, Vector3(0.011, 0.002, 0.014), col, tip)
static func build_gojo(per_vertex: bool, borrowed:= false) -> Rig:
	var hair:= Color("eef1f8"); var hair_tip:= Color("d6e0f5"); var skin:= Color("ebc6ae"); var shade:= Color("d6ab94")
	var navy:= Color("20283e"); var navy2:= Color("2b3550"); var navy_dark:= Color("141a2c"); var black:= Color("0d0e12")
	var key:= "yutajo" if borrowed else "gojo"
	if borrowed:
		navy = Color("181927")
		navy2 = Color("2b2b3b")
		navy_dark = Color("0e1020")
		hair = Color("f5f7fd")
		hair_tip = Color("aec2da")
	var parts:= _baked_parts(key)
	if parts.is_empty():
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.168, 0.118, 0.0, navy_dark],
			[-0.02, 0.164, 0.115, 0.0, navy],
			[0.08, 0.158, 0.110, 0.0, navy],
		], 16, true)
		hp.cyl(MeshKit.t(Vector3(0, -0.16, 0.0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.19, 0.168, 0.09, 18, Color("eee8dc") if borrowed else navy, false, Color("d6d0c3") if borrowed else navy)
		parts["hips"] = hp
		parts["dg_hem_b"] = _panel(0.3, 0.135, 0.03, navy, navy_dark, 1.12)
		parts["dg_hem_fl"] = _panel(0.152, 0.135, 0.03, navy, navy_dark, 1.12)
		parts["dg_hem_fr"] = _panel(0.152, 0.135, 0.03, navy, navy_dark, 1.12)
		var ch:= _k()
		# Sculpted athletic V-taper Jujutsu High jacket / compression shirt
		ch.loft(Transform3D(), [
			[-0.06, 0.150, 0.102, 0.000, navy_dark],
			[0.06,  0.164, 0.110, 0.003, navy],
			[0.20,  0.192, 0.126, 0.008, navy2],
			[0.34,  0.206, 0.132, 0.006, navy2],
			[0.44,  0.175, 0.108, -0.004, navy],
		], 18, true)
		if borrowed:
			# Athletic compression-shirt pectoral/deltoid contours for Yutajo
			for s in [-1.0, 1.0]:
				ch.sphere(MeshKit.t(Vector3(0.075 * s, 0.31, 0.092)), 0.076, 12, 8, navy2.lightened(0.06), Vector3(1.18, 0.74, 0.45))
		_seg(ch, Vector3(0, 0.38, 0.0), Vector3(0, 0.6, 0.0), 0.085, 0.083, 24, navy, true, navy2)
		_seg(ch, Vector3(0, 0.57, 0.0), Vector3(0, 0.605, 0.0), 0.083, 0.085, 24, navy_dark, false)
		_traps(ch, navy2, 1.02)
		var fabric:=ch.v.duplicate()
		if not borrowed:
			_trim(ch,fabric,Vector2(0,0.42),Vector2(0.068,0.012),Vector2(0.036,0.01),0.006,0.005,navy_dark,0.002,24,true)
			_trim(ch,fabric,Vector2(-0.009,0.416),Vector2(0.060,0.012),Vector2(0.036,0.01),0.001,0.001,navy2.lightened(0.13))
		for side in [-1.0,1.0]:
			for j in 3:
				_trim(ch,fabric,Vector2(side*(0.144-j*0.012),0.272-j*0.087),Vector2(side*0.064,0.213-j*0.076),Vector2(0,-0.008),0.005,0.0007,navy2.lightened(0.044),0.0017,10)
		ch.cyl(MeshKit.t(Vector3(0, 0.52, 0.082), Vector3(PI * 0.5, 0, 0)), 0.016, 0.016, 0.008, 12, Color("b49858", 0.0))
		ch.cyl(MeshKit.t(Vector3(0, 0.52, 0.090), Vector3(PI * 0.5, 0, 0)), 0.0085, 0.0085, 0.002, 10, Color("6e5c34", 0.0))
		parts["spine"] = ch
		var hd:= _head_base(skin, shade)
		_eyes(hd, Color(0.30, 0.88, 1.05), Color("f6f9ff"), hair, -0.05, 1.38, 1.0, skin)
		_lips(hd,Color("945651"),0.0023 if not borrowed else 0.0,0.015)
		for s in [-1.0, 1.0]:
			hd.box(MeshKit.t(Vector3(0.0155 * s, 0.085, 0.0975), Vector3(0, 0, 0.48 * s)), Vector3(0.007, 0.0036, 0.004), Color("b06a62", 0.0))
		parts["lid"] = _lid(skin)
		parts["mouth"] = _mouth_mesh()
		for i in 3:
			var hk:= _k()
			_seg(hk, Vector3.ZERO, Vector3(0, -0.13, 0), 0.036, 0.0, 6, Color(hair.r, hair.g, hair.b, 0.6), true, Color(hair_tip.r, hair_tip.g, hair_tip.b, 0.6), 0.7)
			parts["dg_hair_%d" % (i + 1)] = hk
		if borrowed:
			var stitch:= Color("4c1e2e",0.0)
			for j in 13:
				var x:= (j-6.5)*0.0125
				var xx:= x+0.0125
				var a:= Vector3(x,0.195 + x*x*0.8,0.096 - 3.7*x*x)
				var b:= Vector3(xx,0.195 + xx*xx*0.8,0.096 - 3.7*xx*xx)
				_seg(hd,a,b,0.0017,0.0017,5,stitch)
				_seg(hd,a+Vector3(-0.0016,-0.0056,0.0006),a+Vector3(0.0016,0.006,0.0006),0.0011,0.0011,5,stitch)
			for sign_x in [-1.0,1.0]:
				_seg(hd,Vector3(0.02*sign_x,0.129,0.099),Vector3(0.059*sign_x,0.126,0.089),0.0022,0.0005,5,Color("9a615f",0.0))
			_hair(hd,hair,hair_tip,84,42,0.72,0.16,[[-0.08,0.065,-0.019],[-0.065,0.049,-0.014],[0.058,0.041,0.02],[0.078,0.064,0.025]])
		else:
			_hair(hd, hair, hair_tip, 5, 38, 0.94, 0.175, [[-0.078, 0.062, -0.012], [-0.054, 0.068, 0.008], [-0.022, 0.072, 0.014], [0.004, 0.082, -0.005], [0.028, 0.070, -0.015], [0.058, 0.064, -0.006], [0.080, 0.056, 0.014]])
		parts["head"] = hd
		_arms(parts, skin if borrowed else navy, skin if borrowed else navy, skin, Color("e8c8b8"), 1.0, navy_dark)
		if borrowed:
			for side in ["l","r"]:
				var arm: MeshKit = parts["sh_"+side]
				arm.sphere(MeshKit.t(Vector3(0,-0.012,0)),0.069,18,12,navy2)
				_seg(arm, Vector3(0,-0.008,0),Vector3(0,-0.134,0),0.069,0.067,18,navy2)
				_seg(arm, Vector3(0,-0.126,0),Vector3(0,-0.145,0),0.068,0.068,18,navy_dark)
			_legs(parts,Color("eee8dc"),Color("ded9d0"),black,1.0,1.47,Color("11111b"))
			for j in ["dg_hem_b","dg_hem_fl","dg_hem_fr"]:
				parts[j] = _panel(0.29 if j == "dg_hem_b" else 0.156,0.125,0.018,Color("eee8dc"),Color("d6d0c3"))
			_seg(hp,Vector3(0,-0.045,0),Vector3(0,0.075,0),0.189,0.18,22,Color("252233"),true,Color("42384c"),0.76)
		else:
			_legs(parts, navy2, navy2, black, 1.0, 1.05, Color("050506"))
		parts = _bake_parts(key, parts)
	var rr:= Rig.new()
	rr.build(parts, 1.06, make_material(per_vertex))
	rr.attach_extras(parts, SPEC_GOJO)
	rr.cosmetic.seed = 101
	rr.set_base("pocket")
	rr.pose("pocket")
	rr.snap()
	return rr
static func build_sukuna(per_vertex: bool) -> Rig:
	var hair:= Color("15161b"); var hair_tip:= Color("2e3140"); var skin:= Color("ebc6ae"); var shade:= Color("d3a891")
	var robe:= Color("e5e2d8"); var robe2:= Color("b8b2a4"); var sash:= Color("481a24"); var sash2:= Color("2c0e16"); var pants:= Color("29232e"); var ink:= Color("1d0d12")
	var ink0:= Color(ink.r, ink.g, ink.b, 0.0)
	var parts:= _baked_parts("sukuna")
	if parts.is_empty():
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.180, 0.130, 0.0, pants.darkened(0.1)],
			[0.01,  0.176, 0.126, 0.0, pants],
			[0.03,  0.182, 0.132, 0.0, sash2],
			[0.11,  0.184, 0.132, 0.0, sash],
		], 16, true)
		# Layered obi knot + gold cord accent
		hp.sphere(MeshKit.t(Vector3(0.09, 0.06, 0.125)), 0.044, 10, 7, sash, Vector3(1.25, 0.85, 0.65))
		hp.sphere(MeshKit.t(Vector3(0.09, 0.06, 0.142)), 0.022, 8, 6, sash2, Vector3(1.1, 0.7, 0.5))
		_seg(hp, Vector3(-0.14, 0.065, 0.115), Vector3(0.14, 0.065, 0.115), 0.008, 0.008, 6, Color("8a6a38", 0.0))
		parts["hips"] = hp
		parts["dg_sash_1"] = _panel(0.056, 0.24, 0.018, sash, sash2, 1.15)
		parts["dg_sash_2"] = _panel(0.050, 0.19, 0.016, sash, sash2, 1.12)
		var ch:= _k()
		ch.loft(Transform3D(), [
			[-0.06, 0.172, 0.118, 0.000, robe2],
			[0.08,  0.188, 0.128, 0.004, robe],
			[0.24,  0.208, 0.138, 0.008, robe],
			[0.37,  0.214, 0.138, 0.004, robe],
			[0.45,  0.180, 0.112, -0.004, robe2],
		], 18, true)
		# Inner panel follows the actual robe, including its V opening.
		var front:=ch.v.duplicate()
		_trim(ch,front,Vector2(0,0.261),Vector2(0,0.449),Vector2.ZERO,0.003,0.070,skin,0.002,22,true)
		ch.loft(Transform3D(),[[0.42,0.056,0.036,0.081,skin],[0.445,0.062,0.042,0.071,skin],[0.482,0.055,0.044,0.034,skin],[0.52,0.052,0.052,0.0,skin]],22,false)
		_seg(ch, Vector3(0, 0.38, -0.01), Vector3(0, 0.5, 0.0), 0.058, 0.052, 14, skin, false)
		_traps(ch, robe, 1.04)
		_seg(ch, Vector3(0, 0.43, -0.02), Vector3(0, 0.548, -0.015), 0.069, 0.054, 16, skin, false)
		parts["spine"] = ch
		var hd:= _head_base(skin, shade)
		_eyes(hd, Color("eb1636"), ink, hair, 0.55, 1.22, 0.78, skin)
		_lips(hd,Color("762534"),0.0048,0.019)
		parts["lid"] = _lid(skin)
		parts["mouth"] = _mouth_mesh()
		for i in 2:
			var hk2:= _k()
			_seg(hk2, Vector3.ZERO, Vector3(0, -0.13, 0), 0.034, 0.0, 6, Color(hair.r, hair.g, hair.b, 0.6), true, Color(hair_tip.r, hair_tip.g, hair_tip.b, 0.6), 0.7)
			parts["dg_hair_%d" % (i + 1)] = hk2
		_sukuna_marks(hd, ink0, Color("eb1636"), true)
		for side in [-1.0,1.0]:
			var collar:=Color("433044")
			var end:=Vector2(0,0.248)
			_seg(ch,Vector3(0.074*side,0.434,0.117),Vector3(0.063*side,0.495,0.055),0.015,0.012,12,collar,true,collar,0.48)
			_seg(ch,Vector3(0.063*side,0.495,0.055),Vector3(0.061*side,0.513,-0.018),0.012,0.010,12,collar,true,collar,0.45)
			_trim(ch,front,Vector2(0.074*side,0.436),end,Vector2(0.006*side,-0.005),0.015,0.012,collar,0.010,24,true)
			_trim(ch,front,Vector2(0.089*side,0.433),Vector2(0.014*side,0.246),Vector2(0.005*side,0),0.0038,0.0025,robe2,0.007,20)
			if side>0.0:
				_trim(ch,front,end,Vector2(-0.10,0.024),Vector2(-0.004,0),0.012,0.01,collar,0.007,21,true)
			for i in 3:
				_trim(ch,front,Vector2(0.16*side,0.26-i*0.048),Vector2(0.041*side,0.198-i*0.048),Vector2(0,-0.004),0.005,0.0009,Color("c5bcb4"),0.002,10)
		_hair(hd, hair, hair_tip, 11, 40, 1.18, 0.205, [[-0.064, 0.052, -0.012], [0.016, 0.052, -0.008], [0.062, 0.046, 0.012]])
		parts["head"] = hd
		_arms(parts, robe, skin, skin, Color("2a1418"), 1.04)
		var pants_d:= pants.darkened(0.24)
		for side: String in ["l", "r"]:
			var ua: MeshKit = parts["sh_" + side]
			ua.sphere(MeshKit.t(Vector3(0,-0.024,0)),0.089,16,10,robe,Vector3(1.04,0.92,1.06))
			_seg(ua, Vector3(0, -0.02, 0), Vector3(0, -0.3, 0.0), 0.090, 0.112, 16, robe, false)
			var fa: MeshKit = parts["el_" + side]
			_seg(fa, Vector3(0, 0.03, -0.01), Vector3(0, -0.165, -0.03), 0.112, 0.132, 16, robe, false, robe2)
			_seg(fa, Vector3(0, -0.158, -0.03), Vector3(0, -0.168, -0.03), 0.132, 0.133, 16, Color(0.32, 0.28, 0.30, 0.0), false)
			for b in 2:
				_seg(fa, Vector3(0, -0.205 - b * 0.018, 0), Vector3(0, -0.214 - b * 0.018, 0), 0.039, 0.0375, 12, ink0, false)
			parts["dg_sleeve_" + side] = _panel(0.23, 0.30, 0.034, robe, robe2, 1.14)
			parts["dg_hakama_" + side] = _panel(0.18, 0.37, 0.04, pants, pants_d, 1.28)
		_legs(parts, pants, pants, Color("19181c"), 1.02, 1.6)
		for side2: String in ["l", "r"]:
			var th: MeshKit = parts["hip_" + side2]
			for fz in [-1.0, 1.0]:
				th.box(MeshKit.t(Vector3(0.042 * fz, -0.24, 0.130), Vector3(0, 0, 0.04 * fz)), Vector3(0.024, 0.39, 0.02), Color(pants_d.r, pants_d.g, pants_d.b, 0.0))
		parts = _bake_parts("sukuna", parts)
	var rr:= Rig.new()
	rr.build(parts, 1.0, make_material(per_vertex))
	rr.attach_extras(parts, SPEC_SUKUNA)
	rr.cosmetic.seed = 202
	rr.set_base("relaxed")
	rr.pose("relaxed")
	rr.snap()
	return rr
static func build_mahoraga(per_vertex: bool) -> Rig:
	var pale:= Color("dbd4c5"); var pale2:= Color("bbb2a0"); var dark:= Color("32303c"); var steel:= Color("eef2fa"); var steel2:= Color("9aa6ba"); var gold:= Color("cfa64a")
	var parts:= _baked_parts("mahoraga")
	if parts.is_empty():
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.194, 0.142, 0.0, pale2],
			[0.00,  0.204, 0.148, 0.0, pale],
			[0.03,  0.212, 0.154, 0.0, dark],
			[0.10,  0.208, 0.150, 0.0, dark.darkened(0.15)],
		], 16, true)
		parts["hips"] = hp
		parts["dg_cloth_f"] = _panel(0.22, 0.40, 0.028, dark, dark.darkened(0.32), 1.15)
		parts["dg_cloth_b"] = _panel(0.24, 0.36, 0.028, dark, dark.darkened(0.32), 1.15)
		var ch:= _k()
		# Sculpted towering V-taper Divine General muscular torso
		ch.loft(Transform3D(), [
			[-0.06, 0.178, 0.128, 0.000, pale2],
			[0.08,  0.204, 0.144, 0.006, pale],
			[0.24,  0.258, 0.172, 0.012, pale],
			[0.37,  0.296, 0.184, 0.006, Color("e3dcd0")],
			[0.46,  0.236, 0.148, -0.008, pale2],
		], 18, true)
		for s in [-1.0, 1.0]:
			ch.sphere(MeshKit.t(Vector3(0.095 * s, 0.32, 0.125)), 0.102, 12, 8, pale, Vector3(1.28, 0.72, 0.52))
			ch.box(MeshKit.t(Vector3(0.19 * s, 0.17, -0.05), Vector3(0, 0.3 * s, 0.22 * s)), Vector3(0.09, 0.27, 0.15), pale2)
			for row in 3:
				ch.sphere(MeshKit.t(Vector3(0.045*s, 0.172-row*0.066,0.128-row*0.004),Vector3(0,0,0.12*s)),0.050,14,9,pale,Vector3(0.96,0.86,0.70))
			for rib in 3:
				_seg(ch, Vector3(0.11 * s, 0.25 - rib * 0.05, 0.125), Vector3(0.21 * s, 0.22 - rib * 0.05, 0.04), 0.015, 0.012, 6, pale2)
			ch.sphere(MeshKit.t(Vector3(0.26 * s, 0.41, 0.0)), 0.118, 12, 8, pale, Vector3(1.04, 0.88, 0.94))
		_seg(ch, Vector3(0, 0.4, 0), Vector3(0, 0.608, 0.0), 0.116, 0.082, 18, pale, false)
		for sg in [-1.0,1.0]:
			_seg(ch, Vector3(0.044*sg,0.555,0),Vector3(0.275*sg,0.428,0),0.070,0.095,14,pale)
			ch.sphere(MeshKit.t(Vector3(0.108*sg,0.348,0.154),Vector3(0,0,0.074*sg)),0.106,18,12,Color("e5dfd3"),Vector3(1.10,0.80,0.54))
		parts["spine"] = ch
		var hd:= _head_base(pale, pale2, 1.06)
		hd.sphere(MeshKit.t(Vector3(0,0.163,0.027)),0.106,24,16,pale,Vector3(1.05,0.94,0.86))
		# Iconic elongated curving cranial tail sweeping back behind Mahoraga's skull
		var tail_pts: Array[Vector3] = [
			Vector3(0, 0.21, -0.04), Vector3(0, 0.265, -0.15), Vector3(0, 0.275, -0.29),
			Vector3(0, 0.235, -0.43), Vector3(0, 0.145, -0.54), Vector3(0, 0.01, -0.60), Vector3(0, -0.14, -0.58)
		]
		for ti in tail_pts.size() - 1:
			var f0:= float(ti) / float(tail_pts.size() - 1)
			var f1:= float(ti + 1) / float(tail_pts.size() - 1)
			var r0:= lerpf(0.074, 0.016, f0)
			var r1:= lerpf(0.074, 0.010, f1)
			_seg(hd, tail_pts[ti], tail_pts[ti + 1], r0, r1, 10, pale.lerp(pale2, f0 * 0.4), true, pale.lerp(pale2, f1 * 0.5), 0.78)
			if ti < tail_pts.size() - 2:
				hd.sphere(MeshKit.t(tail_pts[ti + 1] + Vector3(0, r1 * 0.55, 0)), r1 * 0.42, 6, 4, Color("e8e2d5"))
		for s in [-1.0,1.0]:
			_lock(hd,Vector3(0.004*s,0.146,0.106),Vector3(0.136*s,0.174,0.008),0.020,Vector3(0.014*s,-0.016,0.018),Color("a49a8a"),pale2)
			_lock(hd,Vector3(0.002*s,0.161,0.11),Vector3(0.158*s,0.205,0.006),0.034,Vector3(0.018*s,-0.011,0.015),Color("ebe5d7"),pale)
			_lock(hd,Vector3(0.016*s,0.126,0.098),Vector3(0.142*s,0.136,0.009),0.015,Vector3(0.012*s,-0.012,0.019),pale,Color("f5efe2"))
			_lock(hd,Vector3(0.083*s,0.144,0.015),Vector3(0.32*s,0.07,-0.095),0.034,Vector3(0,0.005,0),pale2,Color("f8f2e4"))
			_seg(hd,Vector3(0.051*s,0.098,0.096),Vector3(0.068*s,0.113,0.08),0.0034,0.0006,6,Color("4b3430",0.0))
		hd.box(MeshKit.t(Vector3(0, 0.083, 0.099)), Vector3(0.074, 0.012, 0.006), Color(0.2, 0.13, 0.13, 0.0))
		hd.box(MeshKit.t(Vector3(0, 0.0875, 0.1015)), Vector3(0.066, 0.0038, 0.004), Color(0.88, 0.86, 0.80, 0.0))
		for s in [-1.0, 1.0]:
			hd.box(MeshKit.t(Vector3(0.062 * s, 0.07, 0.06), Vector3(0, 0.5 * s, 0.25 * s)), Vector3(0.03, 0.05, 0.05), pale2)
		for s in [-1.0, 1.0]:
			for wi in 3:
				var root:= Vector3(0.088 * s, 0.19 + wi * 0.045, -0.02 - wi * 0.02)
				var tipw:= root + Vector3((0.29 - wi * 0.04) * s, 0.055 + wi * 0.095, -0.14 - wi * 0.07)
				_lock(hd,root,tipw,0.045,Vector3(0,0.034,0.012),pale2,Color("fffaf0"))
				for feather in 6:
					var f:= 0.08 + feather*0.14
					var a:= root.lerp(tipw,f)
					var b:= a+Vector3((0.102-feather*0.008)*s,0.092+0.034*wi-0.008*feather,-0.065)
					_lock(hd,a,b,0.027,Vector3(0,0.020,0),Color("c4bcae"),Color("fffef8"))
			for i in 6:
				var x: float = (0.005+i*0.009)*s
				var y:= 0.082 + 6.2*x*x
				var z:= 0.103 - 3.1*x*x
				hd.box(MeshKit.t(Vector3(x,y,z),Vector3(0,0.15*s,x*7)),Vector3(0.0108,0.019,0.005),Color("281b23",0.0))
				hd.box(MeshKit.t(Vector3(x,y+0.002,z+0.003),Vector3(0,0.15*s,x*7)),Vector3(0.0080,0.0115,0.004),Color("fff7df",0.0))
			for i in 7:
				var ang:= 0.2 + i*0.205
				var bead:= Vector3(s*0.273*cos(ang),0.466-0.20*sin(ang),0.076+0.131*sin(ang))
				ch.sphere(MeshKit.t(bead),0.032,12,8,Color("33293b"))
				ch.sphere(MeshKit.t(bead+Vector3(0,0.012,0.026)),0.006,6,4,Color("e2b968",0.0))
		parts["head"] = hd
		_arms(parts, pale, pale, pale2, pale2, 1.38)
		for side2: String in ["l", "r"]:
			var fa2: MeshKit = parts["el_" + side2]
			_seg(fa2, Vector3(0, -0.02, 0.005), Vector3(0, -0.2, 0.0), 0.086, 0.062, 14, pale, false)
		# Upgraded Sword of Extermination: bandage wrap, gold cuffs, ornate crossguard, double-edged sacred blade with fuller
		var fr: MeshKit = parts["el_r"]
		for bi in 4:
			var by:= -0.13 - bi * 0.028
			_seg(fr, Vector3(0, by, 0), Vector3(0, by - 0.024, 0), 0.073 - bi * 0.002, 0.071 - bi * 0.002, 12, Color("dfd8c2") if bi % 2 == 0 else dark, false)
		_seg(fr, Vector3(0, -0.125, 0), Vector3(0, -0.140, 0), 0.076, 0.076, 12, gold, false)
		_seg(fr, Vector3(0, -0.235, 0), Vector3(0, -0.250, 0), 0.068, 0.068, 12, gold, false)
		fr=_k()
		parts.weapon=fr
		_seg(fr, Vector3(-0.065, -0.09, -0.09), Vector3(-0.065, -0.09, 0.09), 0.016, 0.016, 8, gold)
		fr.sphere(MeshKit.t(Vector3(-0.065, -0.09, 0.0)), 0.028, 8, 6, gold.lightened(0.15))
		_seg(fr, Vector3(-0.064, -0.09, 0), Vector3(-0.078, -0.82, 0.0), 0.062, 0.044, 6, steel, false, Color("fffce8"), 0.24)
		_seg(fr, Vector3(-0.078, -0.82, 0), Vector3(-0.084, -1.20, 0.0), 0.044, 0.003, 6, Color("fffce8"), true, Color("ffffff"), 0.22)
		_seg(fr, Vector3(-0.064, -0.12, 0), Vector3(-0.082, -1.14, 0.0), 0.018, 0.003, 6, steel2, true, Color("c4d8d2"), 0.35)
		_legs(parts, pale, pale2, pale2, 1.38, 1.0)
		parts = _bake_parts("mahoraga", parts)
	var rr:= Rig.new()
	rr.outline_w = 0.0055
	rr.build(parts, 1.6, make_material(per_vertex, 0.0055))
	rr.attach_extras(parts, SPEC_MAHORAGA)
	rr.cosmetic.seed = 303
	rr.set_base("maho_idle")
	rr.pose("maho_idle")
	rr.snap()
	var wheel_mesh:= MeshKit.baked("rig_mahoraga_wheel")
	if wheel_mesh == null:
		var wk:= _k()
		var wg:= Color("dab252"); var wg2:= Color("8d6b25"); var wg_hi:= Color("fff0b0")
		wk.sphere(MeshKit.t(Vector3.ZERO), 0.076, 12, 8, wg)
		wk.sphere(MeshKit.t(Vector3(0, 0.02, 0)), 0.042, 10, 6, wg_hi)
		for i in 48:
			var a0:= TAU * i / 48.0
			var a1:= TAU * (i + 1) / 48.0
			_seg(wk, Vector3(cos(a0),0,sin(a0))*0.342,Vector3(cos(a1),0,sin(a1))*0.342,0.009,0.009,6,wg_hi,false)
			_seg(wk, Vector3(cos(a0), 0, sin(a0)) * 0.4, Vector3(cos(a1), 0, sin(a1)) * 0.4, 0.024, 0.024, 8, wg, true, wg2)
		for i in 8:
			var a:= TAU * i / 8.0
			var d:= Vector3(cos(a), 0, sin(a))
			_seg(wk, d * 0.06, d * 0.4, 0.018, 0.013, 8, wg)
			_seg(wk, d * 0.4, d * 0.51, 0.019, 0.019, 8, wg2)
			for side in [-1.0,1.0]:
				var arc:= d.rotated(Vector3.UP,0.135*side)
				_seg(wk, d*0.295,arc*0.34,0.014,0.005,6,Color("f9d786"),false)
				_seg(wk, d*0.41,arc*0.34,0.012,0.005,6,Color("cb8f42"),false)
			wk.sphere(MeshKit.t(d * 0.53), 0.052, 14, 9, Color("ffe28c"))
			wk.sphere(MeshKit.t(d * 0.4), 0.036, 10, 7, wg2)
			_seg(wk,d*0.16,d*0.27,0.038,0.013,8,wg_hi,true,wg2)
			_seg(wk,d*0.44,d*0.49,0.034,0.024,8,wg)
		wheel_mesh = MeshKit.bake("rig_mahoraga_wheel", wk.commit())
	var wheel:= MeshInstance3D.new()
	wheel.mesh = wheel_mesh
	wheel.material_override = rr.mat
	wheel.position = Vector3(0, 0.62, -0.03)
	wheel.rotation = Vector3(deg_to_rad(-18), 0, 0)
	rr.joints["head"].add_child(wheel)
	rr.extras["wheel"] = wheel
	return rr
static func build_player(kit: String, per_vertex: bool) -> Rig:
	if kit=="nanami":return Nanami.build(per_vertex)
	var grad:=kit=="miwa_grad"
	kit=Kits.model_of(kit)
	if kit in Kits.SCHOOL or kit=="geto":return _school(kit,per_vertex)
	if kit in ["miwa","shoko"]:
		var doc:=kit=="shoko"
		var parts:=MeshKit.group("body_"+kit)
		if parts.is_empty(): parts=_bake_parts(kit,Miwa.parts(doc))
		if grad:
			var blazer:=MeshKit.group("suit_miwa_grad")
			if blazer.is_empty():
				Miwa.tailoring(blazer,true,false)
				MeshKit.bake_group("suit_miwa_grad",blazer)
			parts.erase("dg_tie")
			parts.merge(blazer,true)
		var spec:Dictionary={"dangles":[["skirt","hips",Vector3.ZERO,Vector3.ZERO,0.43,3.2,0.65,11,0.005]]} if doc else Miwa.spec()
		var r:=_finish_rig(kit,parts,float(Kits.DEF[kit].height)/1.835,spec,"relaxed",210,per_vertex,not doc)
		r.joints.head.scale=Vector3.ONE*1.105
		if not doc:
			# A cervical pivot behind the jaw. Carry the entire head assembly
			# (including its hair roots) without rotating the collar or throat.
			var skull:Node3D=r.joints.head
			var pivot:=Vector3(0,0.046,-0.004)
			skull.position+=pivot*1.105+Vector3(0,0.002,0.009)
			for part:Node3D in skull.get_children():
				part.position-=pivot
			var neck:=r._mesh_node(parts.neck)
			neck.name="Neck"
			r.joints.spine.add_child(neck)
		var shoulder:=Vector3(0.18,0.46,0) if doc else Vector3(0.162,0.419,-0.002)
		r.joints.sh_l.position=shoulder
		r.joints.sh_r.position=Vector3(-shoulder.x,shoulder.y,shoulder.z)
		r.joints.hip_l.position.x=0.087
		r.joints.hip_r.position.x=-0.087
		r._pose_cache.relaxed={
			"hips":Vector3(0,-0.12,0.0),"spine":Vector3(0,0.15,0.02),"head":Vector3(-0.02,-0.035,0.015),
			"sh_r":Vector3(-0.08,0.45,-0.21),"el_r":Vector3(0.035,-0.97,0.055),
			"sh_l":Vector3(0.035,0.10,0.30),"el_l":Vector3(-0.21,-0.18,-0.36),
			"hip_r":Vector3(-0.07,-0.11,-0.03),"kn_r":Vector3(0.08,0,-0.016),
			"hip_l":Vector3(-0.07,0.12,0.07),"kn_l":Vector3(0.10,0,0.012)}
		r.set_base("relaxed")
		r.pose("relaxed")
		r.snap()
		r.mat=UroForm.material()
		if not per_vertex: r.mat.next_pass=outline_material(0.0022)
		r._apply_mat(r.body)
		return r
	if kit in Kits.SENDAI:
		return build_sendai(kit,per_vertex)
	match kit:
		"mahoraga":
			return build_mahoraga(per_vertex)
		"shoko","inumaki":
			return build_school(kit,per_vertex)
		"yutajo":
			return build_gojo(per_vertex, true)
		"sukuna_yuji":
			return build_sukuna_yuji(per_vertex)
		"sukuna_megumi":
			return build_sukuna(per_vertex)
		"sukuna_true":
			return build_sukuna_true(per_vertex)
		"megumi":
			return build_megumi(per_vertex)
		"angel":
			return build_angel(per_vertex)
		"toji":
			return build_toji(per_vertex)
		"yuji":
			return build_yuji(per_vertex)
		"yuta":
			return build_yuta(per_vertex)
		"kashimo":
			return build_kashimo(per_vertex)
		"higuruma":
			return build_higuruma(per_vertex)
		"maki":
			return build_maki(per_vertex)
		"todo":
			return build_todo(per_vertex)
	return build_gojo(per_vertex)
const SPEC_YUJI:= {"eyes": EYES, "mouth": Vector3(0, 0.08, 0.097), "dangles": [
	["hood", "spine", Vector3(0, 0.5, -0.13), Vector3(14, 0, 0), 0.35, 2.4, 0.55, 30.0, 0.012],
	["hem_b", "hips", Vector3(0, -0.17, -0.11), Vector3(0, 0, 0), 0.5, 2.8, 0.55, 25.0, 0.012],
	["hair_1", "head", Vector3(0.05, 0.2, -0.08), Vector3(50, 0, 14), 0.2, 6.5, 0.65, 8.0, 0.004],
	["hair_2", "head", Vector3(-0.05, 0.2, -0.08), Vector3(50, 0, -14), 0.2, 6.5, 0.65, 8.0, 0.004]]}
const SPEC_YUTA:= {"eyes": EYES, "mouth": Vector3(0, 0.08, 0.097), "dangles": [
	["hem_b", "hips", Vector3(0, -0.105, -0.115), Vector3(0, 0, 0), 0.5, 2.6, 0.55, 28.0, 0.012],
	["hem_fl", "hips", Vector3(0.083, -0.103, 0.112), Vector3(0, 0, 0), 0.5, 2.6, 0.55, 28.0, 0.012],
	["hem_fr", "hips", Vector3(-0.083, -0.103, 0.112), Vector3(0, 0, 0), 0.5, 2.6, 0.55, 28.0, 0.012],
	["hair_1", "head", Vector3(0.05, 0.16, -0.1), Vector3(30, 0, 10), 0.3, 5.5, 0.65, 10.0, 0.004],
	["hair_2", "head", Vector3(-0.05, 0.16, -0.1), Vector3(30, 0, -10), 0.3, 5.5, 0.65, 10.0, 0.004]]}
const SPEC_KASHIMO:= {"eyes": EYES, "mouth": Vector3(0, 0.08, 0.097), "dangles": [
	["sash_1", "hips", Vector3(-0.09, 0.03, 0.12), Vector3(0, 0, -8), 1.0, 2.1, 0.45, 60.0, 0.03],
	["sash_2", "hips", Vector3(-0.11, 0.03, 0.11), Vector3(0, 0, -14), 1.0, 2.4, 0.45, 60.0, 0.03],
	["hakama_l", "kn_l", Vector3(0.02, -0.02, -0.085), Vector3(0, 0, 0), 0.6, 2.6, 0.55, 35.0, 0.012],
	["hakama_r", "kn_r", Vector3(-0.02, -0.02, -0.085), Vector3(0, 0, 0), 0.6, 2.6, 0.55, 35.0, 0.012],
	["hair_1", "head", Vector3(0, 0.33, -0.04), Vector3(-10, 0, 0), 0.15, 4.5, 0.6, 14.0, 0.006]]}
const SPEC_HIGURUMA:= {"eyes": EYES, "mouth": Vector3(0, 0.08, 0.097), "dangles": [
	["tie", "spine", Vector3(0, 0.4, 0.13), Vector3(-6, 0, 0), 0.8, 2.6, 0.5, 40.0, 0.02],
	["hem_b", "hips", Vector3(0, -0.12, -0.11), Vector3(0, 0, 0), 0.5, 2.6, 0.55, 22.0, 0.012],
	["hair_1", "head", Vector3(0.02, 0.21, 0.07), Vector3(-30, 0, 20), 0.4, 6.0, 0.6, 12.0, 0.004]]}
const SPEC_MAKI:= {"eyes": EYES, "mouth": Vector3(0, 0.08, 0.097), "dangles": [
	["tail", "head", Vector3(0, 0.2, -0.12), Vector3(30, 0, 0), 0.75, 3.2, 0.5, 60.0, 0.018],
	["hair_1", "head", Vector3(0.07, 0.17, 0.06), Vector3(0, 0, 6), 0.4, 6.0, 0.6, 10.0, 0.004],
	["hair_2", "head", Vector3(-0.07, 0.17, 0.06), Vector3(0, 0, -6), 0.4, 6.0, 0.6, 10.0, 0.004]]}
const SPEC_TODO:= {"eyes": EYES, "mouth": Vector3(0, 0.078, 0.099), "dangles": [
	["tail", "head", Vector3(0, 0.25, -0.1), Vector3(40, 0, 0), 0.5, 3.0, 0.5, 40.0, 0.012]]}
const SPEC_RIKA:= {"dangles": [
	["hair_1", "head", Vector3(0.08, 0.15, -0.08), Vector3(10, 0, 18), 0.8, 2.2, 0.45, 50.0, 0.02],
	["hair_2", "head", Vector3(-0.08, 0.15, -0.08), Vector3(10, 0, -18), 0.8, 2.2, 0.45, 50.0, 0.02],
	["hair_3", "head", Vector3(0.03, 0.12, -0.12), Vector3(20, 0, 6), 0.8, 2.0, 0.45, 50.0, 0.02],
	["hair_4", "head", Vector3(-0.03, 0.12, -0.12), Vector3(20, 0, -6), 0.8, 2.0, 0.45, 50.0, 0.02]]}
static func _jacket(col: Color, col2: Color, skin: Color, collar: String, w:= 1.0) -> MeshKit:
	var ch:= _k()
	var col_d:= col.darkened(0.14)
	ch.loft(Transform3D(), [
		[-0.06, 0.148 * w, 0.100 * w, 0.000, col_d],
		[0.06,  0.162 * w, 0.108 * w, 0.003, col],
		[0.20,  0.190 * w, 0.124 * w, 0.008, col2],
		[0.34,  0.204 * w, 0.130 * w, 0.006, col2],
		[0.44,  0.172 * w, 0.106 * w, -0.004, col],
	], 16, true)
	_traps(ch, col2, w)
	match collar:
		"high":
			_seg(ch, Vector3(0, 0.38, 0.0), Vector3(0, 0.6, 0.0), 0.079, 0.073, 16, col, true, col2)
			_seg(ch, Vector3(0, 0.568, 0.0), Vector3(0, 0.604, 0.0), 0.070, 0.070, 16, col_d, false)
			_seg(ch, Vector3(0, 0.372, 0.0), Vector3(0, 0.394, 0.0), 0.083, 0.083, 16, Color(col_d.r, col_d.g, col_d.b, 0.0), false)
		_:
			_seg(ch, Vector3(0, 0.38, -0.01), Vector3(0, 0.52, 0.0), 0.058, 0.052, 14, skin, false)
			ch.sphere(MeshKit.t(Vector3(0, 0.36, 0.1)), 0.052, 10, 7, skin, Vector3(0.72, 1.12, 0.5))
	# Taper the placket and darts along the actual jacket surface.
	var cloth:= ch.v.duplicate()
	_trim(ch,cloth,Vector2(0,-0.045),Vector2(0,0.379),Vector2.ZERO,0.0057,0.006,col2.lightened(0.09),0.0012,19,true)
	for sd:float in [-1,1]:
		_trim(ch,cloth,Vector2(0.114*sd,0.389),Vector2(0.181*sd,0.238),Vector2(0.014*sd,0.004),0.0015,0.003,col_d,0.0011,12)
		for i in 3:
			var y:= 0.054+0.033*i
			_trim(ch,cloth,Vector2(sd*0.151*w,y+0.06),Vector2(sd*(0.029+0.021*i)*w,y-0.018),Vector2(-sd*0.006,-0.011),0.006,0.0006,col.lightened(0.026),0.0006,12,true)
	return ch
static func _face(parts: Dictionary, skin: Color, shade: Color, iris: Color, lash: Color, brow: Color, tilt: float, narrow:= 1.0, mouth:= Color("b06a62")) -> MeshKit:
	var hd:= _head_base(skin, shade)
	_eyes(hd, iris, lash, brow, tilt, 1.0, narrow, skin)
	_lips(hd,mouth,0.0002,0.014)
	parts["lid"] = _lid(skin)
	parts["mouth"] = _mouth_mesh()
	return hd
static func _hair_tuft(col: Color, tip: Color, l: float, r:= 0.034) -> MeshKit:
	var k:= _k()
	_seg(k, Vector3.ZERO, Vector3(0, - l, 0), r, 0.0, 6, Color(col.r, col.g, col.b, 0.6), true, Color(tip.r, tip.g, tip.b, 0.6), 0.7)
	return k
static func _finish_rig(key: String, parts: Dictionary, s: float, spec: Dictionary, base: String, seed_v: int, per_vertex: bool, grip:= false) -> Rig:
	var rr:= Rig.new()
	rr.build(parts, s, make_material(per_vertex))
	rr.attach_extras(parts, spec)
	rr.cosmetic.seed = seed_v
	rr.grip_r = grip
	rr.set_base(base)
	rr.pose(base)
	rr.snap()
	return rr
static func _katana(fa: MeshKit, blade: Color, tsuba: Color, grip: Color, length:= 0.95, fluffy_guard:= false) -> void:
	var h:= Vector3(0, -0.31, 0.03)
	var d:= Vector3(0, -0.28, 1.0).normalized()
	var up_b:= Vector3(0, 1, 0.28).normalized()
	var right_b:= d.cross(up_b).normalized()
	# Tsuka handle with gold kashira pommel & tsuka-ito wrap ridges
	_seg(fa, h - d * 0.22, h + d * 0.05, 0.0155, 0.0165, 8, grip, true, grip.darkened(0.28))
	fa.sphere(MeshKit.t(h - d * 0.22), 0.017, 8, 6, tsuba)
	for ri in 4:
		var rp:= h - d * (0.18 - ri * 0.055)
		_seg(fa, rp, rp + d * 0.016, 0.0178, 0.0178, 8, grip.lightened(0.18), false)
	if fluffy_guard:
		# Iconic white furry/fluffy tsuba guard for Maki's Split Soul Katana
		var fur:= Color("f2f0ec"); var fur2:= Color("d5d2cc")
		for fi in 10:
			var ang:= TAU * fi / 10.0
			var off:= (right_b * cos(ang) + up_b * sin(ang)) * 0.032
			fa.sphere(MeshKit.t(h + d * 0.062 + off), 0.020, 7, 5, fur if fi % 2 == 0 else fur2)
		fa.sphere(MeshKit.t(h + d * 0.062), 0.026, 8, 6, fur2)
	else:
		fa.cyl(Transform3D(Basis.looking_at(d, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), h + d * 0.06), 0.038, 0.038, 0.011, 12, tsuba)
		fa.cyl(Transform3D(Basis.looking_at(d, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), h + d * 0.066), 0.022, 0.022, 0.008, 10, tsuba.lightened(0.22))
	# Habaki blade collar + curved shinogi katana blade with bright cutting edge (ha) & dark spine (mune)
	_seg(fa, h + d * 0.068, h + d * 0.095, 0.017, 0.016, 6, Color("c8a452"), true, Color("9a7a34"), 0.55)
	var mid_p:= h + d * (length * 0.58) + up_b * 0.012
	var tip_p:= h + d * length + up_b * 0.034
	_seg(fa, h + d * 0.09, mid_p, 0.0155, 0.0135, 6, blade.darkened(0.14), false, blade, 0.26)
	_seg(fa, mid_p, tip_p, 0.0135, 0.0025, 6, blade, true, blade.lightened(0.35), 0.24)
	# Gleaming cutting edge highlight
	_seg(fa, h + d * 0.095 - up_b * 0.009, mid_p - up_b * 0.008, 0.0045, 0.004, 4, Color(1.0, 1.0, 1.05, 0.0), false, Color(1.0, 1.0, 1.05, 0.0), 0.35)
	_seg(fa, mid_p - up_b * 0.008, tip_p, 0.004, 0.001, 4, Color(1.0, 1.0, 1.05, 0.0), true, Color(1.0, 1.0, 1.05, 0.0), 0.35)
static func build_yuji(per_vertex: bool) -> Rig:
	var hair:= Color("e9a0a8"); var hair_tip:= Color("f6cad0"); var root:= Color("542c33"); var skin:= Color("eec5a8"); var shade:= Color("d9a88c")
	var navy:= Color("1f2536"); var navy2:= Color("2a3247"); var red:= Color("b8252c"); var pants:= Color("1b1f2b")
	var parts:= _baked_parts("yuji")
	if parts.is_empty():
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.168, 0.118, 0.0, pants],
			[-0.02, 0.164, 0.114, 0.0, navy],
			[0.08,  0.158, 0.110, 0.0, navy],
		], 16, true)
		hp.cyl(MeshKit.t(Vector3(0, -0.15, 0.0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.186, 0.168, 0.075, 16, navy, false, navy)
		parts["hips"] = hp
		parts["dg_hem_b"] = _panel(0.30, 0.11, 0.03, navy, navy.darkened(0.3), 1.1)
		var ch:= _jacket(navy, navy2, skin, "high")
		# Bunched red hoodie collar + white drawstrings with metal aglets
		ch.sphere(MeshKit.t(Vector3(0, 0.475, -0.055)), 0.105, 12, 8, red, Vector3(1.38, 0.62, 0.94))
		ch.sphere(MeshKit.t(Vector3(0, 0.485, 0.045)), 0.078, 10, 6, red.darkened(0.12), Vector3(1.15, 0.48, 0.65))
		for s in [-1.0, 1.0]:
			_seg(ch, Vector3(0.05 * s, 0.5, 0.072), Vector3(0.04 * s, 0.31, 0.124), 0.0072, 0.0062, 6, Color("ece6de", 0.0))
			ch.sphere(MeshKit.t(Vector3(0.04 * s, 0.304, 0.125)), 0.0075, 6, 4, Color("c4b48a", 0.0))
		ch.cyl(MeshKit.t(Vector3(0, 0.52, 0.082), Vector3(PI * 0.5, 0, 0)), 0.015, 0.015, 0.008, 12, Color("b49858", 0.0))
		parts["spine"] = ch
		parts["dg_hood"] = _panel(0.22, 0.19, 0.045, red, red.darkened(0.32), 1.24)
		var hd:= _face(parts, skin, shade, Color("8e5838"), Color("2a1a18"), root, 0.22, 1.0)
		# Yuji's iconic Sukuna-slit eye scars + Shibuya mouth-corner & brow scars
		for s in [-1.0, 1.0]:
			hd.box(MeshKit.t(Vector3(0.05 * s, 0.118, 0.096), Vector3(0, 0, -0.3 * s)), Vector3(0.016, 0.0032, 0.003), Color("a87068", 0.0))
		_seg(hd, Vector3(-0.014, 0.088, 0.098), Vector3(-0.025, 0.072, 0.096), 0.0024, 0.0018, 4, Color("9a5852", 0.0))
		_seg(hd, Vector3(0.012, 0.205, 0.096), Vector3(0.032, 0.186, 0.097), 0.0022, 0.0016, 4, Color("9a5852", 0.0))
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.085)
		parts["dg_hair_2"] = _hair_tuft(hair, hair_tip, 0.085)
		hd.sphere(MeshKit.t(Vector3(0, 0.15, -0.05)), 0.107, 16, 10, Color(root.r, root.g, root.b, 0.6), Vector3(1.03, 0.91, 0.97))
		_hair(hd, hair, hair_tip, 21, 34, 1.05, 0.125, [[-0.062, 0.052, -0.012], [-0.03, 0.062, 0.006], [0.0, 0.066, -0.004], [0.03, 0.062, 0.01], [0.062, 0.052, -0.006]])
		parts["head"] = hd
		_arms(parts, navy, navy, Color("9c1d28"), Color("26121a"), 1.03, Color("4c0d14"))
		# Shinjuku Awakened Yuji crimson Cursed-Tool / Blood-Manipulation forearm gauntlets & dorsal fin ridges
		for side_y in ["l", "r"]:
			var sdy:= 1.0 if side_y == "l" else -1.0
			var fay: MeshKit = parts["el_" + side_y]
			_seg(fay, Vector3(0, -0.085, 0.003), Vector3(0, -0.248, 0.0), 0.052, 0.039, 14, Color("9c1d28"), false, Color("5a1019"))
			_seg(fay, Vector3(0, -0.080, 0.003), Vector3(0, -0.094, 0.003), 0.054, 0.054, 14, Color("2a0b10"), false)
			_seg(fay, Vector3(0.012 * sdy, -0.095, -0.046), Vector3(0.008 * sdy, -0.240, -0.036), 0.011, 0.004, 6, Color("4c0d14"), true, Color("c42c38"))
		_legs(parts, pants, pants, red, 1.03, 1.06, Color("f4f2ec"))
		parts = _bake_parts("yuji", parts)
	return _finish_rig("yuji", parts, 1.0, SPEC_YUJI, "relaxed", 404, per_vertex)
static func build_yuta(per_vertex: bool) -> Rig:
	var hair:= Color("17191f"); var hair_tip:= Color("2c3140"); var skin:= Color("ecc9b2"); var shade:= Color("d6ab94")
	var white:= Color("eceef4"); var white2:= Color("cdd2de"); var pants:= Color("1c2030"); var steel:= Color("e8edf6")
	var parts:= _baked_parts("yuta")
	if parts.is_empty():
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.168, 0.118, 0.0, pants],
			[-0.02, 0.165, 0.115, 0.0, white2],
			[0.08,  0.160, 0.110, 0.0, white],
		], 16, true)
		hp.loft(Transform3D(),[[-0.192,0.211,0.162,0.006,white2],[-0.181,0.213,0.159,0.006,white],
			[-0.085,0.204,0.149,0,white],[0.022,0.198,0.144,0,white],[0.083,0.165,0.115,0,white2]],24,false)
		parts["hips"] = hp
		parts["dg_hem_b"] = _panel(0.31, 0.17, 0.03, white, white2, 1.15)
		parts["dg_hem_fl"] = _panel(0.155, 0.17, 0.03, white, white2, 1.15)
		parts["dg_hem_fr"] = _panel(0.155, 0.17, 0.03, white, white2, 1.15)
		var ch:= _jacket(white, white2, skin, "high")
		# Back katana scabbard + diagonal leather strap + metallic buckle
		_seg(ch, Vector3(-0.14, -0.14, -0.155), Vector3(0.22, 0.48, -0.175), 0.030, 0.028, 8, Color("262730"), true, Color("383a48"), 0.72)
		_seg(ch, Vector3(0.12, 0.46, 0.095), Vector3(-0.13, 0.05, 0.130), 0.016, 0.016, 6, Color("30303b"), true, Color("22222b"), 0.4)
		ch.box(MeshKit.t(Vector3(0.02, 0.30, 0.136), Vector3(0, 0, 0.5)), Vector3(0.032, 0.036, 0.014), Color("a6acb8", 0.0))
		ch.cyl(MeshKit.t(Vector3(0, 0.52, 0.082), Vector3(PI * 0.5, 0, 0)), 0.015, 0.015, 0.008, 12, Color("a6acb8", 0.0))
		parts["spine"] = ch
		var hd:= _face(parts, skin, shade, Color("3c4258"), Color("15161c"), hair, -0.06, 0.90)
		# Tired dark under-eye rings
		for s in [-1.0, 1.0]:
			_seg(hd, Vector3(0.022 * s, 0.128, 0.099), Vector3(0.056 * s, 0.126, 0.091), 0.0030, 0.0012, 6, Color("8c6c70", 0.0))
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.11)
		parts["dg_hair_2"] = _hair_tuft(hair, hair_tip, 0.11)
		_hair(hd, hair, hair_tip, 33, 40, 0.38, 0.165, [[-0.072, 0.072, 0.012], [-0.046, 0.078, -0.012], [-0.016, 0.082, 0.014], [0.016, 0.082, -0.012], [0.046, 0.076, 0.012], [0.072, 0.072, -0.012]])
		parts["head"] = hd
		_arms(parts, white, white, skin, Color("e8c8b8"), 1.0, white2)
		# Rika's silver engagement ring on Yuta's left ring finger
		for hshape in ["open", "fist"]:
			var hkl: MeshKit = parts["hand_l_" + hshape]
			var rpos:= Vector3(-0.007, -0.328, 0.006) if hshape == "open" else Vector3(-0.008, -0.296, 0.032)
			_seg(hkl, rpos, rpos + Vector3(0, -0.006, 0), 0.0092, 0.0092, 10, Color("dce2ee", 0.0), false)
		parts.weapon=_k()
		_katana(parts.weapon, steel, Color("8a7640"), Color("1c1c26"))
		_legs(parts, pants, pants, Color("16161c"), 1.0, 1.05, Color("050506"))
		parts = _bake_parts("yuta", parts)
	return _finish_rig("yuta", parts, 1.0, SPEC_YUTA, "relaxed", 505, per_vertex, true)
static func build_kashimo(per_vertex: bool) -> Rig:
	var hair:= Color("9cd6e8"); var hair_tip:= Color("dff6fc"); var skin:= Color("ecc7ad"); var shade:= Color("d6aa92")
	var robe:= Color("dfe4ec"); var robe2:= Color("b2bac8"); var sash:= Color("252c3e"); var pants:= Color("282f42")
	var parts:= _baked_parts("kashimo")
	if parts.is_empty():
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.176, 0.126, 0.0, pants],
			[0.01,  0.172, 0.124, 0.0, pants],
			[0.03,  0.178, 0.128, 0.0, sash.darkened(0.15)],
			[0.10,  0.180, 0.128, 0.0, sash],
		], 16, true)
		parts["hips"] = hp
		parts["dg_sash_1"] = _panel(0.055, 0.23, 0.014, sash, sash.darkened(0.3), 1.06)
		parts["dg_sash_2"] = _panel(0.048, 0.18, 0.014, sash, sash.darkened(0.3), 1.06)
		var ch:= _jacket(robe, robe, skin, "open")
		for s in [-1.0, 1.0]:
			_seg(ch, Vector3(0.064 * s, 0.45, 0.098), Vector3(-0.028 * s, 0.13, 0.138), 0.018, 0.018, 8, Color(sash.r, sash.g, sash.b, 0.35), true, Color(sash.r, sash.g, sash.b, 0.35), 0.5)
			_seg(ch, Vector3(0.075 * s, 0.44, 0.090), Vector3(-0.015 * s, 0.13, 0.134), 0.015, 0.015, 6, Color(robe2.r, robe2.g, robe2.b, 0.25), true, Color(robe2.r, robe2.g, robe2.b, 0.25), 0.5)
		parts["spine"] = ch
		var hd:= _face(parts, skin, shade, Color("6ec4e2"), Color("1c2228"), Color("6a9fb2"), 0.38, 0.88)
		hd.box(MeshKit.t(Vector3(0.008, 0.083, 0.099), Vector3(0, 0, -0.20)), Vector3(0.032, 0.0042, 0.004), Color("8a4a48", 0.0))
		_hair(hd, hair, hair_tip, 41, 22, 1.15, 0.11, [[-0.056, 0.042, -0.022], [0.0, 0.045, 0.006], [0.056, 0.042, 0.022]])
		# Signature twin lightning-horn hair buns (left & right) with dark ties + crackling cyan-white spikes
		var r:= RandomNumberGenerator.new()
		r.seed = 43
		for sd in [-1.0, 1.0]:
			var bc:= Vector3(0.068 * sd, 0.278, -0.028)
			hd.cyl(MeshKit.t(bc + Vector3(0, -0.018, 0), Vector3(0, 0, -0.35 * sd)), 0.030, 0.030, 0.022, 10, Color("252c3e", 0.0))
			hd.sphere(MeshKit.t(bc), 0.046, 10, 7, Color(hair.r, hair.g, hair.b, 0.6), Vector3(0.95, 1.05, 0.95))
			for i in 6:
				var a:= TAU * i / 6.0
				var dd:= Vector3(sd * 0.42 + cos(a) * 0.42, 1.0, sin(a) * 0.42 - 0.12).normalized()
				_lock(hd, bc, bc + dd * r.randf_range(0.11, 0.18), 0.026, Vector3(0.018 * sd, 0.01, -0.01), Color(hair.r, hair.g, hair.b, 0.6), Color(hair_tip.r, hair_tip.g, hair_tip.b, 0.6))
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.14, 0.032)
		parts["head"] = hd
		_arms(parts, robe, skin, skin, Color("e8c8b8"), 1.02)
		# Upgraded Nyoibo thunder staff with bronze-gold ferrules & electric-cyan conductive tip rings
		parts.weapon=_k()
		var fa: MeshKit = parts.weapon
		var h:= Vector3(0, -0.31, 0.03)
		var d:= Vector3(0, 0.15, 1.0).normalized()
		_seg(fa, h - d * 0.78, h + d * 0.88, 0.018, 0.018, 10, Color("242834"), true, Color("323848"))
		for k in [-0.74, -0.36, 0.36, 0.84]:
			_seg(fa, h + d * (k - 0.024), h + d * (k + 0.024), 0.023, 0.023, 10, Color("d4ac4c"), false)
		for k in [-0.77, 0.87]:
			_seg(fa, h + d * (k - 0.012), h + d * (k + 0.012), 0.021, 0.021, 10, Color(0.55, 0.98, 1.15, 0.0), false)
		_legs(parts, pants, pants, Color("19181c"), 1.0, 1.52)
		for side: String in ["l", "r"]:
			parts["dg_hakama_" + side] = _panel(0.17, 0.35, 0.04, pants, pants.darkened(0.24), 1.24)
		parts = _bake_parts("kashimo", parts)
	return _finish_rig("kashimo", parts, 1.02, SPEC_KASHIMO, "relaxed", 606, per_vertex, true)
static func build_higuruma(per_vertex: bool) -> Rig:
	var hair:= Color("15161a"); var hair_tip:= Color("2a2c33"); var skin:= Color("e6c0a6"); var shade:= Color("cf9f86")
	var suit:= Color("282b34"); var suit2:= Color("363b48"); var shirt:= Color("f0efe8"); var tie:= Color("761c24")
	var wood:= Color("6e4424"); var wood2:= Color("472b15"); var brass:= Color("d8b24c")
	var parts:= _baked_parts("higuruma")
	if parts.is_empty():
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.168, 0.118, 0.0, suit.darkened(0.1)],
			[-0.02, 0.165, 0.115, 0.0, suit],
			[0.08,  0.160, 0.110, 0.0, suit],
		], 16, true)
		hp.cyl(MeshKit.t(Vector3(0, -0.12, 0.0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.186, 0.168, 0.07, 16, suit, false, suit)
		parts["hips"] = hp
		parts["dg_hem_b"] = _panel(0.30, 0.11, 0.03, suit, suit.darkened(0.3), 1.06)
		var ch:= _jacket(suit, suit2, skin, "shirt")
		ch.sphere(MeshKit.t(Vector3(0, 0.34, 0.1)), 0.062, 12, 8, shirt, Vector3(0.86, 1.42, 0.56))
		for s in [-1.0, 1.0]:
			_seg(ch, Vector3(0.072 * s, 0.46, 0.09), Vector3(0.02 * s, 0.17, 0.142), 0.024, 0.019, 8, Color(suit2.r, suit2.g, suit2.b, 0.25), true, Color(suit2.r, suit2.g, suit2.b, 0.25), 0.45)
			ch.box(MeshKit.t(Vector3(0.025 * s, 0.47, 0.106), Vector3(0, 0, 0.5 * s)), Vector3(0.032, 0.048, 0.01), shirt)
		ch.box(MeshKit.t(Vector3(0, 0.455, 0.120)), Vector3(0.028, 0.028, 0.015), tie)
		# Golden sunflower lawyer lapel badge (outer petals + inner scale center)
		ch.cyl(MeshKit.t(Vector3(0.1, 0.38, 0.118), Vector3(PI * 0.5, 0, 0)), 0.015, 0.015, 0.006, 12, Color(brass.r, brass.g, brass.b, 0.0))
		ch.cyl(MeshKit.t(Vector3(0.1, 0.38, 0.122), Vector3(PI * 0.5, 0, 0)), 0.008, 0.008, 0.004, 10, Color("f6e090", 0.0))
		parts["spine"] = ch
		var tk:= _k()
		_seg(tk, Vector3(0, 0.0, 0), Vector3(0, -0.25, 0.01), 0.019, 0.028, 6, tie, true, tie.darkened(0.22), 0.3)
		parts["dg_tie"] = tk
		var hd:= _face(parts, skin, shade, Color("3b3836"), Color("141414"), hair, 0.12, 0.84)
		for sx in [-1.0, 1.0]:
			hd.box(MeshKit.t(Vector3(0.04 * sx, 0.064, 0.082), Vector3(0, 0.45 * sx, -0.5 * sx)), Vector3(0.05, 0.016, 0.006), Color(skin.r * 0.82, skin.g * 0.8, skin.b * 0.8, 0.0))
		hd.box(MeshKit.t(Vector3(0, 0.055, 0.094)), Vector3(0.03, 0.014, 0.006), Color(skin.r * 0.82, skin.g * 0.8, skin.b * 0.8, 0.0))
		for s in [-1.0, 1.0]:
			_seg(hd, Vector3(0.022 * s, 0.129, 0.099), Vector3(0.055 * s, 0.127, 0.091), 0.0028, 0.0012, 6, Color("9a7a70", 0.0))
		_hair(hd, hair, hair_tip, 51, 26, 0.25, 0.115, [])
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.11, 0.013)
		parts["head"] = hd
		_arms(parts, suit, suit, skin, Color("e2bfaa"), 1.0, shirt)
		# Upgraded Judge's Gavel with turned handle, pommel, and brass end-bands
		parts.weapon=_k()
		var fa: MeshKit = parts.weapon
		var h:= Vector3(0, -0.31, 0.03)
		var d:= Vector3(0, -0.2, 1.0).normalized()
		_seg(fa, h - d * 0.12, h + d * 0.40, 0.017, 0.014, 10, wood, true, wood2)
		fa.sphere(MeshKit.t(h - d * 0.12), 0.021, 8, 6, brass)
		var hb:= Basis.looking_at(d, Vector3.UP) * Basis(Vector3.FORWARD, PI * 0.5)
		var hu:= hb * Vector3.UP
		fa.cyl(Transform3D(hb, h + d * 0.42 - hu * 0.125), 0.062, 0.062, 0.25, 14, wood, true, wood2)
		fa.cyl(Transform3D(hb, h + d * 0.42 - hu * 0.112), 0.065, 0.065, 0.022, 14, brass, false)
		fa.cyl(Transform3D(hb, h + d * 0.42 + hu * 0.090), 0.065, 0.065, 0.022, 14, brass, false)
		_legs(parts, suit, suit, Color("121214"), 1.0, 1.05, Color("050506"))
		parts = _bake_parts("higuruma", parts)
	return _finish_rig("higuruma", parts, 1.0, SPEC_HIGURUMA, "relaxed", 707, per_vertex, true)
static func build_maki(per_vertex: bool) -> Rig:
	var hair:= Color("284838"); var hair_tip:= Color("436b55"); var skin:= Color("ecc6ae"); var shade:= Color("d4a790"); var scar:= Color("b26e66")
	var cloth:= Color("1b202e"); var cloth2:= Color("272f42"); var pants:= Color("191d29"); var steel:= Color("eef2fa")
	var parts:= _baked_parts("maki")
	if parts.is_empty():
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.160, 0.114, 0.0, pants],
			[-0.02, 0.156, 0.110, 0.0, cloth],
			[0.08,  0.150, 0.106, 0.0, cloth],
		], 16, true)
		parts["hips"] = hp
		var ch:= _jacket(cloth, cloth2, skin, "high", 0.92)
		# Tactical utility belt, silver buckle, and side pouches
		ch.cyl(MeshKit.t(Vector3(0, -0.005, 0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.154, 0.154, 0.038, 16, Color("11141a"))
		ch.box(MeshKit.t(Vector3(0, 0.014, 0.114)), Vector3(0.044, 0.036, 0.016), Color("9aa2b2", 0.0))
		for s in [-1.0, 1.0]:
			ch.box(MeshKit.t(Vector3(0.145 * s, 0.005, 0.02)), Vector3(0.032, 0.065, 0.055), Color("161a24"))
		parts["spine"] = ch
		var hd:= _face(parts, skin, shade, Color("4b6e52"), Color("101410"), hair, 0.36, 0.86)
		# Detailed Zenin burn scars across cheek, brow, and neck
		for i in 5:
			hd.box(MeshKit.t(Vector3(-0.048 - i * 0.008, 0.102 + i * 0.027, 0.095 - i * 0.004), Vector3(0, -0.22, 0.3 + i * 0.14)), Vector3(0.032, 0.012, 0.004), Color(scar.r, scar.g, scar.b, 0.0))
		_seg(hd, Vector3(-0.042, 0.06, 0.042), Vector3(-0.046, -0.02, 0.045), 0.014, 0.011, 6, Color(scar.r, scar.g, scar.b, 0.0))
		_hair(hd, hair, hair_tip, 61, 30, 0.38, 0.11, [[-0.062, 0.062, -0.012], [-0.022, 0.066, 0.01], [0.022, 0.066, -0.01], [0.062, 0.062, 0.012]])
		hd.sphere(MeshKit.t(Vector3(0, 0.2, -0.12)), 0.038, 10, 7, Color("101318", 0.0))
		var tl:= _k()
		_seg(tl, Vector3.ZERO, Vector3(0, -0.32, -0.02), 0.048, 0.01, 10, Color(hair.r, hair.g, hair.b, 0.6), true, Color(hair_tip.r, hair_tip.g, hair_tip.b, 0.6), 0.72)
		_lock(tl, Vector3(0.016, -0.02, 0), Vector3(0.035, -0.26, -0.03), 0.026, Vector3(0.012, 0, -0.01), Color(hair.r, hair.g, hair.b, 0.6), Color(hair_tip.r, hair_tip.g, hair_tip.b, 0.6))
		_lock(tl, Vector3(-0.016, -0.02, 0), Vector3(-0.035, -0.26, -0.03), 0.026, Vector3(-0.012, 0, -0.01), Color(hair.r, hair.g, hair.b, 0.6), Color(hair_tip.r, hair_tip.g, hair_tip.b, 0.6))
		parts["dg_tail"] = tl
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.13, 0.024)
		parts["dg_hair_2"] = _hair_tuft(hair, hair_tip, 0.13, 0.024)
		parts["head"] = hd
		_arms(parts, cloth, cloth, skin, Color("e2bfaa"), 0.96, cloth2)
		# Split Soul Katana with signature white fluffy handguard
		parts.weapon=_k()
		_katana(parts.weapon, steel, Color("2b2b2b"), Color("4a2e2e"), 0.94, true)
		_legs(parts, pants, pants, Color("16161c"), 0.96, 1.25, Color("050506"))
		parts = _bake_parts("maki", parts)
	return _finish_rig("maki", parts, 0.97, SPEC_MAKI, "relaxed", 808, per_vertex, true)
static func build_todo(per_vertex: bool) -> Rig:
	var hair:= Color("131416"); var hair_tip:= Color("2a2b30"); var skin:= Color("d8a885"); var shade:= Color("bf8f6e")
	var top:= Color("2a2c35"); var top2:= Color("363b4b"); var pants:= Color("23252d")
	var parts:= _baked_parts("todo")
	if parts.is_empty():
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.184, 0.132, 0.0, pants.darkened(0.08)],
			[-0.02, 0.180, 0.128, 0.0, pants],
			[0.06,  0.184, 0.132, 0.0, Color("15161a")],
		], 16, true)
		hp.box(MeshKit.t(Vector3(0, 0.02, 0.132)), Vector3(0.05, 0.036, 0.016), Color("a0a5b0", 0.0))
		parts["hips"] = hp
		var ch:= _k()
		ch.loft(Transform3D(), [
			[-0.06, 0.168, 0.120, 0.000, top.darkened(0.1)],
			[0.08,  0.194, 0.136, 0.004, top],
			[0.24,  0.236, 0.156, 0.010, top2],
			[0.37,  0.252, 0.160, 0.004, top2],
			[0.45,  0.200, 0.126, -0.004, top],
		], 18, true)
		for s in [-1.0, 1.0]:
			ch.sphere(MeshKit.t(Vector3(0.22 * s, 0.42, 0.0)), 0.095, 20, 12, skin, Vector3(1.14, 0.94, 1.02))
			ch.sphere(MeshKit.t(Vector3(0.085 * s, 0.33, 0.122)), 0.098, 20, 12, top2.lightened(0.06), Vector3(1.22, 0.76, 0.52))
		_traps(ch, skin, 1.16)
		_seg(ch, Vector3(0, 0.38, -0.01), Vector3(0, 0.52, 0.0), 0.072, 0.064, 14, skin, false)
		parts["spine"] = ch
		var hd:= _face(parts, skin, shade, Color("3a2e26"), Color("100c0a"), hair, 0.48, 0.80)
		_seg(hd, Vector3(0.042, 0.205, 0.097), Vector3(0.036, 0.095, 0.10), 0.0045, 0.004, 6, Color("8e4840", 0.0))
		hd.box(MeshKit.t(Vector3(0, 0.066, 0.084)), Vector3(0.054, 0.017, 0.022), Color(shade.r, shade.g, shade.b, 0.6))
		_hair(hd, hair, hair_tip, 71, 18, 0.2, 0.065, [])
		hd.cyl(MeshKit.t(Vector3(0, 0.255, -0.06)), 0.042, 0.042, 0.018, 20, Color("202228", 0.0))
		hd.sphere(MeshKit.t(Vector3(0, 0.275, -0.06)), 0.054, 16, 11, Color(hair.r, hair.g, hair.b, 0.6))
		var tl:= _k()
		_seg(tl, Vector3.ZERO, Vector3(0, -0.16, -0.02), 0.038, 0.008, 8, Color(hair.r, hair.g, hair.b, 0.6), true, Color(hair_tip.r, hair_tip.g, hair_tip.b, 0.6), 0.7)
		parts["dg_tail"] = tl
		parts["head"] = hd
		_arms(parts, skin, skin, skin, Color("d9b19a"), 1.26)
		for sign_x in [-1.0,1.0]:
			var shoulder: MeshKit = parts["sh_l" if sign_x>0.0 else "sh_r"]
			shoulder.sphere(MeshKit.t(Vector3(0.046*sign_x,-0.164,-0.034),Vector3(0.15,0,sign_x*0.10)),0.050,13,10,skin.darkened(0.032),Vector3(0.94,2.10,0.92))
		ch.sphere(MeshKit.t(Vector3(0,0.38,-0.091)),0.10,17,14,skin.darkened(0.043),Vector3(1.68,1.04,0.68))
		parts.erase("hand_l_open")
		parts.erase("hand_l_fist")
		# Detailed Vibraslap prosthetic on left forearm
		var fl: MeshKit = parts["el_l"]
		var w0:= Vector3(0, -0.24, 0)
		fl.cyl(MeshKit.t(w0 + Vector3(0, -0.025, 0)), 0.044, 0.042, 0.058, 12, Color("242228"))
		fl.cyl(MeshKit.t(w0 + Vector3(0, -0.002, 0)), 0.046, 0.046, 0.012, 12, Color("8a6a42"))
		_seg(fl, w0 + Vector3(0, -0.04, 0), w0 + Vector3(0, -0.21, 0.065), 0.009, 0.009, 8, Color("d4d8e0"))
		_seg(fl, w0 + Vector3(0, -0.21, 0.065), w0 + Vector3(0, -0.11, 0.17), 0.009, 0.009, 8, Color("d4d8e0"))
		fl.sphere(MeshKit.t(w0 + Vector3(0, -0.105, 0.175)), 0.038, 12, 8, Color("9a6230"))
		fl.box(MeshKit.t(w0 + Vector3(0, -0.245, 0.055)), Vector3(0.064, 0.088, 0.108), Color("6b4526"))
		fl.box(MeshKit.t(w0 + Vector3(0, -0.245, 0.110)), Vector3(0.046, 0.056, 0.006), Color("28180e", 0.0))
		_legs(parts, pants, pants, Color("16161c"), 1.16, 1.12, Color("050506"))
		parts = _bake_parts("todo", parts)
	return _finish_rig("todo", parts, 1.1, SPEC_TODO, "relaxed", 909, per_vertex)
static func build_rika(per_vertex: bool) -> Rig:
	var pale:= Color("ddd8e8"); var pale2:= Color("b4adc6"); var hair:= Color("1a1724"); var hair_tip:= Color("423658"); var dark:= Color("2a2338")
	var parts:= _baked_parts("rika")
	if parts.is_empty():
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.145, 0.110, 0.0, pale2],
			[0.02,  0.168, 0.126, 0.0, pale],
			[0.12,  0.176, 0.132, 0.0, pale],
		], 14, true)
		parts["hips"] = hp
		var ch:= _k()
		ch.loft(Transform3D(), [
			[-0.06, 0.155, 0.118, 0.0, pale2],
			[0.10,  0.205, 0.155, 0.008, pale],
			[0.28,  0.268, 0.188, 0.012, pale],
			[0.42,  0.235, 0.165, 0.0, pale2],
		], 16, true)
		for rib in 4:
			var ry:= 0.24 - rib * 0.052
			for s in [-1.0, 1.0]:
				_seg(ch, Vector3(0.02 * s, ry, 0.148), Vector3(0.165 * s, ry - 0.022, 0.065), 0.015, 0.010, 6, pale2)
		# Floating dorsal cursed spine spikes
		for sp in 4:
			var p:= Vector3(0, 0.08 + sp * 0.095, -0.14)
			_seg(ch, p, p + Vector3(0, 0.03, -0.09), 0.022, 0.004, 6, dark, true, hair_tip)
		_seg(ch, Vector3(0, 0.42, 0), Vector3(0, 0.56, 0.02), 0.072, 0.062, 14, pale, false)
		parts["spine"] = ch
		var hd:= _head_base(pale, pale2, 1.12)
		# Haunting dark recessed eye sockets + eerie luminous lavender-white eyes
		for s in [-1.0, 1.0]:
			var e:= Vector3(0.044 * s, 0.155, 0.095)
			hd.sphere(MeshKit.t(e), 0.033, 12, 8, Color(0.03, 0.02, 0.05, 0.0), Vector3(1.04, 1.04, 0.45))
			hd.sphere(MeshKit.t(e + Vector3(0, 0, 0.012)), 0.011, 10, 6, Color(1.05, 0.92, 1.18, 0.0), Vector3(1, 1, 0.4))
			hd.sphere(MeshKit.t(e + Vector3(0, 0, 0.015)), 0.0045, 6, 4, Color(0.06, 0.02, 0.10, 0.0), Vector3(1, 1, 0.4))
		# Wide grinning fanged jaw
		hd.box(MeshKit.t(Vector3(0, 0.085, 0.10)), Vector3(0.132, 0.036, 0.012), Color(0.16, 0.04, 0.09, 0.0))
		for i in 10:
			var tx:= -0.058 + i * 0.0128
			hd.box(MeshKit.t(Vector3(tx, 0.097, 0.107)), Vector3(0.0085, 0.014, 0.004), Color(0.98, 0.96, 0.92, 0.0))
			hd.box(MeshKit.t(Vector3(tx, 0.073, 0.107)), Vector3(0.0085, 0.014, 0.004), Color(0.98, 0.96, 0.92, 0.0))
		_hair(hd, hair, hair_tip, 81, 32, 0.25, 0.24, [[-0.055, 0.055, -0.022], [0.055, 0.055, 0.022]])
		# Floating jagged cursed-spirit crown wisps
		for ci in 6:
			var ca:= lerpf(-1.2, 1.2, ci / 5.0)
			var croot:= Vector3(sin(ca) * 0.09, 0.24, -0.02 - absf(sin(ca)) * 0.04)
			var ctip:= croot + Vector3(sin(ca) * 0.08, 0.15 + 0.04 * cos(ca * 2.0), -0.06)
			_lock(hd, croot, ctip, 0.026, Vector3(0, 0.02, -0.02), Color(hair.r, hair.g, hair.b, 0.6), Color(hair_tip.r, hair_tip.g, hair_tip.b, 0.6))
		for i in 4:
			parts["dg_hair_%d" % (i + 1)] = _hair_tuft(hair, hair_tip, 0.45, 0.044)
		parts["head"] = hd
		_arms(parts, pale, pale, pale, dark, 1.16)
		for side: String in ["l", "r"]:
			for shape: String in ["open", "fist"]:
				var hk: MeshKit = parts["hand_%s_%s" % [side, shape]]
				for f in 4:
					var base:= Vector3((0.02 - f * 0.014) * (1.0 if side == "l" else -1.0), -0.33, 0.02)
					_seg(hk, base, base + Vector3(0, -0.105, 0.045), 0.009, 0.0, 5, dark, true, hair_tip)
		_legs(parts, pale2, pale2, pale2, 1.1, 0.9)
		parts = _bake_parts("rika", parts)
	var rr:= _finish_rig("rika", parts, 1.7, SPEC_RIKA, "idle", 1010, per_vertex)
	return rr
static func build_ally(kind: String, per_vertex: bool) -> Rig:
	match kind:
		"agito":
			return build_agito(per_vertex)
		"dog":
			return build_dog(per_vertex, false)
		"dogb":
			return build_dog(per_vertex, true)
		"nue":
			return build_nue(per_vertex)
		"maho":
			return build_mahoraga(per_vertex)
	return build_rika(per_vertex)
const SPEC_SUKUNA_YUJI:= {"eyes": EYES, "mouth": Vector3(0.003, 0.079, 0.097), "dangles": [
	["hood", "spine", Vector3(0, 0.5, -0.13), Vector3(14, 0, 0), 0.35, 2.4, 0.55, 30.0, 0.012],
	["hem_b", "hips", Vector3(0, -0.15, -0.11), Vector3(0, 0, 0), 0.5, 2.8, 0.55, 25.0, 0.012],
	["hair_1", "head", Vector3(0.05, 0.21, -0.08), Vector3(62, 0, 14), 0.2, 6.5, 0.65, 8.0, 0.004],
	["hair_2", "head", Vector3(-0.05, 0.21, -0.08), Vector3(62, 0, -14), 0.2, 6.5, 0.65, 8.0, 0.004]]}
const SPEC_SUKUNA_TRUE:= {"eyes": EYES, "mouth": Vector3(0.003, 0.079, 0.097), "dangles": [
	["robe_f", "hips", Vector3(0, 0.06, 0.15), Vector3(-6, 0, 0), 0.9, 2.0, 0.5, 50.0, 0.02],
	["robe_b", "hips", Vector3(0, 0.06, -0.15), Vector3(6, 0, 0), 0.9, 2.0, 0.5, 50.0, 0.02],
	["hakama_l", "kn_l", Vector3(0.02, -0.02, -0.085), Vector3(0, 0, 0), 0.6, 2.6, 0.55, 35.0, 0.012],
	["hakama_r", "kn_r", Vector3(-0.02, -0.02, -0.085), Vector3(0, 0, 0), 0.6, 2.6, 0.55, 35.0, 0.012],
	["hair_1", "head", Vector3(0.05, 0.19, -0.09), Vector3(55, 0, 14), 0.2, 6.0, 0.65, 10.0, 0.004],
	["hair_2", "head", Vector3(-0.05, 0.19, -0.09), Vector3(55, 0, -14), 0.2, 6.0, 0.65, 10.0, 0.004]]}
const SPEC_MEGUMI:= {"eyes": EYES, "mouth": Vector3(0, 0.08, 0.097), "dangles": [
	["hem_b", "hips", Vector3(0, -0.17, -0.11), Vector3(0, 0, 0), 0.5, 2.8, 0.55, 25.0, 0.012],
	["hair_1", "head", Vector3(0.05, 0.23, -0.06), Vector3(168, 0, 18), 0.08, 6.0, 0.65, 8.0, 0.004],
	["hair_2", "head", Vector3(-0.05, 0.23, -0.06), Vector3(168, 0, -18), 0.08, 6.0, 0.65, 8.0, 0.004]]}
const SPEC_ANGEL:= {"eyes": EYES, "mouth": Vector3(0, 0.08, 0.097), "dangles": [
	["wing_l1", "spine", Vector3(0.07, 0.36, -0.12), Vector3(0, 0, 0), 0.0, 1.4, 0.35, 18.0, 0.03],
	["wing_r1", "spine", Vector3(-0.07, 0.36, -0.12), Vector3(0, 0, 0), 0.0, 1.4, 0.35, 18.0, 0.03],
	["wing_l2", "spine", Vector3(0.06, 0.22, -0.12), Vector3(0, 0, 0), 0.0, 1.7, 0.35, 18.0, 0.03],
	["wing_r2", "spine", Vector3(-0.06, 0.22, -0.12), Vector3(0, 0, 0), 0.0, 1.7, 0.35, 18.0, 0.03],
	["hem_b", "hips", Vector3(0, -0.105, -0.115), Vector3(0, 0, 0), 0.5, 2.6, 0.55, 28.0, 0.012],
	["hem_fl", "hips", Vector3(0.083, -0.103, 0.112), Vector3(0, 0, 0), 0.5, 2.6, 0.55, 28.0, 0.012],
	["hem_fr", "hips", Vector3(-0.083, -0.103, 0.112), Vector3(0, 0, 0), 0.5, 2.6, 0.55, 28.0, 0.012],
	["hair_1", "head", Vector3(0.075, 0.15, -0.05), Vector3(0, 0, 8), 0.4, 6.0, 0.6, 10.0, 0.004],
	["hair_2", "head", Vector3(-0.075, 0.15, -0.05), Vector3(0, 0, -8), 0.4, 6.0, 0.6, 10.0, 0.004]]}
const SPEC_TOJI:= {"eyes": EYES, "mouth": Vector3(0, 0.08, 0.097), "dangles": [
	["hair_1", "head", Vector3(0.03, 0.21, 0.07), Vector3(-30, 0, 20), 0.4, 6.0, 0.6, 12.0, 0.004]]}
const SPEC_DOG:= {"dangles": [["tail", "hips", Vector3(0, 0.06, -0.2), Vector3(125, 0, 0), 0.25, 3.0, 0.45, 40.0, 0.02]]}
const SPEC_NUE:= {"dangles": [["tail", "hips", Vector3(0, 0.05, -0.15), Vector3(95, 0, 0), 0.1, 2.5, 0.5, 25.0, 0.02]]}
static func _bare_torso(skin: Color, shade: Color, w:= 1.0, abs_rows:= 3) -> MeshKit:
	var ch:= _k()
	var sh0:= Color(shade.r, shade.g, shade.b, 0.0)
	var skin_d:= skin.lerp(shade, 0.45)
	# Sculpted muscular anatomical torso loft (narrow waist -> flaring lats -> broad chest)
	ch.loft(Transform3D(), [
		[-0.06, 0.148 * w, 0.098 * w, 0.000, skin_d],
		[0.05,  0.160 * w, 0.108 * w, 0.004, skin],
		[0.18,  0.194 * w, 0.124 * w, 0.008, skin],
		[0.32,  0.220 * w, 0.138 * w, 0.008, skin.lightened(0.03)],
		[0.42,  0.205 * w, 0.124 * w, 0.000, skin],
		[0.47,  0.165 * w, 0.098 * w, -0.006, skin_d],
	], 18, true)
	for s in [-1.0, 1.0]:
		# Clavicles (collarbones)
		_seg(ch, Vector3(0.025 * s * w, 0.432, 0.088 * w), Vector3(0.165 * s * w, 0.442, 0.048 * w), 0.011 * w, 0.009 * w, 6, skin.lightened(0.05))
		# Sculpted pectorals + crisp underside shadow line
		ch.sphere(MeshKit.t(Vector3(0.078 * s * w, 0.335, 0.104 * w), Vector3(0, 0, -0.08 * s)), 0.088 * w, 12, 8, skin.lightened(0.02), Vector3(1.18, 0.72, 0.48))
		_seg(ch, Vector3(0.022 * s * w, 0.272, 0.140 * w), Vector3(0.135 * s * w, 0.285, 0.118 * w), 0.0045, 0.003, 6, sh0)
		# Rounded organic 3D abdominal muscles (instead of blocky cubes)
		for row in abs_rows:
			var ay:= 0.172 - row * 0.064
			var az:= (0.124 - row * 0.008) * w
			ch.sphere(MeshKit.t(Vector3(0.036 * s * w, ay, az), Vector3(0, 0, 0.08 * s)), 0.038 * w, 10, 6, skin, Vector3(0.95, 0.82, 0.52))
		# Lateral oblique & serratus definition
		for rib in 2:
			_seg(ch, Vector3(0.095 * s * w, 0.22 - rib * 0.05, 0.105 * w), Vector3(0.165 * s * w, 0.20 - rib * 0.05, 0.035 * w), 0.012 * w, 0.009 * w, 6, skin_d)
	# Linea alba & dorsal spine shadow line
	ch.box(MeshKit.t(Vector3(0, 0.13, 0.128 * w)), Vector3(0.005, 0.21, 0.006), sh0)
	ch.box(MeshKit.t(Vector3(0, 0.21, -0.118 * w)), Vector3(0.008, 0.34, 0.006), sh0)
	_traps(ch, skin, w * 1.04)
	_seg(ch, Vector3(0, 0.38, -0.01), Vector3(0, 0.52, 0.0), 0.062 * w, 0.055 * w, 14, skin, false)
	return ch
static func _tattoo_torso(ch: MeshKit, ink0: Color, w:= 1.0) -> void:
	var surface:=ch.v.duplicate()
	# Twin canonical neck curse bands
	for nb in 2:
		var ny:= 0.452 + nb * 0.024
		_seg(ch, Vector3(0, ny, -0.008), Vector3(0, ny + 0.009, -0.008), (0.061 - nb * 0.003) * w, (0.060 - nb * 0.003) * w, 14, ink0, false)
	for s in [-1.0, 1.0]:
		for i in 2:
			var y:=0.361-0.036*i
			_trim(ch,surface,Vector2(0.022*s*w,y-0.012),Vector2(0.152*s*w,y+0.016),Vector2(0,-0.003),0.0065,0.005,ink0,0.0034,24)
		for i in 3:
			var y:=0.187-0.061*i
			_trim(ch,surface,Vector2(0.081*s*w,y-0.018),Vector2(0.136*s*w,y+0.024),Vector2(0,-0.004),0.006,0.004,ink0,0.003,12)
		# Back shoulder blade markings
		_seg(ch, Vector3(0.035 * s * w, 0.28, -0.124 * w), Vector3(0.155 * s * w, 0.34, -0.106 * w), 0.007, 0.005, 6, ink0)
static func _arm_tattoos(parts: Dictionary, ink0: Color, w: float, bare_shoulder:= true) -> void:
	for side: String in ["l", "r"]:
		var sd:= 1.0 if side == "l" else -1.0
		var ua: MeshKit = parts["sh_" + side]
		var fa: MeshKit = parts["el_" + side]
		for b in 2:
			if bare_shoulder:
				_seg(ua, Vector3(0, -0.128 - b * 0.032, 0), Vector3(0, -0.139 - b * 0.032, 0), 0.066 * w, 0.065 * w, 12, ink0, false)
			_seg(fa, Vector3(0, -0.198 - b * 0.022, 0), Vector3(0, -0.209 - b * 0.022, 0), 0.040 * w, 0.0385 * w, 14, ink0, false)
		if bare_shoulder:
			# Canonical Sukuna outer-deltoid circle-and-dot curse ring
			var dc:= Vector3(0.062 * sd * w, -0.048, 0.004)
			for ri in 12:
				var a0:= TAU * ri / 12.0
				var a1:= TAU * (ri + 1) / 12.0
				_seg(ua, dc + Vector3(0, sin(a0) * 0.026, cos(a0) * 0.026), dc + Vector3(0, sin(a1) * 0.026, cos(a1) * 0.026), 0.0032, 0.0032, 5, ink0, false)
			ua.sphere(MeshKit.t(dc), 0.0085, 8, 5, ink0, Vector3(0.35, 1.0, 1.0))
static func _sukuna_marks(hd: MeshKit, ink0: Color, iris: Color, extra_eyes: bool) -> void:
	# Canonical Sukuna facial curse tattoos: twin concentric forehead crown arches + central spear dip, nose-bridge cross, twin cheek/jaw stripes, and sub-orbital crimson eyes
	for arch in 2:
		var ay:= 0.214 - arch * 0.014
		var dip:= 0.014 if arch == 0 else 0.010
		for s in [-1.0, 1.0]:
			var p0:= Vector3(0.0, ay - dip, 0.1005 - arch * 0.0005)
			var p1:= Vector3(0.026 * s, ay + 0.004, 0.0985)
			var p2:= Vector3(0.062 * s, ay - 0.008, 0.084)
			_seg(hd, p0, p1, 0.0034, 0.0032, 5, ink0, false)
			_seg(hd, p1, p2, 0.0032, 0.0022, 5, ink0, false)
	# Central forehead diamond/spear tip + nose-bridge horizontal & vertical bars
	_seg(hd, Vector3(0, 0.228, 0.099), Vector3(0, 0.192, 0.102), 0.0036, 0.0020, 5, ink0)
	hd.box(MeshKit.t(Vector3(0, 0.151, 0.1045)), Vector3(0.0044, 0.025, 0.004), ink0)
	hd.box(MeshKit.t(Vector3(0, 0.148, 0.1055)), Vector3(0.022, 0.0038, 0.004), ink0)
	for s in [-1.0, 1.0]:
		if extra_eyes:
			var e:= Vector3(0.042 * s, 0.121, 0.0945)
			hd.sphere(MeshKit.t(e, Vector3(0, 0, 0.14 * s)), 0.0155, 10, 6, Color(0.97, 0.95, 0.95, 0.0), Vector3(1.12, 0.40, 0.32))
			hd.sphere(MeshKit.t(e + Vector3(0, 0, 0.0042)), 0.0082, 10, 6, Color(iris.r * 1.25, iris.g * 1.15, iris.b * 1.15, 0.0), Vector3(0.92, 0.78, 0.36))
			hd.sphere(MeshKit.t(e + Vector3(0, 0, 0.0062)), 0.0032, 6, 4, Color(0.04, 0.02, 0.03, 0.0), Vector3(1.0, 0.85, 0.4))
			hd.box(MeshKit.t(e + Vector3(0, 0.0058, 0.0042), Vector3(0, 0, 0.14 * s)), Vector3(0.038, 0.0042, 0.004), ink0)
		else:
			hd.box(MeshKit.t(Vector3(0.04 * s, 0.128, 0.099), Vector3(0, 0, 0.12 * s)), Vector3(0.042, 0.004, 0.004), ink0)
			hd.box(MeshKit.t(Vector3(0.04 * s, 0.121, 0.099), Vector3(0, 0, 0.12 * s)), Vector3(0.036, 0.004, 0.004), ink0)
		# Twin sweeping cheek & jawline curse stripes
		_seg(hd, Vector3(0.048 * s, 0.104, 0.093), Vector3(0.084 * s, 0.118, 0.068), 0.0034, 0.0024, 5, ink0, false)
		_seg(hd, Vector3(0.042 * s, 0.088, 0.093), Vector3(0.082 * s, 0.100, 0.066), 0.0032, 0.0022, 5, ink0, false)
static func build_sukuna_yuji(per_vertex: bool) -> Rig:
	# Canonical Shibuya 15-Finger Sukuna (Yuji vessel): dark Tokyo High uniform with rolled short sleeves, crimson bunched hoodie collar & hood, exposed tattooed neck & forearms with double black wrist bands, spiky swept-back salmon-pink undercut
	var hair:= Color("ea9ea6"); var hair_tip:= Color("f9d4d8"); var root:= Color("4c262d"); var skin:= Color("eec5a8"); var shade:= Color("d9a88c")
	var navy:= Color("1b2030"); var navy2:= Color("262e44"); var pants:= Color("181c28"); var red:= Color("b8252c"); var ink:= Color("1d0d12"); var iris:= Color("e51634")
	var ink0:= Color(ink.r, ink.g, ink.b, 0.0)
	var parts:= _baked_parts("sukuna_yuji")
	if parts.is_empty():
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.168, 0.118, 0.0, pants.darkened(0.08)],
			[-0.02, 0.164, 0.114, 0.0, navy],
			[0.08,  0.160, 0.110, 0.0, navy],
		], 16, true)
		hp.cyl(MeshKit.t(Vector3(0, -0.15, 0.0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.186, 0.168, 0.075, 16, navy, false, navy)
		parts["hips"] = hp
		parts["dg_hem_b"] = _panel(0.30, 0.11, 0.03, navy, navy.darkened(0.3), 1.1)
		var ch:= _jacket(navy, navy2, skin, "open", 1.03)
		# Tattooed neck & upper chest curse bands visible inside loosened Shibuya collar + bunched crimson hoodie collar
		for nb in 2:
			var ny:= 0.448 + nb * 0.024
			_seg(ch, Vector3(0, ny, -0.006), Vector3(0, ny + 0.009, -0.006), 0.062 - nb * 0.002, 0.061 - nb * 0.002, 14, ink0, false)
		ch.sphere(MeshKit.t(Vector3(0, 0.472, -0.052)), 0.110, 14, 9, red, Vector3(1.42, 0.64, 0.96))
		ch.sphere(MeshKit.t(Vector3(0, 0.478, 0.042)), 0.084, 12, 7, red.darkened(0.10), Vector3(1.22, 0.50, 0.70))
		parts["spine"] = ch
		parts["dg_hood"] = _panel(0.23, 0.20, 0.045, red, red.darkened(0.32), 1.24)
		var hd:= _head_base(skin, shade)
		_eyes(hd, iris, ink, root, 0.56, 1.26, 0.79, skin)
		_sukuna_marks(hd, ink0, iris, true)
		_lips(hd, Color("762534"), 0.0052, 0.0195)
		parts["lid"] = _lid(skin)
		parts["mouth"] = _mouth_mesh()
		hd.sphere(MeshKit.t(Vector3(0, 0.148, -0.048)), 0.108, 16, 10, Color(root.r, root.g, root.b, 0.6), Vector3(1.03, 0.91, 0.97))
		# Swept-back spiky salmon-pink Sukuna crown hair (bangs slicked up & back)
		_hair(hd, hair, hair_tip, 23, 40, 1.95, 0.142, [[-0.048, -0.035, 0.018], [0.0, -0.045, 0.022], [0.048, -0.035, 0.018]])
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.09)
		parts["dg_hair_2"] = _hair_tuft(hair, hair_tip, 0.09)
		parts["head"] = hd
		# Short/rolled dark Shibuya uniform sleeves above elbow + bare muscular tattooed forearms & double black wrist bands
		_arms(parts, skin, skin, skin, Color("2a1418"), 1.04)
		for side_s in ["l", "r"]:
			var uas: MeshKit = parts["sh_" + side_s]
			uas.sphere(MeshKit.t(Vector3(0, -0.014, 0)), 0.073, 18, 11, navy2, Vector3(1.06, 1.06, 1.0))
			_seg(uas, Vector3(0, -0.010, 0), Vector3(0, -0.175, 0.003), 0.074, 0.071, 18, navy, false, navy2)
			_seg(uas, Vector3(0, -0.165, 0.003), Vector3(0, -0.188, 0.004), 0.075, 0.074, 18, navy.darkened(0.22), false)
		_arm_tattoos(parts, ink0, 1.04, false)
		_legs(parts, pants, pants, red, 1.03, 1.08, Color("f4f2ec"))
		parts = _bake_parts("sukuna_yuji", parts)
	return _finish_rig("sukuna_yuji", parts, 1.0, SPEC_SUKUNA_YUJI, "relaxed", 1111, per_vertex)
static func build_sukuna_true(per_vertex: bool) -> Rig:
	var hair:= Color("ecb2b6"); var hair_tip:= Color("f9dcde"); var skin:= Color("e8c0a4"); var shade:= Color("cf9f86")
	var robe:= Color("e8e4da"); var robe2:= Color("bdb6a8"); var sash:= Color("481a24"); var sash2:= Color("2a0e16"); var pants:= Color("29232e"); var ink:= Color("1d0d12")
	var ink0:= Color(ink.r, ink.g, ink.b, 0.0)
	var iris:= Color("e61634"); var nail:= Color("2a1418")
	var bone:= Color("ddd3c0"); var bone2:= Color("b8ac98")
	var parts:= _baked_parts("sukuna_true")
	if parts.is_empty():
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.190, 0.136, 0.0, pants.darkened(0.08)],
			[0.01,  0.186, 0.134, 0.0, pants],
			[0.03,  0.194, 0.140, 0.0, sash2],
			[0.10,  0.196, 0.140, 0.0, sash],
			[0.14,  0.214, 0.154, 0.0, robe],
		], 18, true)
		hp.sphere(MeshKit.t(Vector3(-0.09, 0.06, 0.135)), 0.044, 10, 7, sash, Vector3(1.25, 0.85, 0.65))
		parts["hips"] = hp
		parts["dg_robe_f"] = _panel(0.28, 0.30, 0.032, robe, robe2, 1.18)
		parts["dg_robe_b"] = _panel(0.32, 0.34, 0.032, robe, robe2, 1.18)
		var ch:= _bare_torso(skin, shade, 1.12, 1)
		_tattoo_torso(ch, ink0, 1.12)
		# Upgraded snarling Heian stomach mouth: sculpted muscular lips, dark cavernous maw, crimson tongue, and fangs
		var bm:= Vector3(0, 0.068, 0.128)
		ch.sphere(MeshKit.t(bm + Vector3(0, 0.016, 0.004)), 0.072, 14, 6, Color(shade.r * 0.88, shade.g * 0.72, shade.b * 0.72, 0.0), Vector3(1.08, 0.24, 0.26))
		ch.sphere(MeshKit.t(bm + Vector3(0, -0.016, 0.004)), 0.070, 14, 6, Color(shade.r * 0.88, shade.g * 0.72, shade.b * 0.72, 0.0), Vector3(1.04, 0.24, 0.26))
		ch.box(MeshKit.t(bm + Vector3(0, 0, 0.014)), Vector3(0.126, 0.024, 0.010), Color(0.14, 0.02, 0.04, 0.0))
		ch.sphere(MeshKit.t(bm + Vector3(0, -0.005, 0.019)), 0.028, 8, 5, Color(0.68, 0.16, 0.22, 0.0), Vector3(1.3, 0.36, 0.5))
		for i in 9:
			var tx:= -0.052 + i * 0.013
			var fang:= 1.35 if i in [1, 7] else 1.0
			ch.box(MeshKit.t(bm + Vector3(tx, 0.008, 0.018)), Vector3(0.0085, 0.008 * fang, 0.0045), Color(0.97, 0.95, 0.90, 0.0))
			ch.box(MeshKit.t(bm + Vector3(tx, -0.008, 0.018)), Vector3(0.0085, 0.008 * fang, 0.0045), Color(0.97, 0.95, 0.90, 0.0))
		parts["spine"] = ch
		var hd:= _head_base(skin, shade, 1.05)
		_eyes(hd, iris, ink, hair.darkened(0.45), 0.58, 1.28, 0.78, skin)
		_sukuna_marks(hd, ink0, iris, true)
		# Iconic Heian pale bone facial mask enveloping left side of face (+X) with ridges & twin glowing eye slits
		hd.sphere(MeshKit.t(Vector3(0.044, 0.156, 0.068), Vector3(0, 0.22, -0.08)), 0.068, 22, 14, bone, Vector3(0.94, 1.18, 0.68))
		hd.sphere(MeshKit.t(Vector3(0.056, 0.188, 0.052), Vector3(0, 0.32, 0.15)), 0.046, 10, 7, bone2, Vector3(0.95, 0.72, 0.75))
		hd.sphere(MeshKit.t(Vector3(0.058, 0.118, 0.062), Vector3(0, 0.35, -0.2)), 0.044, 10, 7, bone2, Vector3(0.90, 0.78, 0.65))
		_seg(hd, Vector3(0.012, 0.215, 0.098), Vector3(0.082, 0.195, 0.055), 0.015, 0.011, 7, bone)
		_seg(hd, Vector3(0.016, 0.105, 0.100), Vector3(0.082, 0.095, 0.050), 0.013, 0.009, 7, bone2)
		for ey in [0.160, 0.125]:
			var ep:= Vector3(0.048, ey, 0.116 if ey>0.15 else 0.111)
			hd.sphere(MeshKit.t(ep, Vector3(0, 0.25, 0.16)), 0.020, 16, 8, Color(0.06, 0.02, 0.04, 0.0), Vector3(1.18, 0.38, 0.25))
			hd.sphere(MeshKit.t(ep + Vector3(0, 0, 0.004)), 0.0085, 8, 5, Color(1.22, 0.14, 0.28, 0.0), Vector3(1.0, 0.65, 0.32))
		_lips(hd,Color("762534"),0.0048,0.019)
		parts["lid"] = _lid(skin)
		parts["mouth"] = _mouth_mesh()
		_hair(hd, hair, hair_tip, 13, 40, 1.35, 0.195, [[-0.052, 0.052, -0.012], [0.052, 0.052, 0.012]])
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.13)
		parts["dg_hair_2"] = _hair_tuft(hair, hair_tip, 0.13)
		parts["head"] = hd
		_arms(parts, skin, skin, skin, nail, 1.18)
		_arm_tattoos(parts, ink0, 1.18)
		# Sculpted muscular lower pair of Heian arms using anatomical loft()
		var skin_sh:= skin.darkened(0.08)
		for side: String in ["l", "r"]:
			var sd:= 1.0 if side == "l" else -1.0
			var ua:= _k()
			ua.sphere(MeshKit.t(Vector3(0.004 * sd, -0.012, 0)), 0.062, 14, 9, skin, Vector3(1.06, 1.06, 0.98))
			ua.loft(Transform3D(), [
				[-0.275, 0.047, 0.046, 0.005, skin_sh],
				[-0.195, 0.058, 0.056, 0.007, skin],
				[-0.105, 0.064, 0.062, 0.005, skin],
				[-0.020, 0.061, 0.059, 0.000, skin],
			], 14, false)
			for b in 2:
				_seg(ua, Vector3(0, -0.115 - b * 0.028, 0), Vector3(0, -0.124 - b * 0.028, 0), 0.063, 0.062, 12, ink0, false)
			ua.sphere(MeshKit.t(Vector3(0, -0.28, 0.005)), 0.048, 10, 7, skin_sh)
			parts["xsh_" + side] = ua
			var fa:= _k()
			fa.loft(Transform3D(), [
				[-0.235, 0.032, 0.030, 0.000, skin_sh],
				[-0.145, 0.043, 0.041, 0.003, skin],
				[-0.055, 0.050, 0.048, 0.005, skin],
				[0.002,  0.047, 0.046, 0.005, skin_sh],
			], 14, false)
			for b in 2:
				_seg(fa, Vector3(0, -0.188 - b * 0.018, 0), Vector3(0, -0.197 - b * 0.018, 0), 0.037, 0.036, 12, ink0, false)
			_hand(fa, Vector3(0, -0.24, 0.0), skin, nail, 1.02, sd)
			parts["xel_" + side] = fa
		_legs(parts, pants, pants, Color("19181c"), 1.12, 1.62)
		for side2: String in ["l", "r"]:
			parts["dg_hakama_" + side2] = _panel(0.19, 0.37, 0.04, pants, pants.darkened(0.24), 1.28)
		parts = _bake_parts("sukuna_true", parts)
	var rr:= _finish_rig("sukuna_true", parts, 1.14, SPEC_SUKUNA_TRUE, "relaxed", 1212, per_vertex)
	for side: String in ["l", "r"]:
		var sd:= 1.0 if side == "l" else -1.0
		var shn:= Node3D.new()
		shn.position = Vector3(0.235 * sd, 0.2, -0.01)
		(rr.joints["spine"] as Node3D).add_child(shn)
		shn.add_child(rr._mesh_node(parts["xsh_" + side]))
		var eln:= Node3D.new()
		eln.position = Vector3(0, -0.28, 0)
		shn.add_child(eln)
		eln.add_child(rr._mesh_node(parts["xel_" + side]))
		rr.mirrors.append({"sh": shn, "el": eln, "src": side, "k": 0.7, "off": Vector3(0.22, 0, 0.32 * sd)})
	rr.sync_mirrors()
	return rr
static func build_megumi(per_vertex: bool) -> Rig:
	var hair:= Color("121318"); var hair_tip:= Color("2e3345"); var skin:= Color("ebc6ac"); var shade:= Color("d4a790")
	var navy:= Color("1d2232"); var navy2:= Color("283045"); var pants:= Color("1a1e2a")
	var parts:= _baked_parts("megumi")
	if parts.is_empty():
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.162, 0.114, 0.0, pants],
			[-0.02, 0.158, 0.112, 0.0, navy],
			[0.08,  0.154, 0.108, 0.0, navy],
		], 16, true)
		hp.cyl(MeshKit.t(Vector3(0, -0.15, 0.0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.18, 0.165, 0.07, 16, navy, false, navy)
		parts["hips"] = hp
		parts["dg_hem_b"] = _panel(0.29, 0.11, 0.03, navy, navy.darkened(0.3), 1.08)
		var ch:= _jacket(navy, navy2, skin, "high", 0.96)
		ch.cyl(MeshKit.t(Vector3(0, 0.52, 0.082), Vector3(PI * 0.5, 0, 0)), 0.015, 0.015, 0.008, 12, Color("b49858", 0.0))
		parts["spine"] = ch
		var hd:= _face(parts, skin, shade, Color("2e5868"), Color("101216"), hair, 0.25, 0.85)
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.11)
		parts["dg_hair_2"] = _hair_tuft(hair, hair_tip, 0.11)
		_hair(hd, hair, hair_tip, 31, 48, 2.0, 0.22, [[-0.055, 0.062, -0.012], [-0.016, 0.072, 0.012], [0.025, 0.068, -0.012], [0.062, 0.058, 0.014]])
		# Signature flaring sea-urchin side/cheek spikes
		for s in [-1.0, 1.0]:
			_lock(hd, Vector3(0.085 * s, 0.22, -0.02), Vector3(0.22 * s, 0.29, -0.08), 0.030, Vector3(0.01 * s, 0.02, -0.01), Color(hair.r, hair.g, hair.b, 0.6), Color(hair_tip.r, hair_tip.g, hair_tip.b, 0.6))
			_lock(hd, Vector3(0.092 * s, 0.17, 0.01), Vector3(0.18 * s, 0.14, 0.06), 0.024, Vector3(0.01 * s, -0.01, 0.01), Color(hair.r, hair.g, hair.b, 0.6), Color(hair_tip.r, hair_tip.g, hair_tip.b, 0.6))
		parts["head"] = hd
		_arms(parts, navy, navy, skin, Color("e2bfaa"), 0.98, navy2)
		_legs(parts, pants, pants, Color("16161c"), 0.98, 1.05, Color("050506"))
		parts = _bake_parts("megumi", parts)
	return _finish_rig("megumi", parts, 0.99, SPEC_MEGUMI, "relaxed", 1313, per_vertex)
static func _wing(sd: float, l: float, rise: float, col: Color, tip: Color) -> MeshKit:
	var k:= _k()
	var mid_j:= Vector3(0.45 * sd, rise * 0.72 + 0.12, -0.22).normalized() * (l * 0.48)
	var end:= mid_j + Vector3(0.88 * sd, rise * 0.65 - 0.05, -0.42).normalized() * (l * 0.62)
	var gold_t:= col.lerp(Color("fff8dc"), 0.35)
	_seg(k, Vector3.ZERO, mid_j, 0.054, 0.042, 8, col, true, gold_t, 0.35)
	_seg(k, mid_j, end, 0.042, 0.020, 8, gold_t, true, tip, 0.32)
	# Layered inner secondary covert feathers
	for i in 6:
		var f:= float(i + 1) / 6.0
		var root:= Vector3.ZERO.lerp(mid_j, f)
		var down:= Vector3(0.14 * sd * f, -0.26 - 0.12 * f, -0.06)
		_lock(k, root, root + down * (0.72 + 0.32 * f), 0.056, Vector3(0.02 * sd, -0.02, -0.03), col, tip)
	# Sweeping outer primary flight feathers
	for i in 9:
		var f:= float(i) / 8.0
		var root:= mid_j.lerp(end, f)
		var fan:= Vector3((0.28 + 0.36 * f) * sd, -0.34 - 0.16 * (1.0 - f), -0.10 - 0.06 * f)
		_lock(k, root, root + fan * (0.85 + 0.38 * f), 0.052 - 0.012 * f, Vector3(0.03 * sd, -0.02, -0.04), gold_t, tip)
	return k
static func build_angel(per_vertex: bool) -> Rig:
	var hair:= Color("e9d498"); var hair_tip:= Color("fbf2cc"); var skin:= Color("efcdb6"); var shade:= Color("d9ae98")
	var white:= Color("f2f2f6"); var white2:= Color("d0d4e0"); var pants:= Color("2a2d3a"); var gold:= Color("e0b84c")
	var feather:= Color("fcfbf7"); var feather2:= Color("d6dceb")
	var parts:= _baked_parts("angel")
	if parts.is_empty():
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.162, 0.114, 0.0, white2],
			[-0.02, 0.158, 0.110, 0.0, white],
			[0.08,  0.154, 0.106, 0.0, white],
		], 16, true)
		hp.loft(Transform3D(),[[-0.366,0.227,0.165,0.011,white2],[-0.353,0.229,0.164,0.011,white],
			[-0.19,0.206,0.151,0.004,white],[-0.029,0.196,0.142,0,white],[0.057,0.161,0.119,0,white2]],26,false)
		parts["hips"] = hp
		parts["dg_hem_b"] = _panel(0.31, 0.36, 0.03, white, white2, 1.24)
		parts["dg_hem_fl"] = _panel(0.155, 0.34, 0.03, white, white2, 1.22)
		parts["dg_hem_fr"] = _panel(0.155, 0.34, 0.03, white, white2, 1.22)
		var ch:= _jacket(white, white2, skin, "high", 0.9)
		ch.cyl(MeshKit.t(Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.155, 0.155, 0.030, 16, gold)
		ch.cyl(MeshKit.t(Vector3(0, 0.52, 0.070), Vector3(PI * 0.5, 0, 0)), 0.015, 0.015, 0.008, 12, Color(gold.r, gold.g, gold.b, 0.0))
		parts["spine"] = ch
		var hd:= _face(parts, skin, shade, Color(0.95, 0.76, 0.30), Color("3a2a1a"), hair.darkened(0.3), -0.05, 1.0)
		_hair(hd, hair, hair_tip, 91, 30, 0.32, 0.13, [[-0.062, 0.062, -0.012], [-0.03, 0.068, 0.01], [0.0, 0.072, -0.006], [0.03, 0.068, 0.01], [0.062, 0.062, -0.012]])
		# Radiant floating golden halo crowning Angel's head (alpha=0 for clean self-luminous gold)
		var halo_c:= Color(1.22, 1.04, 0.48, 0.0)
		var halo_y:= 0.345
		var halo_z:= -0.025
		var halo_r:= 0.138
		for hi in 24:
			var a0:= TAU * hi / 24.0
			var a1:= TAU * (hi + 1) / 24.0
			var p0:= Vector3(cos(a0) * halo_r, halo_y + sin(a0) * 0.022, halo_z + sin(a0) * halo_r)
			var p1:= Vector3(cos(a1) * halo_r, halo_y + sin(a1) * 0.022, halo_z + sin(a1) * halo_r)
			_seg(hd, p0, p1, 0.010, 0.010, 6, halo_c, false)
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.14, 0.028)
		parts["dg_hair_2"] = _hair_tuft(hair, hair_tip, 0.14, 0.028)
		parts["head"] = hd
		_arms(parts, white, white, skin, Color("ecc8b4"), 0.92, gold)
		_legs(parts, pants, pants, Color("eae8e2"), 0.94, 1.0, Color("bdbab2"))
		for i in 2:
			parts["dg_wing_l%d" % (i + 1)] = _wing(1.0, 0.72 - i * 0.16, 0.52 - i * 0.55, feather, feather2)
			parts["dg_wing_r%d" % (i + 1)] = _wing(-1.0, 0.72 - i * 0.16, 0.52 - i * 0.55, feather, feather2)
		parts = _bake_parts("angel", parts)
	return _finish_rig("angel", parts, 0.96, SPEC_ANGEL, "relaxed", 1414, per_vertex)
static func build_toji(per_vertex: bool) -> Rig:
	var hair:= Color("131416"); var hair_tip:= Color("2a2c33"); var skin:= Color("e3bc9f"); var shade:= Color("c99b80")
	var shirt:= Color("16171d"); var shirt2:= Color("252832"); var pants:= Color("d8d5cb"); var pants2:= Color("b2aea2")
	var worm:= Color("4e4458"); var worm2:= Color("675b74"); var red:= Color("a22820"); var gold:= Color("d8b04c")
	var parts:= _baked_parts("toji")
	if parts.is_empty():
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.182, 0.130, 0.0, pants2],
			[-0.02, 0.178, 0.128, 0.0, pants],
			[0.06,  0.182, 0.130, 0.0, Color("26262c")],
		], 16, true)
		parts["hips"] = hp
		var ch:= _k()
		# Sculpted muscular compression shirt silhouette (tight over pecs & abs)
		ch.loft(Transform3D(), [
			[-0.06, 0.162, 0.112, 0.000, shirt],
			[0.07,  0.184, 0.126, 0.005, shirt],
			[0.22,  0.226, 0.148, 0.010, shirt2],
			[0.36,  0.244, 0.154, 0.006, shirt2],
			[0.45,  0.194, 0.120, -0.004, shirt],
		], 18, true)
		for s in [-1.0, 1.0]:
			ch.sphere(MeshKit.t(Vector3(0.088 * s, 0.33, 0.114)), 0.095, 12, 8, shirt2.lightened(0.06), Vector3(1.22, 0.74, 0.50))
			for row in 2:
				ch.sphere(MeshKit.t(Vector3(0.038 * s, 0.17 - row * 0.065, 0.120)), 0.036, 8, 5, shirt2, Vector3(0.95, 0.80, 0.45))
		_traps(ch, shirt2, 1.15)
		_seg(ch, Vector3(0, 0.38, -0.01), Vector3(0, 0.52, 0.0), 0.068, 0.062, 14, skin, false)
		_seg(ch, Vector3(0, 0.425, -0.005), Vector3(0, 0.448, 0.0), 0.078, 0.074, 14, shirt, false)
		# Upgraded Inventory Curse (worm) with segmented body, tiny legs, eerie eyes, and toothy grin
		var pts: Array[Vector3] = []
		for i in 15:
			var a:= float(i) / 14.0
			var ang:= -0.9 + a * TAU * 1.12
			pts.append(Vector3(sin(ang) * 0.250, 0.46 - a * 0.45, cos(ang) * 0.180))
		for i in pts.size() - 1:
			var r0:= 0.044 - i * 0.0016
			var r1:= 0.044 - (i + 1) * 0.0016
			_seg(ch, pts[i], pts[i + 1], r0, r1, 10, worm, true, worm2)
			ch.sphere(MeshKit.t(pts[i]), r0 * 1.08, 8, 6, worm2)
			if i > 1 and i < 11 and i % 2 == 0:
				var out:= Vector3(pts[i].x, 0, pts[i].z).normalized()
				_seg(ch, pts[i], pts[i] + out * 0.055 + Vector3(0, -0.025, 0), 0.009, 0.004, 5, worm2)
		var wh:= pts[0] + Vector3(0, 0.028, 0)
		ch.sphere(MeshKit.t(wh), 0.056, 12, 8, worm, Vector3(1.12, 0.92, 1.25))
		ch.box(MeshKit.t(wh + Vector3(0, -0.012, 0.048)), Vector3(0.054, 0.018, 0.012), Color(0.16, 0.04, 0.08, 0.0))
		for s in [-1.0, 1.0]:
			ch.sphere(MeshKit.t(wh + Vector3(0.022 * s, 0.024, 0.040)), 0.011, 8, 5, Color(0.95, 0.90, 0.80, 0.0))
			ch.sphere(MeshKit.t(wh + Vector3(0.022 * s, 0.024, 0.048)), 0.0045, 6, 4, Color(0.08, 0.04, 0.08, 0.0))
		parts["spine"] = ch
		var hd:= _face(parts, skin, shade, Color("3d5246"), Color("101210"), hair, 0.34, 0.82)
		_seg(hd, Vector3(-0.017, 0.095, 0.10), Vector3(-0.011, 0.072, 0.099), 0.0028, 0.0024, 5, Color("9a6258", 0.0))
		_hair(hd, hair, hair_tip, 101, 32, 0.45, 0.11, [[-0.062, 0.062, -0.012], [-0.026, 0.072, 0.012], [0.022, 0.070, -0.012], [0.058, 0.062, 0.012]])
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.10, 0.015)
		parts["head"] = hd
		_arms(parts, shirt, skin, skin, Color("d9b19a"), 1.20)
		# Upgraded Playful Cloud: 3 crimson lacquered rods with gold ferrules & linked gold chain rings
		parts.weapon=_k()
		var fa: MeshKit = parts.weapon
		var h:= Vector3(0, -0.31, 0.03)
		var d:= Vector3(0, -0.15, 1.0).normalized()
		var p1:= h + d * 0.48
		var d2:= Vector3(0.12, -1.0, 0.3).normalized()
		var p2:= p1 + d2 * 0.52
		var d3:= Vector3(0.05, -0.55, 0.85).normalized()
		var p3:= p2 + d3 * 0.48
		_seg(fa, h - d * 0.08, p1 - d * 0.02, 0.021, 0.021, 10, red, true, red.darkened(0.28))
		_seg(fa, p1 + d2 * 0.04, p2 - d2 * 0.02, 0.021, 0.021, 10, red, true, red.darkened(0.28))
		_seg(fa, p2 + d3 * 0.04, p3, 0.021, 0.021, 10, red, true, red.darkened(0.28))
		for q: Vector3 in [h - d * 0.08, p1 - d * 0.01, p1 + d2 * 0.035, p2 - d2 * 0.01, p2 + d3 * 0.035, p3]:
			fa.sphere(MeshKit.t(q), 0.025, 10, 6, gold)
		_seg(fa, p1 - d * 0.01, p1 + d2 * 0.035, 0.011, 0.011, 8, Color("f0cf72"))
		_seg(fa, p2 - d2 * 0.01, p2 + d3 * 0.035, 0.011, 0.011, 8, Color("f0cf72"))
		_legs(parts, pants, pants2, Color("1a1a1e"), 1.14, 1.38)
		parts = _bake_parts("toji", parts)
	return _finish_rig("toji", parts, 1.06, SPEC_TOJI, "relaxed", 1616, per_vertex, true)
static func build_dog(per_vertex: bool, dark: bool) -> Rig:
	var key:= "dogb" if dark else "dog"
	var fur:= Color("21232b") if dark else Color("f0f0ec")
	var fur2:= Color("3a3d4a") if dark else Color("cacac4")
	var mk:= Color("ecece6") if dark else Color("282930")
	var mark:= Color(mk.r, mk.g, mk.b, 0.0)
	var claw_c:= Color("141418") if not dark else Color("d8d6cc")
	var parts:= _baked_parts(key)
	if parts.is_empty():
		var hp:= _k()
		hp.sphere(MeshKit.t(Vector3(0, 0.0, -0.04)), 0.175, 14, 9, fur, Vector3(1.0, 1.06, 1.28))
		parts["hips"] = hp
		var tl:= _k()
		tl.loft(Transform3D(), [
			[-0.48, 0.016, 0.016, 0.03, fur2],
			[-0.30, 0.056, 0.052, 0.02, fur],
			[-0.12, 0.068, 0.062, 0.00, fur],
			[0.01,  0.046, 0.042, 0.00, fur2],
		], 10, true)
		parts["dg_tail"] = tl
		var ch:= _k()
		ch.loft(Transform3D(), [
			[-0.04, 0.155, 0.150, 0.00, fur2],
			[0.16,  0.175, 0.170, 0.01, fur],
			[0.38,  0.218, 0.215, 0.02, fur],
			[0.52,  0.175, 0.165, -0.03, fur2],
		], 14, true)
		# Wolfish neck mane / ruff spikes
		for mi in 8:
			var ma:= TAU * mi / 8.0
			var m0:= Vector3(cos(ma) * 0.13, 0.48, -0.02 + sin(ma) * 0.13)
			_lock(ch, m0, m0 + Vector3(cos(ma) * 0.09, -0.10, sin(ma) * 0.09 - 0.04), 0.036, Vector3(0, 0.01, -0.02), fur, fur2)
		_seg(ch, Vector3(0, 0.5, -0.05), Vector3(0, 0.61, -0.14), 0.122, 0.092, 12, fur, true, fur2)
		for i in 4:
			ch.box(MeshKit.t(Vector3(0, 0.05 + i * 0.12, -0.178)), Vector3(0.12, 0.05, 0.03), mark)
		parts["spine"] = ch
		var hd:= _k()
		hd.sphere(MeshKit.t(Vector3(0, 0.15, 0.06)), 0.114, 14, 9, fur, Vector3(1.02, 0.92, 1.08))
		_seg(hd, Vector3(0, 0.122, 0.12), Vector3(0, 0.102, 0.315), 0.068, 0.038, 12, fur, true, fur2)
		hd.sphere(MeshKit.t(Vector3(0, 0.114, 0.320)), 0.024, 10, 6, Color("15151a"))
		_seg(hd, Vector3(0, 0.075, 0.13), Vector3(0, 0.078, 0.285), 0.042, 0.028, 10, fur2)
		# Forehead Ten Shadows triangular sigil
		hd.box(MeshKit.t(Vector3(0, 0.215, 0.132), Vector3(-0.3, 0, 0)), Vector3(0.032, 0.032, 0.008), mark)
		for s in [-1.0, 1.0]:
			_seg(hd, Vector3(0.06 * s, 0.22, 0.04), Vector3(0.092 * s, 0.38, -0.01), 0.042, 0.0, 8, fur, true, fur2, 0.45)
			hd.sphere(MeshKit.t(Vector3(0.05 * s, 0.172, 0.158)), 0.017, 10, 6, Color(0.05, 0.05, 0.08, 0.0))
			hd.sphere(MeshKit.t(Vector3(0.05 * s, 0.172, 0.172)), 0.007, 6, 4, Color(0.95, 0.82, 0.35, 0.0) if dark else Color(0.25, 0.72, 0.95, 0.0))
			hd.box(MeshKit.t(Vector3(0.05 * s, 0.198, 0.152), Vector3(0, 0, 0.35 * s)), Vector3(0.042, 0.010, 0.010), mark)
			_seg(hd, Vector3(0.026 * s, 0.095, 0.265), Vector3(0.024 * s, 0.072, 0.270), 0.006, 0.001, 4, Color("f6f4ec", 0.0))
		parts["head"] = hd
		for side: String in ["l", "r"]:
			var ua:= _k()
			_seg(ua, Vector3(0, 0.02, 0), Vector3(0, -0.3, 0.0), 0.078, 0.056, 12, fur)
			parts["sh_" + side] = ua
			var fl:= _k()
			_seg(fl, Vector3.ZERO, Vector3(0, -0.6, 0.0), 0.052, 0.040, 12, fur, true, fur2)
			fl.sphere(MeshKit.t(Vector3(0, -0.64, 0.045)), 0.058, 10, 6, fur2, Vector3(1.0, 0.6, 1.45))
			for cl in 3:
				var cx:= (cl - 1) * 0.022
				_seg(fl, Vector3(cx, -0.65, 0.095), Vector3(cx, -0.665, 0.135), 0.008, 0.001, 4, claw_c)
			parts["el_" + side] = fl
			var th:= _k()
			th.sphere(MeshKit.t(Vector3(0, -0.02, -0.02)), 0.105, 12, 8, fur, Vector3(1.0, 1.24, 1.32))
			_seg(th, Vector3(0, -0.02, 0), Vector3(0, -0.45, 0.0), 0.094, 0.052, 12, fur)
			parts["hip_" + side] = th
			var sh:= _k()
			_seg(sh, Vector3.ZERO, Vector3(0, -0.42, 0.0), 0.052, 0.036, 12, fur, true, fur2)
			sh.sphere(MeshKit.t(Vector3(0, -0.45, 0.055)), 0.052, 10, 6, fur2, Vector3(1.0, 0.6, 1.45))
			for cl in 3:
				var cx:= (cl - 1) * 0.020
				_seg(sh, Vector3(cx, -0.46, 0.10), Vector3(cx, -0.472, 0.138), 0.007, 0.001, 4, claw_c)
			parts["kn_" + side] = sh
		parts = _bake_parts(key, parts)
	return _finish_rig(key, parts, 0.85, SPEC_DOG, "crawl", 1515 if dark else 1516, per_vertex)
static func build_nue(per_vertex: bool) -> Rig:
	var dark:= Color("1c2032"); var dark2:= Color("303850"); var mask:= Color("f0ece0"); var mask2:= Color("beb8a6")
	var tip:= Color("5f70a2"); var claw:= Color("d0c8ae")
	var parts:= _baked_parts("nue")
	if parts.is_empty():
		var hp:= _k()
		hp.sphere(MeshKit.t(Vector3(0, 0.02, -0.02)), 0.135, 12, 8, dark, Vector3(1.0, 0.92, 1.22))
		parts["hips"] = hp
		var tl:= _k()
		for i in 7:
			var a:= (i - 3) * 0.18
			_lock(tl, Vector3.ZERO, Vector3(sin(a) * 0.24, -0.54, 0.0), 0.044, Vector3(sin(a) * 0.03, 0, -0.02), dark, tip)
		parts["dg_tail"] = tl
		var ch:= _k()
		ch.sphere(MeshKit.t(Vector3(0, 0.22, 0)), 0.175, 14, 9, dark, Vector3(1.02, 1.72, 0.96))
		ch.sphere(MeshKit.t(Vector3(0, 0.28, 0.085)), 0.125, 12, 8, dark2, Vector3(1.02, 1.42, 0.82))
		parts["spine"] = ch
		var hd:= _k()
		hd.sphere(MeshKit.t(Vector3(0, 0.06, 0.0)), 0.124, 14, 9, dark)
		# Sculpted bone owl-skull mask + hooked beak + glowing amber eye slits
		hd.sphere(MeshKit.t(Vector3(0, 0.072, 0.072)), 0.114, 14, 9, mask, Vector3(1.06, 1.18, 0.56))
		_seg(hd, Vector3(0, 0.065, 0.122), Vector3(0, 0.015, 0.195), 0.032, 0.012, 8, mask2)
		_seg(hd, Vector3(0, 0.015, 0.195), Vector3(0, -0.025, 0.210), 0.012, 0.002, 6, mask2.darkened(0.18))
		for s in [-1.0, 1.0]:
			hd.box(MeshKit.t(Vector3(0.045 * s, 0.10, 0.130), Vector3(0, 0, 0.30 * s)), Vector3(0.052, 0.016, 0.010), Color(0.05, 0.04, 0.08, 0.0))
			hd.sphere(MeshKit.t(Vector3(0.045 * s, 0.10, 0.136)), 0.009, 6, 4, Color(1.12, 0.78, 0.22, 0.0), Vector3(1.4, 0.55, 0.4))
			_lock(hd, Vector3(0.07 * s, 0.14, -0.02), Vector3(0.16 * s, 0.29, -0.11), 0.038, Vector3(0.01 * s, 0.02, -0.02), dark, tip)
		parts["head"] = hd
		for side: String in ["l", "r"]:
			var sd:= 1.0 if side == "l" else -1.0
			var ua:= _k()
			_seg(ua, Vector3(0, 0.02, 0), Vector3(0, -0.34, 0.0), 0.115, 0.158, 8, dark, true, dark2, 0.15)
			parts["sh_" + side] = ua
			var fa:= _k()
			_seg(fa, Vector3.ZERO, Vector3(0, -0.54, 0.0), 0.158, 0.062, 8, dark, true, tip, 0.12)
			for i in 7:
				var r0:= Vector3(0, -0.06 - i * 0.078, 0)
				_lock(fa, r0, r0 + Vector3(- sd * (0.28 - i * 0.022), -0.16, -0.02), 0.034, Vector3(-sd * 0.02, -0.02, -0.02), dark2, tip)
			parts["el_" + side] = fa
			var th:= _k()
			_seg(th, Vector3.ZERO, Vector3(0, -0.45, 0), 0.062, 0.032, 10, dark, true, dark2)
			parts["hip_" + side] = th
			var sh:= _k()
			_seg(sh, Vector3.ZERO, Vector3(0, -0.14, 0), 0.026, 0.021, 8, claw)
			for c in 3:
				var ca:= (c - 1) * 0.5
				_seg(sh, Vector3(0, -0.14, 0), Vector3(sin(ca) * 0.075, -0.21, cos(ca) * 0.075), 0.013, 0.0, 5, claw)
			parts["kn_" + side] = sh
		parts = _bake_parts("nue", parts)
	return _finish_rig("nue", parts, 1.35, SPEC_NUE, "wings", 1717, per_vertex)

static func build_school(key: String, per_vertex: bool) -> Rig:
	var doc:= key=="shoko"
	var parts:= _baked_parts(key)
	if parts.is_empty():
		var skin:= Color("f5cfb9")
		var ink:= Color("241924")
		var hair:= Color("543534") if doc else Color("dddad0")
		var sheen:= Color("98695e") if doc else Color("fff9ec")
		var outer:= Color("f5f7ff") if doc else Color("21233e")
		var shadow:= Color("bcc8d8") if doc else Color("34365a")
		var cloth:= Color("202b42") if doc else Color("20203a")
		var hp:= _k()
		hp.loft(Transform3D(), [
			[-0.14, 0.178, 0.128, 0.0, shadow],
			[-0.02, 0.164, 0.118, 0.0, outer],
			[0.10,  0.152, 0.108, 0.0, outer],
		], 18, true)
		hp.loft(Transform3D(),[[-0.199,0.206,0.159,0,shadow],[-0.162,0.209,0.155,0,outer],[-0.07,0.202,0.152,0,outer],
			[0.006,0.193,0.14,0,outer],[0.082,0.158,0.117,0,outer]],24,false)
		parts.hips = hp
		parts.dg_hem_b = _panel(0.34,0.52 if doc else 0.15,0.04,outer,shadow,1.25)
		for side in ["fl","fr"]:
			parts["dg_hem_"+side] = _panel(0.145,0.49 if doc else 0.136,0.035,outer,shadow,1.18)
		var ch:= _jacket(outer,shadow,skin,"high",0.93)
		var hd:= _face(parts,skin,Color("cfa492"),Color("6a4438") if doc else Color("68628c"),ink,Color("593736") if doc else Color("786958"),-0.015,0.94)
		if doc:
			_seg(ch,Vector3(0,0.34,0),Vector3(0,0.55,0),0.084,0.078,18,cloth)
			ch.box(MeshKit.t(Vector3(0,0.128,0.126)),Vector3(0.13,0.54,0.028),cloth)
			for side in [-1.0,1.0]:
				ch.box(MeshKit.t(Vector3(0.087*side,0.26,0.145),Vector3(0,side*0.13,-side*0.31)),Vector3(0.065,0.335,0.019),outer)
				ch.box(MeshKit.t(Vector3(0.105*side,0.346,0.157),Vector3(0,0,side*0.48)),Vector3(0.072,0.128,0.019),Color("ffffff"))
				_seg(hd,Vector3(0.089*side,0.131,0.007),Vector3(0.065*side,0.038,0.067),0.0026,0.0028,6,Color("deeff0"))
				# Draped silver/slate stethoscope tubing around Shoko's lab coat collar
				_seg(ch, Vector3(0.065 * side, 0.48, 0.05), Vector3(0.082 * side, 0.31, 0.145), 0.007, 0.0065, 6, Color("3c485c"))
			# Stethoscope round silver chestpiece + breast pocket pen & ID badge
			_seg(ch, Vector3(0.082, 0.31, 0.145), Vector3(0.088, 0.21, 0.152), 0.0065, 0.006, 6, Color("3c485c"))
			ch.cyl(MeshKit.t(Vector3(0.090, 0.195, 0.156), Vector3(PI * 0.5, 0, 0)), 0.020, 0.020, 0.010, 12, Color("d4dce6", 0.0))
			ch.box(MeshKit.t(Vector3(-0.122,0.178,0.146)),Vector3(0.073,0.044,0.009),Color("e5f3fa"))
			ch.box(MeshKit.t(Vector3(-0.122,0.188,0.152)),Vector3(0.06,0.01,0.004),Color("528da2"))
			_seg(ch, Vector3(-0.098, 0.195, 0.152), Vector3(-0.095, 0.245, 0.152), 0.004, 0.0035, 6, Color("2e5688", 0.0))
			hd.sphere(MeshKit.t(Vector3(0,0.028,0.066)),0.082,26,11,Color("aed5de"),Vector3(1,0.32,0.53))
			hd.sphere(MeshKit.t(Vector3(0.052,0.12,0.095)),0.0035,8,6,ink)
			hd.sphere(MeshKit.t(Vector3(0,0.202,-0.018)),0.118,32,18,hair,Vector3(1.02,0.9,1.04))
			for i in 26:
				var a:= -1.72+i*0.1376
				var root:= Vector3(0.077*sin(a),0.245,-0.075*cos(a)-0.021)
				var tip:= Vector3(0.17*sin(a),-0.422+0.051*cos(i*2.4),-0.119-0.1*cos(a))
				_lock(hd,root,tip,0.050,Vector3(0.042*sin(a),-0.01,-0.063*cos(a)+0.026),hair,sheen.darkened(0.16))
			for side in [-1.0,1.0]:
				for i in 6:
					var a:= 0.282-i*0.006
					_lock(hd,Vector3(-0.042,a,0.049),Vector3(0.113*side,0.092+i*0.016,0.021),0.026,Vector3(0.027*side,0.018,0.073),hair,sheen.darkened(0.19))
				_lock(hd,Vector3(0.089*side,0.215,0.052),Vector3(0.108*side,-0.16,0.091),0.019,Vector3(0.009*side,-0.033,0.018),hair,sheen)
		else:
			_hair(hd,hair,sheen,71,58,0.70,0.135,[[-0.075,0.069,-0.015],[-0.048,0.056,0.012],[-0.018,0.051,0.02],[0.013,0.061,0.01],[0.055,0.045,-0.017],[0.072,0.065,0.012]])
			# Iconic tall ribbed indigo zipper collar + metallic zipper track & pull tab
			_seg(hd,Vector3(0,-0.036,0),Vector3(0,0.066,0),0.104,0.118,22,Color("2e4d66"),true,Color("5a849e"))
			for i in 30:
				var a:= i*TAU/30.0
				var d:= Vector3(cos(a),0,sin(a))
				_seg(hd,d*0.104-Vector3.UP*0.035,d*0.118+Vector3.UP*0.066,0.0026,0.0028,5,Color("203c56"))
			_seg(hd, Vector3(0, -0.032, 0.108), Vector3(0, 0.064, 0.121), 0.004, 0.004, 6, Color("c8d0dc", 0.0))
			hd.box(MeshKit.t(Vector3(0, 0.058, 0.128), Vector3(0.2, 0, 0)), Vector3(0.012, 0.022, 0.005), Color("dce2ec", 0.0))
			# Crisp Snake & Fangs cursed speech sigils on both cheeks (circle + dot + flanking fangs)
			for side in [-1.0,1.0]:
				var p:= Vector3(0.05*side,0.094,0.093)
				for i in 16:
					var a:= TAU*i/16.0
					_seg(hd,p+Vector3(cos(a),sin(a),-0.35*side*cos(a))*0.012,p+Vector3(cos(a+PI/8),sin(a+PI/8),-0.35*side*cos(a+PI/8))*0.012,0.0020,0.0020,5,ink,false)
				hd.sphere(MeshKit.t(p),0.0050,8,6,ink)
				for fang_s in [-1.0, 1.0]:
					_seg(hd, p + Vector3(0.016 * fang_s, 0.006, 0.001), p + Vector3(0.022 * fang_s, -0.006, 0.001), 0.0022, 0.0008, 4, ink)
			ch.box(MeshKit.t(Vector3(0.0,0.31,0.14),Vector3(0,0,0.35)),Vector3(0.285,0.017,0.009),shadow)
			ch.sphere(MeshKit.t(Vector3(0.123,0.345,0.14)),0.018,10,7,Color("e0b65c"))
		for i in ["1","2"]:
			parts["dg_hair_"+i] = _hair_tuft(hair,sheen,0.48 if doc else 0.08)
		parts.head = hd
		parts.spine = ch
		_arms(parts,outer,outer,Color("e3f2fc") if doc else skin,Color("efdfda"),0.93,shadow)
		_legs(parts,cloth,cloth,Color("252334") if doc else Color("343e68"),0.93,0.98,Color("10131e") if doc else Color("efeee6"))
		parts = _bake_parts(key,parts)
	return _finish_rig(key,parts,0.936 if doc else 0.949,SPEC_YUTA,"relaxed",715 if doc else 716,per_vertex)


static func build_agito(lite: bool) -> Rig:
	# Adapt the supplied Nue skeleton, adding a grander branched crown, striped lightning mantle, and fanged serpent tail.
	var r:= build_nue(lite)
	r.scale *= 1.47
	var gold:= Color("e5b870")
	var light:= Color("f4ede0")
	var ink:= Color("25243a")
	var horn:= _k()
	var mantle:= _k()
	for side in [-1.0,1.0]:
		var start:= Vector3(0.09*side,0.1,-0.01)
		for i in 4:
			var bend:= Vector3((0.185+0.036*i)*side,0.205+0.084*i,-0.05-i*0.056)
			_seg(horn,start,bend,0.034-i*0.006,0.027-i*0.006,8,gold,true,light)
			if i<3:
				_seg(horn,bend,bend+Vector3(0.10*side,0.155,0.025),0.019,0.001,6,light)
			start = bend
		for i in 8:
			var p:= Vector3(side*(0.10+0.015*i),0.43-i*0.030,0.03)
			_lock(mantle,p,p+Vector3(0.20*side,-0.15,-0.20),0.062,Vector3(0.02*side,-0.02,-0.03),light if i%2==0 else ink,gold)
		_seg(horn,Vector3(0.105*side,0.06,0.1),Vector3(0.025*side,0.02,0.16),0.020,0.011,6,Color(0.95, 0.72, 1.15, 0.0))
	r.joints.head.add_child(r._mesh_node(horn))
	r.joints.spine.add_child(r._mesh_node(mantle))
	var tail:= _k()
	var a:= Vector3.ZERO
	for i in 16:
		var t:= (i+1.0)/16.0
		var p:= Vector3(sin(t*4)*0.27,0.5*t*t-0.1*sin(t*PI),-1.18*t)
		_seg(tail,a,p,0.070-0.030*t,0.066-0.030*t,10,ink if i%3 else gold)
		a = p
	# Sculpted fanged serpent head with glowing crimson eyes at tail tip
	tail.sphere(MeshKit.t(a),0.072,12,8,light,Vector3(1.05,1.35,0.88))
	tail.box(MeshKit.t(a + Vector3(0, -0.02, -0.055)), Vector3(0.062, 0.024, 0.045), Color(0.18, 0.03, 0.05, 0.0))
	for side in [-1.0, 1.0]:
		tail.sphere(MeshKit.t(a + Vector3(0.032 * side, 0.032, -0.048)), 0.014, 8, 5, Color(1.18, 0.16, 0.24, 0.0))
		_seg(tail, a + Vector3(0.022 * side, -0.008, -0.068), a + Vector3(0.020 * side, -0.042, -0.074), 0.008, 0.001, 4, Color("fffaf0", 0.0))
	var pivot:= Node3D.new()
	r.joints.hips.add_child(pivot)
	pivot.add_child(r._mesh_node(tail))
	r.extras.serpent = pivot
	return r


# Sendai fighters. Geometry uses the same bind pose and hand variants as
# the original cast. Keep the visible silhouette in both quality modes.
static func build_sendai(key: String, lite: bool) -> Rig:
	var parts:= _baked_parts(key)
	if parts.is_empty():
		match key:
			"choso": _choso(parts)
			"uro": _uro(parts)
			"ryu": _ryu(parts)
			"kurourushi": _kurourushi(parts)
		parts = _bake_parts(key,parts)
	var size:= float(Kits.DEF[key].height)/1.83
	var r:= _finish_rig(key,parts,size,SPEC_YUTA,"relaxed",840+Kits.SENDAI.find(key),lite,key=="kurourushi")
	if key=="choso":
		_choso_pose(r)
	elif key=="uro":
		UroForm.arrange(r)
		var hair:=r._mesh_node(parts.hair)
		hair.position.y=0.18
		hair.name="uro_hair"
		r.joints.head.add_child(hair)
		r.extras.uro_hair=hair
		r.mat=UroForm.material()
		r._apply_mat(r.body)
		if not lite:
			r.mat.next_pass=outline_material(0.00255)
		if not MeshKit.bake_mode:
			r.sky_effect=UroSky.new()
			r.sky_effect.mount(r,lite)
	return r

# Pleats drift around the limb as their radius changes. Deep valleys darken
# towards the hem. Inner cuffs have a separate lining and a rolled edge.
static func _choso_fabric(k: MeshKit, rows: Array, cloth: Color, phase: float, sleeve:=false) -> void:
	const SIDES:=56
	var last:=[]
	var last_c:=[]
	var sections:=MeshKit._profile(MeshKit._profile(rows))
	for i in sections.size():
		var profile: Array=sections[i]
		var y: float=profile[0]
		var t:=float(i)/(sections.size()-1)
		var row:=[]
		var colors:=[]
		for j in SIDES:
			var a:=j*TAU/SIDES
			var wave:=a*7+phase+1.4*sin(t*2.6+a*2)+t
			var fold:=pow(0.5+0.5*cos(wave),3.6)
			var ripple:=sin(4*a-t*3+phase)
			var tight:=smoothstep(0.55,1.0,t) if sleeve else (1.0-smoothstep(0.04,0.7,t))
			var amp:=(0.043+0.074*tight)*smoothstep(0.052,0.11,profile[1])
			var scale_r:=1.0+amp*(0.27+0.38*ripple-fold)
			var depth: float=profile[2]*sin(a)*scale_r+profile[3]
			var drop:=0.0
			if sleeve:
				drop=(0.044*sin(a)+0.012*ripple)*(1.0-t)
			row.append(Vector3(cos(a)*profile[1]*scale_r,y+drop,depth))
			colors.append(cloth.darkened(0.018+0.12*fold*(0.4+0.6*tight)+0.046*maxf(0,-ripple)))
		if i>0:
			for j in SIDES:
				var f:=(j+1)%SIDES
				var angle:=TAU*(j+0.5)/SIDES
				k._quad_c(last[j],last[f],row[f],row[j],Vector3(cos(angle),0,sin(angle)),last_c[j],last_c[f],colors[f],colors[j])
		if i==0 and sleeve:
			for j in SIDES:
				var f:=(j+1)%SIDES
				var a: Vector3=row[j]
				var b: Vector3=row[f]
				var inner_a:=Vector3(a.x*0.93,a.y+0.003,a.z*0.93)
				var inner_b:=Vector3(b.x*0.93,b.y+0.003,b.z*0.93)
				k._quad(a,b,inner_b,inner_a,Vector3.DOWN,Color("d0c9c5"))
				var seam:=Vector3(0,0.015,-0.012)
				k._quad(inner_a,inner_b,inner_b.lerp(seam,0.75),inner_a.lerp(seam,0.75),-a,Color("aba3a4"))
		if sleeve and i==sections.size()-1:
			var end:=Vector3(0,y+0.027,0)
			for j in SIDES:
				k._tri(row[j],row[(j+1)%SIDES],end,Vector3.UP,cloth)
		last=row
		last_c=colors

static func _choso_pose(r: Rig) -> void:
	var j:=r.joints
	j.hips.position.y=1.025
	j.head.position=Vector3(0,0.557,0.012)
	j.head.scale=Vector3(0.94,0.97,0.95)
	j.spine.position.y=0.068
	for side in ["l","r"]:
		var sd:=1.0 if side=="l" else -1.0
		j["hip_"+side].position=Vector3(sd*0.103,-0.05,0)
		j["kn_"+side].position.y=-0.479
		j["sh_"+side].position=Vector3(sd*0.183,0.429,0)
	r._pose_cache.relaxed={
		"hips":Vector3(0,-0.035,0),"spine":Vector3(0.025,0.04,0.018),"head":Vector3(0.060,-0.045,-0.016),
		"sh_l":Vector3(-0.22,-0.16,0.384),"el_l":Vector3(-2.73,0.075,0.30),
		"sh_r":Vector3(0.016,0.03,-0.235),"el_r":Vector3(-0.19,0.0,0.09),
		"hip_l":Vector3(-0.12,-0.1,0.052),"kn_l":Vector3(0.14,0.0,0),
		"hip_r":Vector3(0.024,0.07,-0.067),"kn_r":Vector3(0.048,0.0,0)}
	r.set_base("relaxed")
	r.pose("relaxed")
	r.snap()

static func _choso(p: Dictionary) -> void:
	var white:= Color("f4f1ee")
	var robe:= Color("39283f")
	var rim:= Color("523659")
	var skin:= Color("eddaca")
	var ink:= Color("241a20")
	var h:= _head_base(skin,Color("bb9491"))
	var face:=h.v.duplicate()
	_eyes(h,Color("674250"),ink,ink,0.016,1.0,0.72,skin)
	_lips(h,Color("70464a"),0.00145,0.019)
	p.lid=_lid(skin)
	p.mouth=_mouth_mesh()
	h.sphere(MeshKit.t(Vector3(0,0.214,-0.024)),0.114,24,16,ink,Vector3(1.0,0.84,1.04))
	for sd: float in [-1,1]:
		var root:= Vector3(0.078*sd,0.272,-0.055)
		h.sphere(MeshKit.t(root),0.044,16,10,ink)
		for i in 13:
			var a:float= -1.12+i*0.228
			var length:=0.114+0.038*sin(i*2.6+sd)
			var end:=root+Vector3(sd*(0.015+cos(a)*length),sin(a)*length*0.78,0.053*sin(i*1.7))
			_lock(h,root,end,0.016+0.006*cos(i*0.77),Vector3(0.005*sd,-0.02,0.013),Color("322627"),ink)
		for i in 5:
			var x:= sd*(0.009+i*0.019)
			_lock(h,Vector3(x,0.265,0.042),Vector3(x*1.05,0.173+0.013*sin(i*1.8),0.103-i*0.006),0.005+0.001*i,Vector3(-sd*0.007,0,0.031),ink,ink)
		_lock(h,Vector3(sd*0.071,0.241,0.031),Vector3(sd*0.093,0.135,0.037),0.019,Vector3(sd*0.006,0.0,0.023),ink,ink)
		# Follow the cheeks over the nose bridge, keeping the mark flush in profile.
		_trim(h,face,Vector2(-0.001*sd,0.12),Vector2(sd*0.067,0.115),Vector2(0,-0.001),0.005,0.008,ink,0.0018,20)
		_trim(h,face,Vector2(sd*0.017,0.137),Vector2(sd*0.064,0.139),Vector2(0,-0.006),0.0012,0.0036,Color("895e6a"),0.001,14)
	p.head = h
	var c:=_k()
	c.loft(Transform3D(),[[-0.05,0.135,0.104,0,robe],[0.05,0.142,0.108,0,robe],
		[0.16,0.146,0.114,0,robe],[0.25,0.167,0.122,0.002,robe],[0.34,0.186,0.127,0.002,robe],
		[0.416,0.193,0.109,-0.004,robe],[0.46,0.168,0.092,-0.005,robe],[0.491,0.088,0.082,0,robe]],32)
	var cloth:= c.v.duplicate()
	_trim(c,cloth,Vector2(0,0.452),Vector2(0,0.266),Vector2.ZERO,0.072,0.001,white,0.002,22)
	for sd: float in [-1,1]:
		for i in 4:
			_trim(c,cloth,Vector2(sd*(0.072+0.029*i),0.448-i*0.005),Vector2(sd*(0.002+i*0.032),0.222-i*0.007),Vector2(0.004*sd,0),0.017,0.015,robe.lightened(0.021+i*0.01),0.003,20,true)
			_trim(c,cloth,Vector2(sd*(0.086+0.028*i),0.44-i*0.008),Vector2(sd*(0.024+0.03*i),0.231),Vector2(0.008*sd,0),0.004,0.0007,rim,0.008,16)
		_trim(c,cloth,Vector2(0.13*sd,0.213),Vector2(0.03*sd,0.174),Vector2(0,-0.006),0.003,0.001,rim,0.001)
	for i in 3:
		c.sphere(MeshKit.t(Vector3(0,0.499+i*0.03,-0.011),Vector3(-0.11,0,0.132*(i%2)-0.067)),0.137-i*0.002,28,10,robe.lightened(i*0.022),Vector3(1,0.32,0.93))
	for sd: float in [-1,1]:
		c.sphere(MeshKit.t(Vector3(0.128*sd,0.446,-0.007),Vector3(0,0,-sd*0.036)),0.062,18,10,robe,Vector3(1.13,0.8,1.28))
	p.spine=c
	p.hips=_k().loft(Transform3D(),[[-0.19,0.085,0.154,0.015,robe],[-0.161,0.166,0.169,0.012,robe],[-0.078,0.197,0.156,0,robe],[0.013,0.19,0.144,0,robe],[0.107,0.157,0.127,0,robe],[0.183,0.146,0.115,0,robe]],28)
	var sash:MeshKit=p.hips
	var fabric:=sash.v.duplicate()
	for i in 4:
		_trim(sash,fabric,Vector2(-0.128,0.07+i*0.024),Vector2(0.126,0.078+i*0.024),Vector2(0,-0.016),0.014,0.013,robe.lightened(0.017*i),0.002,24,true)
	_trim(sash,fabric,Vector2(-0.142,-0.082),Vector2(0.16,0.047),Vector2(0,-0.028),0.0005,0.008,rim,0.002,24,true)
	p.dg_hem_b=_panel(0.302,0.081,0.045,robe,rim)
	_arms(p,white,white,skin,Color("d9b9b3"),0.97,Color("dedbd5"))
	for side: String in ["l","r"]:
		var sd:=1.0 if side=="l" else -1.0
		p["dg_hem_f"+side] = _panel(0.109,0.049,0.04,robe,robe,0.76)
		var sleeve: MeshKit = p["el_"+side]
		if side=="l":
			for i in sleeve.v.size():
				if sleeve.v[i].y < -0.114:
					sleeve.c[i]=Color(skin,0.36)
		var drape:=0.64 if side=="l" else 1.0
		var robe_sleeve:=_k()
		_choso_fabric(robe_sleeve,[[-0.245,0.095,0.124,-0.055,white],[-0.219,0.1,0.129,-0.058,white],
			[-0.151,0.096,0.126,-0.059,white],[-0.074,0.086,0.107,-0.036,white],
			[0.02,0.066,0.066,0,white],[0.057,0.042,0.048,0,white]],white,sd,true)
		for i in robe_sleeve.v.size():
			var point:=robe_sleeve.v[i]
			point.y*=drape
			sleeve.v.append(point)
			var normal:=robe_sleeve.n[i]
			normal.y/=drape
			sleeve.n.append(normal.normalized())
			sleeve.c.append(robe_sleeve.c[i])
		if side=="l":
			# Open palm resting above the gathered sleeve.
			var palm:=_k()
			var wrist:=Vector3(0,-0.256,0)
			palm.sphere(MeshKit.t(wrist+Vector3(0,-0.041,0)),0.041,16,10,skin,Vector3(0.92,1.32,0.49))
			for finger in 4:
				var x:=(finger-1.5)*0.017
				var base:=wrist+Vector3(x,-0.078,0)
				var length: float=[0.058,0.075,0.082,0.075][finger]
				var middle:=base+Vector3(0.1*x,-length*0.55,0.002)
				var end:=base+Vector3(0.23*x,-length,0.009)
				palm.sphere(MeshKit.t(base),0.009,10,6,skin)
				_seg(palm,base,middle,0.009,0.008,10,skin)
				_seg(palm,middle,end,0.008,0.0069,10,skin)
				palm.sphere(MeshKit.t(end),0.0069,10,6,skin)
				palm.sphere(MeshKit.t(end+Vector3(0,0.004,-0.0067)),0.0054,10,6,Color("d7b8ad"),Vector3(0.93,1.49,0.26))
			var thumb:=wrist+Vector3(0.062,-0.075,0.014)
			_seg(palm,wrist+Vector3(0.015,-0.025,0),thumb,0.017,0.009,12,skin)
			palm.sphere(MeshKit.t(thumb),0.009,10,6,skin)
			p.hand_l_open=palm
		var thigh:=_k()
		_choso_fabric(thigh,[[-0.519,0.089,0.087,0.006,white],[-0.473,0.108,0.106,0.006,white],
			[-0.408,0.117,0.121,0.007,white],[-0.294,0.113,0.115,0,white],
			[-0.172,0.11,0.11,0,white],[-0.092,0.113,0.114,0,white],[-0.019,0.092,0.094,0,white],
			[0.065,0.066,0.065,0,white]],white,1.2*sd)
		thigh.sphere(MeshKit.t(Vector3(0,-0.479,0.003)),0.108,20,14,white,Vector3(0.99,0.98,0.99))
		p["hip_"+side]=thigh
		var leg:=_k()
		_choso_fabric(leg,[[-0.292,0.057,0.06,-0.006,white],[-0.271,0.079,0.087,-0.008,white],
			[-0.233,0.109,0.107,-0.009,white],[-0.174,0.129,0.131,-0.009,white],
			[-0.076,0.126,0.125,-0.002,white],[-0.005,0.115,0.113,0.004,white],
			[0.076,0.096,0.094,0.006,white]],white,1.2*sd)
		leg.sphere(MeshKit.t(Vector3(0,-0.258,-0.006)),0.075,18,11,white,Vector3(1,0.54,1))
		leg.loft(Transform3D(),[[-0.436,0.049,0.061,-0.005,Color("392624")],[-0.357,0.053,0.056,-0.008,Color("48332a")],
			[-0.346,0.054,0.057,-0.008,Color("3e2c26")],[-0.342,0.047,0.05,-0.007,Color("bdb8b7")],
			[-0.235,0.054,0.053,-0.006,Color("e0dad8")]],20)
		for i in 4:
			_fold(leg,-0.331+0.014*i,0.049+i*0.001,-0.007,0.006,0.007,Color("d1cac9"),i*0.8)
		_shoe(leg,Color("49342d"),Color("241d20"),1.05,sd)
		p["kn_"+side]=leg

static func _uro(p: Dictionary) -> void:
	UroForm.sculpt(p)

static func fur_ring(k: MeshKit, center: Vector3, b: Basis, r: float, length: float, n: int) -> void:
	for j in n:
		var a:= TAU*j/n
		var dir:= Vector3(cos(a),0,sin(a))
		var root:= center+b*(dir*r)
		var tip:= root+b*(dir*(length*0.63)+Vector3.UP*length*(1.08+0.33*sin(j*7)))
		_lock(k,root,tip,length*0.38,b*dir*0.017,Color("d8d7da"),Color("fffef5"))

static func _ryu(p: Dictionary) -> void:
	var skin:= Color("ecc2a1")
	var coat:= Color("26262d")
	var hair:= Color("1e1e2b")
	var glint:= Color("414356")
	var h:= _face(p,skin,Color("b47d6d"),Color("616583"),hair,hair,0.22,0.85)
	h.sphere(MeshKit.t(Vector3(0,0.202,-0.043)),0.117,22,14,hair,Vector3(1,0.87,0.98))
	# A broad swept pompadour with a forward barrel and a narrow center curl.
	h.loft(MeshKit.t(Vector3(0,0.266,0),Vector3(PI/2,0,0)),[[-0.111,0.072,0.062,0,hair],[-0.052,0.119,0.081,0,hair],[0.071,0.13,0.084,0,glint],[0.159,0.092,0.061,0.004,hair],[0.217,0.061,0.051,0.011,hair]],22)
	for sd: float in [-1,1]:
		for i in 7:
			var z:= -0.042+i*0.03
			_lock(h,Vector3(0,0.258,z+0.034),Vector3(sd*(0.112-i*0.006),0.294,z),0.025,Vector3(sd*0.021,0.05,-0.019),hair,glint)
		_lock(h,Vector3(sd*0.065,0.252,0.083),Vector3(sd*0.074,0.153,0.096),0.009,Vector3(-sd*0.017,0,0.03),hair,hair)
	p.head = h
	var c:= _bare_torso(skin,Color("ad6e5b"),1.03,0)
	c.sphere(MeshKit.t(Vector3(0,0.263,-0.087)),0.176,18,10,coat,Vector3(1.19,1.53,0.54))
	for sd: float in [-1,1]:
		for row in 3:
			var mid:= Vector3(sd*0.043,0.206-row*0.072,0.124-row*0.008)
			c.sphere(MeshKit.t(mid,Vector3(0,0,0.084*sd)),0.043,12,8,skin,Vector3(1.15,0.94,0.39))
		c.loft(MeshKit.t(Vector3(sd*0.175,0,0)),[[-0.027,0.047,0.122,0,coat],[0.153,0.062,0.148,0,coat],[0.367,0.102,0.151,0,coat],[0.468,0.079,0.11,0,coat]],16)
		_seg(c,Vector3(0,0.372,0.175),Vector3(sd*0.09,0.464,0.098),0.004,0.004,6,Color("aaa7a8"))
		_seg(c,Vector3(sd*0.145,-0.014,0.12),Vector3(sd*0.083,0.41,0.133),0.004,0.004,6,Color("aaa7a8"))
	c.box(MeshKit.t(Vector3(0,0.342,0.174),Vector3(0,0,0.14)),Vector3(0.035,0.06,0.008),Color("bfc4cb"))
	for i in 31:
		var a:= -0.62+i*PI*1.39/30.0
		var v:= Vector3(cos(a),0,-sin(a))
		var base:= v*0.184+Vector3.UP*0.451
		c.sphere(MeshKit.t(base),0.075,9,6,Color("eae8e2"))
		_lock(c,base,base+v*0.096+Vector3.UP*(0.154+0.04*sin(i*3.5)),0.056,Vector3(0,0.027,0),Color("dfdcdc"),Color("fffef7"))
		_lock(c,base+Vector3.BACK*0.034,base+v*0.14+Vector3(0,0.059+0.033*cos(i*4),0.06),0.042,Vector3(0,-0.017,0),Color("f7f4eb"),Color("ffffff"))
	p.spine = c
	p.hips = _k().loft(Transform3D(),[[-0.123,0.166,0.12,0,hair],[0.051,0.169,0.113,0,hair],[0.102,0.166,0.111,0,Color("692c2b")]],18)
	p.hips.box(MeshKit.t(Vector3(0,0.077,0.115)),Vector3(0.086,0.049,0.012),Color("aba6a2"))
	p.hips.box(MeshKit.t(Vector3(0,0.077,0.124),Vector3(0,0,PI/4)),Vector3(0.026,0.026,0.006),Color("ddd038"))
	_legs(p,hair,hair,Color("211e23"),1.07)
	_arms(p,coat,coat,skin,Color("ddb198"),1.14)
	for side: String in ["l","r"]:
		fur_ring(p["el_"+side],Vector3(0,-0.243,0),Basis(),0.046,0.065,16)

static func fester_blade(k: MeshKit, start: Vector3, d: Vector3) -> void:
	_seg(k,start-d*0.2,start+d*0.09,0.022,0.023,9,Color("402427"))
	_seg(k,start+d*0.05,start+d*0.88,0.079,0.04,7,Color("682933"),true,Color("422130"),0.4)
	_seg(k,start+d*0.86,start+d*1.03,0.041,0.001,6,Color("783437"),true,Color("412029"),0.4)
	for i in 8:
		k.sphere(MeshKit.t(start+d*(0.135+0.093*i)),0.046-i*0.0017,9,6,Color("e3b486"))

static func _kurourushi(p: Dictionary) -> void:
	var shell:= Color("211b20")
	var shade:= Color("110f14")
	var red:= Color("752732")
	var fire:= Color("ff8139")
	var h:= _k()
	h.sphere(MeshKit.t(Vector3(0,0.119,-0.005)),0.162,22,14,shell,Vector3(1.13,1.3,1.16))
	h.loft(MeshKit.t(Vector3(0,0,0.128)),[[-0.068,0.046,0.06,0.036,red],[0.042,0.089,0.077,0.041,red],[0.17,0.141,0.08,0.012,red],[0.214,0.111,0.06,0.0,red]],18)
	for sd: float in [-1,1]:
		for j in 3:
			var at:= Vector3(sd*(0.11-j*0.028),0.173-j*0.052,0.194+j*0.022)
			h.sphere(MeshKit.t(at),0.039,12,8,fire,Vector3(1,1.19,0.57))
			h.sphere(MeshKit.t(at+Vector3.BACK*0.018),0.02,10,6,Color("8b1822"))
		# Three pairs of long swept antennae, tapered towards the ends.
		for j in 3:
			var root:= Vector3(0.071*sd,0.125-j*0.059,0.217)
			var end:= Vector3(sd*[0.33,0.53,0.45][j],[0.54,-0.53,-0.88][j],0.29)
			var prev:= root
			for i in range(1,11):
				var t:= i/10.0
				var at:= root.lerp(end,t)+Vector3(sd*0.121,0.063,0.062)*sin(PI*t)
				_seg(h,prev,at,0.01-0.007*t,0.0095-0.007*t,6,red)
				prev = at
		_seg(h,Vector3(sd*0.043,0.044,0.236),Vector3(sd*0.013,-0.057,0.237),0.016,0.004,7,Color("bc915f"))
	p.head = h
	p.spine = _k().loft(Transform3D(),[[-0.126,0.253,0.202,0,shell],[0.258,0.252,0.181,-0.012,shade],[0.486,0.221,0.175,-0.011,shell],[0.7,0.177,0.16,-0.027,shell]],22)
	var k:= _k()
	k.loft(Transform3D(),[[-0.807,0.362,0.299,0,shade],[-0.55,0.312,0.259,0,shell],[-0.15,0.272,0.209,0,shell],[0.202,0.244,0.188,0,shell]],24)
	for i in 23:
		var a:= TAU*i/23
		var v:= Vector3(sin(a),0,cos(a))
		_lock(k,v*0.243-Vector3.UP*0.092,v*(0.453+0.126*sin(i*8))-Vector3.UP*0.957,0.083,-v*0.058,shell,shade)
		var foot:= v*(0.54+0.114*sin(i*7))-Vector3.UP*0.946
		_lock(k,v*0.28-Vector3.UP*0.68,foot,0.072,-Vector3.UP*0.038,shell,shade)
		_lock(k,foot-v*0.123+Vector3.UP*0.065,foot+Vector3(v.z,0,-v.x)*0.068,0.032,Vector3.ZERO,shell,shade)
	for i in 7:
		var x:= (i-3)*0.007
		_seg(h,Vector3(x,0.014,0.241),Vector3(x*0.7,-0.039,0.246),0.005,0.002,6,Color("866346"))
	p.hips = k
	_legs(p,shade,shade,shade,0.7)
	_arms(p,shell,shade,red,Color("d3a272"),0.81)
	p.weapon=_k()
	fester_blade(p.weapon,Vector3(0,-0.33,0.013),Vector3(0,-0.12,0.99).normalized())

# Kyoto and Tokyo student uniforms share the joint layout used by training gear.
static func revolver(k:MeshKit, grip:Vector3, d:Vector3) -> void:
	var up:=d.cross(Vector3.RIGHT).normalized()
	if up.y<0:up=-up
	var side:=up.cross(d)
	var top:=grip+up*0.093
	var dark:=Color("202437")
	var steel:=Color("657084")
	_seg(k,grip-up*0.056-d*0.018,top,0.027,0.022,12,Color("6b3932"),true,dark,0.72)
	_seg(k,top-d*0.04,top+d*0.095,0.026,0.028,16,dark)
	_seg(k,top+d*0.069+up*0.016,top+d*0.293+up*0.016,0.018,0.016,16,steel,true,dark)
	_seg(k,top+d*0.096,top+d*0.264,0.013,0.01,12,dark)
	_seg(k,top+d*0.017-up*0.004,top+d*0.089-up*0.004,0.037,0.037,24,steel)
	for i in 6:
		var pt:=top+up*(0.034*cos(i*PI/3)-0.004)+side*0.034*sin(i*PI/3)
		_seg(k,pt+d*0.026,pt+d*0.084,0.005,0.005,8,dark)
	_seg(k,top+d*0.28,top+d*0.28+up*0.046,0.006,0.005,6,dark)

static func spear_of_heaven() -> Dictionary:
	var k:=_k()
	var grip:=Vector3(0,-0.31,0.03)
	var d:=Vector3(0,-0.12,0.993)
	var u:=Vector3(0,0.993,0.12)
	_seg(k,grip-d*0.134,grip+d*0.105,0.019,0.018,12,Color("633c3b"))
	for i in 11:
		var mid:=grip+d*(i*0.019-0.119)
		_seg(k,mid,mid+d*0.007,0.0196,0.0196,14,Color("393443"))
	var h:=grip+d*0.11
	_seg(k,h-u*0.075,h+u*0.075,0.025,0.021,10,Color("282937"))
	var edge:=Color("e3edf2")
	for j in 2:
		var start:=h+u*(0.026 if j==0 else -0.024)
		var tip:=start+d*(0.51 if j==0 else 0.33)
		_seg(k,start,tip-d*0.077,0.029,0.026,6,Color("8b9da9"),true,edge,0.45)
		_seg(k,tip-d*0.077,tip-u*0.012,0.026,0.001,6,edge,true,edge,0.45)
		_seg(k,start+u*0.021,tip-d*0.075+u*0.022,0.004,0.003,8,edge)
	_seg(k,h+d*0.135-u*0.012,h+d*0.09-u*0.102,0.028,0.002,5,edge)
	return {"weapon":k.commit()}

static func _school_head(p:Dictionary,id:String,skin:Color) -> void:
	var hair:Color={"mai":Color("183339"),"utahime":Color("231f32"),"gojo_school":Color("f2f4ff"),"geto":Color("171c26"),"naoya":Color("d4c17c")}[id]
	var iris:Color={"mai":Color("816548"),"utahime":Color("694c47"),"gojo_school":Color("57c8fc"),"geto":Color("474155"),"naoya":Color("89604b")}[id]
	var hd:=_face(p,skin,skin.darkened(0.12),iris,Color("201924"),hair.darkened(0.4),0.34 if id=="naoya" else 0.16,0.76 if id in ["geto","naoya","mai"] else 0.95)
	p.head=hd
	if id=="gojo_school":
		_hair(hd,hair,Color("bbc2e1"),51,58,0.79,0.136,[[-0.068,0.076,-0.011],[-0.041,0.065,-0.008],[-0.011,0.082,0.016],[0.024,0.069,-0.01],[0.051,0.083,0.017]])
		var metal:=Color("302936")
		for s:float in [-1.0,1.0]:
			var c:=Vector3(s*0.043,0.13,0.114)
			hd.sphere(MeshKit.t(c),0.033,32,16,metal,Vector3(1,1,0.11))
			hd.sphere(MeshKit.t(c+Vector3(0,0,0.002)),0.030,32,16,Color("263360",0),Vector3(1,1,0.095))
			_seg(hd,c+Vector3(-0.02,0.011,0.005),c+Vector3(0.01,0.017,0.005),0.002,0.0005,8,Color("748ccc",0))
			_seg(hd,c+Vector3(0.031*s,0,0),Vector3(0.108*s,0.145,0.001),0.003,0.0025,9,metal)
		_seg(hd,Vector3(-0.016,0.132,0.116),Vector3(0.016,0.132,0.116),0.003,0.003,8,metal)
		return
	if id=="naoya":
		_hair(hd,hair,Color("a78d57"),213,43,0.23,0.084,[[-0.071,0.068,0.009],[-0.049,0.074,0.022],[-0.022,0.06,-0.005],[0.006,0.09,0.019],[0.031,0.064,0.013],[0.062,0.075,0.019]])
		for s:float in [-1.0,1.0]:
			hd.sphere(MeshKit.t(Vector3(s*0.102,0.157,-0.026)),0.037,18,12,Color("463a32"),Vector3(0.44,1.24,1.9))
			for i in 3:hd.sphere(MeshKit.t(Vector3(s*0.113,0.116+i*0.008,0.004)),0.0046,12,7,Color("f3d284"))
		return
	var tip:=hair.lightened(0.105)
	hd.sphere(MeshKit.t(Vector3(0,0.211,-0.021)),0.116,40,22,hair,Vector3(1.01,0.8,1.07))
	hd.sphere(MeshKit.t(Vector3(0,0.155,-0.058)),0.111,36,22,hair,Vector3(1,1.07,0.93))
	if id=="geto":
		hd.sphere(MeshKit.t(Vector3(0,0.307,-0.071)),0.063,32,22,hair,Vector3(1,0.94,1.03))
		for i in 7:
			var a:=TAU*i/7.0
			_lock(hd,Vector3(0,0.297,-0.101),Vector3(0.102*cos(a),0.3+sin(a)*0.05,-0.16),0.014,Vector3(0,0.005,-0.023),hair,tip)
		for i in 3:
			_lock(hd,Vector3(0.04+i*0.01,0.259,0.09),Vector3(0.062+i*0.01,0.058+i*0.021,0.103),0.017,Vector3(0.019,0,0.029),hair,tip)
		for s:float in [-1.0,1.0]:
			hd.sphere(MeshKit.t(Vector3(0.105*s,0.101,0.012)),0.012,18,10,Color("17141e"))
		return
	var mai:=id=="mai"
	for i in 12:
		var x:float=(i-5.5)*0.014
		var end_y:=0.158+0.012*absf(sin(2.71*i))
		_lock(hd,Vector3(x*0.81+(0.037 if mai else 0.0),0.264,0.067),Vector3(x-0.011 if mai else x,end_y,0.105-2.7*x*x),0.019,Vector3(0.009 if mai else 0.0,0.007,0.028),hair,tip)
	for s:float in [-1.0,1.0]:
		for i in 9:
			var a:=i*0.31
			_lock(hd,Vector3(s*0.09*cos(a),0.23,0.067-0.11*sin(a)),Vector3(s*(0.083+0.025*sin(a)),0.025+0.043*absf(sin(a*1.8)),0.075-0.023*i),0.027,Vector3(s*0.03,0,0.002),hair,tip)
	if mai:return
	# Facial scar follows the bridge of the nose and cheek.
	for i in 15:
		var x:float=(i-7)*0.011
		var y:=0.112-0.009*cos(i*0.54)
		hd.sphere(MeshKit.t(Vector3(x,y,0.105-3.75*x*x)),0.01,14,8,Color("d7a79c",0),Vector3(1.28,0.68,0.28))
	for s:float in [-1.0,1.0]:
		hd.sphere(MeshKit.t(Vector3(0.044*s,0.29,-0.073),Vector3(0,0,s*0.38)),0.045,18,10,Color("fff9ee"),Vector3(1.15,0.62,0.35))
		var tail:=_k()
		for j in 5:
			_lock(tail,Vector3(0.019*s*j,0,0),Vector3((0.014+j*0.023)*s,-0.49+j*0.015,-0.018),0.033,Vector3(0.018*s,0.005,-0.046),hair,tip)
		p["dg_hair_"+("l" if s>0 else "r")]=tail

static func _school(id:String,lite:bool) -> Rig:
	var p:=_baked_parts(id)
	var shrine:=id=="utahime"
	var robe:=shrine or id=="naoya"
	var girl:=shrine or id=="mai"
	var scale_w:=0.89 if girl else 1.0
	var cloth:Color={"mai":Color("272e50"),"utahime":Color("f4f1ec"),"naoya":Color("1f3643"),"gojo_school":Color("2c3349"),"geto":Color("272d43")}[id]
	var leg:=Color("a13a46") if shrine else (Color("adb9bc") if robe else cloth.darkened(0.11))
	var skin:=Color("f3d5bf") if girl else Color("efd1bd")
	var spec:={"dangles":[]}
	if shrine:
		spec.dangles.append(["skirt","hips",Vector3.ZERO,Vector3.ZERO,0.32,3.5,0.71,9,0.005])
		for side:String in ["l","r"]:spec.dangles.append(["hair_"+side,"head",Vector3(0,0.179,-0.097),Vector3.ZERO,0.78,2.4,0.61,23,0.008])
	if robe:
		for side:String in ["l","r"]:spec.dangles.append(["sleeve_"+side,"el_"+side,Vector3(0,-0.035,0),Vector3.ZERO,0.82,2.65,0.62,27,0.01])
		spec.dangles.append(["sash","spine",Vector3(0,0.12,0.135),Vector3.ZERO,0.75,2.85,0.62,25,0.01])
	if p.is_empty():
		_school_head(p,id,skin)
		var body:=_k()
		var hips:=_k()
		p.hips=hips
		p.spine=body
		hips.loft(Transform3D(),[[-0.145,0.19,0.13,0,leg],[-0.08,0.189,0.137,0,leg],[0.082,0.158,0.12,0,leg]],32)
		var lower:=leg if robe else cloth
		body.loft(Transform3D(),[[-0.08,0.178,0.136,0,lower],[-0.03,0.184,0.133,0,lower],[0.133,0.157,0.111,0,cloth.darkened(0.05)],[0.255,0.179,0.122,0.006,cloth],[0.355,0.204,0.127,0.005,cloth],[0.45,0.198,0.106,0,cloth],[0.52,0.072,0.078,0,cloth]],36)
		_seg(body,Vector3(0,0.45,0),Vector3(0,0.60,0),0.063,0.059,24,skin)
		_traps(body,cloth,scale_w)
		_arms(p,cloth,cloth,skin,skin.darkened(0.1),scale_w,Color("dadfdd") if robe else cloth)
		_legs(p,leg,leg,Color("171823"),scale_w,1.55 if id=="geto" else (1.34 if robe else 1.0),Color("211e22"))
		if robe:
			var collar:=Color("dde4de") if not shrine else Color("dfdedb")
			if shrine:
				var skirt:=_k()
				# A single flared pleated overlayer, over both animated trouser legs.
				for i in 96:
					var a:=TAU*i/96.0
					var b:=TAU*(i+1)/96.0
					var points:=[]
					for angle in [a,b]:
						var fold:=0.009*cos(16*angle)
						for section in [[0.115,0.171,0.115],[-0.08,0.221,0.173],[-0.42,0.259,0.193],[-0.86,0.313,0.218]]:
							points.append(Vector3((section[1]+fold)*sin(angle),section[0],(section[2]+fold)*cos(angle)))
					for j in 3:
						skirt._quad(points[j],points[j+1],points[j+5],points[j+4],Vector3(sin(a),0,cos(a)),leg.darkened(0.047+0.042*cos(16*b)))
				p.dg_skirt=skirt
			body.loft(Transform3D(),[[-0.074,0.191,0.148,0,leg],[0.116,0.178,0.126,0,leg.lightened(0.09)],[0.136,0.18,0.127,0,leg]],28)
			_seg(body,Vector3(0,0.446,0),Vector3(0,0.56,0),0.082,0.076,24,collar)
			for sign_x:float in [-1.0,1.0]:
				var start:=Vector3(sign_x*0.08,0.516,0.049)
				var mid:=Vector3(sign_x*0.047,0.429,0.115)
				var end:=Vector3(-sign_x*0.093,0.137,0.109) if sign_x>0 else Vector3(0.0,0.331,0.123)
				_seg(body,start,mid,0.026,0.024,10,collar)
				_seg(body,mid,end,0.025,0.019,10,cloth.lightened(0.105) if not shrine else collar,true,cloth)
				body.sphere(MeshKit.t(Vector3(0.039*sign_x,0.105,0.133),Vector3(0,0,0.39*sign_x)),0.043,16,10,leg,Vector3(1.35,0.71,0.53))
				var sd:="l" if sign_x>0 else "r"
				var sleeve:=_k()
				sleeve.loft(Transform3D(),[[-0.306,0.086,0.103,-0.069,cloth.darkened(0.15)],[-0.28,0.1,0.134,-0.057,cloth],[-0.13,0.094,0.117,-0.035,cloth],[0.06,0.063,0.066,0,cloth]],28,false)
				p["dg_sleeve_"+sd]=sleeve
				if shrine: continue
				for j in ["hip_","kn_"]:
					var seg:MeshKit=p[j+sd]
					var top:=0.119 if j=="kn_" else 0.092
					var bottom:=0.126 if j=="kn_" else 0.119
					seg.loft(Transform3D(),[[-0.423,bottom,0.157,0,leg],[-0.385,bottom,0.154,0,leg],[0.02,top,0.139,0,leg]],30)
					for i in 6:
						var a:=0.18+0.56*i
						_seg(seg,Vector3(top*cos(a),0,0.138*sin(a)),Vector3(bottom*cos(a),-0.42,0.155*sin(a)),0.004,0.002,7,leg.darkened(0.15))
			p.dg_sash=_panel(0.086,0.18,0.012,leg,leg.darkened(0.2))
		else:
			_seg(body,Vector3(0,0.47,0),Vector3(0,0.566,0),0.103 if girl else 0.083,0.113 if girl else 0.081,32,cloth,true,cloth.lightened(0.07))
			_seg(body,Vector3(-0.07,0.49,0.064),Vector3(0.145,0.39,0.095),0.003,0.004,8,cloth.darkened(0.45))
			for y:float in ([0.403,0.332] if girl else [0.403]):
				body.sphere(MeshKit.t(Vector3(0.141,y,0.098)),0.012,18,12,Color("d8b465"))
		if id=="mai":
			p.weapon=_k()
			revolver(p.weapon,Vector3(0,-0.319,0.02),Vector3(0,0.04,0.999))
		p=_bake_parts(id,p)
	var height:float=1.87 if id=="geto" else Kits.DEF[id].height
	var r:=_finish_rig(id,p,height/1.835,spec,"relaxed",211,lite,id=="mai")
	if girl:
		r.joints.sh_l.position.x=0.188
		r.joints.sh_r.position.x=-0.188
	return r
