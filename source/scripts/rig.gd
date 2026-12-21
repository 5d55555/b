class_name Rig
extends Node3D
const JOINTS:= ["hips", "spine", "head", "sh_l", "el_l", "sh_r", "el_r", "hip_l", "kn_l", "hip_r", "kn_r"]
const POSES:= {
	"coil_r": {"hips": Vector3(0, 13, 0), "spine": Vector3(10, 12, -6), "sh_r": Vector3(-10, -8, -26), "el_r": Vector3(-102, 0, 0), "sh_l": Vector3(-57, 0, 18), "el_l": Vector3(-105, 0, 0), "kn_r": Vector3(28, 0, 0), "head": Vector3(-7, -20, 0)},
	"coil_l": {"hips": Vector3(0, -13, 0), "spine": Vector3(10, -12, 6), "sh_l": Vector3(-10, 8, 26), "el_l": Vector3(-102, 0, 0), "sh_r": Vector3(-57, 0, -18), "el_r": Vector3(-105, 0, 0), "kn_l": Vector3(28, 0, 0), "head": Vector3(-7, 20, 0)},
	"hook": {"hips": Vector3(0, 18, 0), "spine": Vector3(11, 18, 8), "sh_r": Vector3(-85, 22, -18), "el_r": Vector3(-22, 42, 5), "sh_l": Vector3(-54, 0, 20), "el_l": Vector3(-103, 0, 0), "hip_l": Vector3(-20, 0, 12), "kn_l": Vector3(28, 0, 0), "head": Vector3(-5, -25, 0)},
	"brace": {"hips": Vector3(0, 0, 0), "spine": Vector3(-12, 0, 0), "sh_r": Vector3(-16, 0, -28), "sh_l": Vector3(-16, 0, 28), "el_r": Vector3(-115, 0, 0), "el_l": Vector3(-115, 0, 0), "hip_l": Vector3(-43, 0, 9), "kn_l": Vector3(60, 0, 0), "hip_r": Vector3(-8, 0, -9), "kn_r": Vector3(32, 0, 0)},
	"idle": {"sh_l": Vector3(-25, 0, 12), "el_l": Vector3(-75, 0, 0), "sh_r": Vector3(-30, 0, -12), "el_r": Vector3(-80, 0, 0), "hip_l": Vector3(-8, 0, 4), "kn_l": Vector3(14, 0, 0), "hip_r": Vector3(6, 0, -4), "kn_r": Vector3(10, 0, 0)},
	"pocket": {"sh_l": Vector3(14, 0, 10), "el_l": Vector3(-28, 0, 0), "sh_r": Vector3(14, 0, -10), "el_r": Vector3(-28, 0, 0), "head": Vector3(-4, 0, 0), "hip_l": Vector3(-3, 0, 3), "hip_r": Vector3(3, 0, -3)},
	"relaxed": {"sh_l": Vector3(-6, 0, 16), "el_l": Vector3(-20, 0, 0), "sh_r": Vector3(-6, 0, -16), "el_r": Vector3(-20, 0, 0), "head": Vector3(-6, 0, 0), "hip_l": Vector3(-4, 0, 6), "hip_r": Vector3(4, 0, -6)},
	"punch_r": {"hips": Vector3(0, 12, 0), "spine": Vector3(9, 22, 3), "head": Vector3(-6, -26, 0), "sh_r": Vector3(-88, 0, 0), "el_r": Vector3(-4, 0, 0), "sh_l": Vector3(-40, 0, 20), "el_l": Vector3(-95, 0, 0), "hip_l": Vector3(-26, 0, 0), "kn_l": Vector3(20, 0, 0), "hip_r": Vector3(18, 0, 0)},
	"punch_l": {"hips": Vector3(0, -12, 0), "spine": Vector3(9, -22, -3), "head": Vector3(-6, 26, 0), "sh_l": Vector3(-88, 0, 0), "el_l": Vector3(-4, 0, 0), "sh_r": Vector3(-40, 0, -20), "el_r": Vector3(-95, 0, 0), "hip_r": Vector3(-26, 0, 0), "kn_r": Vector3(20, 0, 0), "hip_l": Vector3(18, 0, 0)},
	"kick": {"spine": Vector3(-14, 0, 0), "hip_r": Vector3(-95, 0, 0), "kn_r": Vector3(6, 0, 0), "hip_l": Vector3(10, 0, 0), "kn_l": Vector3(18, 0, 0), "sh_l": Vector3(-30, 0, 55), "sh_r": Vector3(-20, 0, -55), "el_l": Vector3(-40, 0, 0), "el_r": Vector3(-40, 0, 0)},
	"palm": {"spine": Vector3(16, 0, 0), "sh_l": Vector3(-82, 0, -8), "el_l": Vector3(-6, 0, 0), "sh_r": Vector3(-82, 0, 8), "el_r": Vector3(-6, 0, 0), "hip_l": Vector3(-32, 0, 0), "kn_l": Vector3(28, 0, 0), "hip_r": Vector3(22, 0, 0), "kn_r": Vector3(12, 0, 0)},
	"cast_r": {"spine": Vector3(4, -16, 0), "sh_r": Vector3(-86, 0, 6), "el_r": Vector3(-6, 0, 0), "sh_l": Vector3(8, 0, 12), "el_l": Vector3(-20, 0, 0), "head": Vector3(-4, 0, 0)},
	"charge": {"spine": Vector3(-6, 0, 0), "sh_l": Vector3(-70, 0, 46), "el_l": Vector3(-24, 0, 0), "sh_r": Vector3(-70, 0, -46), "el_r": Vector3(-24, 0, 0), "head": Vector3(-8, 0, 0), "hip_l": Vector3(-12, 0, 10), "hip_r": Vector3(12, 0, -10), "kn_l": Vector3(16, 0, 0), "kn_r": Vector3(10, 0, 0)},
	"fire": {"spine": Vector3(12, 0, 0), "sh_l": Vector3(-86, 0, -12), "el_l": Vector3(-2, 0, 0), "sh_r": Vector3(-86, 0, 12), "el_r": Vector3(-2, 0, 0), "hip_l": Vector3(-30, 0, 0), "kn_l": Vector3(26, 0, 0), "hip_r": Vector3(24, 0, 0)},
	"sign": {"sh_r": Vector3(-62, 0, -26), "el_r": Vector3(-100, 0, 0), "sh_l": Vector3(4, 0, 8), "el_l": Vector3(-14, 0, 0), "head": Vector3(-6, 0, 0)},
	"hands_sign": {"sh_l": Vector3(-64, 0, -28), "el_l": Vector3(-62, 0, 0), "sh_r": Vector3(-64, 0, 28), "el_r": Vector3(-62, 0, 0), "head": Vector3(6, 0, 0), "hip_l": Vector3(-6, 0, 8), "hip_r": Vector3(6, 0, -8)},
	"block": {"sh_r": Vector3(-92, 0, -6), "el_r": Vector3(-26, 0, 0), "sh_l": Vector3(6, 0, 10), "el_l": Vector3(-24, 0, 0), "spine": Vector3(0, -10, 0)},
	"heal": {"sh_l": Vector3(-20, 0, 40), "el_l": Vector3(-30, 0, 0), "sh_r": Vector3(-20, 0, -40), "el_r": Vector3(-30, 0, 0), "head": Vector3(-18, 0, 0), "spine": Vector3(-8, 0, 0)},
	"hit": {"spine": Vector3(-22, 0, 0), "head": Vector3(16, 0, 0), "sh_l": Vector3(-36, 0, 46), "sh_r": Vector3(-30, 0, -48), "el_l": Vector3(-30, 0, 0), "el_r": Vector3(-30, 0, 0), "hip_l": Vector3(-20, 0, 0), "kn_l": Vector3(30, 0, 0)},
	"stun": {"spine": Vector3(-10, 0, 0), "head": Vector3(-28, 0, 0), "sh_l": Vector3(4, 0, 8), "sh_r": Vector3(4, 0, -8), "el_l": Vector3(-6, 0, 0), "el_r": Vector3(-6, 0, 0), "kn_l": Vector3(14, 0, 0), "kn_r": Vector3(14, 0, 0)},
	"dash": {"spine": Vector3(28, 0, 0), "sh_l": Vector3(35, 0, 14), "sh_r": Vector3(35, 0, -14), "el_l": Vector3(-55, 0, 0), "el_r": Vector3(-55, 0, 0), "hip_l": Vector3(-40, 0, 0), "kn_l": Vector3(50, 0, 0), "hip_r": Vector3(24, 0, 0), "kn_r": Vector3(40, 0, 0)},
	"flick": {"spine": Vector3(6, 30, 0), "sh_r": Vector3(-78, 0, -66), "el_r": Vector3(-8, 0, 0), "sh_l": Vector3(-10, 0, 20), "el_l": Vector3(-40, 0, 0)},
	"flick2": {"spine": Vector3(6, -30, 0), "sh_r": Vector3(-80, 0, 28), "el_r": Vector3(-6, 0, 0), "sh_l": Vector3(-10, 0, 20), "el_l": Vector3(-40, 0, 0)},
	"cleave_gather": {"hips": Vector3(0, 8, 0), "spine": Vector3(6, 10, 0), "sh_r": Vector3(-34, 0, -22), "el_r": Vector3(-78, 0, 0), "sh_l": Vector3(-34, 0, 22), "el_l": Vector3(-70, 0, 0), "head": Vector3(6, -6, 0), "hip_l": Vector3(-16, 0, 8), "kn_l": Vector3(24, 0, 0), "hip_r": Vector3(8, 0, -8), "kn_r": Vector3(20, 0, 0)},
	"cleave_wind": {"hips": Vector3(0, 15, 0), "spine": Vector3(-8, 24, 0), "sh_r": Vector3(-150, 0, -42), "el_r": Vector3(-100, 0, 0), "sh_l": Vector3(-55, 0, 30), "el_l": Vector3(-62, 0, 0), "head": Vector3(0, -22, 0), "hip_l": Vector3(-30, 0, 12), "kn_l": Vector3(28, 0, 0), "hip_r": Vector3(14, 0, -14), "kn_r": Vector3(25, 0, 0)},
	"cleave": {"hips": Vector3(0, -16, 0), "spine": Vector3(16, -26, 0), "sh_r": Vector3(-70, 0, 40), "el_r": Vector3(-25, 0, 0), "sh_l": Vector3(-15, 0, 50), "el_l": Vector3(-48, 0, 0), "head": Vector3(0, 20, 0), "hip_l": Vector3(-44, 0, 14), "kn_l": Vector3(42, 0, 0), "hip_r": Vector3(26, 0, -14), "kn_r": Vector3(12, 0, 0)},
	"cleave_follow": {"hips": Vector3(0, -22, 0), "spine": Vector3(20, -34, 0), "sh_r": Vector3(-46, 0, 64), "el_r": Vector3(-18, 0, 0), "sh_l": Vector3(-8, 0, 42), "el_l": Vector3(-40, 0, 0), "head": Vector3(0, 22, 0), "hip_l": Vector3(-38, 0, 12), "kn_l": Vector3(44, 0, 0), "hip_r": Vector3(22, 0, -12), "kn_r": Vector3(16, 0, 0)},
	"bow": {"spine": Vector3(0, 26, 0), "sh_l": Vector3(-90, 0, -6), "el_l": Vector3(0, 0, 0), "sh_r": Vector3(-90, 0, -32), "el_r": Vector3(-140, 0, 0), "head": Vector3(0, -12, 0), "hip_l": Vector3(-16, 0, 10), "hip_r": Vector3(14, 0, -10)},
	"summon": {"sh_l": Vector3(-74, 0, -30), "el_l": Vector3(-48, 0, 0), "sh_r": Vector3(-74, 0, 30), "el_r": Vector3(-48, 0, 0), "head": Vector3(10, 0, 0), "spine": Vector3(6, 0, 0)},
	"chant": {"sh_r": Vector3(-70, 0, -10), "el_r": Vector3(-70, 0, 0), "sh_l": Vector3(-10, 0, 30), "el_l": Vector3(-30, 0, 0), "head": Vector3(-10, 0, 0), "spine": Vector3(-6, 0, 0)},
	"maho_idle": {"spine": Vector3(8, 0, 0), "head": Vector3(-4, 0, 0), "sh_l": Vector3(-18, 0, 24), "el_l": Vector3(-38, 0, 0), "sh_r": Vector3(-22, 0, -24), "el_r": Vector3(-28, 0, 0), "hip_l": Vector3(-12, 0, 8), "kn_l": Vector3(14, 0, 0), "hip_r": Vector3(-8, 0, -8), "kn_r": Vector3(12, 0, 0)},
	"sword_sink": {"hips": Vector3(0, 10, 0), "spine": Vector3(6, 18, 0), "sh_r": Vector3(-46, 0, -42), "el_r": Vector3(-58, 0, 0), "sh_l": Vector3(-32, 0, 30), "el_l": Vector3(-52, 0, 0), "head": Vector3(0, -8, 0), "hip_l": Vector3(-28, 0, 8), "kn_l": Vector3(32, 0, 0), "hip_r": Vector3(-16, 0, -8), "kn_r": Vector3(30, 0, 0)},
	"sword_wind": {"hips": Vector3(0, 20, 0), "spine": Vector3(-8, 35, 0), "sh_r": Vector3(-150, 0, -48), "el_r": Vector3(-30, 0, 0), "sh_l": Vector3(-46, 0, 36), "el_l": Vector3(-55, 0, 0), "head": Vector3(0, -18, 0), "hip_l": Vector3(-28, 0, 10), "kn_l": Vector3(30, 0, 0), "hip_r": Vector3(-10, 0, -10), "kn_r": Vector3(24, 0, 0)},
	"sword": {"hips": Vector3(0, -20, 0), "spine": Vector3(20, -38, 0), "sh_r": Vector3(-56, 0, 40), "el_r": Vector3(-6, 0, 0), "sh_l": Vector3(-24, 0, 46), "el_l": Vector3(-42, 0, 0), "head": Vector3(0, 20, 0), "hip_l": Vector3(-44, 0, 10), "kn_l": Vector3(44, 0, 0), "hip_r": Vector3(24, 0, -10), "kn_r": Vector3(30, 0, 0)},
	"sword_follow": {"hips": Vector3(0, -26, 0), "spine": Vector3(22, -46, 0), "sh_r": Vector3(-38, 0, 62), "el_r": Vector3(-12, 0, 0), "sh_l": Vector3(-18, 0, 40), "el_l": Vector3(-40, 0, 0), "head": Vector3(0, 24, 0), "hip_l": Vector3(-40, 0, 10), "kn_l": Vector3(46, 0, 0), "hip_r": Vector3(22, 0, -10), "kn_r": Vector3(32, 0, 0)},
	"slam_wind": {"spine": Vector3(-16, 0, 0), "sh_l": Vector3(-170, 0, 10), "sh_r": Vector3(-170, 0, -10), "el_l": Vector3(-20, 0, 0), "el_r": Vector3(-20, 0, 0), "kn_l": Vector3(30, 0, 0), "kn_r": Vector3(30, 0, 0), "hip_l": Vector3(-20, 0, 0), "hip_r": Vector3(-20, 0, 0)},
	"slam": {"spine": Vector3(36, 0, 0), "sh_l": Vector3(-60, 0, 10), "sh_r": Vector3(-60, 0, -10), "el_l": Vector3(-10, 0, 0), "el_r": Vector3(-10, 0, 0), "kn_l": Vector3(60, 0, 0), "kn_r": Vector3(60, 0, 0), "hip_l": Vector3(-60, 0, 0), "hip_r": Vector3(-60, 0, 0)},
	"victory": {"sh_r": Vector3(-170, 0, -14), "el_r": Vector3(-10, 0, 0), "sh_l": Vector3(14, 0, 10), "el_l": Vector3(-28, 0, 0), "head": Vector3(-14, 0, 0)},
	"spread": {"sh_l": Vector3(-30, 0, 70), "sh_r": Vector3(-30, 0, -70), "el_l": Vector3(-10, 0, 0), "el_r": Vector3(-10, 0, 0), "head": Vector3(-16, 0, 0), "spine": Vector3(-10, 0, 0)},
	"lift": {"sh_l": Vector3(-168, 0, 18), "el_l": Vector3(-30, 0, 0), "sh_r": Vector3(-168, 0, -18), "el_r": Vector3(-30, 0, 0), "spine": Vector3(-8, 0, 0), "head": Vector3(-10, 0, 0), "hip_l": Vector3(-10, 0, 8), "kn_l": Vector3(16, 0, 0), "hip_r": Vector3(8, 0, -8), "kn_r": Vector3(14, 0, 0)},
	"throw_wind": {"sh_l": Vector3(-190, 0, 16), "el_l": Vector3(-46, 0, 0), "sh_r": Vector3(-190, 0, -16), "el_r": Vector3(-46, 0, 0), "spine": Vector3(-22, 0, 0), "head": Vector3(-6, 0, 0), "hip_l": Vector3(-26, 0, 0), "kn_l": Vector3(26, 0, 0), "hip_r": Vector3(16, 0, 0)},
	"throw": {"sh_l": Vector3(-70, 0, -6), "el_l": Vector3(-6, 0, 0), "sh_r": Vector3(-70, 0, 6), "el_r": Vector3(-6, 0, 0), "spine": Vector3(30, 0, 0), "head": Vector3(10, 0, 0), "hip_l": Vector3(-44, 0, 0), "kn_l": Vector3(34, 0, 0), "hip_r": Vector3(26, 0, 0), "kn_r": Vector3(10, 0, 0)},
	"guard": {"spine": Vector3(6, 12, 0), "sh_l": Vector3(-55, 0, 18), "el_l": Vector3(-110, 0, 0), "sh_r": Vector3(-45, 0, -18), "el_r": Vector3(-115, 0, 0), "head": Vector3(-4, -8, 0), "hip_l": Vector3(-14, 0, 6), "kn_l": Vector3(18, 0, 0), "hip_r": Vector3(10, 0, -6), "kn_r": Vector3(14, 0, 0)},
	"cast_l": {"spine": Vector3(4, 16, 0), "sh_l": Vector3(-86, 0, -6), "el_l": Vector3(-6, 0, 0), "sh_r": Vector3(8, 0, -12), "el_r": Vector3(-20, 0, 0), "head": Vector3(-4, 0, 0)},
	"temple": {"sh_r": Vector3(-95, 0, -55), "el_r": Vector3(-125, 0, 0), "sh_l": Vector3(-6, 0, 16), "el_l": Vector3(-20, 0, 0), "head": Vector3(8, -10, 0), "spine": Vector3(4, 0, 0)},
	"float": {"spine": Vector3(4, 0, 0), "sh_l": Vector3(-12, 0, 30), "el_l": Vector3(-25, 0, 0), "sh_r": Vector3(-12, 0, -30), "el_r": Vector3(-25, 0, 0), "hip_l": Vector3(-25, 0, 4), "kn_l": Vector3(45, 0, 0), "hip_r": Vector3(-8, 0, -4), "kn_r": Vector3(20, 0, 0)},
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
	"coil_l": {"l": "fist", "r": "fist"}, "coil_r": {"l": "fist", "r": "fist"}, "hook": {"l": "fist", "r": "fist"},
	"punch_r": {"l": "fist", "r": "fist"}, "punch_l": {"l": "fist", "r": "fist"}, "kick": {"l": "fist", "r": "fist"},
	"dash": {"l": "fist", "r": "fist"}, "cleave_gather": {"l": "fist"}, "cleave_wind": {"l": "fist"}, "cleave": {"l": "fist"},
	"cleave_follow": {"l": "fist"}, "slam_wind": {"l": "fist", "r": "fist"}, "slam": {"l": "fist", "r": "fist"},
	"maho_idle": {"l": "fist", "r": "fist"}, "idle": {"l": "fist", "r": "fist"}, "sword_sink": {"l": "fist", "r": "fist"},
	"sword_wind": {"l": "fist", "r": "fist"}, "sword": {"l": "fist", "r": "fist"}, "sword_follow": {"l": "fist", "r": "fist"},
	"hit": {}, "block": {"l": "fist"}, "charge": {}, "fire": {}, "guard": {"l": "fist", "r": "fist"},
}
const POSE_MOUTH:= {"cleave": 1.0, "cleave_follow": 0.6, "punch_r": 0.6, "punch_l": 0.6, "kick": 0.8, "slam": 1.0,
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
	hand_r = Node3D.new(); hand_r.position = Vector3(0, -0.3, 0.02); joints["el_r"].add_child(hand_r)
	hand_l = Node3D.new(); hand_l.position = Vector3(0, -0.3, 0.02); joints["el_l"].add_child(hand_l)
	head_tip = Node3D.new(); head_tip.position = Vector3(0, 0.36, 0); joints["head"].add_child(head_tip)
	set_base("idle")
	snap()
func set_base(p: String) -> void:
	base_pose = p
	_base = _pose_cache.get(p, {})
func pose(p: String, speed:= 18.0) -> void:
	blend_speed = speed
	_load = Vector3.ZERO
	match p:
		"coil_l", "coil_r", "brace", "sword_sink", "cleave_gather":
			_load = Vector3(0.034 if p == "coil_l" else -0.034, -0.056, -0.046)
		"punch_l", "punch_r", "hook", "cleave", "palm", "sword", "fire":
			_load = Vector3(-0.042 if p == "punch_l" else 0.042, -0.022, 0.108)
		"slam", "sword_follow", "cleave_follow":
			_load = Vector3(0, -0.088, 0.082)
		"kick":
			_load = Vector3(0.082, 0.015, 0.052)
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
func attach_extras(parts: Dictionary, spec: Dictionary) -> void:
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
		var key2:= "dg_" + str(dg[0])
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
		dangles.append({"n": piv, "rest": rest, "hang": float(dg[4]), "k": w * w, "c": 2.0 * float(dg[6]) * w, "cap": deg_to_rad(float(dg[7])),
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
		var gz:= atan2(g.x, - g.y) - rest.z
		var tx:= clampf(wrapf(gx, - PI, PI) * hang + al.z * gain, - cap, cap)
		var tz:= clampf(wrapf(gz, - PI, PI) * hang - al.x * gain, - cap, cap)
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
		n.rotation = Vector3(rest.x + rot.x, rest.y, rest.z + rot.y)
func sync_mirrors() -> void:
	for m in mirrors:
		var src: String = m["src"]
		var kk:= float(m["k"])
		(m["sh"] as Node3D).rotation = (joints["sh_" + src] as Node3D).rotation * kk + (m["off"] as Vector3)
		(m["el"] as Node3D).rotation = (joints["el_" + src] as Node3D).rotation * kk
func snap() -> void:
	for j: String in JOINTS:
		_cur[j] = _target[j]
		_vel[j] = Vector3.ZERO
func flinch(world_dir: Vector3, amount: float) -> void:
	var l:= (global_transform.basis.inverse() * world_dir).normalized()
	_flinch_v += Vector3(- l.z * 7.0, 0.0, l.x * 6.0) * clampf(amount, 0.0, 1.5)
func set_quality(per_vertex: bool) -> void:
	var want_shader:= not per_vertex
	if (mat is ShaderMaterial) == want_shader:
		return
	mat = make_material(per_vertex, outline_w)
	_apply_mat(body)
func _apply_mat(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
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
	var omega:= blend_speed * 0.62
	var x:= omega * dt
	var ex:= 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	_motion = _motion.lerp(_load, 1.0 - exp(-minf(36.0, blend_speed) * dt))
	var r:= run_amt * (1.0 - clampf(_motion.length() * 7.0, 0.0, 0.86))
	run_phase += dt * run_freq * (0.5 + 0.5 * r)
	_breath += dt * 2.2
	_sway += dt * 0.7
	var s:= sin(run_phase)
	var c:= cos(run_phase)
	_flinch_v += (- _flinch * 140.0 - _flinch_v * 15.0) * dt
	_flinch += _flinch_v * dt
	var look:= Vector2.ZERO
	if look_w > 0.001 and look_at_pos != Vector3.INF and lying < 0.1:
		var hp: Vector3 = (joints["head"] as Node3D).global_position
		var d:= (global_transform.basis.inverse() * (look_at_pos - hp))
		look = Vector2(clampf(atan2(d.x, d.z), -0.95, 0.95), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.5)) * look_w
	for j: String in JOINTS:
		var cv: Vector3 = _cur[j]
		var tv: Vector3 = _target[j]
		var vv: Vector3 = _vel[j]
		var change:= cv - tv
		var tmp:= (vv + omega * change) * dt
		vv = (vv - omega * tmp) * ex
		cv = tv + (change + tmp) * ex
		_cur[j] = cv
		_vel[j] = vv
		var add:= Vector3.ZERO
		if r > 0.01:
			match j:
				"hips": add = Vector3(0, -0.15 * s, 0.064 * c) * r
				"hip_l": add.x = -0.78 * s * r
				"hip_r": add.x = 0.78 * s * r
				"kn_l": add.x = (0.3 + 0.55 * (1.0 + c)) * r
				"kn_r": add.x = (0.3 + 0.55 * (1.0 - c)) * r
				"sh_l": add.x = 0.6 * s * r
				"sh_r": add.x = -0.6 * s * r
				"el_l": add.x = - (0.7 + 0.35 * maxf(0.0, - s)) * r
				"el_r": add.x = - (0.7 + 0.35 * maxf(0.0, s)) * r
				"spine": add.y = 0.2 * s * r
				"head": add.y = -0.14 * s * r
		match j:
			"spine":
				add.x += sin(_breath) * 0.028 + _flinch.x
				add.z += _flinch.z
				add.y += look.x * 0.3
			"head":
				add.x += _flinch.x * 0.6 - look.y
				add.y += look.x * 0.7
			"sh_l":
				add.z += sin(_breath) * 0.025 * (1.0 - r)
			"sh_r":
				add.z -= sin(_breath) * 0.025 * (1.0 - r)
		(joints[j] as Node3D).rotation = cv + add
	sync_mirrors()
	body.rotation = Vector3(lean + 0.24 * r - lying * PI * 0.5, 0, sin(_sway) * 0.018 * (1.0 - r) + s * 0.05 * r)
	body.position = _motion + Vector3(0.022 * c * r, (-0.036 * cos(2.0 * run_phase) - 0.012) * r + lying * 0.16, 0)
	if flash > 0.0:
		flash = maxf(0.0, flash - dt * 5.0)
		_set_flash(flash_color * flash)
		_flash_on = true
	elif _flash_on:
		_flash_on = false
		_set_flash(Color.BLACK)
	_secondary(dt)
static func _baked_parts(key: String) -> Dictionary:
	var out:= {}
	for j: String in JOINTS + (EXTRAS.get("gojo" if key == "yutajo" else ("yuta" if key in ["shoko","inumaki"] else key), []) as Array):
		var m:= MeshKit.baked("rig_%s_%s" % [key, j])
		if m == null:
			return {}
		out[j] = m
	return out
static func _bake_parts(key: String, parts: Dictionary) -> Dictionary:
	var out:= {}
	for j: String in parts:
		out[j] = MeshKit.bake("rig_%s_%s" % [key, j], (parts[j] as MeshKit).commit())
	return out
const EXTRAS:= {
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
	"sukuna_yuji": ["hand_l_open", "hand_l_fist", "hand_r_open", "hand_r_fist", "dg_hair_1", "dg_hair_2", "lid", "mouth"],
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
	_seg(k, Vector3(0, 0.012, 0), Vector3(0, - l, 0), w * 0.5, w * 0.5 * flare, 6, col, true, hem, t / w)
	return k
static func _fist(k: MeshKit, at: Vector3, skin_in: Color, nail_in: Color, w: float, side: float) -> void:
	var skin:= Color(skin_in.r, skin_in.g, skin_in.b, 0.3)
	var nail:= Color(nail_in.r, nail_in.g, nail_in.b, 0.3)
	var pn:= Vector3(- side, 0.0, 0.25).normalized()
	k.sphere(MeshKit.t(at + Vector3(0, -0.047 * w, 0)), 0.041 * w, 10, 7, skin, Vector3(0.66, 1.0, 0.98))
	for f in 4:
		var z:= (0.021 - f * 0.014) * w
		var kn:= at + Vector3(- side * 0.002 * w, -0.084 * w, z)
		k.sphere(MeshKit.t(kn), 0.0112 * w, 7, 5, skin)
		var mid:= kn + (pn * 0.75 + Vector3.UP * 0.35).normalized() * 0.021 * w
		_seg(k, kn, mid, 0.0102 * w, 0.009 * w, 6, skin, true, nail)
	var tb:= at + Vector3(- side * 0.016 * w, -0.042 * w, 0.03 * w)
	var tt:= at + Vector3(- side * 0.024 * w, -0.074 * w, 0.004 * w)
	_seg(k, tb, tt, 0.011 * w, 0.0088 * w, 6, skin, true, nail)
const CEL_SHADER:= "\nshader_type spatial;\nrender_mode cull_back, specular_disabled, ambient_light_disabled;\nuniform vec3 shade : source_color = vec3(0.56, 0.57, 0.79);\nuniform float shade_amount = 0.5;\nuniform float fill = 0.16;\nuniform float rim_amount = 0.22;\nuniform vec3 rim_color : source_color = vec3(1.0, 0.9, 0.82);\nuniform vec3 flash : source_color = vec3(0.0);\nuniform float wound = 0.0;\nvarying vec3 vcol;\nvoid vertex() {\n\tvcol = COLOR.rgb;\n}\nvoid fragment() {\n\tvec3 c = mix(vcol, vcol * vec3(0.78, 0.22, 0.2), wound);\n\tALBEDO = c;\n\tROUGHNESS = 1.0;\n\tfloat fres = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);\n\tEMISSION = flash + c * (fill + rim_color * smoothstep(0.66, 0.86, fres) * rim_amount);\n}\nvoid light() {\n\tfloat ndl = dot(NORMAL, LIGHT);\n\tfloat lit = (0.69 * smoothstep(-0.12, 0.08, ndl) + 0.31 * smoothstep(0.32, 0.81, ndl)) * ATTENUATION;\n\tDIFFUSE_LIGHT += LIGHT_COLOR / PI * mix(shade * shade_amount, vec3(0.72), lit);\n}\n"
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
const OUTLINE_SHADER:= "\nshader_type spatial;\nrender_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled, fog_disabled;\nuniform float width = 0.011;\nuniform vec4 line_color : source_color = vec4(0.07, 0.06, 0.09, 1.0);\nvoid vertex() {\n\tVERTEX += NORMAL * width * COLOR.a;\n}\nvoid fragment() {\n\tALBEDO = line_color.rgb;\n}\n"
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
	var k:= MeshKit.new()
	k.smooth_angle = 62.0
	return k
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
	var nail:= Color(nail_in.r, nail_in.g, nail_in.b, 0.3)
	var pn:= Vector3(- side, 0.0, 0.25).normalized()
	k.sphere(MeshKit.t(at + Vector3(0, -0.04 * w, 0)), 0.04 * w, 10, 7, skin, Vector3(0.48, 1.15, 0.85))
	for f in 4:
		var z:= (0.022 - f * 0.0145) * w
		var base:= at + Vector3(- side * 0.004 * w, -0.08 * w, z)
		var l1:= (0.03 if f in [1, 2] else 0.026) * w
		var mid:= base + (Vector3.DOWN * 0.75 + pn * 0.35).normalized() * l1
		var tip:= mid + (Vector3.DOWN * 0.3 + pn * 0.8).normalized() * l1 * 0.85
		_seg(k, base, mid, 0.0085 * w, 0.0078 * w, 6, skin, false)
		_seg(k, mid, tip, 0.0078 * w, 0.0055 * w, 6, skin, true, nail)
	var tb:= at + Vector3(- side * 0.012 * w, -0.035 * w, 0.03 * w)
	var tm:= tb + Vector3(- side * 0.25, -0.75, 0.6).normalized() * 0.03 * w
	_seg(k, tb, tm, 0.0095 * w, 0.008 * w, 6, skin, false)
	_seg(k, tm, tm + (Vector3(- side * 0.6, -0.6, 0.4)).normalized() * 0.022 * w, 0.008 * w, 0.006 * w, 6, skin, true, nail)
static func _arms(parts: Dictionary, upper: Color, fore: Color, skin: Color, nail: Color, w:= 1.0, cuff:= Color(0, 0, 0, 0)) -> void:
	for side: String in ["l", "r"]:
		var sd:= 1.0 if side == "l" else -1.0
		var ua:= _k()
		ua.sphere(MeshKit.t(Vector3(0, -0.01, 0)), 0.062 * w, 12, 8, upper)
		_seg(ua, Vector3(0, -0.03, 0), Vector3(0, -0.29, 0.005), 0.066 * w, 0.05 * w, 12, upper, false)
		ua.sphere(MeshKit.t(Vector3(0, -0.3, 0.005)), 0.05 * w, 10, 7, upper)
		parts["sh_" + side] = ua
		var fa:= _k()
		_seg(fa, Vector3(0, 0.0, 0.005), Vector3(0, -0.245, 0.0), 0.05 * w, 0.034 * w, 12, fore, false)
		if cuff.a > 0.0:
			_seg(fa, Vector3(0, -0.2, 0), Vector3(0, -0.25, 0), 0.042 * w, 0.04 * w, 12, cuff, true)
		fa.sphere(MeshKit.t(Vector3(0, -0.25, 0)), 0.033 * w, 8, 6, skin, Vector3(1, 0.7, 1))
		parts["el_" + side] = fa
		var ho:= _k()
		_hand(ho, Vector3(0, -0.255, 0.0), skin, nail, w, sd)
		parts["hand_%s_open" % side] = ho
		var hf:= _k()
		_fist(hf, Vector3(0, -0.255, 0.0), skin, nail, w, sd)
		parts["hand_%s_fist" % side] = hf
static func _legs(parts: Dictionary, thigh: Color, shin: Color, shoe: Color, w:= 1.0, wide:= 1.0, sole:= Color(0, 0, 0, 0)) -> void:
	for side: String in ["l", "r"]:
		var th:= _k()
		th.sphere(MeshKit.t(Vector3(0, 0.0, 0)), 0.082 * w * wide, 12, 8, thigh)
		_seg(th, Vector3(0, -0.02, 0), Vector3(0, -0.44, 0.005), 0.084 * w * wide, 0.062 * w * wide, 12, thigh, false)
		th.sphere(MeshKit.t(Vector3(0, -0.45, 0.008)), 0.06 * w * wide, 10, 7, thigh)
		parts["hip_" + side] = th
		var sh:= _k()
		_seg(sh, Vector3(0, 0.0, 0.008), Vector3(0, -0.41, 0.0), 0.06 * w * wide, 0.045 * w * (1.0 + (wide - 1.0) * 1.2), 12, shin, false)
		sh.sphere(MeshKit.t(Vector3(0, -0.428, -0.008)), 0.044 * w, 8, 6, shoe, Vector3(1.0, 0.9, 1.05))
		_seg(sh, Vector3(0, -0.452, -0.03), Vector3(0, -0.458, 0.165 * w), 0.04 * w, 0.033 * w, 10, shoe, true, shoe, 1.32)
		sh.box(MeshKit.t(Vector3(0, -0.487, 0.06 * w)), Vector3(0.105 * w, 0.016, 0.255 * w), sole if sole.a > 0.0 else shoe.darkened(0.35))
		parts["kn_" + side] = sh
static func _traps(k: MeshKit, col: Color, w: float) -> void:
	for s in [-1.0, 1.0]:
		_seg(k, Vector3(0.05 * s, 0.47, -0.01), Vector3(0.2 * s * w, 0.445, 0.0), 0.075 * w, 0.065 * w, 12, col, true, col, 0.85)
static func _lid(skin: Color) -> MeshKit:
	var k:= _k()
	k.sphere(MeshKit.t(Vector3(0, -0.0005, 0.0)), 0.0232, 10, 6, Color(skin.r * 0.96, skin.g * 0.92, skin.b * 0.9, 0.0), Vector3(1.06, 0.56, 0.38))
	k.box(MeshKit.t(Vector3(0, -0.011, 0.006)), Vector3(0.046, 0.0035, 0.004), Color(0.1, 0.07, 0.07, 0.0))
	return k
static func _mouth_mesh() -> MeshKit:
	var k:= _k()
	k.sphere(MeshKit.t(Vector3.ZERO), 0.0125, 10, 6, Color(0.24, 0.07, 0.08, 0.0), Vector3(1.45, 0.9, 0.35))
	k.box(MeshKit.t(Vector3(0, 0.0075, 0.0025)), Vector3(0.028, 0.0042, 0.003), Color(0.95, 0.93, 0.9, 0.0))
	return k
static func _head_base(skin_in: Color, shade: Color, w:= 1.0) -> MeshKit:
	var skin:= Color(skin_in.r, skin_in.g, skin_in.b, 0.7)
	var k:= _k()
	_seg(k, Vector3(0, -0.07, 0), Vector3(0, 0.07, 0.005), 0.054 * w, 0.048 * w, 18, skin, false)
	# Continuous jaw, cheek and brow sections with a flattened facial plane.
	var rings:= [[0.034, 0.014, 0.045, 0.035], [0.045, 0.035, 0.028, 0.061],
		[0.064, 0.058, 0.020, 0.074], [0.088, 0.076, 0.009, 0.088],
		[0.12, 0.089, 0.000, 0.100], [0.147, 0.095, -0.005, 0.101],
		[0.176, 0.096, -0.006, 0.105], [0.205, 0.091, -0.009, 0.10],
		[0.232, 0.078, -0.012, 0.086], [0.254, 0.051, -0.012, 0.06], [0.266, 0.001, -0.012, 0.001]]
	var last: Array[Vector3] = []
	for row: Array in rings:
		var ring: Array[Vector3] = []
		for i in 28:
			var a:= TAU * i / 28.0
			var front:= cos(a)
			var z:= pow(front, 0.62) if front > 0.0 else front
			ring.append(Vector3(sin(a) * row[1] * w, row[0], row[2] + row[3] * z))
		if not last.is_empty():
			for i in 28:
				var j:= (i+1)%28
				var normal:= (ring[i]+ring[j])*0.5 - Vector3(0,0.15,-0.01)
				var tint:= skin.lerp(Color(shade.r, shade.g, shade.b, 0.65), 0.62 if row[0] < 0.07 else 0.05)
				k._quad(last[i],last[j],ring[j],ring[i],normal,tint)
		last = ring
	for s in [-1.0, 1.0]:
		k.sphere(MeshKit.t(Vector3(0.096 * s, 0.142, -0.004)), 0.022 * w, 8, 6, Color(shade.r, shade.g, shade.b, 0.4), Vector3(0.45, 1.0, 0.75))
	_seg(k, Vector3(0, 0.153, 0.094), Vector3(0, 0.115, 0.110), 0.008 * w, 0.003 * w, 9, Color(shade.r, shade.g, shade.b, 0.0))
	return k
static func _eyes(k: MeshKit, iris_in: Color, lash_in: Color, brow_in: Color, brow_tilt: float, glow:= 1.0, narrow:= 1.0, lid_skin:= Color(0, 0, 0, 0)) -> void:
	var iris:= Color(iris_in.r * glow, iris_in.g * glow, iris_in.b * glow, 0.0)
	var lash:= Color(lash_in.r, lash_in.g, lash_in.b, 0.0)
	var brow:= Color(brow_in.r, brow_in.g, brow_in.b, 0.0)
	for s in [-1.0, 1.0]:
		var e:= Vector3(0.038 * s, 0.148, 0.093)
		k.sphere(MeshKit.t(e), 0.022, 16, 10, Color(0.93, 0.93, 0.96, 0.0), Vector3(1.0, 0.48 * narrow, 0.32))
		k.sphere(MeshKit.t(e + Vector3(0, -0.0015, 0.0055)), 0.0104, 16, 9, iris, Vector3(0.9, 1.0 * narrow, 0.38))
		k.sphere(MeshKit.t(e + Vector3(0, -0.0015, 0.0075)), 0.0068, 8, 5, Color(minf(1.0, iris.r * 1.5 + 0.1), minf(1.0, iris.g * 1.3 + 0.1), minf(1.0, iris.b * 1.2 + 0.1), 0.0), Vector3(0.9, narrow, 0.38))
		k.sphere(MeshKit.t(e + Vector3(0, -0.0015, 0.0092)), 0.0037, 12, 7, Color(0.04, 0.04, 0.06, 0.0), Vector3(1, narrow, 0.4))
		k.sphere(MeshKit.t(e + Vector3(-0.004 * s, 0.003, 0.0108)), 0.0026, 6, 4, Color(1, 1, 1, 0.0), Vector3(1, 1, 0.5))
		var line:= Color(0.12,0.085,0.13,0.0)
		var inner:= e + Vector3(-0.024 * s, 0.002, 0.0075)
		var peak:= e + Vector3(0.006 * s, 0.008 * narrow, 0.009)
		var outer:= e + Vector3(0.030 * s, 0.011 * narrow, 0.001)
		_seg(k, inner, peak, 0.0008, 0.0024, 6, line)
		_seg(k, peak, outer, 0.0025, 0.0003, 6, line)
		_seg(k, peak + Vector3(0, 0.0025, 0), outer + Vector3(0, 0.001, 0), 0.0017, 0.0003, 5, lash)
		_seg(k, e+Vector3(-0.012*s,-0.009*narrow,0.005),e+Vector3(0.022*s,-0.005*narrow,0.004),0.0004,0.0011,5,Color(0.34,0.20,0.19,0.0))
		if lid_skin.a > 0.0:
			var shade:= Color(lid_skin.r*0.83,lid_skin.g*0.75,lid_skin.b*0.77,0.0)
			_seg(k,inner+Vector3(0,0.007,-0.002),peak+Vector3(0,0.006,-0.003),0.0003,0.0009,5,shade)
			_seg(k,peak+Vector3(0,0.006,-0.003),outer+Vector3(0,0.005,-0.004),0.0009,0.0002,5,shade)
		_seg(k, Vector3(0.02 * s, 0.181 - brow_tilt * 0.012, 0.099), Vector3(0.066 * s, 0.184 + brow_tilt * 0.012, 0.092), 0.0042, 0.001, 7, brow, true, brow, 0.6)
static func _lock(k: MeshKit, root: Vector3, end: Vector3, width: float, bend: Vector3, col: Color, tip: Color) -> void:
	var axis:= (end-root).normalized()
	var side:= axis.cross(Vector3.FORWARD)
	if side.length_squared() < 0.01:
		side = axis.cross(Vector3.UP)
	side = side.normalized()
	var normal:= side.cross(axis).normalized()
	var last: Array[Vector3] = []
	for i in 5:
		var t:= i * 0.25
		var mid:= root.lerp(end,t) + bend * sin(t*PI)
		var size: float = width * [0.83,1.0,0.76,0.41,0.006][i]
		var ring: Array[Vector3] = []
		for j in 6:
			var a:= TAU*j/6.0
			ring.append(mid + (side * cos(a) + normal * sin(a)*0.55) * size)
		if i > 0:
			for j in 6:
				var u:= (j+1)%6
				var tone:= col.lerp(tip,t*0.87).darkened(0.1 if j > 2 else 0.0)
				k._quad(last[j],last[u],ring[u],ring[j],(ring[j]+ring[u])*0.5-mid,tone)
		last = ring

static func _hair(k: MeshKit, col: Color, tip: Color, seed_v: int, n: int, up: float, length: float, bangs: Array) -> void:
	var r:= RandomNumberGenerator.new()
	r.seed = seed_v
	col = Color(col.r, col.g, col.b, 0.6)
	tip = Color(tip.r, tip.g, tip.b, 0.6)
	k.sphere(MeshKit.t(Vector3(0, 0.205, -0.032)), 0.112, 14, 9, col, Vector3(1.0, 0.8, 1.02))
	k.sphere(MeshKit.t(Vector3(0, 0.15, -0.055)), 0.11, 14, 9, col, Vector3(1.02, 0.92, 0.95))
	for i in n:
		var layer:= i % 3
		var a:= float(i) * 2.39996 + r.randf_range(-0.25, 0.25)
		var el: float = [r.randf_range(0.05, 0.4), r.randf_range(0.45, 0.8), r.randf_range(0.9, 1.3)][layer]
		var dir:= Vector3(cos(a) * cos(el), sin(el) * up + 0.15, sin(a) * cos(el) - 0.4).normalized()
		if dir.z > 0.25:
			dir.z *= 0.35
			dir = dir.normalized()
		var base:= Vector3(0, 0.193, -0.03) + Vector3(dir.x, dir.y * 0.75, dir.z) * 0.08
		var l:= r.randf_range(0.6, 1.0) * length * 0.78 * (0.92 if layer == 0 else 1.0)
		_lock(k, base, base + dir * l, 0.031, Vector3(0.01,0.013,0.006), col, tip)
		if i % 2 == 0:
			_lock(k, base, base + dir*l*1.15 + Vector3(0.022,0.008,-0.013), 0.017, Vector3(-0.012,0.012,0.004),col,tip)
	for i in 8:
		var sd:= -1.0 if i % 2 == 0 else 1.0
		var nape:= i >= 4
		var base3:= Vector3(sd * (0.05 if nape else 0.095), 0.16 if nape else 0.17, -0.07 if nape else -0.02)
		var dir3:= Vector3(sd * (0.3 if nape else 0.24), -0.76, -0.55 if nape else -0.25).normalized()
		_seg(k, base3, base3 + dir3 * length * r.randf_range(0.45, 0.65), 0.027, 0.0, 7, col, true, tip, 0.6)
	for b: Array in bangs:
		var base2:= Vector3(b[0], 0.242, 0.074)
		var tipp:= base2 + Vector3(b[2], - minf(float(b[1]), 0.065), 0.026)
		_lock(k, base2, tipp, 0.022, Vector3(0.01,0.0,0.012), col, tip)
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
		hp.cyl(MeshKit.t(Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.7)), 0.165, 0.16, 0.2, 14, navy_dark, true, navy)
		hp.cyl(MeshKit.t(Vector3(0, -0.16, 0.0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.19, 0.168, 0.09, 18, Color("eee8dc") if borrowed else navy, false, Color("d6d0c3") if borrowed else navy)
		parts["hips"] = hp
		parts["dg_hem_b"] = _panel(0.3, 0.13, 0.03, navy, navy_dark, 1.1)
		parts["dg_hem_fl"] = _panel(0.15, 0.13, 0.03, navy, navy_dark, 1.1)
		parts["dg_hem_fr"] = _panel(0.15, 0.13, 0.03, navy, navy_dark, 1.1)
		var ch:= _k()
		ch.cyl(MeshKit.t(Vector3(0, -0.06, 0), Vector3.ZERO, Vector3(1, 1, 0.66)), 0.152, 0.2, 0.3, 14, navy, true, navy2)
		ch.sphere(MeshKit.t(Vector3(0, 0.3, 0.0)), 0.2, 14, 9, navy2, Vector3(1.0, 0.82, 0.64))
		_seg(ch, Vector3(0, 0.38, 0.0), Vector3(0, 0.6, 0.0), 0.078, 0.072, 14, navy, true, navy2)
		_traps(ch, navy2, 1.0)
		ch.box(MeshKit.t(Vector3(0, 0.2, 0.135)), Vector3(0.012, 0.42, 0.01), Color("39425e", 0.0))
		_seg(ch, Vector3(0, 0.372, 0.0), Vector3(0, 0.392, 0.0), 0.082, 0.082, 14, Color(navy_dark.r, navy_dark.g, navy_dark.b, 0.0), false)
		var fold_d:= Color(navy.r * 0.86, navy.g * 0.86, navy.b * 0.86, 0.0)
		var fold_l:= Color(minf(1.0, navy.r * 1.14), minf(1.0, navy.g * 1.14), minf(1.0, navy.b * 1.14), 0.0)
		for s in [-1.0, 1.0]:
			ch.box(MeshKit.t(Vector3(0.15 * s, 0.3, 0.07), Vector3(0, 0, 0.35 * s)), Vector3(0.014, 0.12, 0.012), fold_d)
			ch.box(MeshKit.t(Vector3(0.07 * s, 0.04, 0.122), Vector3(0, 0, 0.55 * s)), Vector3(0.012, 0.16, 0.01), fold_d)
			ch.box(MeshKit.t(Vector3(0.1 * s, 0.14, 0.128), Vector3(0, 0, -0.3 * s)), Vector3(0.012, 0.1, 0.01), fold_l)
		ch.cyl(MeshKit.t(Vector3(0, 0.52, 0.072), Vector3(PI * 0.5, 0, 0)), 0.015, 0.015, 0.008, 12, Color("9a8450", 0.0))
		ch.cyl(MeshKit.t(Vector3(0, 0.52, 0.0805), Vector3(PI * 0.5, 0, 0)), 0.008, 0.008, 0.002, 10, Color("6e5c34", 0.0))
		parts["spine"] = ch
		var hd:= _head_base(skin, shade)
		_eyes(hd, Color(0.35, 0.85, 1.0), Color("f2f4ff"), hair, -0.05, 1.25, 1.0, skin)
		hd.box(MeshKit.t(Vector3(0, 0.083, 0.098)), Vector3(0.026, 0.0042, 0.004), Color("b06a62", 0.0))
		for s in [-1.0, 1.0]:
			hd.box(MeshKit.t(Vector3(0.0145 * s, 0.0845, 0.0975), Vector3(0, 0, 0.45 * s)), Vector3(0.006, 0.0036, 0.004), Color("b06a62", 0.0))
		parts["lid"] = _lid(skin)
		parts["mouth"] = _mouth_mesh()
		for i in 3:
			var hk:= _k()
			_seg(hk, Vector3.ZERO, Vector3(0, -0.12, 0), 0.036, 0.0, 6, Color(hair.r, hair.g, hair.b, 0.6), true, Color(hair_tip.r, hair_tip.g, hair_tip.b, 0.6), 0.7)
			parts["dg_hair_%d" % (i + 1)] = hk
		if borrowed:
			var stitch:= Color("502433",0.0)
			for j in 12:
				var x:= (j-6)*0.013
				var xx:= x+0.013
				var a:= Vector3(x,0.195 + x*x*0.8,0.096 - 3.7*x*x)
				var b:= Vector3(xx,0.195 + xx*xx*0.8,0.096 - 3.7*xx*xx)
				_seg(hd,a,b,0.0015,0.0015,5,stitch)
				_seg(hd,a+Vector3(-0.0016,-0.005,0.0006),a+Vector3(0.0016,0.0055,0.0006),0.001,0.001,5,stitch)
			for sign_x in [-1.0,1.0]:
				_seg(hd,Vector3(0.02*sign_x,0.129,0.099),Vector3(0.059*sign_x,0.126,0.089),0.002,0.0004,5,Color("9a615f",0.0))
			_hair(hd,hair,hair_tip,84,39,0.68,0.157,[[-0.08,0.065,-0.019],[-0.065,0.049,-0.014],[0.058,0.041,0.02],[0.078,0.064,0.025]])
		else:
			_hair(hd, hair, hair_tip, 5, 33, 0.9, 0.17, [[-0.075, 0.06, -0.01], [-0.052, 0.065, 0.006], [-0.02, 0.07, 0.012], [0.004, 0.072, -0.004], [0.026, 0.068, -0.014], [0.056, 0.062, -0.006], [0.078, 0.055, 0.012]])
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
				parts[j] = _panel(0.29 if j == "dg_hem_b" else 0.156,0.12,0.018,Color("eee8dc"),Color("d6d0c3"))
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
	var robe:= Color("e3e0d6"); var robe2:= Color("b8b2a4"); var sash:= Color("3a1c24"); var pants:= Color("29232e"); var ink:= Color("1d0d12")
	var ink0:= Color(ink.r, ink.g, ink.b, 0.0)
	var parts:= _baked_parts("sukuna")
	if parts.is_empty():
		var hp:= _k()
		hp.cyl(MeshKit.t(Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.175, 0.17, 0.2, 14, pants, true, pants)
		hp.cyl(MeshKit.t(Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.178, 0.178, 0.1, 14, sash, true, sash)
		hp.sphere(MeshKit.t(Vector3(0.09, 0.06, 0.12)), 0.04, 8, 6, sash, Vector3(1.2, 0.8, 0.6))
		parts["hips"] = hp
		var t1:= _k()
		_seg(t1, Vector3.ZERO, Vector3(0, -0.22, 0), 0.026, 0.016, 6, sash, true, sash.darkened(0.25), 0.4)
		parts["dg_sash_1"] = t1
		var t2:= _k()
		_seg(t2, Vector3.ZERO, Vector3(0, -0.17, 0), 0.024, 0.015, 6, sash, true, sash.darkened(0.25), 0.4)
		parts["dg_sash_2"] = t2
		var ch:= _k()
		ch.cyl(MeshKit.t(Vector3(0, -0.06, 0), Vector3.ZERO, Vector3(1, 1, 0.68)), 0.175, 0.205, 0.3, 14, robe, true, robe)
		ch.sphere(MeshKit.t(Vector3(0, 0.3, 0.0)), 0.21, 14, 9, robe, Vector3(1.06, 0.8, 0.66))
		ch.sphere(MeshKit.t(Vector3(0, 0.33, 0.105)), 0.06, 10, 7, skin, Vector3(0.75, 1.25, 0.5))
		for s in [-1.0, 1.0]:
			_seg(ch, Vector3(0.06 * s, 0.45, 0.1), Vector3(-0.03 * s, 0.13, 0.135), 0.017, 0.017, 6, Color(robe2.r, robe2.g, robe2.b, 0.25), true, Color(robe2.r, robe2.g, robe2.b, 0.25), 0.5)
		_seg(ch, Vector3(0, 0.38, -0.01), Vector3(0, 0.5, 0.0), 0.058, 0.052, 12, skin, false)
		_traps(ch, robe, 1.02)
		_seg(ch, Vector3(0, 0.43, -0.02), Vector3(0, 0.545, -0.015), 0.084, 0.066, 14, robe2, false)
		parts["spine"] = ch
		var hd:= _head_base(skin, shade)
		_eyes(hd, Color("c91832"), ink, hair, 0.52, 1.0, 0.8, skin)
		hd.box(MeshKit.t(Vector3(0.003, 0.082, 0.098), Vector3(0, 0, 0.14)), Vector3(0.036, 0.004, 0.004), Color("7a2a30", 0.0))
		parts["lid"] = _lid(skin)
		parts["mouth"] = _mouth_mesh()
		for i in 2:
			var hk2:= _k()
			_seg(hk2, Vector3.ZERO, Vector3(0, -0.12, 0), 0.034, 0.0, 6, Color(hair.r, hair.g, hair.b, 0.6), true, Color(hair_tip.r, hair_tip.g, hair_tip.b, 0.6), 0.7)
			parts["dg_hair_%d" % (i + 1)] = hk2
		for s in [-1.0, 1.0]:
			hd.box(MeshKit.t(Vector3(0.04 * s, 0.128, 0.099), Vector3(0, 0, 0.12 * s)), Vector3(0.042, 0.004, 0.004), ink0)
			hd.box(MeshKit.t(Vector3(0.04 * s, 0.121, 0.099), Vector3(0, 0, 0.12 * s)), Vector3(0.036, 0.004, 0.004), ink0)
			hd.box(MeshKit.t(Vector3(0.073 * s, 0.1, 0.086), Vector3(0, 0.55 * s, 0.6 * s)), Vector3(0.035, 0.004, 0.004), ink0)
			hd.box(MeshKit.t(Vector3(0.018 * s, 0.212, 0.093), Vector3(0, 0, 0.5 * s)), Vector3(0.026, 0.004, 0.004), ink0)
		hd.box(MeshKit.t(Vector3(0, 0.152, 0.104)), Vector3(0.004, 0.022, 0.004), ink0)
		for side in [-1.0,1.0]:
			var under:= Vector3(0.042*side,0.123,0.094)
			hd.sphere(MeshKit.t(under,Vector3(0,0,side*0.22)),0.014,12,7,ink0,Vector3(1.35,0.45,0.22))
			hd.sphere(MeshKit.t(under+Vector3(0,0,0.003)),0.0045,10,6,Color("ed1e3e",0.0))
			_seg(hd,Vector3(0.065*side,0.129,0.086),Vector3(0.044*side,0.085,0.093),0.0045,0.0014,6,ink0)
			var collar:= Color("514357",0.22)
			var left:= Vector3(0.071*side,0.452,0.074)
			var lower:= Vector3(0.045*side,0.36,0.138)
			var cross:= Vector3(0,0.249,0.15)
			_seg(ch,left,lower,0.014,0.012,10,collar)
			_seg(ch,lower,cross,0.012,0.011,10,collar)
			if side > 0.0:
				_seg(ch,cross,Vector3(-0.094,0.046,0.127),0.011,0.009,10,collar)
			for i in 3:
				_seg(ch,Vector3(0.16*side,0.26-i*0.047,0.085),Vector3(0.034*side,0.198-i*0.048,0.134),0.007,0.0015,5,Color("bcb4aa",0.05))
		_hair(hd, hair, hair_tip, 11, 36, 1.15, 0.2, [[-0.062, 0.05, -0.01], [0.016, 0.05, -0.008], [0.06, 0.045, 0.01]])
		parts["head"] = hd
		_arms(parts, robe, skin, skin, Color("2a1418"), 1.04)
		var pants_d:= pants.darkened(0.22)
		for side: String in ["l", "r"]:
			var ua: MeshKit = parts["sh_" + side]
			ua.sphere(MeshKit.t(Vector3(0,-0.024,0)),0.087,16,10,robe,Vector3(1.02,0.92,1.04))
			_seg(ua, Vector3(0, -0.02, 0), Vector3(0, -0.3, 0.0), 0.088, 0.108, 14, robe, false)
			var fa: MeshKit = parts["el_" + side]
			_seg(fa, Vector3(0, 0.03, -0.01), Vector3(0, -0.165, -0.03), 0.108, 0.128, 14, robe, false, robe2)
			_seg(fa, Vector3(0, -0.158, -0.03), Vector3(0, -0.168, -0.03), 0.128, 0.129, 14, Color(0.36, 0.33, 0.3, 0.0), false)
			for b in 2:
				_seg(fa, Vector3(0, -0.205 - b * 0.018, 0), Vector3(0, -0.214 - b * 0.018, 0), 0.0385, 0.037, 10, ink0, false)
			parts["dg_sleeve_" + side] = _panel(0.22, 0.29, 0.034, robe, robe2, 1.1)
			parts["dg_hakama_" + side] = _panel(0.17, 0.36, 0.04, pants, pants_d, 1.25)
		_legs(parts, pants, pants, Color("19181c"), 1.02, 1.6)
		for side2: String in ["l", "r"]:
			var th: MeshKit = parts["hip_" + side2]
			for fz in [-1.0, 1.0]:
				th.box(MeshKit.t(Vector3(0.04 * fz, -0.24, 0.128), Vector3(0, 0, 0.04 * fz)), Vector3(0.024, 0.38, 0.02), Color(pants_d.r, pants_d.g, pants_d.b, 0.0))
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
	var pale:= Color("d9d2c3"); var pale2:= Color("bdb4a3"); var dark:= Color("34333d"); var steel:= Color("e9edf5"); var steel2:= Color("aab3c4")
	var parts:= _baked_parts("mahoraga")
	if parts.is_empty():
		var hp:= _k()
		hp.cyl(MeshKit.t(Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.19, 0.2, 0.2, 14, pale2, true, pale)
		hp.cyl(MeshKit.t(Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 1, 0.74)), 0.205, 0.2, 0.08, 14, dark, true, dark)
		parts["hips"] = hp
		parts["dg_cloth_f"] = _panel(0.21, 0.38, 0.026, dark, dark.darkened(0.3), 1.12)
		parts["dg_cloth_b"] = _panel(0.23, 0.34, 0.026, dark, dark.darkened(0.3), 1.12)
		var ch:= _k()
		ch.cyl(MeshKit.t(Vector3(0, -0.06, 0), Vector3.ZERO, Vector3(1, 1, 0.7)), 0.18, 0.25, 0.3, 14, pale, true, pale)
		ch.sphere(MeshKit.t(Vector3(0, 0.32, 0.0)), 0.25, 14, 9, pale, Vector3(1.35, 0.82, 0.75))
		for s in [-1.0, 1.0]:
			ch.sphere(MeshKit.t(Vector3(0.09 * s, 0.32, 0.12)), 0.095, 10, 7, pale, Vector3(1.25, 0.7, 0.5))
			ch.box(MeshKit.t(Vector3(0.19 * s, 0.17, -0.05), Vector3(0, 0.3 * s, 0.22 * s)), Vector3(0.09, 0.26, 0.15), pale2)
			for row in 3:
				ch.sphere(MeshKit.t(Vector3(0.044*s, 0.167-row*0.065,0.124-row*0.004),Vector3(0,0,0.12*s)),0.048,14,9,pale,Vector3(0.94,0.84,0.68))
			for rib in 3:
				ch.box(MeshKit.t(Vector3(0.15 * s, 0.25 - rib * 0.05, 0.1), Vector3(0, -0.5 * s, 0.35 * s)), Vector3(0.08, 0.018, 0.03), pale2)
			ch.sphere(MeshKit.t(Vector3(0.25 * s, 0.4, 0.0)), 0.11, 10, 7, pale, Vector3(1.0, 0.85, 0.9))
		_seg(ch, Vector3(0, 0.4, 0), Vector3(0, 0.604, 0.0), 0.114, 0.081, 18, pale, false)
		for sg in [-1.0,1.0]:
			_seg(ch, Vector3(0.044*sg,0.55,0),Vector3(0.27*sg,0.426,0),0.067,0.092,14,pale)
			ch.sphere(MeshKit.t(Vector3(0.107*sg,0.346,0.152),Vector3(0,0,0.074*sg)),0.103,18,12,Color("e2dbcf"),Vector3(1.09,0.79,0.52))
		parts["spine"] = ch
		var hd:= _head_base(pale, pale2, 1.05)
		hd.sphere(MeshKit.t(Vector3(0,0.163,0.027)),0.105,24,16,pale,Vector3(1.045,0.93,0.84))
		for s in [-1.0,1.0]:
			_lock(hd,Vector3(0.004*s,0.146,0.106),Vector3(0.134*s,0.173,0.008),0.019,Vector3(0.014*s,-0.016,0.018),Color("a49a8a"),pale2)
			_lock(hd,Vector3(0.002*s,0.161,0.11),Vector3(0.154*s,0.202,0.006),0.032,Vector3(0.018*s,-0.011,0.015),Color("e7e1d3"),pale)
			_lock(hd,Vector3(0.016*s,0.126,0.098),Vector3(0.139*s,0.135,0.009),0.014,Vector3(0.012*s,-0.012,0.019),pale,Color("f3ecde"))
			_lock(hd,Vector3(0.083*s,0.144,0.015),Vector3(0.30*s,0.07,-0.095),0.032,Vector3(0,0.005,0),pale2,Color("f6efdf"))
			_seg(hd,Vector3(0.051*s,0.098,0.096),Vector3(0.068*s,0.113,0.08),0.0032,0.0006,6,Color("4b3430",0.0))
		hd.box(MeshKit.t(Vector3(0, 0.083, 0.099)), Vector3(0.07, 0.011, 0.006), Color(0.2, 0.13, 0.13, 0.0))
		hd.box(MeshKit.t(Vector3(0, 0.0875, 0.1015)), Vector3(0.064, 0.0035, 0.004), Color(0.86, 0.84, 0.78, 0.0))
		for s in [-1.0, 1.0]:
			hd.box(MeshKit.t(Vector3(0.062 * s, 0.07, 0.06), Vector3(0, 0.5 * s, 0.25 * s)), Vector3(0.03, 0.05, 0.05), pale2)
		for s in [-1.0, 1.0]:
			for wi in 3:
				var root:= Vector3(0.088 * s, 0.19 + wi * 0.045, -0.02 - wi * 0.02)
				var tipw:= root + Vector3((0.27 - wi * 0.04) * s, 0.05 + wi * 0.09, -0.13 - wi * 0.07)
				_lock(hd,root,tipw,0.043,Vector3(0,0.032,0.012),pale2,Color("fff9eb"))
				for feather in 5:
					var f:= 0.1 + feather*0.15
					var a:= root.lerp(tipw,f)
					var b:= a+Vector3((0.095-feather*0.008)*s,0.088+0.032*wi-0.008*feather,-0.06)
					_lock(hd,a,b,0.025,Vector3(0,0.018,0),Color("c4bcae"),Color("fffdf5"))
			for i in 6:
				var x: float = (0.005+i*0.009)*s
				var y:= 0.082 + 6.2*x*x
				var z:= 0.103 - 3.1*x*x
				hd.box(MeshKit.t(Vector3(x,y,z),Vector3(0,0.15*s,x*7)),Vector3(0.0105,0.018,0.005),Color("281b23",0.0))
				hd.box(MeshKit.t(Vector3(x,y+0.002,z+0.003),Vector3(0,0.15*s,x*7)),Vector3(0.0078,0.011,0.004),Color("fff6dc",0.0))
			for i in 7:
				var ang:= 0.2 + i*0.205
				var bead:= Vector3(s*0.273*cos(ang),0.466-0.20*sin(ang),0.076+0.131*sin(ang))
				ch.sphere(MeshKit.t(bead),0.031,10,7,Color("33293b"))
				ch.sphere(MeshKit.t(bead+Vector3(0,0.012,0.025)),0.005,6,4,Color("d6ae65",0.0))
		parts["head"] = hd
		_arms(parts, pale, pale, pale2, pale2, 1.38)
		for side2: String in ["l", "r"]:
			var fa2: MeshKit = parts["el_" + side2]
			_seg(fa2, Vector3(0, -0.02, 0.005), Vector3(0, -0.2, 0.0), 0.085, 0.06, 12, pale, false)
		var fr: MeshKit = parts["el_r"]
		_seg(fr, Vector3(0, -0.14, 0), Vector3(0, -0.24, 0), 0.07, 0.066, 10, dark)
		_seg(fr, Vector3(-0.06, -0.06, 0), Vector3(-0.075, -1.15, 0.0), 0.05, 0.01, 4, steel, true, steel2, 0.22)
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
		var gold:= Color("d1aa4e"); var gold2:= Color("8d6b25")
		wk.sphere(MeshKit.t(Vector3.ZERO), 0.07, 10, 7, gold)
		for i in 48:
			var a0:= TAU * i / 48.0
			var a1:= TAU * (i + 1) / 48.0
			_seg(wk, Vector3(cos(a0),0,sin(a0))*0.342,Vector3(cos(a1),0,sin(a1))*0.342,0.008,0.008,6,Color("f9dd8d"),false)
			_seg(wk, Vector3(cos(a0), 0, sin(a0)) * 0.4, Vector3(cos(a1), 0, sin(a1)) * 0.4, 0.022, 0.022, 6, gold, true, gold2)
		for i in 8:
			var a:= TAU * i / 8.0
			var d:= Vector3(cos(a), 0, sin(a))
			_seg(wk, d * 0.06, d * 0.4, 0.016, 0.012, 6, gold)
			_seg(wk, d * 0.4, d * 0.5, 0.018, 0.018, 6, gold2)
			for side in [-1.0,1.0]:
				var arc:= d.rotated(Vector3.UP,0.13*side)
				_seg(wk, d*0.295,arc*0.34,0.013,0.005,6,Color("f9d786"),false)
				_seg(wk, d*0.41,arc*0.34,0.011,0.005,6,Color("cb8f42"),false)
			wk.sphere(MeshKit.t(d * 0.52), 0.048, 14, 9, Color("ffdd85"))
			wk.sphere(MeshKit.t(d * 0.4), 0.033, 10, 7, gold2)
			_seg(wk,d*0.16,d*0.27,0.036,0.012,8,Color("fff1b2"),true,gold2)
			_seg(wk,d*0.44,d*0.48,0.032,0.023,8,gold)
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
	ch.cyl(MeshKit.t(Vector3(0, -0.06, 0), Vector3.ZERO, Vector3(1, 1, 0.66)), 0.152 * w, 0.2 * w, 0.3, 14, col, true, col2)
	ch.sphere(MeshKit.t(Vector3(0, 0.3, 0.0)), 0.2 * w, 14, 9, col2, Vector3(1.0, 0.82, 0.64))
	_traps(ch, col2, w)
	match collar:
		"high":
			_seg(ch, Vector3(0, 0.38, 0.0), Vector3(0, 0.6, 0.0), 0.078, 0.072, 14, col, true, col2)
			_seg(ch, Vector3(0, 0.372, 0.0), Vector3(0, 0.392, 0.0), 0.082, 0.082, 14, Color(col.r * 0.7, col.g * 0.7, col.b * 0.7, 0.0), false)
		_:
			_seg(ch, Vector3(0, 0.38, -0.01), Vector3(0, 0.52, 0.0), 0.058, 0.052, 12, skin, false)
			ch.sphere(MeshKit.t(Vector3(0, 0.36, 0.1)), 0.05, 10, 7, skin, Vector3(0.7, 1.1, 0.5))
	ch.box(MeshKit.t(Vector3(0, 0.2, 0.135 * w)), Vector3(0.012, 0.42, 0.01), Color(col2.r * 1.1, col2.g * 1.1, col2.b * 1.1, 0.0))
	return ch
static func _face(parts: Dictionary, skin: Color, shade: Color, iris: Color, lash: Color, brow: Color, tilt: float, narrow:= 1.0, mouth:= Color("b06a62")) -> MeshKit:
	var hd:= _head_base(skin, shade)
	_eyes(hd, iris, lash, brow, tilt, 1.0, narrow, skin)
	hd.box(MeshKit.t(Vector3(0, 0.083, 0.098)), Vector3(0.026, 0.0042, 0.004), Color(mouth.r, mouth.g, mouth.b, 0.0))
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
static func _katana(fa: MeshKit, blade: Color, tsuba: Color, grip: Color, length:= 0.95) -> void:
	var h:= Vector3(0, -0.31, 0.03)
	var d:= Vector3(0, -0.28, 1.0).normalized()
	_seg(fa, h - d * 0.2, h + d * 0.05, 0.016, 0.016, 6, grip, true, grip.darkened(0.3))
	fa.cyl(Transform3D(Basis.looking_at(d, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), h + d * 0.06), 0.036, 0.036, 0.012, 10, tsuba)
	_seg(fa, h + d * 0.07, h + d * length, 0.014, 0.004, 4, blade, true, blade.lightened(0.3), 0.3)
static func build_yuji(per_vertex: bool) -> Rig:
	var hair:= Color("e7a1a9"); var hair_tip:= Color("f2c4c8"); var root:= Color("5b3238"); var skin:= Color("eec5a8"); var shade:= Color("d9a88c")
	var navy:= Color("1f2536"); var navy2:= Color("2a3247"); var red:= Color("b3262d"); var pants:= Color("1b1f2b")
	var parts:= _baked_parts("yuji")
	if parts.is_empty():
		var hp:= _k()
		hp.cyl(MeshKit.t(Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.7)), 0.165, 0.16, 0.2, 14, pants, true, navy)
		hp.cyl(MeshKit.t(Vector3(0, -0.15, 0.0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.185, 0.168, 0.07, 14, navy, false, navy)
		parts["hips"] = hp
		parts["dg_hem_b"] = _panel(0.3, 0.1, 0.03, navy, navy.darkened(0.3), 1.08)
		var ch:= _jacket(navy, navy2, skin, "high")
		ch.sphere(MeshKit.t(Vector3(0, 0.47, -0.06)), 0.1, 10, 7, red, Vector3(1.35, 0.6, 0.9))
		for s in [-1.0, 1.0]:
			_seg(ch, Vector3(0.05 * s, 0.5, 0.07), Vector3(0.04 * s, 0.32, 0.12), 0.007, 0.006, 6, Color("e8e2da", 0.0))
		ch.cyl(MeshKit.t(Vector3(0, 0.52, 0.072), Vector3(PI * 0.5, 0, 0)), 0.014, 0.014, 0.008, 12, Color("9a8450", 0.0))
		parts["spine"] = ch
		parts["dg_hood"] = _panel(0.2, 0.17, 0.04, red, red.darkened(0.3), 1.2)
		var hd:= _face(parts, skin, shade, Color("8a5a3c"), Color("2a1a18"), root, 0.18, 1.0)
		for s in [-1.0, 1.0]:
			hd.box(MeshKit.t(Vector3(0.05 * s, 0.118, 0.096), Vector3(0, 0, -0.3 * s)), Vector3(0.016, 0.003, 0.003), Color("a87068", 0.0))
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.08)
		parts["dg_hair_2"] = _hair_tuft(hair, hair_tip, 0.08)
		hd.sphere(MeshKit.t(Vector3(0, 0.15, -0.05)), 0.106, 14, 9, Color(root.r, root.g, root.b, 0.6), Vector3(1.03, 0.9, 0.96))
		_hair(hd, hair, hair_tip, 21, 30, 1.0, 0.12, [[-0.06, 0.05, -0.012], [-0.03, 0.06, 0.006], [0.0, 0.065, -0.004], [0.03, 0.06, 0.01], [0.06, 0.05, -0.006]])
		parts["head"] = hd
		_arms(parts, navy, navy, skin, Color("e8c8b8"), 1.02, navy2)
		_legs(parts, pants, pants, red, 1.02, 1.05, Color("f1efe9"))
		parts = _bake_parts("yuji", parts)
	return _finish_rig("yuji", parts, 1.0, SPEC_YUJI, "relaxed", 404, per_vertex)
static func build_yuta(per_vertex: bool) -> Rig:
	var hair:= Color("17191f"); var hair_tip:= Color("2a2e3b"); var skin:= Color("ecc9b2"); var shade:= Color("d6ab94")
	var white:= Color("e8eaf0"); var white2:= Color("cdd1db"); var pants:= Color("1c2030"); var steel:= Color("e6ebf2")
	var parts:= _baked_parts("yuta")
	if parts.is_empty():
		var hp:= _k()
		hp.cyl(MeshKit.t(Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.7)), 0.165, 0.16, 0.2, 14, pants, true, white)
		hp.cyl(MeshKit.t(Vector3(0, -0.16, 0.0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.19, 0.168, 0.09, 14, white, false, white)
		parts["hips"] = hp
		parts["dg_hem_b"] = _panel(0.3, 0.16, 0.03, white, white2, 1.12)
		parts["dg_hem_fl"] = _panel(0.15, 0.16, 0.03, white, white2, 1.12)
		parts["dg_hem_fr"] = _panel(0.15, 0.16, 0.03, white, white2, 1.12)
		var ch:= _jacket(white, white2, skin, "high")
		ch.box(MeshKit.t(Vector3(0.05, 0.18, -0.17), Vector3(0, 0, 0.5)), Vector3(0.07, 0.75, 0.06), Color("2a2a33"))
		ch.box(MeshKit.t(Vector3(0.0, 0.3, 0.12), Vector3(0, 0, 0.5)), Vector3(0.025, 0.42, 0.01), Color("3b3a45"))
		ch.cyl(MeshKit.t(Vector3(0, 0.52, 0.072), Vector3(PI * 0.5, 0, 0)), 0.014, 0.014, 0.008, 12, Color("9aa0ae", 0.0))
		parts["spine"] = ch
		var hd:= _face(parts, skin, shade, Color("3a3d4a"), Color("15161c"), hair, 0.0, 0.92)
		for s in [-1.0, 1.0]:
			hd.box(MeshKit.t(Vector3(0.038 * s, 0.128, 0.098)), Vector3(0.03, 0.004, 0.003), Color("9c7c78", 0.0))
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.1)
		parts["dg_hair_2"] = _hair_tuft(hair, hair_tip, 0.1)
		_hair(hd, hair, hair_tip, 33, 36, 0.4, 0.16, [[-0.07, 0.07, 0.01], [-0.045, 0.075, -0.01], [-0.015, 0.08, 0.012], [0.015, 0.08, -0.01], [0.045, 0.075, 0.01], [0.07, 0.07, -0.012]])
		parts["head"] = hd
		_arms(parts, white, white, skin, Color("e8c8b8"), 1.0, white2)
		_katana(parts["el_r"], steel, Color("7a6a3a"), Color("1c1c26"))
		_legs(parts, pants, pants, Color("16161c"), 1.0, 1.05, Color("050506"))
		parts = _bake_parts("yuta", parts)
	return _finish_rig("yuta", parts, 1.0, SPEC_YUTA, "relaxed", 505, per_vertex, true)
static func build_kashimo(per_vertex: bool) -> Rig:
	var hair:= Color("9fd3e3"); var hair_tip:= Color("d8f1f7"); var skin:= Color("ecc7ad"); var shade:= Color("d6aa92")
	var robe:= Color("d9dee6"); var robe2:= Color("b4bbc8"); var sash:= Color("2b3140"); var pants:= Color("2a3040")
	var parts:= _baked_parts("kashimo")
	if parts.is_empty():
		var hp:= _k()
		hp.cyl(MeshKit.t(Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.172, 0.168, 0.2, 14, pants, true, pants)
		hp.cyl(MeshKit.t(Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.176, 0.176, 0.09, 14, sash, true, sash)
		parts["hips"] = hp
		parts["dg_sash_1"] = _panel(0.05, 0.22, 0.012, sash, sash.darkened(0.3), 1.0)
		parts["dg_sash_2"] = _panel(0.045, 0.17, 0.012, sash, sash.darkened(0.3), 1.0)
		var ch:= _jacket(robe, robe, skin, "open")
		for s in [-1.0, 1.0]:
			_seg(ch, Vector3(0.06 * s, 0.45, 0.1), Vector3(-0.03 * s, 0.13, 0.135), 0.017, 0.017, 6, Color(robe2.r, robe2.g, robe2.b, 0.25), true, Color(robe2.r, robe2.g, robe2.b, 0.25), 0.5)
		parts["spine"] = ch
		var hd:= _face(parts, skin, shade, Color("7fb6cf"), Color("1c2228"), Color("6f9fb0"), 0.35, 0.9)
		hd.box(MeshKit.t(Vector3(0.008, 0.083, 0.099), Vector3(0, 0, -0.18)), Vector3(0.03, 0.004, 0.004), Color("8a4a48", 0.0))
		_hair(hd, hair, hair_tip, 41, 16, 1.4, 0.07, [[-0.05, 0.035, -0.02], [0.05, 0.035, 0.02]])
		hd.sphere(MeshKit.t(Vector3(0, 0.3, -0.03)), 0.06, 10, 7, Color(hair.r, hair.g, hair.b, 0.6), Vector3(1.0, 1.1, 1.0))
		var r:= RandomNumberGenerator.new()
		r.seed = 43
		for i in 9:
			var a:= TAU * i / 9.0
			var dd:= Vector3(cos(a) * 0.55, 1.0, sin(a) * 0.55).normalized()
			_seg(hd, Vector3(0, 0.32, -0.03), Vector3(0, 0.32, -0.03) + dd * r.randf_range(0.12, 0.2), 0.03, 0.0, 6, Color(hair.r, hair.g, hair.b, 0.6), true, Color(hair_tip.r, hair_tip.g, hair_tip.b, 0.6), 0.7)
		hd.cyl(MeshKit.t(Vector3(0, 0.275, -0.03)), 0.04, 0.04, 0.025, 10, Color("2b3140", 0.0))
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.12, 0.03)
		parts["head"] = hd
		_arms(parts, robe, skin, skin, Color("e8c8b8"), 1.0)
		var fa: MeshKit = parts["el_r"]
		var h:= Vector3(0, -0.31, 0.03)
		var d:= Vector3(0, 0.15, 1.0).normalized()
		_seg(fa, h - d * 0.75, h + d * 0.85, 0.018, 0.018, 8, Color("2a2e38"), true, Color("2a2e38"))
		for k in [-0.7, -0.35, 0.35, 0.8]:
			_seg(fa, h + d * (k - 0.02), h + d * (k + 0.02), 0.022, 0.022, 8, Color("c8a24a"), false)
		_legs(parts, pants, pants, Color("19181c"), 1.0, 1.5)
		for side: String in ["l", "r"]:
			parts["dg_hakama_" + side] = _panel(0.16, 0.34, 0.04, pants, pants.darkened(0.22), 1.22)
		parts = _bake_parts("kashimo", parts)
	return _finish_rig("kashimo", parts, 1.02, SPEC_KASHIMO, "relaxed", 606, per_vertex, true)
static func build_higuruma(per_vertex: bool) -> Rig:
	var hair:= Color("15161a"); var hair_tip:= Color("2a2c33"); var skin:= Color("e6c0a6"); var shade:= Color("cf9f86")
	var suit:= Color("2a2d36"); var suit2:= Color("353946"); var shirt:= Color("ecebe8"); var tie:= Color("6b1d24")
	var wood:= Color("6b4526"); var wood2:= Color("4a2f18")
	var parts:= _baked_parts("higuruma")
	if parts.is_empty():
		var hp:= _k()
		hp.cyl(MeshKit.t(Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.7)), 0.165, 0.16, 0.2, 14, suit, true, suit)
		hp.cyl(MeshKit.t(Vector3(0, -0.12, 0.0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.186, 0.168, 0.07, 14, suit, false, suit)
		parts["hips"] = hp
		parts["dg_hem_b"] = _panel(0.3, 0.1, 0.03, suit, suit.darkened(0.3), 1.06)
		var ch:= _jacket(suit, suit2, skin, "shirt")
		ch.sphere(MeshKit.t(Vector3(0, 0.34, 0.1)), 0.06, 10, 7, shirt, Vector3(0.85, 1.4, 0.55))
		for s in [-1.0, 1.0]:
			_seg(ch, Vector3(0.07 * s, 0.46, 0.09), Vector3(0.02 * s, 0.17, 0.14), 0.022, 0.018, 6, Color(suit2.r, suit2.g, suit2.b, 0.25), true, Color(suit2.r, suit2.g, suit2.b, 0.25), 0.45)
			ch.box(MeshKit.t(Vector3(0.025 * s, 0.47, 0.105), Vector3(0, 0, 0.5 * s)), Vector3(0.03, 0.045, 0.01), shirt)
		ch.box(MeshKit.t(Vector3(0, 0.455, 0.118)), Vector3(0.025, 0.025, 0.014), tie)
		ch.cyl(MeshKit.t(Vector3(0.1, 0.38, 0.115), Vector3(PI * 0.5, 0, 0)), 0.012, 0.012, 0.006, 10, Color("d4b04a", 0.0))
		parts["spine"] = ch
		var tk:= _k()
		_seg(tk, Vector3(0, 0.0, 0), Vector3(0, -0.24, 0.01), 0.018, 0.026, 4, tie, true, tie.darkened(0.2), 0.3)
		parts["dg_tie"] = tk
		var hd:= _face(parts, skin, shade, Color("3b3836"), Color("141414"), hair, 0.1, 0.85)
		for sx in [-1.0, 1.0]:
			hd.box(MeshKit.t(Vector3(0.04 * sx, 0.064, 0.082), Vector3(0, 0.45 * sx, -0.5 * sx)), Vector3(0.05, 0.016, 0.006), Color(skin.r * 0.82, skin.g * 0.8, skin.b * 0.8, 0.0))
		hd.box(MeshKit.t(Vector3(0, 0.055, 0.094)), Vector3(0.03, 0.014, 0.006), Color(skin.r * 0.82, skin.g * 0.8, skin.b * 0.8, 0.0))
		for s in [-1.0, 1.0]:
			hd.box(MeshKit.t(Vector3(0.038 * s, 0.13, 0.098)), Vector3(0.028, 0.004, 0.003), Color("9a7a70", 0.0))
		_hair(hd, hair, hair_tip, 51, 22, 0.25, 0.11, [])
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.1, 0.012)
		parts["head"] = hd
		_arms(parts, suit, suit, skin, Color("e2bfaa"), 1.0, shirt)
		var fa: MeshKit = parts["el_r"]
		var h:= Vector3(0, -0.31, 0.03)
		var d:= Vector3(0, -0.2, 1.0).normalized()
		_seg(fa, h - d * 0.1, h + d * 0.38, 0.016, 0.014, 8, wood, true, wood2)
		var hb:= Basis.looking_at(d, Vector3.UP) * Basis(Vector3.FORWARD, PI * 0.5)
		fa.cyl(Transform3D(hb, h + d * 0.42 - (hb * Vector3.UP) * 0.12), 0.06, 0.06, 0.24, 12, wood, true, wood2)
		_legs(parts, suit, suit, Color("121214"), 1.0, 1.05, Color("050506"))
		parts = _bake_parts("higuruma", parts)
	return _finish_rig("higuruma", parts, 1.0, SPEC_HIGURUMA, "relaxed", 707, per_vertex, true)
static func build_maki(per_vertex: bool) -> Rig:
	var hair:= Color("2c4a3b"); var hair_tip:= Color("456b56"); var skin:= Color("ecc6ae"); var shade:= Color("d4a790"); var scar:= Color("b87a70")
	var cloth:= Color("1d2230"); var cloth2:= Color("272e40"); var pants:= Color("1a1e2a"); var steel:= Color("eaeef5")
	var parts:= _baked_parts("maki")
	if parts.is_empty():
		var hp:= _k()
		hp.cyl(MeshKit.t(Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.7)), 0.158, 0.152, 0.2, 14, pants, true, cloth)
		parts["hips"] = hp
		var ch:= _jacket(cloth, cloth2, skin, "high", 0.92)
		ch.cyl(MeshKit.t(Vector3(0, 0.0, 0)), 0.15, 0.15, 0.03, 12, Color("101318"))
		parts["spine"] = ch
		var hd:= _face(parts, skin, shade, Color("4f6a52"), Color("101410"), hair, 0.32, 0.88)
		for i in 4:
			hd.box(MeshKit.t(Vector3(-0.05 - i * 0.008, 0.11 + i * 0.03, 0.094 - i * 0.004), Vector3(0, -0.2, 0.3 + i * 0.15)), Vector3(0.03, 0.012, 0.004), Color(scar.r, scar.g, scar.b, 0.0))
		_hair(hd, hair, hair_tip, 61, 26, 0.35, 0.1, [[-0.06, 0.06, -0.01], [-0.02, 0.065, 0.01], [0.02, 0.065, -0.01], [0.06, 0.06, 0.012]])
		hd.sphere(MeshKit.t(Vector3(0, 0.2, -0.12)), 0.035, 8, 6, Color("101318", 0.0))
		var tl:= _k()
		_seg(tl, Vector3.ZERO, Vector3(0, -0.3, -0.02), 0.045, 0.01, 8, Color(hair.r, hair.g, hair.b, 0.6), true, Color(hair_tip.r, hair_tip.g, hair_tip.b, 0.6), 0.7)
		parts["dg_tail"] = tl
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.12, 0.022)
		parts["dg_hair_2"] = _hair_tuft(hair, hair_tip, 0.12, 0.022)
		parts["head"] = hd
		_arms(parts, cloth, cloth, skin, Color("e2bfaa"), 0.95, cloth2)
		_katana(parts["el_r"], steel, Color("2b2b2b"), Color("4a2e2e"), 0.92)
		_legs(parts, pants, pants, Color("16161c"), 0.96, 1.25, Color("050506"))
		parts = _bake_parts("maki", parts)
	return _finish_rig("maki", parts, 0.97, SPEC_MAKI, "relaxed", 808, per_vertex, true)
static func build_todo(per_vertex: bool) -> Rig:
	var hair:= Color("131416"); var hair_tip:= Color("2a2b30"); var skin:= Color("d8a885"); var shade:= Color("bf8f6e")
	var top:= Color("2a2c35"); var top2:= Color("343846"); var pants:= Color("23252d")
	var parts:= _baked_parts("todo")
	if parts.is_empty():
		var hp:= _k()
		hp.cyl(MeshKit.t(Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.18, 0.175, 0.2, 14, pants, true, pants)
		hp.cyl(MeshKit.t(Vector3(0, 0.0, 0)), 0.185, 0.185, 0.04, 12, Color("15161a"))
		parts["hips"] = hp
		var ch:= _k()
		ch.cyl(MeshKit.t(Vector3(0, -0.06, 0), Vector3.ZERO, Vector3(1, 1, 0.7)), 0.17, 0.23, 0.3, 14, top, true, top2)
		ch.sphere(MeshKit.t(Vector3(0, 0.3, 0.0)), 0.22, 14, 9, top2, Vector3(1.12, 0.82, 0.7))
		for s in [-1.0, 1.0]:
			ch.sphere(MeshKit.t(Vector3(0.21 * s, 0.42, 0.0)), 0.085, 10, 7, skin, Vector3(1.1, 0.9, 1.0))
			ch.sphere(MeshKit.t(Vector3(0.08 * s, 0.33, 0.12)), 0.09, 10, 7, top2, Vector3(1.2, 0.75, 0.5))
		_traps(ch, skin, 1.12)
		_seg(ch, Vector3(0, 0.38, -0.01), Vector3(0, 0.52, 0.0), 0.068, 0.062, 12, skin, false)
		parts["spine"] = ch
		var hd:= _face(parts, skin, shade, Color("3a2e26"), Color("100c0a"), hair, 0.45, 0.82)
		_seg(hd, Vector3(0.04, 0.2, 0.097), Vector3(0.036, 0.1, 0.1), 0.004, 0.004, 4, Color("8e4e46", 0.0))
		hd.box(MeshKit.t(Vector3(0, 0.066, 0.083)), Vector3(0.05, 0.016, 0.02), Color(shade.r, shade.g, shade.b, 0.6))
		_hair(hd, hair, hair_tip, 71, 14, 0.2, 0.06, [])
		hd.sphere(MeshKit.t(Vector3(0, 0.27, -0.06)), 0.05, 10, 7, Color(hair.r, hair.g, hair.b, 0.6))
		var tl:= _k()
		_seg(tl, Vector3.ZERO, Vector3(0, -0.14, -0.02), 0.035, 0.008, 8, Color(hair.r, hair.g, hair.b, 0.6), true, Color(hair_tip.r, hair_tip.g, hair_tip.b, 0.6), 0.7)
		parts["dg_tail"] = tl
		parts["head"] = hd
		_arms(parts, skin, skin, skin, Color("d9b19a"), 1.25)
		parts.erase("hand_l_open")
		parts.erase("hand_l_fist")
		var fl: MeshKit = parts["el_l"]
		var w0:= Vector3(0, -0.24, 0)
		fl.cyl(MeshKit.t(w0 + Vector3(0, -0.02, 0)), 0.04, 0.04, 0.05, 10, Color("2b2b2b"))
		_seg(fl, w0 + Vector3(0, -0.04, 0), w0 + Vector3(0, -0.2, 0.06), 0.008, 0.008, 6, Color("c7c9ce"))
		_seg(fl, w0 + Vector3(0, -0.2, 0.06), w0 + Vector3(0, -0.12, 0.16), 0.008, 0.008, 6, Color("c7c9ce"))
		fl.sphere(MeshKit.t(w0 + Vector3(0, -0.11, 0.17)), 0.035, 10, 7, Color("8a5a2b"))
		fl.box(MeshKit.t(w0 + Vector3(0, -0.24, 0.05)), Vector3(0.06, 0.08, 0.1), Color("6b4526"))
		_legs(parts, pants, pants, Color("16161c"), 1.15, 1.1, Color("050506"))
		parts = _bake_parts("todo", parts)
	return _finish_rig("todo", parts, 1.1, SPEC_TODO, "relaxed", 909, per_vertex)
static func build_rika(per_vertex: bool) -> Rig:
	var pale:= Color("d9d5e2"); var pale2:= Color("b6b0c4"); var hair:= Color("1a1820"); var hair_tip:= Color("33303d"); var dark:= Color("2a2533")
	var parts:= _baked_parts("rika")
	if parts.is_empty():
		var hp:= _k()
		hp.cyl(MeshKit.t(Vector3(0, -0.12, 0), Vector3.ZERO, Vector3(1, 1, 0.75)), 0.15, 0.17, 0.26, 12, pale2, true, pale)
		parts["hips"] = hp
		var ch:= _k()
		ch.cyl(MeshKit.t(Vector3(0, -0.06, 0), Vector3.ZERO, Vector3(1, 1, 0.75)), 0.16, 0.24, 0.3, 14, pale, true, pale)
		ch.sphere(MeshKit.t(Vector3(0, 0.33, 0.0)), 0.24, 14, 9, pale, Vector3(1.25, 0.85, 0.8))
		for rib in 4:
			ch.box(MeshKit.t(Vector3(0, 0.22 - rib * 0.05, 0.13)), Vector3(0.2, 0.012, 0.02), pale2)
		_seg(ch, Vector3(0, 0.42, 0), Vector3(0, 0.55, 0.02), 0.07, 0.06, 12, pale, false)
		parts["spine"] = ch
		var hd:= _head_base(pale, pale2, 1.1)
		for s in [-1.0, 1.0]:
			var e:= Vector3(0.042 * s, 0.155, 0.095)
			hd.sphere(MeshKit.t(e), 0.03, 10, 7, Color(0.03, 0.02, 0.04, 0.0), Vector3(1.0, 1.0, 0.45))
			hd.sphere(MeshKit.t(e + Vector3(0, 0, 0.012)), 0.009, 8, 5, Color(0.95, 0.95, 1.0, 0.0), Vector3(1, 1, 0.4))
		hd.box(MeshKit.t(Vector3(0, 0.085, 0.1)), Vector3(0.12, 0.03, 0.01), Color(0.15, 0.05, 0.08, 0.0))
		for i in 9:
			hd.box(MeshKit.t(Vector3(-0.052 + i * 0.013, 0.094, 0.106)), Vector3(0.008, 0.012, 0.004), Color(0.96, 0.95, 0.9, 0.0))
			hd.box(MeshKit.t(Vector3(-0.052 + i * 0.013, 0.076, 0.106)), Vector3(0.008, 0.012, 0.004), Color(0.96, 0.95, 0.9, 0.0))
		_hair(hd, hair, hair_tip, 81, 26, 0.2, 0.22, [[-0.05, 0.05, -0.02], [0.05, 0.05, 0.02]])
		for i in 4:
			parts["dg_hair_%d" % (i + 1)] = _hair_tuft(hair, hair_tip, 0.42, 0.04)
		parts["head"] = hd
		_arms(parts, pale, pale, pale, dark, 1.15)
		for side: String in ["l", "r"]:
			for shape: String in ["open", "fist"]:
				var hk: MeshKit = parts["hand_%s_%s" % [side, shape]]
				for f in 4:
					var base:= Vector3((0.02 - f * 0.014) * (1.0 if side == "l" else -1.0), -0.33, 0.02)
					_seg(hk, base, base + Vector3(0, -0.09, 0.04), 0.008, 0.0, 4, dark)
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
	ch.cyl(MeshKit.t(Vector3(0, -0.06, 0), Vector3.ZERO, Vector3(1, 1, 0.66)), 0.152 * w, 0.2 * w, 0.3, 14, skin, true, skin)
	ch.sphere(MeshKit.t(Vector3(0, 0.3, 0.0)), 0.205 * w, 14, 9, skin, Vector3(1.04, 0.82, 0.66))
	var sh0:= Color(shade.r, shade.g, shade.b, 0.0)
	for s in [-1.0, 1.0]:
		ch.sphere(MeshKit.t(Vector3(0.075 * s * w, 0.33, 0.1 * w)), 0.085 * w, 10, 7, skin, Vector3(1.15, 0.72, 0.45))
		ch.box(MeshKit.t(Vector3(0.07 * s * w, 0.272, 0.137 * w), Vector3(0, 0, -0.25 * s)), Vector3(0.09 * w, 0.006, 0.006), sh0)
		for row in abs_rows:
			ch.box(MeshKit.t(Vector3(0.036 * s * w, 0.16 - row * 0.07, (0.12 - row * 0.0075) * w)), Vector3(0.05 * w, 0.05, 0.02), skin)
	ch.box(MeshKit.t(Vector3(0, 0.13, 0.124 * w)), Vector3(0.005, 0.2, 0.006), sh0)
	_traps(ch, skin, w)
	_seg(ch, Vector3(0, 0.38, -0.01), Vector3(0, 0.52, 0.0), 0.06 * w, 0.054 * w, 12, skin, false)
	return ch
static func _tattoo_torso(ch: MeshKit, ink0: Color, w:= 1.0) -> void:
	for s in [-1.0, 1.0]:
		for i in 2:
			ch.box(MeshKit.t(Vector3(0.08 * s * w, 0.36 - i * 0.034, 0.141 * w), Vector3(0, -0.12 * s, 0.18 * s)), Vector3(0.1 * w, 0.007, 0.006), ink0)
		for i in 3:
			ch.box(MeshKit.t(Vector3(0.1 * s * w, 0.17 - i * 0.07, 0.1 * w), Vector3(0, 0.5 * s, 0.5 * s)), Vector3(0.06 * w, 0.007, 0.006), ink0)
		ch.box(MeshKit.t(Vector3(0.09 * s * w, 0.3, -0.122 * w), Vector3(0, 0, 0.3 * s)), Vector3(0.11 * w, 0.008, 0.006), ink0)
static func _arm_tattoos(parts: Dictionary, ink0: Color, w: float) -> void:
	for side: String in ["l", "r"]:
		var ua: MeshKit = parts["sh_" + side]
		var fa: MeshKit = parts["el_" + side]
		for b in 2:
			_seg(ua, Vector3(0, -0.13 - b * 0.03, 0), Vector3(0, -0.139 - b * 0.03, 0), 0.0605 * w, 0.06 * w, 10, ink0, false)
			_seg(fa, Vector3(0, -0.205 - b * 0.018, 0), Vector3(0, -0.214 - b * 0.018, 0), 0.0385 * w, 0.037 * w, 10, ink0, false)
static func _sukuna_marks(hd: MeshKit, ink0: Color, iris: Color, extra_eyes: bool) -> void:
	for s in [-1.0, 1.0]:
		if extra_eyes:
			var e:= Vector3(0.042 * s, 0.121, 0.0945)
			hd.sphere(MeshKit.t(e), 0.015, 8, 5, Color(0.97, 0.95, 0.95, 0.0), Vector3(1.0, 0.38, 0.3))
			hd.sphere(MeshKit.t(e + Vector3(0, 0, 0.004)), 0.0075, 8, 5, Color(iris.r, iris.g, iris.b, 0.0), Vector3(0.9, 0.75, 0.35))
			hd.box(MeshKit.t(e + Vector3(0, 0.0055, 0.004), Vector3(0, 0, 0.12 * s)), Vector3(0.034, 0.004, 0.004), ink0)
		else:
			hd.box(MeshKit.t(Vector3(0.04 * s, 0.128, 0.099), Vector3(0, 0, 0.12 * s)), Vector3(0.042, 0.004, 0.004), ink0)
			hd.box(MeshKit.t(Vector3(0.04 * s, 0.121, 0.099), Vector3(0, 0, 0.12 * s)), Vector3(0.036, 0.004, 0.004), ink0)
		hd.box(MeshKit.t(Vector3(0.073 * s, 0.1, 0.086), Vector3(0, 0.55 * s, 0.6 * s)), Vector3(0.035, 0.004, 0.004), ink0)
		hd.box(MeshKit.t(Vector3(0.018 * s, 0.212, 0.093), Vector3(0, 0, 0.5 * s)), Vector3(0.026, 0.004, 0.004), ink0)
	hd.box(MeshKit.t(Vector3(0, 0.152, 0.104)), Vector3(0.004, 0.022, 0.004), ink0)
static func build_sukuna_yuji(per_vertex: bool) -> Rig:
	var hair:= Color("e7a1a9"); var hair_tip:= Color("f6d0d4"); var root:= Color("5b3238"); var skin:= Color("eec5a8"); var shade:= Color("d9a88c")
	var pants:= Color("1b1f2b"); var red:= Color("b3262d"); var ink:= Color("1d0d12"); var iris:= Color("c91832")
	var ink0:= Color(ink.r, ink.g, ink.b, 0.0)
	var parts:= _baked_parts("sukuna_yuji")
	if parts.is_empty():
		var hp:= _k()
		hp.cyl(MeshKit.t(Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.7)), 0.165, 0.16, 0.2, 14, pants, true, pants)
		hp.cyl(MeshKit.t(Vector3(0, 0.0, 0)), 0.168, 0.168, 0.035, 12, Color("101318"))
		parts["hips"] = hp
		var ch:= _bare_torso(skin, shade, 1.02)
		_tattoo_torso(ch, ink0, 1.02)
		parts["spine"] = ch
		var hd:= _head_base(skin, shade)
		_eyes(hd, iris, ink, root, 0.5, 1.0, 0.82, skin)
		_sukuna_marks(hd, ink0, iris, true)
		hd.box(MeshKit.t(Vector3(0.003, 0.082, 0.098), Vector3(0, 0, 0.14)), Vector3(0.036, 0.004, 0.004), Color("7a2a30", 0.0))
		parts["lid"] = _lid(skin)
		parts["mouth"] = _mouth_mesh()
		hd.sphere(MeshKit.t(Vector3(0, 0.15, -0.05)), 0.106, 14, 9, Color(root.r, root.g, root.b, 0.6), Vector3(1.03, 0.9, 0.96))
		_hair(hd, hair, hair_tip, 23, 30, 1.8, 0.13, [])
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.08)
		parts["dg_hair_2"] = _hair_tuft(hair, hair_tip, 0.08)
		parts["head"] = hd
		_arms(parts, skin, skin, skin, Color("2a1418"), 1.02)
		_arm_tattoos(parts, ink0, 1.02)
		_legs(parts, pants, pants, red, 1.02, 1.05, Color("f1efe9"))
		parts = _bake_parts("sukuna_yuji", parts)
	return _finish_rig("sukuna_yuji", parts, 1.0, SPEC_SUKUNA_YUJI, "relaxed", 1111, per_vertex)
static func build_sukuna_true(per_vertex: bool) -> Rig:
	var hair:= Color("eab2b4"); var hair_tip:= Color("f7d9da"); var skin:= Color("e8c0a4"); var shade:= Color("cf9f86")
	var robe:= Color("e6e2d8"); var robe2:= Color("bdb6a8"); var sash:= Color("3a1c24"); var pants:= Color("29232e"); var ink:= Color("1d0d12")
	var ink0:= Color(ink.r, ink.g, ink.b, 0.0)
	var iris:= Color("d0142e"); var nail:= Color("2a1418")
	var parts:= _baked_parts("sukuna_true")
	if parts.is_empty():
		var hp:= _k()
		hp.cyl(MeshKit.t(Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.185, 0.18, 0.2, 14, pants, true, pants)
		hp.cyl(MeshKit.t(Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.19, 0.19, 0.09, 14, sash, true, sash)
		hp.cyl(MeshKit.t(Vector3(0, 0.085, 0), Vector3.ZERO, Vector3(1, 1, 0.74)), 0.212, 0.196, 0.07, 14, robe, true, robe2)
		parts["hips"] = hp
		parts["dg_robe_f"] = _panel(0.26, 0.28, 0.03, robe, robe2, 1.15)
		parts["dg_robe_b"] = _panel(0.3, 0.32, 0.03, robe, robe2, 1.15)
		var ch:= _bare_torso(skin, shade, 1.1, 1)
		_tattoo_torso(ch, ink0, 1.1)
		var bm:= Vector3(0, 0.065, 0.124)
		ch.sphere(MeshKit.t(bm), 0.07, 12, 6, Color(shade.r * 0.9, shade.g * 0.78, shade.b * 0.78, 0.0), Vector3(1.0, 0.32, 0.25))
		ch.box(MeshKit.t(bm + Vector3(0, 0, 0.013)), Vector3(0.11, 0.012, 0.008), Color(0.2, 0.04, 0.06, 0.0))
		for i in 8:
			for row in [-1.0, 1.0]:
				ch.box(MeshKit.t(bm + Vector3(-0.045 + i * 0.013, 0.004 * row, 0.016)), Vector3(0.008, 0.006, 0.004), Color(0.95, 0.93, 0.88, 0.0))
		parts["spine"] = ch
		var hd:= _head_base(skin, shade, 1.04)
		_eyes(hd, iris, ink, hair.darkened(0.45), 0.55, 1.1, 0.8, skin)
		_sukuna_marks(hd, ink0, iris, true)
		hd.box(MeshKit.t(Vector3(0.003, 0.082, 0.098), Vector3(0, 0, 0.14)), Vector3(0.036, 0.004, 0.004), Color("7a2a30", 0.0))
		parts["lid"] = _lid(skin)
		parts["mouth"] = _mouth_mesh()
		_hair(hd, hair, hair_tip, 13, 36, 1.3, 0.19, [[-0.05, 0.05, -0.01], [0.05, 0.05, 0.01]])
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.12)
		parts["dg_hair_2"] = _hair_tuft(hair, hair_tip, 0.12)
		parts["head"] = hd
		_arms(parts, skin, skin, skin, nail, 1.15)
		_arm_tattoos(parts, ink0, 1.15)
		for side: String in ["l", "r"]:
			var sd:= 1.0 if side == "l" else -1.0
			var ua:= _k()
			ua.sphere(MeshKit.t(Vector3(0, -0.01, 0)), 0.056, 12, 8, skin)
			_seg(ua, Vector3(0, -0.03, 0), Vector3(0, -0.27, 0.005), 0.06, 0.046, 12, skin, false)
			ua.sphere(MeshKit.t(Vector3(0, -0.28, 0.005)), 0.046, 10, 7, skin)
			parts["xsh_" + side] = ua
			var fa:= _k()
			_seg(fa, Vector3(0, 0.0, 0.005), Vector3(0, -0.23, 0.0), 0.046, 0.032, 12, skin, false)
			for b in 2:
				_seg(fa, Vector3(0, -0.19 - b * 0.018, 0), Vector3(0, -0.199 - b * 0.018, 0), 0.036, 0.035, 10, ink0, false)
			_hand(fa, Vector3(0, -0.24, 0.0), skin, nail, 1.0, sd)
			parts["xel_" + side] = fa
		_legs(parts, pants, pants, Color("19181c"), 1.1, 1.6)
		for side2: String in ["l", "r"]:
			parts["dg_hakama_" + side2] = _panel(0.18, 0.36, 0.04, pants, pants.darkened(0.22), 1.25)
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
	var hair:= Color("121318"); var hair_tip:= Color("2a2d3a"); var skin:= Color("ebc6ac"); var shade:= Color("d4a790")
	var navy:= Color("1d2232"); var navy2:= Color("283045"); var pants:= Color("1a1e2a")
	var parts:= _baked_parts("megumi")
	if parts.is_empty():
		var hp:= _k()
		hp.cyl(MeshKit.t(Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.7)), 0.16, 0.155, 0.2, 14, pants, true, navy)
		hp.cyl(MeshKit.t(Vector3(0, -0.15, 0.0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.18, 0.165, 0.07, 14, navy, false, navy)
		parts["hips"] = hp
		parts["dg_hem_b"] = _panel(0.29, 0.1, 0.03, navy, navy.darkened(0.3), 1.08)
		var ch:= _jacket(navy, navy2, skin, "high", 0.96)
		ch.cyl(MeshKit.t(Vector3(0, 0.52, 0.072), Vector3(PI * 0.5, 0, 0)), 0.014, 0.014, 0.008, 12, Color("9a8450", 0.0))
		parts["spine"] = ch
		var hd:= _face(parts, skin, shade, Color("2c4552"), Color("101216"), hair, 0.22, 0.86)
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.1)
		parts["dg_hair_2"] = _hair_tuft(hair, hair_tip, 0.1)
		_hair(hd, hair, hair_tip, 31, 44, 1.9, 0.21, [[-0.05, 0.06, -0.01], [-0.015, 0.07, 0.01], [0.025, 0.065, -0.01], [0.06, 0.055, 0.012]])
		parts["head"] = hd
		_arms(parts, navy, navy, skin, Color("e2bfaa"), 0.98, navy2)
		_legs(parts, pants, pants, Color("16161c"), 0.98, 1.05, Color("050506"))
		parts = _bake_parts("megumi", parts)
	return _finish_rig("megumi", parts, 0.99, SPEC_MEGUMI, "relaxed", 1313, per_vertex)
static func _wing(sd: float, l: float, rise: float, col: Color, tip: Color) -> MeshKit:
	var k:= _k()
	var end:= Vector3(0.8 * sd, rise, -0.45).normalized() * l
	_seg(k, Vector3.ZERO, end, 0.05, 0.026, 6, col, true, tip, 0.35)
	var down0:= Vector3(0.1 * sd, -1.0, -0.12).normalized()
	_seg(k, end * 0.08 + down0 * 0.02, end * 0.55 + down0 * 0.16, 0.07, 0.15, 6, col, true, col, 0.18)
	for i in 7:
		var f:= float(i + 1) / 7.0
		var root:= end * (0.1 + 0.9 * f)
		var down:= Vector3(0.18 * sd * f, -0.32 - 0.16 * f, -0.06)
		_seg(k, root, root + down * (0.75 + 0.35 * f), 0.06, 0.03, 6, col, true, tip, 0.16)
	return k
static func build_angel(per_vertex: bool) -> Rig:
	var hair:= Color("e6d29a"); var hair_tip:= Color("f6ecc8"); var skin:= Color("efcdb6"); var shade:= Color("d9ae98")
	var white:= Color("eeeef2"); var white2:= Color("cfd1da"); var pants:= Color("2a2d3a"); var gold:= Color("d9b44a")
	var feather:= Color("f8f7f2"); var feather2:= Color("d3d8e6")
	var parts:= _baked_parts("angel")
	if parts.is_empty():
		var hp:= _k()
		hp.cyl(MeshKit.t(Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.7)), 0.158, 0.152, 0.2, 14, white, true, white)
		hp.cyl(MeshKit.t(Vector3(0, -0.16, 0.0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.185, 0.165, 0.09, 14, white, false, white)
		parts["hips"] = hp
		parts["dg_hem_b"] = _panel(0.3, 0.34, 0.03, white, white2, 1.2)
		parts["dg_hem_fl"] = _panel(0.15, 0.32, 0.03, white, white2, 1.2)
		parts["dg_hem_fr"] = _panel(0.15, 0.32, 0.03, white, white2, 1.2)
		var ch:= _jacket(white, white2, skin, "high", 0.9)
		ch.cyl(MeshKit.t(Vector3(0, 0.0, 0)), 0.152, 0.152, 0.025, 12, gold)
		ch.cyl(MeshKit.t(Vector3(0, 0.52, 0.068), Vector3(PI * 0.5, 0, 0)), 0.013, 0.013, 0.008, 12, Color(gold.r, gold.g, gold.b, 0.0))
		parts["spine"] = ch
		var hd:= _face(parts, skin, shade, gold, Color("3a2a1a"), hair.darkened(0.3), -0.05, 1.0)
		_hair(hd, hair, hair_tip, 91, 26, 0.3, 0.12, [[-0.06, 0.06, -0.01], [-0.03, 0.065, 0.01], [0.0, 0.07, -0.006], [0.03, 0.065, 0.01], [0.06, 0.06, -0.01]])
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.13, 0.028)
		parts["dg_hair_2"] = _hair_tuft(hair, hair_tip, 0.13, 0.028)
		parts["head"] = hd
		_arms(parts, white, white, skin, Color("ecc8b4"), 0.92, gold)
		_legs(parts, pants, pants, Color("e8e6e0"), 0.94, 1.0, Color("bdbab2"))
		for i in 2:
			parts["dg_wing_l%d" % (i + 1)] = _wing(1.0, 0.64 - i * 0.16, 0.5 - i * 0.55, feather, feather2)
			parts["dg_wing_r%d" % (i + 1)] = _wing(-1.0, 0.64 - i * 0.16, 0.5 - i * 0.55, feather, feather2)
		parts = _bake_parts("angel", parts)
	return _finish_rig("angel", parts, 0.96, SPEC_ANGEL, "relaxed", 1414, per_vertex)
static func build_toji(per_vertex: bool) -> Rig:
	var hair:= Color("131416"); var hair_tip:= Color("2a2c33"); var skin:= Color("e3bc9f"); var shade:= Color("c99b80")
	var shirt:= Color("17181d"); var shirt2:= Color("23252c"); var pants:= Color("d5d2c8"); var pants2:= Color("b4b0a4")
	var worm:= Color("4a4252"); var worm2:= Color("5d5468"); var red:= Color("9a2a22"); var gold:= Color("c8a24a")
	var parts:= _baked_parts("toji")
	if parts.is_empty():
		var hp:= _k()
		hp.cyl(MeshKit.t(Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(1, 1, 0.72)), 0.178, 0.172, 0.2, 14, pants, true, pants)
		hp.cyl(MeshKit.t(Vector3(0, 0.0, 0)), 0.18, 0.18, 0.03, 12, Color("2a2a2e"))
		parts["hips"] = hp
		var ch:= _k()
		ch.cyl(MeshKit.t(Vector3(0, -0.06, 0), Vector3.ZERO, Vector3(1, 1, 0.68)), 0.165, 0.225, 0.3, 14, shirt, true, shirt2)
		ch.sphere(MeshKit.t(Vector3(0, 0.3, 0.0)), 0.225, 14, 9, shirt2, Vector3(1.1, 0.82, 0.68))
		for s in [-1.0, 1.0]:
			ch.sphere(MeshKit.t(Vector3(0.085 * s, 0.33, 0.11)), 0.09, 10, 7, shirt2, Vector3(1.2, 0.72, 0.48))
		_traps(ch, shirt2, 1.12)
		_seg(ch, Vector3(0, 0.38, -0.01), Vector3(0, 0.52, 0.0), 0.066, 0.06, 12, skin, false)
		_seg(ch, Vector3(0, 0.425, -0.005), Vector3(0, 0.445, 0.0), 0.075, 0.072, 12, shirt, false)
		var pts: Array[Vector3] = []
		for i in 14:
			var a:= float(i) / 13.0
			var ang:= -0.9 + a * TAU * 1.1
			pts.append(Vector3(sin(ang) * 0.245, 0.45 - a * 0.44, cos(ang) * 0.175))
		for i in pts.size() - 1:
			_seg(ch, pts[i], pts[i + 1], 0.042 - i * 0.0016, 0.042 - (i + 1) * 0.0016, 8, worm, true, worm2)
			ch.sphere(MeshKit.t(pts[i]), 0.046 - i * 0.0016, 8, 5, worm2)
		ch.sphere(MeshKit.t(pts[0] + Vector3(0, 0.025, 0)), 0.052, 10, 7, worm, Vector3(1.1, 0.9, 1.2))
		for s in [-1.0, 1.0]:
			ch.sphere(MeshKit.t(pts[0] + Vector3(0.02 * s, 0.05, 0.035)), 0.009, 6, 4, Color(0.9, 0.85, 0.75, 0.0))
		parts["spine"] = ch
		var hd:= _face(parts, skin, shade, Color("3d4a40"), Color("101210"), hair, 0.3, 0.84)
		_seg(hd, Vector3(-0.017, 0.093, 0.1), Vector3(-0.011, 0.073, 0.099), 0.0025, 0.0025, 4, Color("9a6a62", 0.0))
		_hair(hd, hair, hair_tip, 101, 26, 0.45, 0.1, [[-0.06, 0.06, -0.01], [-0.025, 0.07, 0.012], [0.02, 0.068, -0.01], [0.055, 0.06, 0.01]])
		parts["dg_hair_1"] = _hair_tuft(hair, hair_tip, 0.09, 0.014)
		parts["head"] = hd
		_arms(parts, shirt, skin, skin, Color("d9b19a"), 1.18)
		var fa: MeshKit = parts["el_r"]
		var h:= Vector3(0, -0.31, 0.03)
		var d:= Vector3(0, -0.15, 1.0).normalized()
		var p1:= h + d * 0.48
		var d2:= Vector3(0.12, -1.0, 0.3).normalized()
		var p2:= p1 + d2 * 0.5
		var d3:= Vector3(0.05, -0.55, 0.85).normalized()
		_seg(fa, h - d * 0.08, p1, 0.02, 0.02, 8, red, true, red.darkened(0.3))
		_seg(fa, p1 + d2 * 0.03, p2, 0.02, 0.02, 8, red, true, red.darkened(0.3))
		_seg(fa, p2 + d3 * 0.03, p2 + d3 * 0.46, 0.02, 0.02, 8, red, true, red.darkened(0.3))
		for q: Vector3 in [h - d * 0.08, p1, p2, p2 + d3 * 0.46]:
			fa.sphere(MeshKit.t(q), 0.026, 8, 6, gold)
		_legs(parts, pants, pants2, Color("1a1a1e"), 1.12, 1.35)
		parts = _bake_parts("toji", parts)
	return _finish_rig("toji", parts, 1.06, SPEC_TOJI, "relaxed", 1616, per_vertex, true)
static func build_dog(per_vertex: bool, dark: bool) -> Rig:
	var key:= "dogb" if dark else "dog"
	var fur:= Color("23242a") if dark else Color("eeeeea")
	var fur2:= Color("3a3c46") if dark else Color("c9c9c6")
	var mk:= Color("e8e8e4") if dark else Color("2a2b31")
	var mark:= Color(mk.r, mk.g, mk.b, 0.0)
	var parts:= _baked_parts(key)
	if parts.is_empty():
		var hp:= _k()
		hp.sphere(MeshKit.t(Vector3(0, 0.0, -0.04)), 0.17, 12, 8, fur, Vector3(1.0, 1.05, 1.25))
		parts["hips"] = hp
		var tl:= _k()
		_seg(tl, Vector3.ZERO, Vector3(0, -0.42, 0), 0.06, 0.02, 8, fur, true, fur2, 0.8)
		parts["dg_tail"] = tl
		var ch:= _k()
		_seg(ch, Vector3(0, -0.04, 0), Vector3(0, 0.5, 0.0), 0.16, 0.2, 12, fur, true, fur2)
		ch.sphere(MeshKit.t(Vector3(0, 0.42, 0.02)), 0.21, 12, 8, fur, Vector3(0.95, 1.0, 1.1))
		_seg(ch, Vector3(0, 0.5, -0.05), Vector3(0, 0.6, -0.14), 0.12, 0.09, 10, fur, true, fur2)
		for i in 4:
			ch.box(MeshKit.t(Vector3(0, 0.05 + i * 0.12, -0.175)), Vector3(0.12, 0.05, 0.03), mark)
		parts["spine"] = ch
		var hd:= _k()
		hd.sphere(MeshKit.t(Vector3(0, 0.15, 0.06)), 0.11, 12, 8, fur, Vector3(1.0, 0.9, 1.05))
		_seg(hd, Vector3(0, 0.12, 0.12), Vector3(0, 0.1, 0.3), 0.065, 0.04, 10, fur, true, fur2)
		hd.sphere(MeshKit.t(Vector3(0, 0.112, 0.305)), 0.022, 8, 6, Color("15151a"))
		_seg(hd, Vector3(0, 0.075, 0.13), Vector3(0, 0.08, 0.27), 0.04, 0.03, 8, fur2)
		for s in [-1.0, 1.0]:
			_seg(hd, Vector3(0.06 * s, 0.22, 0.04), Vector3(0.085 * s, 0.36, 0.0), 0.04, 0.0, 6, fur, true, fur2, 0.45)
			hd.sphere(MeshKit.t(Vector3(0.05 * s, 0.17, 0.155)), 0.016, 8, 5, Color(0.05, 0.05, 0.08, 0.0))
			hd.box(MeshKit.t(Vector3(0.05 * s, 0.195, 0.15), Vector3(0, 0, 0.35 * s)), Vector3(0.04, 0.01, 0.01), mark)
		parts["head"] = hd
		for side: String in ["l", "r"]:
			var ua:= _k()
			_seg(ua, Vector3(0, 0.02, 0), Vector3(0, -0.3, 0.0), 0.075, 0.055, 10, fur)
			parts["sh_" + side] = ua
			var fl:= _k()
			_seg(fl, Vector3.ZERO, Vector3(0, -0.6, 0.0), 0.05, 0.04, 10, fur, true, fur2)
			fl.sphere(MeshKit.t(Vector3(0, -0.64, 0.04)), 0.055, 8, 6, fur2, Vector3(1.0, 0.6, 1.4))
			parts["el_" + side] = fl
			var th:= _k()
			th.sphere(MeshKit.t(Vector3(0, -0.02, -0.02)), 0.1, 10, 7, fur, Vector3(1.0, 1.2, 1.3))
			_seg(th, Vector3(0, -0.02, 0), Vector3(0, -0.45, 0.0), 0.09, 0.05, 10, fur)
			parts["hip_" + side] = th
			var sh:= _k()
			_seg(sh, Vector3.ZERO, Vector3(0, -0.42, 0.0), 0.05, 0.035, 10, fur, true, fur2)
			sh.sphere(MeshKit.t(Vector3(0, -0.45, 0.05)), 0.05, 8, 6, fur2, Vector3(1.0, 0.6, 1.4))
			parts["kn_" + side] = sh
		parts = _bake_parts(key, parts)
	return _finish_rig(key, parts, 0.85, SPEC_DOG, "crawl", 1515 if dark else 1516, per_vertex)
static func build_nue(per_vertex: bool) -> Rig:
	var dark:= Color("1d2030"); var dark2:= Color("2e3448"); var mask:= Color("ece8dc"); var mask2:= Color("bdb7a6")
	var tip:= Color("56648c"); var claw:= Color("c9c2a8")
	var parts:= _baked_parts("nue")
	if parts.is_empty():
		var hp:= _k()
		hp.sphere(MeshKit.t(Vector3(0, 0.02, -0.02)), 0.13, 10, 7, dark, Vector3(1.0, 0.9, 1.2))
		parts["hips"] = hp
		var tl:= _k()
		for i in 5:
			var a:= (i - 2) * 0.22
			_seg(tl, Vector3.ZERO, Vector3(sin(a) * 0.18, -0.48, 0.0), 0.04, 0.012, 4, dark, true, tip, 0.25)
		parts["dg_tail"] = tl
		var ch:= _k()
		ch.sphere(MeshKit.t(Vector3(0, 0.22, 0)), 0.17, 12, 8, dark, Vector3(1.0, 1.7, 0.95))
		ch.sphere(MeshKit.t(Vector3(0, 0.28, 0.08)), 0.12, 10, 7, dark2, Vector3(1.0, 1.4, 0.8))
		parts["spine"] = ch
		var hd:= _k()
		hd.sphere(MeshKit.t(Vector3(0, 0.06, 0.0)), 0.12, 12, 8, dark)
		hd.sphere(MeshKit.t(Vector3(0, 0.07, 0.07)), 0.11, 12, 8, mask, Vector3(1.05, 1.15, 0.55))
		_seg(hd, Vector3(0, 0.06, 0.12), Vector3(0, 0.0, 0.2), 0.03, 0.0, 6, mask2)
		for s in [-1.0, 1.0]:
			hd.box(MeshKit.t(Vector3(0.045 * s, 0.1, 0.128), Vector3(0, 0, 0.3 * s)), Vector3(0.05, 0.014, 0.01), Color(0.05, 0.04, 0.08, 0.0))
			_seg(hd, Vector3(0.07 * s, 0.14, -0.02), Vector3(0.14 * s, 0.26, -0.1), 0.035, 0.0, 6, dark, true, tip, 0.4)
		parts["head"] = hd
		for side: String in ["l", "r"]:
			var sd:= 1.0 if side == "l" else -1.0
			var ua:= _k()
			_seg(ua, Vector3(0, 0.02, 0), Vector3(0, -0.32, 0.0), 0.11, 0.15, 6, dark, true, dark2, 0.15)
			parts["sh_" + side] = ua
			var fa:= _k()
			_seg(fa, Vector3.ZERO, Vector3(0, -0.5, 0.0), 0.15, 0.06, 6, dark, true, tip, 0.12)
			for i in 5:
				var r0:= Vector3(0, -0.08 - i * 0.1, 0)
				_seg(fa, r0, r0 + Vector3(- sd * (0.22 - i * 0.02), -0.12, 0), 0.03, 0.008, 4, dark2, true, tip, 0.2)
			parts["el_" + side] = fa
			var th:= _k()
			_seg(th, Vector3.ZERO, Vector3(0, -0.45, 0), 0.06, 0.03, 8, dark, true, dark2)
			parts["hip_" + side] = th
			var sh:= _k()
			_seg(sh, Vector3.ZERO, Vector3(0, -0.14, 0), 0.025, 0.02, 6, claw)
			for c in 3:
				var ca:= (c - 1) * 0.5
				_seg(sh, Vector3(0, -0.14, 0), Vector3(sin(ca) * 0.07, -0.2, cos(ca) * 0.07), 0.012, 0.0, 4, claw)
			parts["kn_" + side] = sh
		parts = _bake_parts("nue", parts)
	return _finish_rig("nue", parts, 1.35, SPEC_NUE, "wings", 1717, per_vertex)

static func build_school(key: String, per_vertex: bool) -> Rig:
	var doc:= key=="shoko"
	var parts:= _baked_parts(key)
	if parts.is_empty():
		var skin:= Color("f5cfb9")
		var ink:= Color("241924")
		var hair:= Color("543534") if doc else Color("d9d6cc")
		var sheen:= Color("93655b") if doc else Color("fff8e7")
		var outer:= Color("f3f6ff") if doc else Color("22233e")
		var shadow:= Color("bbc7d4") if doc else Color("343557")
		var cloth:= Color("202b42") if doc else Color("202039")
		var hp:= _k()
		hp.cyl(MeshKit.t(Vector3(0,-0.108,0),Vector3.ZERO,Vector3(1,1,0.72)),0.179,0.15,0.23,18,outer,true,shadow)
		parts.hips = hp
		parts.dg_hem_b = _panel(0.33,0.50 if doc else 0.145,0.04,outer,shadow,1.23)
		for side in ["fl","fr"]:
			parts["dg_hem_"+side] = _panel(0.141,0.47 if doc else 0.132,0.035,outer,shadow,1.17)
		var ch:= _jacket(outer,shadow,skin,"high",0.93)
		var hd:= _face(parts,skin,Color("cfa492"),Color("674238") if doc else Color("666086"),ink,Color("593736") if doc else Color("786958"),-0.015,0.94)
		if doc:
			_seg(ch,Vector3(0,0.34,0),Vector3(0,0.55,0),0.084,0.078,18,cloth)
			ch.box(MeshKit.t(Vector3(0,0.128,0.126)),Vector3(0.13,0.54,0.028),cloth)
			for side in [-1.0,1.0]:
				ch.box(MeshKit.t(Vector3(0.087*side,0.26,0.145),Vector3(0,side*0.13,-side*0.31)),Vector3(0.065,0.335,0.019),outer)
				ch.box(MeshKit.t(Vector3(0.105*side,0.346,0.157),Vector3(0,0,side*0.48)),Vector3(0.072,0.128,0.019),Color("ffffff"))
				_seg(hd,Vector3(0.089*side,0.131,0.007),Vector3(0.065*side,0.038,0.067),0.0026,0.0028,6,Color("deeff0"))
			ch.box(MeshKit.t(Vector3(-0.122,0.178,0.146)),Vector3(0.073,0.044,0.009),Color("e5f3fa"))
			ch.box(MeshKit.t(Vector3(-0.122,0.188,0.152)),Vector3(0.06,0.01,0.004),Color("528da2"))
			hd.sphere(MeshKit.t(Vector3(0,0.028,0.066)),0.082,20,8,Color("aed5de"),Vector3(1,0.32,0.53))
			hd.sphere(MeshKit.t(Vector3(0.052,0.12,0.095)),0.0033,8,6,ink)
			hd.sphere(MeshKit.t(Vector3(0,0.202,-0.018)),0.117,28,16,hair,Vector3(1.02,0.9,1.04))
			for i in 21:
				var a:= -1.72+i*0.172
				var root:= Vector3(0.077*sin(a),0.245,-0.075*cos(a)-0.021)
				var tip:= Vector3(0.17*sin(a),-0.422+0.051*cos(i*2.4),-0.119-0.1*cos(a))
				_lock(hd,root,tip,0.050,Vector3(0.042*sin(a),-0.01,-0.063*cos(a)+0.026),hair,sheen.darkened(0.16))
			for side in [-1.0,1.0]:
				for i in 6:
					var a:= 0.282-i*0.006
					_lock(hd,Vector3(-0.042,a,0.049),Vector3(0.113*side,0.092+i*0.016,0.021),0.026,Vector3(0.027*side,0.018,0.073),hair,sheen.darkened(0.19))
				_lock(hd,Vector3(0.089*side,0.215,0.052),Vector3(0.108*side,-0.16,0.091),0.019,Vector3(0.009*side,-0.033,0.018),hair,sheen)
		else:
			_hair(hd,hair,sheen,71,57,0.68,0.13,[[-0.075,0.069,-0.015],[-0.048,0.056,0.012],[-0.018,0.051,0.02],[0.013,0.061,0.01],[0.055,0.045,-0.017],[0.072,0.065,0.012]])
			_seg(hd,Vector3(0,-0.036,0),Vector3(0,0.062,0),0.102,0.116,22,Color("305067"),true,Color("58829c"))
			for i in 30:
				var a:= i*TAU/30.0
				var d:= Vector3(cos(a),0,sin(a))
				_seg(hd,d*0.102-Vector3.UP*0.035,d*0.116+Vector3.UP*0.062,0.0026,0.0028,5,Color("223e58"))
			for side in [-1.0,1.0]:
				var p:= Vector3(0.05*side,0.094,0.093)
				for i in 16:
					var a:= TAU*i/16.0
					_seg(hd,p+Vector3(cos(a),sin(a),-0.35*side*cos(a))*0.012,p+Vector3(cos(a+PI/8),sin(a+PI/8),-0.35*side*cos(a+PI/8))*0.012,0.0018,0.0018,5,ink,false)
				hd.sphere(MeshKit.t(p),0.0048,8,6,ink)
			ch.box(MeshKit.t(Vector3(0.0,0.31,0.14),Vector3(0,0,0.35)),Vector3(0.285,0.017,0.009),shadow)
			ch.sphere(MeshKit.t(Vector3(0.123,0.345,0.14)),0.017,10,7,Color("d4ad59"))
		for i in ["1","2"]:
			parts["dg_hair_"+i] = _hair_tuft(hair,sheen,0.48 if doc else 0.08)
		parts.head = hd
		parts.spine = ch
		_arms(parts,outer,outer,Color("e3f2fc") if doc else skin,Color("efdfda"),0.93,shadow)
		_legs(parts,cloth,cloth,Color("252334") if doc else Color("343e68"),0.93,0.98,Color("10131e") if doc else Color("efeee6"))
		parts = _bake_parts(key,parts)
	return _finish_rig(key,parts,0.936 if doc else 0.949,SPEC_YUTA,"relaxed",715 if doc else 716,per_vertex)


static func build_agito(lite: bool) -> Rig:
	# Adapt the supplied Nue skeleton, adding a branched crown, striped mantle and serpent.
	var r:= build_nue(lite)
	r.scale *= 1.47
	var gold:= Color("e0b572")
	var light:= Color("efe8d2")
	var ink:= Color("27273b")
	var horn:= _k()
	var mantle:= _k()
	for side in [-1.0,1.0]:
		var start:= Vector3(0.09*side,0.1,-0.01)
		for i in 4:
			var bend:= Vector3((0.18+0.033*i)*side,0.2+0.079*i,-0.05-i*0.055)
			_seg(horn,start,bend,0.032-i*0.006,0.026-i*0.006,7,gold,true,light)
			if i<3:
				_seg(horn,bend,bend+Vector3(0.09*side,0.14,0.02),0.018,0.001,6,light)
			start = bend
		for i in 7:
			var p:= Vector3(side*(0.1+0.015*i),0.42-i*0.031,0.03)
			_seg(mantle,p,p+Vector3(0.18*side,-0.14,-0.18),0.066,0.008,6,light if i%2==0 else ink,true,gold,0.48)
		_seg(horn,Vector3(0.105*side,0.06,0.1),Vector3(0.025*side,0.02,0.16),0.019,0.011,5,Color("d9a4ff"))
	r.joints.head.add_child(r._mesh_node(horn))
	r.joints.spine.add_child(r._mesh_node(mantle))
	var tail:= _k()
	var a:= Vector3.ZERO
	for i in 16:
		var t:= (i+1.0)/16.0
		var p:= Vector3(sin(t*4)*0.27,0.5*t*t-0.1*sin(t*PI),-1.15*t)
		_seg(tail,a,p,0.068-0.032*t,0.064-0.032*t,9,ink if i%3 else gold)
		a = p
	tail.sphere(MeshKit.t(a),0.065,12,8,light,Vector3(1.0,1.35,0.84))
	var pivot:= Node3D.new()
	r.joints.hips.add_child(pivot)
	pivot.add_child(r._mesh_node(tail))
	r.extras.serpent = pivot
	return r

