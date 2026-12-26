class_name Viewmodel
extends Node3D
const UroForm:=preload("res://scripts/uro_form.gd")
const FINGER_X:= [0.027, 0.009, -0.009, -0.027]
const FINGER_L:= [[0.042, 0.034], [0.046, 0.036], [0.043, 0.034], [0.034, 0.028]]
const FINGER_FAN:= [1.5, 0.5, -0.5, -1.5]
const SHAPES:= {
	"relax": [[0.25, 0.15, 0.2, 0.28, 0.35], 0.05, ""],
	"fist": [[0.9, 1.0, 1.0, 1.0, 1.0], 0.0, ""],
	"palm": [[0.0, 0.0, 0.0, 0.0, 0.0], 0.12, ""],
	"claw": [[0.35, 0.5, 0.5, 0.5, 0.5], 0.22, ""],
	"cup": [[0.3, 0.3, 0.3, 0.3, 0.3], 0.06, ""],
	"point": [[0.7, 0.0, 1.0, 1.0, 1.0], 0.0, ""],
	"gun": [[0.0, 0.0, 0.0, 1.0, 1.0], 0.0, "together"],
	"peace": [[0.85, 0.0, 0.0, 1.0, 1.0], 0.0, "v"],
	"cross": [[0.85, 0.0, 0.0, 1.0, 1.0], 0.0, "cross"],
}
const PALM:= Vector3(0, 0, -0.425)
const GESTURE_DUR:= {"block": 0.5, "victory": 4.0, "beckon": 1.8, "peace": 1.5, "temple": 1.3}
var arm_l: Node3D
var arm_r: Node3D
var glow_l: MeshInstance3D
var glow_r: MeshInstance3D
var _mi_l: MeshInstance3D
var _mi_r: MeshInstance3D
var _meshes:= {}
var _gl_mat: StandardMaterial3D
var _gr_mat: StandardMaterial3D
var mat: Material
var _mat_l: Material
var _mat_r: Material
var _bob:= 0.0
var _kick:= 0.0
var _gest:= ""
var _gest_t:= 0.0
var _gest_dur:= 0.0
var _idle_t:= 0.0
var _burn_t:= 0.0
var _clock:= 0.0
var _was_air:= false
var _land_dip:= 0.0
var _shape_l:= ""
var _shape_r:= ""
var kit:= "gojo"
var weapon: MeshInstance3D
var sword: MeshInstance3D
var sword_on:= false
var style:= "fist"
const ARMS:= {
	"mai":[Color("272e50"),Color("323855"),Color("f4d5bf"),0.92],
	"utahime":[Color("edeae7"),Color("f6f3eb"),Color("f7d5bd"),0.93],
	"naoya":[Color("223649"),Color("e7ebe6"),Color("f4ccaf"),1.0],
	"gojo_school":[Color("292f46"),Color("252e45"),Color("f3d7c7"),1.0],
	"choso":[Color("eeeae3"),Color("cfcbd0"),Color("eddaca"),0.98],
	"nanami":[Color("d3c7bd"),Color("2e5676"),Color("f1cead"),1.0],
	"miwa":[Color("24273f"),Color("fff5ee"),Color("ffdfcb"),0.75],
	"miwa_grad":[Color("263a48"),Color("f9f1e7"),Color("ffdfcb"),0.75],
	"uro":[Color("a4edff"),Color("302430"),Color("ffe3d7"),0.91],
	"ryu":[Color("24242c"),Color("fffdf8"),Color("ecc2a1"),1.13],
	"kurourushi":[Color("1c181b"),Color("43242a"),Color("342023"),1.01],
	"mahoraga":[Color("b7cfc3"),Color("73694e"),Color("d5e3dc"),1.16],
	"shoko":[Color("22253f"),Color("25263e"),Color("ffdfcb"),0.91],
	"inumaki":[Color("23233d"),Color("587688"),Color("f2d4c2"),0.94],
	"yutajo": [Color("242737"), Color("c9c4bb"), Color(0.93,0.78,0.68),1.0],
	"gojo": [Color("20283e"), Color("2b3550"), Color(0.92, 0.776, 0.682), 1.0],
	"yuji": [Color("1f2536"), Color("2a3247"), Color(0.93, 0.77, 0.66), 1.04],
	"yuta": [Color("e8eaf0"), Color("cdd1db"), Color(0.93, 0.79, 0.7), 1.0],
	"kashimo": [Color("d9dee6"), Color("b4bbc8"), Color(0.93, 0.78, 0.68), 1.0],
	"higuruma": [Color("2a2d36"), Color("ecebe8"), Color(0.9, 0.75, 0.65), 1.0],
	"maki": [Color("1d2230"), Color("272e40"), Color(0.93, 0.78, 0.68), 0.94],
	"todo": [Color(0.85, 0.66, 0.52), Color(0.8, 0.62, 0.49), Color(0.85, 0.66, 0.52), 1.15],
	"sukuna_yuji": [Color(0.93, 0.77, 0.66), Color("1d0d12"), Color(0.93, 0.77, 0.66), 1.03],
	"sukuna_megumi": [Color("e3e0d6"), Color("1d0d12"), Color(0.92, 0.776, 0.682), 1.04],
	"sukuna_true": [Color(0.91, 0.75, 0.64), Color("1d0d12"), Color(0.91, 0.75, 0.64), 1.15],
	"megumi": [Color("1d2232"), Color("283045"), Color(0.92, 0.78, 0.67), 0.98],
	"angel": [Color("eeeef2"), Color("d9b44a"), Color(0.94, 0.8, 0.71), 0.9],
	"toji": [Color(0.89, 0.74, 0.62), Color(0.89, 0.74, 0.62), Color(0.89, 0.74, 0.62), 1.18],
}
var lower_l: MeshInstance3D
var lower_r: MeshInstance3D
var _fuga_arrow: MeshInstance3D
var _fuga_bow: MeshInstance3D
var _fa_mat: StandardMaterial3D
var _fb_mat: StandardMaterial3D
func build(per_vertex: bool, kit_name:= "gojo") -> void:
	kit = kit_name if ARMS.has(kit_name) else "gojo"
	style = Kits.STYLE.get(kit, "fist")
	mat = Rig.make_material(per_vertex, 0.0035)
	var cached:= MeshKit.group("arms_"+kit)
	for side_key in ["L", "R"]:
		var side:= 1.0 if side_key=="L" else -1.0
		for s: String in SHAPES:
			var key:= "%s:%s" % [side_key,s]
			var mesh:= cached.get(key) as ArrayMesh
			if mesh==null:
				mesh = _arm_mesh(side,s)
				if MeshKit.bake_mode:
					var indexed:= SurfaceTool.new()
					indexed.create_from(mesh,0)
					indexed.index()
					mesh = indexed.commit()
			_meshes[key] = mesh
	MeshKit.bake_group("arms_"+kit,_meshes)
	arm_l = Node3D.new()
	arm_r = Node3D.new()
	_mat_l = mat.duplicate()
	_mat_r = mat.duplicate()
	_mi_l = _arm_node(arm_l, _mat_l)
	_mi_r = _arm_node(arm_r, _mat_r)
	_gl_mat = Fx.add_material(Color(0.3, 0.6, 1.0, 0.0))
	_gr_mat = Fx.add_material(Color(1.0, 0.25, 0.15, 0.0))
	var sm:= MeshKit.baked("vm_glow")
	if sm == null:
		sm = MeshKit.bake("vm_glow", MeshKit.new().sphere(Transform3D(), 1.0, 10, 7, Color.WHITE).commit())
	glow_l = _glow(sm, _gl_mat, arm_l)
	glow_r = _glow(sm, _gr_mat, arm_r)
	if kit.begins_with("sukuna"):
		var am:= MeshKit.baked("fx_arrow")
		var bm:= MeshKit.baked("fx_fuga_bow")
		if am != null:
			_fa_mat = Fx.add_material(Color(1.0, 0.76, 0.24, 0.96))
			_fuga_arrow = MeshInstance3D.new()
			_fuga_arrow.mesh = am
			_fuga_arrow.material_override = _fa_mat
			_fuga_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_fuga_arrow.visible = false
			add_child(_fuga_arrow)
		if bm != null:
			_fb_mat = Fx.add_material(Color(1.0, 0.58, 0.14, 0.88))
			_fuga_bow = MeshInstance3D.new()
			_fuga_bow.mesh = bm
			_fuga_bow.material_override = _fb_mat
			_fuga_bow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_fuga_bow.visible = false
			add_child(_fuga_bow)
	_set_shape(true, "relax")
	_set_shape(false, "relax")
	if kit == "sukuna_true":
		for side2 in [1.0, -1.0]:
			var lm:= MeshInstance3D.new()
			lm.mesh = _meshes["%s:relax" % ("L" if side2 > 0.0 else "R")]
			lm.material_override = _mat_l if side2 > 0.0 else _mat_r
			lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lm.position = Vector3(-0.1 * side2, -0.11, 0.07)
			lm.rotation = Vector3(0.08, 0.22 * side2, 0.2 * side2)
			(arm_l if side2 > 0.0 else arm_r).add_child(lm)
			if side2 > 0.0:
				lower_l = lm
			else:
				lower_r = lm
	if kit in ["nanami","mai","mahoraga", "miwa","miwa_grad", "yuta", "maki", "kashimo", "higuruma", "toji", "kurourushi"]:
		var wk:= "vm_w_" + Kits.model_of(kit)
		var wm:= MeshKit.baked(wk)
		weapon = MeshInstance3D.new()
		weapon.mesh = wm if wm != null else MeshKit.bake(wk, _weapon_mesh())
		weapon.material_override = mat
		weapon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		weapon.position = Vector3.ZERO if kit=="mahoraga" else PALM
		arm_r.add_child(weapon)
	if kit == "higuruma":
		var sm2:= MeshKit.baked("vm_w_sword")
		sword = MeshInstance3D.new()
		sword.mesh = sm2 if sm2 != null else MeshKit.bake("vm_w_sword", _sword_mesh())
		sword.material_override = mat
		sword.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sword.position = PALM
		sword.visible = false
		arm_r.add_child(sword)
func set_sword(on: bool) -> void:
	sword_on = on
	if sword != null:
		sword.visible = on
		if weapon != null:
			weapon.visible = not on
func _sword_mesh() -> ArrayMesh:
	var k:= MeshKit.character()
	var d:= Vector3(-0.15, 0.3, -0.94).normalized()
	var gold:= Color("e0ba56")
	var beam:= Color(1.18, 1.08, 0.72, 0.0)
	var core:= Color(1.25, 1.22, 1.05, 0.0)
	Rig._seg(k, - d * 0.18, d * 0.03, 0.017, 0.018, 8, Color("2a2420"), true, Color("181412"))
	k.sphere(MeshKit.t(- d * 0.18), 0.022, 8, 6, gold)
	Rig._seg(k, Vector3(-0.105, 0, 0) + d * 0.04, Vector3(0.105, 0, 0) + d * 0.04, 0.014, 0.014, 8, gold)
	k.sphere(MeshKit.t(d * 0.04), 0.024, 8, 6, beam)
	# Luminous Executioner's Sword radiant cross-blade & white-hot core
	Rig._seg(k, d * 0.05, d * 0.72, 0.030, 0.022, 6, beam, false, core, 0.24)
	Rig._seg(k, d * 0.72, d * 1.04, 0.022, 0.002, 6, core, true, Color(1.3, 1.25, 1.1, 0.0), 0.22)
	Rig._seg(k, d * 0.06, d * 0.98, 0.011, 0.002, 6, core, true, Color(1.35, 1.32, 1.15, 0.0), 0.45)
	return k.commit()
func _weapon_mesh() -> ArrayMesh:
	var k:= MeshKit.character()
	var d:= Vector3(-0.15, 0.3, -0.94).normalized()
	if kit=="nanami":return Rig.Nanami.cleaver(Vector3.ZERO,d)
	var right_b:= d.cross(Vector3.UP).normalized()
	var up_b:= right_b.cross(d).normalized()
	match kit:
		"mai":
			Rig.revolver(k,Vector3.ZERO,d)
		"mahoraga":
			var ridge:= Vector3(0.048,0.054,-0.245)
			var tip:= Vector3(0.052,0.092,-0.93)
			Rig._seg(k,ridge,tip,0.047,0.001,4,Color("dae4cc"),true,Color("fffce9"),0.37)
			Rig._seg(k,ridge+Vector3.UP*0.017,tip,0.009,0.0005,5,Color("a1bfae"))
			Rig._seg(k,ridge+Vector3.LEFT*0.065,ridge+Vector3.RIGHT*0.065,0.012,0.012,8,Color("ba9348"))
		"kurourushi":
			Rig.fester_blade(k,Vector3.ZERO,d)
		"miwa","miwa_grad", "yuta", "maki":
			var blade:= Color("ecf0f8")
			var grip_c:= Color("1c1c26") if kit == "yuta" else Color("4a2e2e")
			var tsuba_c:= Color("8a7640") if kit == "yuta" else Color("2b2b2b")
			Rig._seg(k, - d * 0.19, d * 0.03, 0.014, 0.015, 8, grip_c, true, grip_c.darkened(0.28))
			k.sphere(MeshKit.t(- d * 0.19), 0.016, 8, 6, tsuba_c)
			for ri in 4:
				var rp:= - d * (0.15 - ri * 0.045)
				Rig._seg(k, rp, rp + d * 0.014, 0.016, 0.016, 8, grip_c.lightened(0.18), false)
			if kit == "maki":
				# Signature white furry/fluffy tsuba guard for Maki's Split Soul Katana
				var fur:= Color("f4f2ee"); var fur2:= Color("d6d2cc")
				for fi in 10:
					var ang:= TAU * fi / 10.0
					var off:= (right_b * cos(ang) + up_b * sin(ang)) * 0.025
					k.sphere(MeshKit.t(d * 0.042 + off), 0.016, 7, 5, fur if fi % 2 == 0 else fur2)
				k.sphere(MeshKit.t(d * 0.042), 0.020, 8, 6, fur2)
			else:
				k.cyl(Transform3D(Basis.looking_at(d, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), d * 0.04), 0.030, 0.030, 0.010, 12, tsuba_c)
			Rig._seg(k, d * 0.048, d * 0.072, 0.014, 0.013, 6, Color("cca854"), true, Color("9a7a34"), 0.55)
			var mid_p:= d * 0.44 + up_b * 0.010
			var tip_p:= d * 0.78 + up_b * 0.028
			Rig._seg(k, d * 0.07, mid_p, 0.013, 0.011, 6, blade.darkened(0.14), false, blade, 0.28)
			Rig._seg(k, mid_p, tip_p, 0.011, 0.002, 6, blade, true, blade.lightened(0.35), 0.25)
			Rig._seg(k, d * 0.072 - up_b * 0.007, mid_p - up_b * 0.006, 0.0038, 0.0034, 4, Color(1.0, 1.0, 1.05, 0.0), false, Color(1.0, 1.0, 1.05, 0.0), 0.35)
			Rig._seg(k, mid_p - up_b * 0.006, tip_p, 0.0034, 0.001, 4, Color(1.0, 1.0, 1.05, 0.0), true, Color(1.0, 1.0, 1.05, 0.0), 0.35)
		"kashimo":
			var ds:= Vector3(-0.25, 0.12, -0.96).normalized()
			Rig._seg(k, - ds * 0.26, ds * 1.08, 0.0135, 0.0135, 10, Color("242834"), true, Color("323848"))
			for x in [-0.20, 0.38, 0.82, 1.02]:
				Rig._seg(k, ds * (x - 0.018), ds * (x + 0.018), 0.017, 0.017, 10, Color("d4ac4c"), false)
			for x in [-0.24, 1.06]:
				Rig._seg(k, ds * (x - 0.010), ds * (x + 0.010), 0.0155, 0.0155, 10, Color(0.55, 0.98, 1.15, 0.0), false)
		"higuruma":
			var wood:= Color("6e4424"); var wood2:= Color("472b15"); var brass:= Color("d8b24c")
			var dg:= Vector3(-0.1, 0.45, -0.89).normalized()
			Rig._seg(k, - dg * 0.06, dg * 0.28, 0.013, 0.0115, 10, wood, true, wood2)
			k.sphere(MeshKit.t(- dg * 0.06), 0.016, 8, 6, brass)
			k.cyl(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), dg * 0.30 + Vector3(0.09, 0, 0)), 0.044, 0.044, 0.18, 14, wood, true, wood2)
			k.cyl(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), dg * 0.30 + Vector3(0.082, 0, 0)), 0.0465, 0.0465, 0.016, 14, brass, false)
			k.cyl(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), dg * 0.30 + Vector3(-0.066, 0, 0)), 0.0465, 0.0465, 0.016, 14, brass, false)
		"toji":
			var red:= Color("a22820")
			var gold:= Color("d8b04c")
			var dt:= Vector3(0.12, 0.3, -0.95).normalized()
			var p1:= dt * 0.34
			var p2:= p1 + Vector3(0.1, -0.4, 0.06)
			var p3:= p2 + Vector3(0.02, -0.34, 0.1)
			var d12:= (p2 - p1).normalized()
			var d23:= (p3 - p2).normalized()
			Rig._seg(k, - dt * 0.06, p1 - dt * 0.015, 0.015, 0.015, 10, red, true, red.darkened(0.28))
			Rig._seg(k, p1 + d12 * 0.03, p2 - d12 * 0.015, 0.015, 0.015, 10, red, true, red.darkened(0.28))
			Rig._seg(k, p2 + d23 * 0.03, p3, 0.015, 0.015, 10, red, true, red.darkened(0.28))
			for q: Vector3 in [- dt * 0.06, p1 - dt * 0.01, p1 + d12 * 0.025, p2 - d12 * 0.01, p2 + d23 * 0.025, p3]:
				k.sphere(MeshKit.t(q), 0.019, 10, 6, gold)
			Rig._seg(k, p1 - dt * 0.01, p1 + d12 * 0.025, 0.0085, 0.0085, 8, Color("f0cf72"))
			Rig._seg(k, p2 - d12 * 0.01, p2 + d23 * 0.025, 0.0085, 0.0085, 8, Color("f0cf72"))
	return k.commit()
func _arm_node(n: Node3D, m: Material) -> MeshInstance3D:
	var mi:= MeshInstance3D.new()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	add_child(n)
	return mi
func wound(side: String, k: float) -> void:
	var m: Material = _mat_l if side == "l" else _mat_r
	k = clampf(k, 0.0, 1.0)
	if m is ShaderMaterial:
		(m as ShaderMaterial).set_shader_parameter("wound", k)
	elif m is StandardMaterial3D:
		(m as StandardMaterial3D).albedo_color = Color(1, 1, 1).lerp(Color(0.78, 0.22, 0.2), k)
	if side == "l":
		wound_l = k
	else:
		wound_r = k
var wound_l:= 0.0
var wound_r:= 0.0
func _glow(sm: Mesh, m: Material, parent: Node3D) -> MeshInstance3D:
	var g:= MeshInstance3D.new()
	g.mesh = sm
	g.material_override = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(g)
	return g
func dress(arms:Dictionary) -> void:
	if arms.is_empty():return
	_meshes=arms
	_mi_l.mesh=arms["L:"+_shape_l]
	_mi_r.mesh=arms["R:"+_shape_r]
	if lower_l: lower_l.mesh=arms["L:relax"]
	if lower_r: lower_r.mesh=arms["R:relax"]

func equip(key:String,armed:bool,attack:String) -> void:
	style=attack
	if weapon:
		weapon.free()
		weapon=null
	if armed:
		weapon=MeshInstance3D.new()
		weapon.mesh=MeshKit.baked("vm_w_"+key)
		weapon.material_override=mat
		weapon.position=Vector3.ZERO if key=="mahoraga" else PALM
		arm_r.add_child(weapon)
	if sword: sword.visible=sword_on and key=="higuruma"

func bare_arms() -> Dictionary:
	var pieces:={}
	for s:String in SHAPES:
		pieces["L:"+s]=_arm_mesh(1.0,s,true)
		pieces["R:"+s]=_arm_mesh(-1.0,s,true)
	return pieces

func _arm_mesh(side: float, shape: String, plain:=false) -> ArrayMesh:
	var aspec: Array = ARMS[kit]
	var navy: Color = aspec[0]; var cuff: Color = aspec[1]
	var sk: Color = aspec[2]
	var skin:= Color(sk.r, sk.g, sk.b, 0.6); var skin2:= Color(sk.r * 0.935, sk.g * 0.915, sk.b * 0.91, 0.6)
	if kit == "gojo":
		skin2 = Color(0.86, 0.71, 0.62, 0.6)
	var aw: float = aspec[3]
	if not plain and kit == "todo" and side > 0.0:
		return _vibraslap_arm(navy)
	var spec: Array = SHAPES[shape]
	var curl: Array = spec[0]
	var fan: float = spec[1]
	var special: String = spec[2]
	var k:= MeshKit.character()
	var detail:=UroForm.Detail.new() if kit in ["uro","miwa","miwa_grad","shoko"] else null
	var to_fwd:= Basis(Vector3.RIGHT, - PI * 0.5)
	var bare:= plain or kit in ["uro","mahoraga","yutajo", "todo", "sukuna_true", "sukuna_yuji", "toji"]
	if bare:
		k.cyl(Transform3D(to_fwd,Vector3.ZERO),0.059*aw,0.061*aw,0.098,18,skin)
		k.cyl(Transform3D(to_fwd,Vector3(0,0,-0.098)),0.061*aw,0.034*aw,0.26,18,skin,false,skin2)
		for i in [-1.0,1.0]:
			Rig._seg(k,Vector3(0.019*i,0.046*aw,-0.17),Vector3(0.012*i,0.029*aw,-0.36),0.008,0.004,7,skin)
	else:
		k.cyl(Transform3D(to_fwd,Vector3.ZERO),0.055*aw,0.048*aw,0.33,18,navy)
		for i in 3:
			var z:= -0.25-i*0.024
			k.cyl(Transform3D(to_fwd*Basis(Vector3.RIGHT,0.11 if i%2 == 0 else -0.11),Vector3(0,0,z)),0.050*aw,0.053*aw,0.008,16,navy.lightened(0.058),false)
	if not plain and kit=="mahoraga":
		for i in 7:
			var off:= -0.193-0.021*i
			var wide:= 0.064-0.003*i
			k.cyl(Transform3D(to_fwd*Basis(Vector3.RIGHT,0.13 if i%2==0 else -0.09),Vector3(0,0,off)),wide,wide-0.002,0.025,14,Color("dfd9c3") if i%2 else Color("abae98"),false)
		for i in 2:
			k.cyl(Transform3D(to_fwd,Vector3(0,0,-0.17-0.178*i)),0.07-0.025*i,0.069-0.025*i,0.014,16,Color("b98e45"),false)

	if plain:
		pass
	elif kit=="uro":
		k.cyl(Transform3D(to_fwd,Vector3(0,0,-0.312)),0.042,0.042,0.026,14,cuff)
	elif kit=="ryu":
		Rig.fur_ring(k,Vector3(0,0,-0.31),to_fwd,0.054,0.052,12)
	elif kit=="choso":
		k.cyl(Transform3D(to_fwd,Vector3(0,0,-0.02)),0.067,0.082,0.25,16,navy)
	if not bare:
		k.cyl(Transform3D(to_fwd, Vector3(0, 0, -0.31)), 0.051 * aw, 0.05 * aw, 0.04, 18, cuff)
		k.cyl(Transform3D(to_fwd,Vector3(0,0,-0.344)),0.0508*aw,0.0508*aw,0.0035,18,cuff.lightened(0.18),false)
	k.cyl(Transform3D(to_fwd, Vector3(0, 0, -0.35)), 0.027, 0.03, 0.04, 10, Color("8c1a24") if kit == "yuji" else skin2)
	if not plain and kit == "yuji":
		# Shinjuku Awakened Yuji crimson Death-Painting / Cursed-Tool forearm gauntlets & dorsal fin ridge
		var g_red:= Color("9c1d28"); var g_dark:= Color("4c0d14")
		k.cyl(Transform3D(to_fwd, Vector3(0, 0, -0.21)), 0.054 * aw, 0.038 * aw, 0.16, 16, g_red, false, g_dark)
		Rig._seg(k, Vector3(-0.012 * side, 0.054 * aw, -0.20), Vector3(-0.006 * side, 0.038 * aw, -0.37), 0.010, 0.004, 6, g_dark, true, g_red.lightened(0.16))
	if kit in ["sukuna_yuji", "sukuna_true"]:
		for z: float in [-0.25, -0.2, -0.12]:
			var rr:= (0.0725 + 0.104 * z) * aw
			k.cyl(Transform3D(to_fwd, Vector3(0, 0, z)), rr, rr, 0.012, 12, Color("1d0d12"))
	var palm_c:= Color("961c26", 0.5) if kit == "yuji" else skin
	k.sphere(Transform3D(Basis(), PALM + Vector3(0, 0, 0.004)), 0.044, 12, 8, palm_c, Vector3(0.95, 0.36, 1.0))
	k.sphere(Transform3D(Basis(), PALM + Vector3(0, -0.002, 0.03)), 0.03, 10, 7, palm_c, Vector3(1.0, 0.5, 0.8))
	for i in 4:
		var yaw:= - fan * float(FINGER_FAN[i]) * side
		var lift:= 0.0
		match special:
			"v":
				if i == 0: yaw = -0.24 * side
				if i == 1: yaw = 0.2 * side
			"together":
				if i == 0: yaw = 0.05 * side
				if i == 1: yaw = -0.05 * side
			"cross":
				if i == 0: yaw = 0.12 * side
				if i == 1:
					yaw = -0.34 * side
					lift = 0.013
		var c: float = curl[i + 1]
		var base:= Vector3(float(FINGER_X[i]) * side, lift, -0.46)
		var lens: Array = FINGER_L[i]
		_finger(k, base, Basis(Vector3.UP, yaw), c, lens[0], lens[1], 0.0165, palm_c, Color("6e121b", 0.5) if kit == "yuji" else skin2,detail)
		if kit in ["yuta", "yutajo"] and side > 0.0 and i == 2:
			var axis:= Basis(Vector3.UP,yaw) * Basis(Vector3.RIGHT,-c*1.45) * Vector3.FORWARD
			Rig._seg(k,base+axis*0.009,base+axis*0.017,0.0107,0.0107,16,Color("dce2ee",0.25))
			k.sphere(MeshKit.t(base+axis*0.013+Vector3(0,0.009,0)),0.0045,10,7,Color("5772a6",0.2))
	var tc: float = curl[0]
	var tb:= Basis(Vector3.UP, lerpf(-0.6, 1.3, tc) * side) * Basis(Vector3.FORWARD, 0.5 * side) * Basis(Vector3.RIGHT, -0.35 * tc)
	if special == "together":
		tb = Basis(Vector3.UP, -0.2 * side) * Basis(Vector3.RIGHT, 0.6)
	_finger(k, Vector3(0.04 * side, -0.004, -0.4), tb, tc * 0.6, 0.039, 0.033, 0.021, palm_c, Color("6e121b", 0.5) if kit == "yuji" else skin2,detail)
	return detail.finish(k.commit()) if detail else k.commit()
func _vibraslap_arm(skin: Color) -> ArrayMesh:
	var k:= MeshKit.character()
	var to_fwd:= Basis(Vector3.RIGHT, - PI * 0.5)
	k.cyl(Transform3D(to_fwd, Vector3.ZERO), 0.062, 0.054, 0.33, 14, Color(skin.r, skin.g, skin.b, 0.6))
	k.cyl(Transform3D(to_fwd, Vector3(0, 0, -0.32)), 0.048, 0.045, 0.055, 14, Color("242228"))
	k.cyl(Transform3D(to_fwd, Vector3(0, 0, -0.315)), 0.050, 0.050, 0.012, 14, Color("8a6a42"))
	Rig._seg(k, Vector3(0, 0, -0.37), Vector3(0, 0.022, -0.465), 0.0068, 0.0068, 8, Color("d4d8e0"))
	Rig._seg(k, Vector3(0, 0.022, -0.465), Vector3(0, 0.072, -0.42), 0.0068, 0.0068, 8, Color("d4d8e0"))
	k.sphere(MeshKit.t(Vector3(0, 0.080, -0.415)), 0.022, 12, 8, Color("9a6230"))
	k.box(MeshKit.t(Vector3(0, -0.006, -0.472)), Vector3(0.044, 0.038, 0.064), Color("6b4526"))
	k.box(MeshKit.t(Vector3(0, -0.006, -0.506)), Vector3(0.030, 0.024, 0.005), Color("28180e", 0.0))
	return k.commit()
func _finger(k: MeshKit, base: Vector3, root: Basis, c: float, l1: float, l2: float, w: float, col: Color, col2: Color, detail: UroForm.Detail=null) -> void:
	var b1:= root * Basis(Vector3.RIGHT, - c * 1.45)
	var d1:= b1 * Vector3(0, 0, -1)
	var j:= base + d1 * l1
	var b2:= root * Basis(Vector3.RIGHT, - c * 2.48)
	var d2:= b2 * Vector3(0, 0, -1)
	var mid:= j + d2*l2*0.55
	var tip_basis:= root * Basis(Vector3.RIGHT, -c * 3.34)
	var tip:= mid + tip_basis * Vector3.FORWARD * l2 * 0.45
	if detail:
		var scale:=1.0/UroForm.UNIT
		var curve:=PackedVector3Array([(base-d1*w*0.39)*scale,j*scale,mid*scale,(tip+tip_basis*Vector3.FORWARD*w*0.39)*scale])
		UroForm.digit(detail,curve,w*0.50*scale,b1.y,false,true)
		return
	k.sphere(Transform3D(Basis(), base), w * 0.56, 8, 6, col)
	Rig._seg(k, base, j, w * 0.55, w * 0.5, 8, col, false)
	k.sphere(Transform3D(Basis(), j), w * 0.5, 8, 6, col)
	Rig._seg(k,j,mid,w*0.5,w*0.445,10,col,false,col2)
	k.sphere(Transform3D(b2,mid),w*0.452,9,6,col2)
	Rig._seg(k,mid,tip,w*0.45,w*0.388,10,col,false)
	k.sphere(Transform3D(tip_basis,tip),w*0.39,10,6,col)
	# Nail bed, free edge and a shallow crease over the middle joint.
	var nail:= Color("2b1620",0.04) if kit.begins_with("sukuna") or kit=="yuji" else Color("f2d0bd",0.02)
	if kit=="kurourushi":
		nail = Color("651d26",0.04)
	var knuckle:= b1.slerp(b2,0.5)
	k.sphere(Transform3D(knuckle,j+knuckle.y*w*0.48),w,8,5,col2,Vector3(0.31,0.045,0.06))
	var rim:= tip+tip_basis*Vector3(0,w*0.344,-w*0.076)
	k.sphere(Transform3D(tip_basis,rim),w,10,5,nail.lightened(0.12),Vector3(0.228,0.063,0.145))
	k.sphere(Transform3D(tip_basis,tip + tip_basis*Vector3(0,w*0.367,w*0.23)),w,10,6,nail,Vector3(0.29,0.07,0.42))
func _set_shape(left: bool, s: String) -> void:
	if left:
		if s != _shape_l:
			_shape_l = s
			_mi_l.mesh = _meshes["L:" + s]
	elif s != _shape_r:
		_shape_r = s
		_mi_r.mesh = _meshes["R:" + s]
func gesture(name: String, dur:= -1.0) -> void:
	if _gest == name and _gest_t < _gest_dur * 0.6:
		return
	_gest = name
	_gest_t = 0.0
	_gest_dur = dur if dur > 0.0 else float(GESTURE_DUR.get(name, 1.0))
func current_gesture() -> String:
	return _gest
func _place(arm: Node3D, hand: Vector3, rot: Vector3, k: float) -> void:
	var b:= Basis.from_euler(rot)
	arm.position = arm.position.lerp(hand - b * PALM, k)
	arm.quaternion = arm.quaternion.slerp(b.get_rotation_quaternion(), k).normalized()
static func _jab_ext(t: float, hit: float) -> float:
	var a:= maxf(0.02, hit * 0.34)
	if t < a:
		return -0.22 * smoothstep(0.0, a, t)
	if t < hit:
		var k:= clampf((t - a) / (hit - a), 0.0, 1.0)
		return -0.22 + 1.3 * k * k * (3.0 - 2.0 * k)
	if t < hit + 0.03:
		return 1.08 - 0.08 * (t - hit) / 0.03
	var k2:= clampf((t - hit - 0.03) / 0.18, 0.0, 1.0)
	return 1.0 - k2 * k2 * (3.0 - 2.0 * k2)
static func _aim_rot(dir: Vector3, roll:= 0.0) -> Vector3:
	var e:= Basis.looking_at(dir.normalized(), Vector3.UP).get_euler()
	return Vector3(e.x, e.y, e.z + roll)
func update(dt: float, g: Gojo) -> void:
	visible = g.alive and not g.immobile
	if not visible:
		return
	_clock += dt
	var in_air:= g.air_last
	if _was_air and not in_air:
		_land_dip = 1.0
	_was_air = in_air
	_land_dip = maxf(0.0, _land_dip - dt * 5.5)
	var moving:= g.move_world.length()
	_bob += dt * (9.5 * moving + 1.6)
	var bob:= Vector3(sin(_bob) * 0.014 * moving, (-absf(cos(_bob)) * 0.018 + sin(_bob * 2.0) * 0.004) * moving + sin(_clock * 1.9) * 0.0045 - sin(_land_dip * PI) * 0.028, cos(_bob) * 0.006 * moving)
	var L:= Vector3(-0.2, -0.25, -0.4)
	var R:= Vector3(0.2, -0.25, -0.4)
	var rl:= Vector3(0.25, -0.25, 0.5)
	var rr:= Vector3(0.25, 0.25, -0.5)
	var sl:= "relax"
	var sr:= "relax"
	var speed:= 14.0
	var gl:= 0.0
	var gr:= 0.0
	var gl_at:= Vector3(0, -0.035, -0.45)
	var gr_at:= Vector3(0, -0.035, -0.45)
	var t:= g.action_t
	var act:= "domain" if g.seal and g.action in ["","blink"] else g.action
	if act=="vow_chant":
		act = "speech"
	if act.begins_with("sendai_"):
		var cast: Array = Kits.CASTS[kit][act.trim_prefix("sendai_")]
		act = cast[2]
		t *= 0.32/float(cast[0])
	if act.begins_with("wheel_"):
		act = g.action
	if act.begins_with("assist_"):
		act = ("heal" if act=="assist_sdomain" else "speech") if kit=="inumaki" else ("heal" if act=="assist_red" else "blue")
	if act == "" and g.repair_t >= 0.0:
		act = "repair"
		t = g.repair_t
	elif act == "" and g.heal_t >= 0.0:
		act = "heal"
		t = g.heal_t
	if act in ["", "blink"] and g.clash_hold != "":
		act = "clash"
	var tremor:= 0.0
	match act:
		"sfuga":
			var draw:= smoothstep(0.08, 0.60, t)
			var loose:= smoothstep(0.69, 0.76, t)
			# Stage 1: sandwich palms together at solar plexus -> Stage 2/3: thrust splayed left hand straight out, draw right fist back to cheek
			L = Vector3(-0.04 - 0.045 * draw - 0.02 * loose, -0.13 + 0.065 * draw + 0.025 * loose, -0.39 - 0.27 * draw - 0.03 * loose)
			R = Vector3(0.04 + 0.23 * draw + 0.08 * loose, -0.09 + 0.035 * draw + 0.02 * loose, -0.41 + 0.23 * draw - 0.04 * loose)
			rl = Vector3(1.08 + 0.22 * draw, -0.22 + 0.08 * draw, 0.92 - 0.62 * draw)
			rr = Vector3(0.96 - 0.32 * draw, -0.24 - 0.22 * draw + 0.35 * loose, -0.95 - 0.25 * draw)
			sl = "palm"
			sr = "palm" if (draw < 0.14 or loose > 0.05) else "fist"
			gl = (0.52 + 0.46 * draw) * (1.0 - loose)
			gr = (0.44 + 0.36 * draw) * (1.0 - loose)
			gl_at = Vector3(0.0, 0.02, -0.48)
			gr_at = Vector3(-0.02, 0.02, -0.45)
			tremor = 0.0045 * draw * (1.0 - loose)
			speed = 34.0
		"scleave","sdis","sworld":
			var cut_at:=0.12 if act=="scleave" else (0.06 if act=="sdis" else (0.30 if kit=="sukuna_true" else 1.0))
			if act == "sworld" and t < cut_at - 0.06:
				# Enmaten two-handed mudra during World Cutting Slash incantation
				L = Vector3(-0.055, -0.11, -0.36); R = Vector3(0.055, -0.11, -0.36)
				rl = Vector3(1.32, -0.22, 0.45); rr = Vector3(1.32, 0.22, -0.45)
				sl = "palm"; sr = "palm"
				gl = 0.55; gr = 0.55
				tremor = 0.003
				speed = 28.0
			else:
				var cut:=smoothstep(cut_at-0.05,cut_at+0.04,t)
				var back:=smoothstep(cut_at+0.04,cut_at+0.22,t)
				var amp:=1.0 if act!="sdis" else 0.52
				R=Vector3(0.25-amp*cut*0.42+0.18*back,-0.035-0.14*cut,-0.31-0.23*cut+0.15*back)
				rr=Vector3(0.48+0.58*cut,0.57-1.43*cut,-0.75+0.67*cut)
				L=Vector3(-0.18+0.12*cut,-0.17+0.08*cut,-0.36)
				sl="claw" if act=="sworld" else "fist"
				sr="point" if act in ["sdis", "sworld"] else "palm"
				speed=55
		"ladder":
			# Angel / Hana conjuring and sounding the golden Trumpet of Light with both hands
			var fire_l:= smoothstep(0.76, 0.86, t)
			L = Vector3(-0.055 - 0.14 * fire_l, -0.075 - 0.02 * fire_l, -0.32 - 0.14 * fire_l)
			R = Vector3(0.055 + 0.14 * fire_l, -0.065 - 0.02 * fire_l, -0.29 - 0.17 * fire_l)
			rl = Vector3(1.36 - 0.2 * fire_l, -0.26, 0.52 - 0.35 * fire_l)
			rr = Vector3(1.42 - 0.25 * fire_l, 0.26, -0.52 + 0.35 * fire_l)
			sl = "palm" if fire_l > 0.3 else "cup"
			sr = "palm" if fire_l > 0.3 else "cup"
			gl = 0.88 * (1.0 - 0.5 * fire_l)
			gr = gl
			tremor = 0.003
			speed = 28.0
		"dogs", "nue", "elephant", "smaho", "mahoraga":
			if act in ["smaho", "mahoraga"]:
				# Furube Yurayura: both arms extended forward, fists pressed horizontally knuckle-to-knuckle
				L = Vector3(-0.052, -0.09, -0.52); R = Vector3(0.052, -0.09, -0.52)
				rl = Vector3(0.25, -0.08, 1.48); rr = Vector3(0.25, 0.08, -1.48)
				sl = "fist"; sr = "fist"
			elif act == "nue":
				# Bird-wings crossed-wrists shadow puppet
				L = Vector3(0.025, -0.08, -0.40); R = Vector3(-0.025, -0.08, -0.42)
				rl = Vector3(1.25, 0.32, -0.42); rr = Vector3(1.25, -0.32, 0.42)
				sl = "palm"; sr = "palm"
			elif act == "elephant":
				# Max Elephant: left palm facing down, right hand stacked on top
				L = Vector3(-0.02, -0.14, -0.44); R = Vector3(0.01, -0.085, -0.43)
				rl = Vector3(0.18, -0.25, 0.05); rr = Vector3(0.22, 0.25, -0.05)
				sl = "claw"; sr = "palm"
			else:
				# Divine Dogs: wolf-head shadow puppet
				L = Vector3(-0.048, -0.11, -0.40); R = Vector3(0.048, -0.11, -0.40)
				rl = Vector3(1.28, -0.22, 0.36); rr = Vector3(1.28, 0.22, -0.36)
				sl = "peace"; sr = "peace"
			gl = 0.68; gr = 0.68
			speed = 36.0
		"spear", "chain", "lance":
			var th:= smoothstep(0.0, 0.14, t)
			R = Vector3(0.14 - 0.08 * th, -0.14 + 0.04 * th, -0.34 - 0.26 * th)
			rr = Vector3(0.22, 0.14 - 0.14 * th, -0.32)
			L = Vector3(-0.18, -0.21, -0.34)
			sr = "point" if act == "lance" else "fist"
			sl = "fist"
			gr = 0.75 if act == "lance" else 0.0
			speed = 54.0
		"wheel_blue":
			var swipe:= smoothstep(0.09,0.25,t)
			speed = 32
			R = Vector3(lerpf(0.32,-0.12,swipe),0.05-0.26*swipe,-0.48)
			rr = Vector3(0.4-0.62*swipe,-0.6+1.4*swipe,-0.9)
			sr = "fist"
			sl = "claw"
			gr = sin(PI*swipe)
		"wheel_red","wheel_purple":
			var impact:= 0.29 if act=="wheel_red" else 0.44
			var k:= smoothstep(0,impact*0.68,t)-1.24*smoothstep(impact-0.11,impact+0.045,t)
			speed = 28
			R = Vector3(0.16,-0.26+k*0.43,-0.45+k*0.08)
			L = Vector3(-0.16,R.y,R.z)
			rl = Vector3(0.7*k,-0.12,0.8)
			rr = Vector3(0.7*k,0.12,-0.8)
			sr = "fist"
			sl = "fist"
			gr = maxf(0,k)
			gl = gr
		"atk" when style != "fist":
			var hit2: float = g.melee_hit(g.combo)["hit"]
			var e2:= clampf(_jab_ext(t, hit2), 0.0, 1.0)
			speed = 60.0
			var sw:= _swing(g.combo, e2)
			R = sw[0]; rr = sw[1]; sr = "fist"
			L = Vector3(-0.17, -0.2, -0.36); sl = "fist" if style == "staff" else "relax"
			if g.sword_t > 0.0 or g.bf_armed:
				gr = 0.8
				gr_at = Vector3(0, 0, -0.47)
		"atk":
			speed = 34.0
			var m: Dictionary = g.melee_hit(g.combo)
			var hit: float = m["hit"]
			var ext:= _jab_ext(t, hit)
			speed = 60.0
			match g.combo:
				0:
					R = Vector3(0.12 - 0.08 * ext, -0.18 + 0.04 * ext, -0.36 - 0.26 * ext); rr = Vector3(0.1, 0.12 - 0.1 * ext, -0.35 - 0.26 * maxf(0.0, ext)); sr = "fist"
					L = Vector3(-0.16, -0.2 + 0.015 * maxf(0.0, ext), -0.34 + 0.03 * maxf(0.0, ext)); sl = "fist"
				1:
					L = Vector3(-0.12 + 0.08 * ext, -0.18 + 0.04 * ext, -0.36 - 0.26 * ext); rl = Vector3(0.1, -0.12 + 0.1 * ext, 0.35 + 0.26 * maxf(0.0, ext)); sl = "fist"
					R = Vector3(0.16, -0.2 + 0.015 * maxf(0.0, ext), -0.34 + 0.03 * maxf(0.0, ext)); sr = "fist"
				2:
					R = Vector3(0.28 - 0.32 * ext, -0.14, -0.42 - 0.08 * ext); rr = Vector3(0.1, 0.9 - 1.2 * ext, -1.3); sr = "fist"
					L = Vector3(-0.16, -0.2, -0.34); sl = "fist"
				3:
					L = Vector3(-0.09, -0.08, -0.36 - 0.24 * ext); R = Vector3(0.09, -0.08, -0.36 - 0.24 * ext)
					rl = Vector3(1.35, -0.1, 0.15); rr = Vector3(1.35, 0.1, -0.15); sl = "palm"; sr = "palm"
			if g.bf_armed and ext > 0.5:
				gr = 0.9
				gr_at = Vector3(0, 0, -0.47)
		"blue", "blue_max":
			var big:= g.action == "blue_max"
			L = Vector3(-0.1, -0.1 + (0.04 if big else 0.0), -0.46 - (0.08 if big else 0.0))
			rl = Vector3(0.95 if big else 0.75, -0.25, 0.25)
			sl = "claw"
			gl = 0.6 + 0.3 * sin(t * 30.0)
			gl_at = Vector3(0, -0.07, -0.45)
			tremor = 0.004 if big else 0.0
		"red", "red_max":
			var big2:= g.action == "red_max"
			R = Vector3(0.1, -0.12 + (0.05 if big2 else 0.0), -0.44 - (0.06 if big2 else 0.0))
			rr = Vector3(0.25 if big2 else 0.12, 0.12, -0.15)
			sr = "point"
			gr = 0.6 + 0.3 * sin(t * 30.0)
			gr_at = Vector3(-0.027, 0.0, -0.56)
			tremor = 0.005 if big2 else 0.0
		"divergent", "flurry":
			var e3:= clampf(_jab_ext(t-mini(6,int(t/0.19))*0.19 if act=="flurry" else t,0.08 if act=="flurry" else 0.14),0.0,1.0)
			R = Vector3(0.12 - 0.08 * e3, -0.18 + 0.04 * e3, -0.36 - 0.28 * e3); rr = Vector3(0.1, 0.12 - 0.1 * e3, -0.35); sr = "fist"
			L = Vector3(-0.16, -0.2, -0.34); sl = "fist"
			if act=="flurry" and mini(6,int(t/0.19))%2==1:
				L=Vector3(-R.x,R.y,R.z)
				rl=Vector3(rr.x,-rr.y,-rr.z)
				R=Vector3(0.16,-0.18,-0.35)
				rr=Vector3(0.18,0.15,-0.35)
				gl=0.3
			else:
				gr = 0.7 if act == "divergent" else 0.3
			gr_at = Vector3(0, 0, -0.47)
			speed = 60.0
		"blood", "beam", "railgun":
			var fired2: bool = g._action_flags.has("fired")
			if act == "blood":
				# Choso/Yuji Piercing Blood: palms pressed flat together straight ahead aiming compressed blood jet
				L = Vector3(-0.032, -0.105, -0.46 - (0.08 if fired2 else 0.0))
				R = Vector3(0.032, -0.105, -0.46 - (0.08 if fired2 else 0.0))
				rl = Vector3(1.18, -0.18, 0.52); rr = Vector3(1.18, 0.18, -0.52)
			else:
				L = Vector3(-0.07, -0.12, -0.42 - (0.12 if fired2 else 0.0)); R = Vector3(0.07, -0.12, -0.42 - (0.12 if fired2 else 0.0))
				rl = Vector3(1.3, -0.1, 0.1); rr = Vector3(1.3, 0.1, -0.1)
			sl = "palm"; sr = "palm"
			gl = 0.9 if not fired2 else 0.3
			gr = gl
			gl_at = Vector3(-0.03, -0.03, -0.45)
			gr_at = Vector3(0.03, -0.03, -0.45)
			tremor = 0.004
		"ydis", "gavel_throw", "iai":
			var p2:= clampf(t / (0.18 if act == "iai" else 0.3), 0.0, 1.0)
			if act == "iai":
				# Maki Iaijutsu: low left-hip draw -> razor horizontal sweep
				R = Vector3(-0.18 + 0.52 * p2, -0.16 + 0.10 * p2, -0.38 - 0.12 * sin(p2 * PI))
				rr = Vector3(0.65, -0.85 + 1.75 * p2, -0.55)
				L = Vector3(-0.18, -0.19, -0.36); sl = "fist"; sr = "fist"
				speed = 58.0
			else:
				R = Vector3(0.3 - 0.45 * p2, -0.08, -0.42); rr = Vector3(1.0, 0.9 - 1.4 * p2, -1.3); sr = "palm" if act == "ydis" else "fist"
				speed = 45.0
			if act == "ydis":
				gr = 0.7
				gr_at = Vector3(0, 0, -0.5)
		"speech":
			L = Vector3(-0.05, -0.06, -0.24); rl = Vector3(1.1, 0.3, 0.5); sl = "relax"
			gl = 0.6
			gl_at = Vector3(0, 0.02, -0.45)
		"rika", "amber", "ambush":
			R = Vector3(0.1, -0.04, -0.46); rr = Vector3(1.3, 0.15, -0.1); sr = "palm" if act == "rika" else "fist"
			L = Vector3(-0.18, -0.2, -0.36); sl = "fist"
			gr = 0.8 if act != "ambush" else 0.0
			gl = 0.8 if act == "amber" else 0.0
			gr_at = Vector3(0, 0, -0.47)
			gl_at = Vector3(0, 0, -0.47)
			tremor = 0.006 if act == "amber" else 0.0
		"zap", "bolt":
			R = Vector3(0.1, -0.1, -0.5); rr = Vector3(0.15, 0.1, -0.12); sr = "point" if style == "fist" else "fist"
			gr = 0.9
			gr_at = Vector3(-0.027, 0.0, -0.56)
		"gavel_big":
			var p3:= clampf((t - 0.2) / 0.22, 0.0, 1.0)
			R = Vector3(0.12, 0.25 - 0.45 * p3, -0.32 - 0.15 * p3); rr = Vector3(1.9 - 1.8 * p3, 0.1, -0.1); sr = "fist"
			speed = 40.0
		"guard":
			L = Vector3(-0.08, -0.04, -0.38); R = Vector3(0.08, -0.02, -0.4)
			rl = Vector3(1.35, -0.6, 0.3); rr = Vector3(1.0, 0.7, -0.4); sl = "palm"; sr = "fist"
			tremor = 0.002
		"swap", "feint":
			var p4:= sin(PI * clampf(t / 0.14, 0.0, 1.0))
			if kit == "todo":
				# Todo slapping right hand onto his left-arm Vibraslap ball
				L = Vector3(-0.065, -0.135, -0.41)
				R = Vector3(0.20 - 0.22 * p4, -0.12 + 0.02 * p4, -0.40 - 0.03 * p4)
				rl = Vector3(1.18, -0.25, 0.42); rr = Vector3(1.28, 0.35 - 0.25 * p4, -0.65)
				sr = "palm"
			else:
				L = Vector3(-0.2 + 0.13 * p4, -0.14, -0.4); R = Vector3(0.2 - 0.13 * p4, -0.14, -0.4)
				rl = Vector3(1.3, -0.3, 0.6); rr = Vector3(1.3, 0.3, -0.6); sl = "palm"; sr = "palm"
			speed = 72.0
		"purple":
			var k:= clampf(t / (Gojo.PURPLE_CHARGE * 0.9), 0.0, 1.0)
			var fired: bool = g._action_flags.has("fired")
			L = Vector3(-0.28 + 0.2 * k, -0.17, -0.42); R = Vector3(0.28 - 0.2 * k, -0.17, -0.42)
			rl = Vector3(0.8, -0.3 + 0.2 * k, 0.4); rr = Vector3(0.2, 0.3 - 0.2 * k, -0.2)
			sl = "claw"; sr = "point"
			gl = 0.8
			gr = 0.8
			gl_at = Vector3(0, -0.07, -0.45)
			gr_at = Vector3(-0.027, 0.0, -0.56)
			if g.purple120:
				tremor = 0.007
			if fired:
				L = Vector3(-0.07, -0.1, -0.56); R = Vector3(0.07, -0.1, -0.56)
				rl = Vector3(1.3, -0.1, 0.1); rr = Vector3(1.3, 0.1, -0.1); sl = "palm"; sr = "palm"
				gl = 0.0
				gr = 0.0
		"domain", "clash":
			if kit == "higuruma":
				# Higuruma opens Deadly Sentencing by raising and slamming his gavel ("开庭!")
				var slam_p:= smoothstep(0.14, 0.30, t)
				R = Vector3(0.10, 0.22 - 0.38 * slam_p, -0.33 - 0.13 * slam_p)
				rr = Vector3(1.85 - 1.65 * slam_p, 0.12, -0.12)
				L = Vector3(-0.18, -0.24, -0.36)
				sr = "fist"; sl = "relax"
				speed = 42.0
			elif kit in ["gojo", "yutajo"]:
				# One-handed Taishakuten (Indra) mudra for Unlimited Void
				R = Vector3(0.06, -0.05, -0.3); rr = Vector3(1.4, 0.35, 0.55); sr = "cross"
				L = Vector3(-0.2, -0.26, -0.36); sl = "relax"
			else:
				# Two-handed canonical mudras: Sukuna Enmaten, Megumi Chimera Shadow Garden, Yuta Dakini-ten, Yuji Jizo
				L = Vector3(-0.048, -0.085, -0.34); R = Vector3(0.048, -0.085, -0.34)
				rl = Vector3(1.35, -0.24, 0.48); rr = Vector3(1.35, 0.24, -0.48)
				sl = "cross" if kit == "megumi" else "palm"
				sr = "cross" if kit == "megumi" else "palm"
				gl = 0.45; gr = 0.45
			tremor = 0.004 if act == "clash" else 0.0
		"heal":
			L = Vector3(-0.085, -0.17, -0.36); R = Vector3(0.085, -0.17, -0.36)
			rl = Vector3(0.6, -0.35, 1.35); rr = Vector3(0.6, 0.35, -1.35); sl = "cup"; sr = "cup"
			gl = 0.5
			gr = 0.5
			gl_at = Vector3(-0.03, -0.03, -0.43)
			gr_at = Vector3(0.03, -0.03, -0.43)
		"repair":
			R = Vector3(0.25, 0.0, -0.3); rr = _aim_rot(Vector3(-0.5, 0.78, 0.38), 1.2); sr = "gun"
			L = Vector3(-0.16, -0.22, -0.34); sl = "fist"
			gr = 0.4 + 0.4 * absf(sin(t * 12.0))
			gr_at = Vector3(0.0, 0.0, -0.53)
			tremor = 0.006
		"carry":
			L = Vector3(-0.24, 0.16, -0.5); R = Vector3(0.24, 0.16, -0.5)
			rl = Vector3(1.6, 0.2, -0.2); rr = Vector3(1.6, -0.2, 0.2); sl = "palm"; sr = "palm"
			tremor = 0.002
		"blink":
			var p:= clampf(t / 0.12, 0.0, 1.0)
			R = Vector3(0.3 - 0.4 * p, -0.12, -0.4); rr = Vector3(1.1, 0.9 - 1.2 * p, -1.4); sr = "palm"
			speed = 40.0
	if act=="" and g.land_left>0:
		var brace:=sin(PI*clampf(g.land_left/0.17,0.0,1.0))
		L+=Vector3(-0.06,-0.05,-0.085)*brace
		R+=Vector3(0.06,-0.045,-0.08)*brace
		rl.z+=0.4*brace
		rr.z-=0.4*brace
		speed=31
	elif act=="" and in_air and not g.flying:
		var rise:=clampf(g.vel.y/7.0,-1.0,1.0)
		L+=Vector3(-0.032,0.084*rise,-0.07*rise)
		R+=Vector3(0.035,-0.058*rise,0.04*rise)
		sl="palm" if rise<0 else "claw"
	if g.amber_t > 0.0:
		tremor = maxf(tremor, 0.002)
	if (g.sword_t > 0.0) != sword_on:
		set_sword(g.sword_t > 0.0)
	if g.flying and g.action == "" and (kit in ["gojo","yutajo"] or g.flight_hold or g.thrusting):
		L = Vector3(-0.27, -0.2, -0.36); R = Vector3(0.27, -0.2, -0.36)
		rl = Vector3(0.15, -0.6, 0.9); rr = Vector3(0.15, 0.6, -0.9); sl = "palm"; sr = "palm"
	if g.action == "" and moving < 0.2 and g.burnout <= 0.0 and not (g.flight_hold or g.thrusting):
		_idle_t += dt
	else:
		_idle_t = 0.0
	if _idle_t > 4.0 and _gest == "":
		if style == "fist":
			gesture("beckon" if randf() < 0.6 else "peace")
		_idle_t = -3.0
	if g.burnout > 0.0:
		tremor = maxf(tremor, 0.003)
		_burn_t += dt
		if _burn_t > 5.5 and g.action == "" and _gest == "":
			_burn_t = 0.0
			gesture("temple")
	if _gest != "":
		_gest_t += dt
		var free:= g.action in ["", "atk"] or (_gest == "victory" and g.action == "victory")
		if _gest_t >= _gest_dur:
			_gest = ""
		elif free:
			match _gest:
				"block":
					if g.action == "":
						L = Vector3(-0.11, -0.06, -0.42); rl = Vector3(1.35, -0.15, 0.15); sl = "palm"
						speed = 30.0
				"beckon":
					if g.action == "":
						R = Vector3(0.12, -0.13, -0.44); rr = Vector3(0.35, 0.15, PI - 0.2)
						sr = "claw" if fmod(_gest_t, 0.36) < 0.18 else "palm"
				"peace":
					if g.action == "":
						L = Vector3(-0.11, -0.04, -0.36); rl = Vector3(1.4, 0.2, -0.25); sl = "peace"
				"victory":
					R = Vector3(0.1, -0.03, -0.38); rr = Vector3(1.4, -0.15, 0.2); sr = "peace"
				"temple":
					if g.action == "":
						L = Vector3(-0.2, 0.19, -0.27); rl = Vector3(2.0, -0.5, 0.3); sl = "relax"
	if g.hitstun > 0.0:
		_kick = 1.0
	_kick = maxf(0.0, _kick - dt * 4.0)
	var kick:= Vector3(0, 0.05, 0.08) * _kick
	var shake:= Vector3.ZERO
	if tremor > 0.0:
		shake = Vector3(sin(_clock * 61.0), sin(_clock * 53.0 + 1.0), 0) * tremor
	if act == "atk":
		var at_hit:= float(g.melee_hit(g.combo)["hit"])
		var arc:= sin(PI * clampf(t/(at_hit*1.65),0.0,1.0))
		var swing_side:= -1.0 if g.combo == 1 else 1.0
		var return_arc:= sin(PI * clampf((t-at_hit)/0.17,0.0,1.0))
		var weight:= 1.45 if g.bf_armed or g.combo == 3 else 1.0
		var sway:= Vector3(swing_side*0.033*arc,0.021*arc-0.028*return_arc,0.028*return_arc)*weight
		if g.combo == 1:
			L += sway
			R -= sway*0.55
			rl.z -= 0.24*arc
		else:
			R -= Vector3(sway.x,-sway.y,-sway.z)
			L += sway * (1.0 if g.combo == 3 else 0.45)
			rr.z += 0.28*arc
		if g.combo == 2:
			if kit in ["yuji","todo","sukuna_yuji"] and style=="fist":
				var up:=smoothstep(at_hit*0.36,at_hit,t)
				R.y+=lerpf(-0.16,0.145,up)*arc
				R.z-=0.098*arc
				rr.x+=0.86*arc
				rr.z+=0.68*arc
			else:
				R.y-=0.035*arc
				R.z-=0.085*arc
		if t > at_hit + 0.035:
			speed = 26.0
	elif act in ["red","blue","red_max","blue_max"]:
		var cast:= sin(PI * clampf(t/0.26,0.0,1.0))
		if act.begins_with("red"):
			R += Vector3(0.025,-0.022,-0.08)*cast
			rr.z -= 0.28*cast
		else:
			L += Vector3(-0.035,0.036,-0.065)*cast
			rl.z += 0.25*cast
	if act=="purple":
		var draw:=sin(PI*clampf(t/Gojo.PURPLE_CHARGE,0.0,1.0))
		var recoil:=sin(PI*clampf((t-Gojo.PURPLE_CHARGE)/0.25,0.0,1.0))
		L+=Vector3(-0.09,0.095,0.012)*draw+Vector3(-0.09,0.046,0.12)*recoil
		R+=Vector3(0.09,-0.014,0.048)*draw+Vector3(0.09,0.046,0.12)*recoil
		rl.z-=0.41*draw
		rr.z+=0.41*draw
	elif act=="heal":
		var wave:=sin(minf(t,0.55)*PI/0.55)
		L+=Vector3(0.032,0.04,0.026)*wave
		R+=Vector3(-0.032,0.04,0.026)*wave
	if g.rig.parry_left>0.0:
		L=Vector3(-0.045,-0.060,-0.35)
		R=Vector3(0.035,-0.090,-0.41)
		rl=Vector3(1.2,-0.8,-0.48)
		rr=Vector3(1.5,0.7,0.62)
		sl="fist"
		sr="fist"
		speed=55
	var k2:= 1.0 - exp(- speed * dt)
	_place(arm_l, L + bob + kick + shake, rl, k2)
	_place(arm_r, R + bob + kick - shake, rr, k2)
	if lower_l != null:
		var br:= sin(_clock * 2.1) * 0.012
		lower_l.position = Vector3(-0.1, -0.11 + br, 0.07)
		lower_l.rotation = Vector3(0.08 + br * 2.0, 0.22, 0.20 + br * 1.5)
	if lower_r != null:
		var br2:= sin(_clock * 2.1 + 0.9) * 0.012
		lower_r.position = Vector3(0.1, -0.11 + br2, 0.07)
		lower_r.rotation = Vector3(0.08 + br2 * 2.0, -0.22, -0.20 - br2 * 1.5)
	_set_shape(true, sl)
	_set_shape(false, "fist" if weapon and not (kit=="mahoraga" and g.debug_weapon=="default") else sr)
	glow_l.position = gl_at
	glow_r.position = gr_at
	var heal_col:= Color(0.55, 1.0, 0.78)
	_gl_mat.albedo_color = Color(0.28, 0.68, 1.0, gl * 0.88) if act != "heal" else Color(heal_col.r, heal_col.g, heal_col.b, 0.58)
	_gr_mat.albedo_color = Color(1.0, 0.22, 0.16, gr * 0.88) if act != "heal" else Color(heal_col.r, heal_col.g, heal_col.b, 0.58)
	if kit not in ["gojo","yutajo"]:
		var gc:= _kit_glow(act, g)
		if act != "heal":
			_gl_mat.albedo_color = Color(gc[0].r, gc[0].g, gc[0].b, gl * 0.88)
			_gr_mat.albedo_color = Color(gc[1].r, gc[1].g, gc[1].b, gr * 0.88)
	if g.action == "atk" and g.bf_armed:
		_gr_mat.albedo_color = Color(1.0, 0.06, 0.14, gr * 0.95)
	if act == "repair":
		_gr_mat.albedo_color = Color(1.0, 0.12, 0.12, gr * 0.78)
	var pulse:= 1.0 + 0.12 * sin(_clock * 22.0)
	var gs:= (0.032 + 0.028 * maxf(gl, gr)) * pulse
	if act == "heal":
		gs = 0.034 + 0.012 * sin(t * 11.0)
	elif act == "repair":
		gs = 0.014 + 0.007 * sin(t * 22.0)
	glow_l.scale = Vector3.ONE * gs
	glow_r.scale = Vector3.ONE * gs
	glow_l.visible = gl > 0.01 or act == "heal"
	glow_r.visible = gr > 0.01 or act == "heal"
	var mute:Dictionary=g.battle.fx.muted if g.battle and g.battle.fx else {}
	var channel:=g.effect_channel(act)
	if mute.get(channel,false):
		glow_l.visible=false
		glow_r.visible=false
	var show_fuga:bool= not mute.get("fuga",false) and act == "sfuga" and t < 0.70 and not g._action_flags.has("fired")
	if _fuga_arrow != null:
		_fuga_arrow.visible = show_fuga
		if show_fuga:
			var draw_k:= smoothstep(0.08, 0.60, t)
			var flk:= 1.0 + 0.055 * sin(_clock * 47.0) + 0.03 * cos(_clock * 71.0)
			var lp:= L + bob + kick + shake + Vector3(0.02, 0.01, -0.04)
			var rp:= R + bob + kick - shake
			var aim_f:= ((lp - rp).normalized() * 0.45 + Vector3(-0.02, 0.01, -1.0).normalized() * 0.55).normalized()
			var ab:= Basis.looking_at(aim_f, Vector3.UP) * Basis(Vector3.FORWARD, sin(_clock * 23.0) * 0.06)
			var alen:= 0.34 + 0.48 * draw_k
			var awid:= (0.22 + 0.30 * draw_k) * flk
			_fuga_arrow.transform = Transform3D(ab, lp + aim_f * (0.18 * alen))
			_fuga_arrow.scale = Vector3(awid, awid, alen)
			_fa_mat.albedo_color = Color(1.0, 0.76, 0.24, 0.72 + 0.26 * draw_k)
	if _fuga_bow != null:
		var show_bow:= show_fuga and t > 0.14
		_fuga_bow.visible = show_bow
		if show_bow:
			var draw_b:= smoothstep(0.14, 0.62, t)
			var flk2:= 1.0 + 0.05 * sin(_clock * 43.0)
			var lp2:= L + bob + kick + shake + Vector3(0.02, 0.01, -0.04)
			var bb:= Basis.looking_at(Vector3(-0.02, 0.01, -1.0).normalized(), Vector3.UP)
			_fuga_bow.transform = Transform3D(bb, lp2)
			_fuga_bow.scale = Vector3(0.36 * draw_b, (0.22 + 0.48 * draw_b) * flk2, 0.36 * draw_b)
			_fb_mat.albedo_color = Color(1.0, 0.56, 0.14, 0.86 * draw_b)
func _swing(i: int, e: float) -> Array:
	match style:
		"gavel":
			var hi:= 0.32 if i == 3 else 0.22
			return [Vector3(0.12, hi - (hi + 0.2) * e, -0.3 - 0.18 * e), Vector3(1.9 - 1.7 * e, 0.1, -0.1)]
		"staff":
			if i == 3:
				return [Vector3(0.05, -0.12, -0.32 - 0.25 * e), Vector3(0.3, 0.0, -1.5)]
			var dir:= 1.0 if i % 2 == 0 else -1.0
			return [Vector3(0.25 * dir - 0.4 * dir * e, -0.12 + 0.05 * e, -0.42), Vector3(0.4, 0.9 * dir - 1.6 * dir * e, -1.5)]
	match i:
		0:
			return [Vector3(0.32 - 0.5 * e, 0.06 - 0.24 * e, -0.36 - 0.1 * e), Vector3(1.2 - 0.6 * e, 0.9 - 1.6 * e, -0.9)]
		1:
			return [Vector3(-0.18 + 0.5 * e, -0.16 + 0.16 * e, -0.44), Vector3(0.7, -0.7 + 1.6 * e, -0.5)]
		2:
			return [Vector3(0.3 - 0.55 * e, -0.1, -0.42), Vector3(0.3, 1.0 - 1.9 * e, -1.5)]
	return [Vector3(0.08, 0.22 - 0.42 * e, -0.3 - 0.2 * e), Vector3(2.0 - 1.9 * e, 0.0, -0.2)]
func _kit_glow(act: String, g: Gojo) -> Array:
	if kit in Kits.CASTS:
		return [Kits.BTN[kit].blue[1],Kits.BTN[kit]["sdomain" if kit=="gojo_school" else "red"][1]]
	if act=="sfuga":
		return [Color("ffab32"),Color("ff511f")]
	match kit:
		"kashimo":
			return [Color(0.55, 0.92, 1.0), Color(0.55, 0.92, 1.0)]
		"yuta":
			return [Color(0.84, 0.62, 1.0), Color(1.0, 0.62, 0.88)]
		"higuruma":
			return [Color(1.0, 0.86, 0.44), Color(1.0, 0.92, 0.58)]
		"maki":
			return [Color(0.62, 1.0, 0.84), Color(0.82, 1.0, 0.92)]
		"angel":
			return [Color(1.0, 0.94, 0.62), Color(1.0, 0.94, 0.62)]
		"megumi":
			return [Color(0.38, 0.48, 0.88), Color(0.38, 0.48, 0.88)]
		"mahoraga":
			return [Color(1.0, 0.88, 0.52), Color(0.92, 1.0, 0.86)]
		"shoko":
			return [Color(0.45, 1.0, 0.82), Color(0.45, 1.0, 0.82)]
		"inumaki":
			return [Color(0.76, 0.62, 1.0), Color(0.76, 0.62, 1.0)]
		"sukuna_yuji", "sukuna_megumi", "sukuna_true":
			return [Color(1.0, 0.24, 0.28), Color(1.0, 0.52, 0.18)]
		"yuji":
			if act == "blood":
				return [Color(0.92, 0.06, 0.10), Color(0.92, 0.06, 0.10)]
			if act == "ydis":
				return [Color(0.84, 0.72, 1.0), Color(0.84, 0.72, 1.0)]
			return [Color(0.45, 0.75, 1.0), Color(0.45, 0.75, 1.0)]
	return [Color(1, 0.82, 0.5), Color(1, 0.82, 0.5)] if g.zone > 0.0 else [Color(0.6, 0.82, 1.0), Color(0.6, 0.82, 1.0)]
