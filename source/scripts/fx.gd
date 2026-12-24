class_name Fx
extends Node3D
const ADD_POOL:= 96
const MIX_POOL:= 32
const PARTICLES:= 12
var cam: Camera3D
var amount_mult:= 1.0
var mesh_sphere: ArrayMesh
var mesh_ring: ArrayMesh
var mesh_disc: ArrayMesh
var mesh_box: ArrayMesh
var mesh_slash: ArrayMesh
var mesh_star: ArrayMesh
var mesh_crescent: ArrayMesh
var mesh_quad: ArrayMesh
var mesh_arrow: ArrayMesh
var mesh_fuga_bow: ArrayMesh
var mesh_bolts: Array[ArrayMesh] = []
var _add: Array[Dictionary] = []
var _mix: Array[Dictionary] = []
var _add_i:= 0
var _mix_i:= 0
var _parts: Array[CPUParticles3D] = []
var _dust: Array[CPUParticles3D] = []
var _part_i:= 0
var _dust_i:= 0
var _rng:= RandomNumberGenerator.new()
var recorder: Recorder
# Hide renderers, retaining the live pool objects that projectiles refer to.
var channel:="other"
var muted:={}
func filter_effects(settings:Dictionary) -> void:
	muted=settings.duplicate()
	channel="other"
	for it:Dictionary in _add+_mix:
		if it.active:
			it.mi.visible=not muted.get(it.get("channel","other"),false)
	for p:CPUParticles3D in _parts+_dust:
		if p.emitting:p.visible=not muted.get(p.get_meta("channel","other"),false)

static func add_material(col: Color, mix:= false) -> StandardMaterial3D:
	var m:= StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX if mix else BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.disable_fog = true
	m.disable_receive_shadows = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = col
	return m
func _mk(key: String, build: Callable) -> ArrayMesh:
	var m:= MeshKit.baked(key)
	return m if m != null else MeshKit.bake(key, build.call())
func setup(camera: Camera3D) -> void:
	cam = camera
	eclipse = _mk("fx_eclipse", _eclipse)
	whirl = _mk("fx_whirl", func () -> ArrayMesh: return _ribbon(false))
	flare = _mk("fx_flare", func () -> ArrayMesh: return _ribbon(true))
	mesh_arrow = _mk("fx_arrow", _flame_arrow)
	mesh_fuga_bow = _mk("fx_fuga_bow", _fuga_bow_mesh)
	_rng.seed = 99
	mesh_sphere = _mk("fx_sphere", func () -> ArrayMesh:
		return MeshKit.new().sphere(Transform3D(), 1.0, 18, 12, Color.WHITE).commit())
	mesh_ring = _mk("fx_ring", func () -> ArrayMesh:
		# Smooth 36-segment beveled anime shockwave ring with white-hot crest & feathered skirts
		var rk:= MeshKit.new()
		var seg:= 36
		var c_in:= Color(1.0, 1.0, 1.0, 0.0)
		var c_mid:= Color(1.0, 1.0, 1.0, 1.0)
		var c_out:= Color(1.0, 1.0, 1.0, 0.0)
		for i in seg:
			var a0:= TAU * i / float(seg)
			var a1:= TAU * (i + 1) / float(seg)
			var d0:= Vector3(cos(a0), 0, sin(a0))
			var d1:= Vector3(cos(a1), 0, sin(a1))
			var i0:= d0 * 0.72; var i1:= d1 * 0.72
			var m0:= d0 * 0.93 + Vector3(0, 0.045, 0); var m1:= d1 * 0.93 + Vector3(0, 0.045, 0)
			var o0:= d0 * 1.12; var o1:= d1 * 1.12
			rk._quad_c(i0, i1, m1, m0, Vector3.UP, c_in, c_in, c_mid, c_mid)
			rk._quad_c(m0, m1, o1, o0, Vector3.UP, c_mid, c_mid, c_out, c_out)
		return rk.commit())
	mesh_disc = _mk("fx_disc", func () -> ArrayMesh:
		# Crisp glowing-edge telegraph / portal disc with softer inner fill
		var dk:= MeshKit.new()
		var seg:= 32
		var c_cen:= Color(1.0, 1.0, 1.0, 0.52)
		var c_mid:= Color(1.0, 1.0, 1.0, 0.62)
		var c_rim:= Color(1.0, 1.0, 1.0, 1.0)
		for i in seg:
			var a0:= TAU * i / float(seg)
			var a1:= TAU * (i + 1) / float(seg)
			var d0:= Vector3(cos(a0), 0, sin(a0))
			var d1:= Vector3(cos(a1), 0, sin(a1))
			dk._tri_c(Vector3.ZERO, d0 * 0.86, d1 * 0.86, Vector3.UP, c_cen, c_mid, c_mid)
			dk._quad_c(d0 * 0.86, d1 * 0.86, d1 * 1.0, d0 * 1.0, Vector3.UP, c_mid, c_mid, c_rim, c_rim)
		return dk.commit())
	mesh_box = _mk("fx_box", func () -> ArrayMesh: return MeshKit.new().box(Transform3D(), Vector3.ONE, Color.WHITE).commit())
	mesh_slash = _mk("fx_slash", func () -> ArrayMesh:
		# Crossed tapered diamond anime slash ribbons (visible from every viewing angle)
		var sk:= MeshKit.new()
		var c_core:= Color(1.0, 1.0, 1.0, 1.0)
		var c_fade:= Color(1.0, 1.0, 1.0, 0.0)
		var segs:= 8
		for plane in 2:
			for i in segs:
				var u0:= float(i) / float(segs)
				var u1:= float(i + 1) / float(segs)
				var z0:= u0 - 0.5; var z1:= u1 - 0.5
				var w0:= sin(u0 * PI) * 0.52; var w1:= sin(u1 * PI) * 0.52
				var a0:= pow(sin(u0 * PI), 0.65); var a1:= pow(sin(u1 * PI), 0.65)
				var cc0:= Color(1, 1, 1, a0); var cc1:= Color(1, 1, 1, a1)
				var axis:= Vector3.RIGHT if plane == 0 else Vector3.UP
				var norm:= Vector3.UP if plane == 0 else Vector3.RIGHT
				var p0:= Vector3(0, 0, z0); var p1:= Vector3(0, 0, z1)
				sk._quad_c(p0, p1, p1 + axis * w1, p0 + axis * w0, norm, cc0, cc1, c_fade, c_fade)
				sk._quad_c(p0 - axis * w0, p1 - axis * w1, p1, p0, norm, c_fade, c_fade, cc1, cc0)
		return sk.commit())
	mesh_star = _mk("fx_star", func () -> ArrayMesh:
		# 8-point anime impact flare star (4 sharp main rays + 4 secondary diagonal rays + blazing core)
		var st:= MeshKit.new()
		var c_core:= Color(1.0, 1.0, 1.0, 1.0)
		var c_tip:= Color(1.0, 1.0, 1.0, 0.0)
		for i in 8:
			var a:= TAU * i / 8.0
			var main:= i % 2 == 0
			var r_len:= 1.05 if main else 0.58
			var r_w:= 0.14 if main else 0.09
			var dir:= Vector3(cos(a), sin(a), 0.0)
			var perp:= Vector3(-sin(a), cos(a), 0.0) * r_w
			var tip:= dir * r_len
			var mid:= dir * (r_len * 0.22)
			st._tri_c(Vector3.ZERO, mid + perp, tip, Vector3.BACK, c_core, Color(1, 1, 1, 0.72), c_tip)
			st._tri_c(Vector3.ZERO, tip, mid - perp, Vector3.BACK, c_core, c_tip, Color(1, 1, 1, 0.72))
		for i in 12:
			var a0:= TAU * i / 12.0
			var a1:= TAU * (i + 1) / 12.0
			st._tri_c(Vector3.ZERO, Vector3(cos(a0), sin(a0), 0.0) * 0.28, Vector3(cos(a1), sin(a1), 0.0) * 0.28, Vector3.BACK, c_core, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.45))
		return st.commit())
	mesh_quad = _mk("fx_quad", func () -> ArrayMesh: return MeshKit.new().quad2(Transform3D(), 1.0, 1.0, Color.WHITE).commit())
	mesh_crescent = _mk("fx_crescent", func () -> ArrayMesh:
		# Razor-sharp 24-segment tapered anime crescent wave with blazing leading edge & fading wake
		var ck:= MeshKit.new()
		var seg:= 24
		var c_tip:= Color(1.0, 1.0, 1.0, 0.0)
		for i in seg:
			var f0:= float(i) / float(seg)
			var f1:= float(i + 1) / float(seg)
			var a0:= lerpf(-1.22, 1.22, f0)
			var a1:= lerpf(-1.22, 1.22, f1)
			var w0:= pow(sin(f0 * PI), 0.78)
			var w1:= pow(sin(f1 * PI), 0.78)
			var lead0:= Vector3(sin(a0), 0.0, cos(a0) - 0.96)
			var lead1:= Vector3(sin(a1), 0.0, cos(a1) - 0.96)
			var mid0:= lead0 - Vector3(sin(a0) * 0.14 * w0, -0.025 * w0, cos(a0) * 0.14 * w0)
			var mid1:= lead1 - Vector3(sin(a1) * 0.14 * w1, -0.025 * w1, cos(a1) * 0.14 * w1)
			var wake0:= lead0 - Vector3(sin(a0) * 0.46 * w0, 0.0, cos(a0) * 0.46 * w0)
			var wake1:= lead1 - Vector3(sin(a1) * 0.46 * w1, 0.0, cos(a1) * 0.46 * w1)
			var c_l0:= Color(1.0, 1.0, 1.0, w0)
			var c_l1:= Color(1.0, 1.0, 1.0, w1)
			var c_m0:= Color(1.0, 1.0, 1.0, w0 * 0.72)
			var c_m1:= Color(1.0, 1.0, 1.0, w1 * 0.72)
			ck._quad_c(lead0, lead1, mid1, mid0, Vector3.UP, c_l0, c_l1, c_m1, c_m0)
			ck._quad_c(mid0, mid1, wake1, wake0, Vector3.UP, c_m0, c_m1, c_tip, c_tip)
		return ck.commit())
	for b in 4:
		mesh_bolts.append(_mk("fx_bolt_%d" % b, func () -> ArrayMesh:
			# 11-segment tapered jagged anime lightning bolt with forked side branches
			var br:= RandomNumberGenerator.new()
			br.seed = 990 + b
			var bk:= MeshKit.new()
			var segs:= 11
			var prev:= Vector3.ZERO
			for i in segs:
				var f:= float(i + 1) / float(segs)
				var amp:= sin(f * PI) * 0.14
				var nx:= Vector3(f, br.randf_range(-amp, amp) if i < segs - 1 else 0.0, br.randf_range(-amp * 0.85, amp * 0.85) if i < segs - 1 else 0.0)
				var mid:= (prev + nx) * 0.5
				var d:= nx - prev
				var bas:= Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
				var th:= lerpf(0.036, 0.016, f)
				bk.box(Transform3D(bas, mid), Vector3(th, th, d.length() * 1.08), Color(1, 1, 1, lerpf(1.0, 0.75, f)))
				# Sharp forked side branches
				if i in [2, 5, 8]:
					var bdir:= Vector3(0.55, br.randf_range(-0.9, 0.9), br.randf_range(-0.9, 0.9)).normalized()
					var b1:= nx + bdir * br.randf_range(0.10, 0.18)
					var b2:= b1 + (bdir + Vector3(0.3, br.randf_range(-0.6, 0.6), br.randf_range(-0.6, 0.6))).normalized() * br.randf_range(0.08, 0.14)
					var d1:= b1 - nx; var d2:= b2 - b1
					var bas1:= Basis.looking_at(d1.normalized(), Vector3.UP if absf(d1.normalized().y) < 0.95 else Vector3.RIGHT)
					var bas2:= Basis.looking_at(d2.normalized(), Vector3.UP if absf(d2.normalized().y) < 0.95 else Vector3.RIGHT)
					bk.box(Transform3D(bas1, (nx + b1) * 0.5), Vector3(0.016, 0.016, d1.length() * 1.06), Color(1, 1, 1, 0.85))
					bk.box(Transform3D(bas2, (b1 + b2) * 0.5), Vector3(0.009, 0.009, d2.length() * 1.06), Color(1, 1, 1, 0.55))
				prev = nx
			return bk.commit()))
	for i in ADD_POOL:
		_add.append(_make_item(false))
	for i in MIX_POOL:
		_mix.append(_make_item(true))
	var spark_mat:= add_material(Color.WHITE)
	var dust_mat:= add_material(Color.WHITE, true)
	var small:= _mk("fx_spark", func () -> ArrayMesh:
		# Elongated crystalline anime spark shard
		var k:= MeshKit.new()
		k.loft(Transform3D(), [
			[-0.12, 0.004, 0.004, 0.0, Color(1, 1, 1, 0.25)],
			[0.0,   0.048, 0.048, 0.0, Color(1, 1, 1, 1.0)],
			[0.14,  0.004, 0.004, 0.0, Color(1, 1, 1, 0.35)],
		], 4, false)
		return k.commit())
	var puff:= _mk("fx_puff", func () -> ArrayMesh:
		# Volumetric 3-lobe smoke/dust cluster
		var k:= MeshKit.new()
		k.sphere(MeshKit.t(Vector3.ZERO), 0.34, 8, 5, Color(1.0, 1.0, 1.0, 0.92))
		k.sphere(MeshKit.t(Vector3(0.20, 0.12, 0.06)), 0.24, 7, 4, Color(0.95, 0.95, 0.95, 0.78))
		k.sphere(MeshKit.t(Vector3(-0.18, 0.08, -0.10)), 0.22, 7, 4, Color(0.90, 0.90, 0.92, 0.74))
		return k.commit())
	for i in PARTICLES:
		_parts.append(_make_emitter(small, spark_mat, 28, 0.58, 5.5, 14.5, Vector3(0, -14, 0)))
	for i in 6:
		_dust.append(_make_emitter(puff, dust_mat, 16, 0.95, 1.6, 4.4, Vector3(0, 1.2, 0)))
func _make_item(mix: bool) -> Dictionary:
	var mi:= MeshInstance3D.new()
	var mat:= add_material(Color.WHITE, mix)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return {"mi": mi, "mat": mat, "t": 0.0, "life": 0.0, "anim": "", "s0": Vector3.ONE, "s1": Vector3.ONE, "col": Color.WHITE, "face": false, "active": false}
func _make_emitter(mesh: Mesh, mat: Material, amount: int, life: float, v0: float, v1: float, grav: Vector3) -> CPUParticles3D:
	var p:= CPUParticles3D.new()
	p.mesh = mesh
	p.material_override = mat
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.95
	p.emitting = false
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = v0
	p.initial_velocity_max = v1
	p.gravity = grav
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.45
	var g:= Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p
func _take(mix: bool) -> Dictionary:
	var pool:= _mix if mix else _add
	var start:= _mix_i if mix else _add_i
	var n:= pool.size()
	var pick:= -1
	for k in n:
		var i:= (start + k) % n
		if not pool[i]["active"]:
			pick = i
			break
	if pick < 0:
		for k in n:
			var i:= (start + k) % n
			if not (pool[i]["anim"] in ["keep", "hold"]):
				pick = i
				break
	if pick < 0:
		pick = start
	if mix:
		_mix_i = (pick + 1) % n
	else:
		_add_i = (pick + 1) % n
	return pool[pick]
func spawn(mesh: Mesh, xf: Transform3D, col: Color, life: float, anim: String, s0: Vector3, s1: Vector3, face_cam:= false, mix:= false) -> Dictionary:
	var it:= _take(mix)
	var mi: MeshInstance3D = it["mi"]
	mi.mesh = mesh
	mi.global_transform = xf
	mi.scale = s0
	it.channel=channel
	mi.visible = not muted.get(channel,false)
	it["t"] = 0.0
	it["life"] = life
	it["anim"] = anim
	it["s0"] = s0
	it["s1"] = s1
	it["col"] = col
	it["face"] = face_cam
	it["active"] = true
	(it["mat"] as StandardMaterial3D).albedo_color = col
	if face_cam and cam:
		_face(mi)
	return it
func _face(mi: MeshInstance3D) -> void:
	var to:= cam.global_position - mi.global_position
	if to.length_squared() > 0.001:
		var s:= mi.scale
		var tn:= to.normalized()
		mi.global_transform.basis = Basis.looking_at(- tn, Vector3.UP if absf(tn.y) < 0.98 else Vector3.RIGHT)
		mi.scale = s
func burst(pos: Vector3, col: Color, r0: float, r1: float, life: float) -> void:
	spawn(mesh_sphere, Transform3D(Basis(), pos), col, life, "burst", Vector3.ONE * r0, Vector3.ONE * r1)
func ring(pos: Vector3, col: Color, r0: float, r1: float, life: float, normal:= Vector3.UP) -> void:
	var b:= Basis()
	if normal.normalized() != Vector3.UP:
		var axis:= Vector3.UP.cross(normal).normalized()
		b = Basis(axis, Vector3.UP.angle_to(normal.normalized())) if axis.length() > 0.01 else Basis(Vector3.RIGHT, PI)
	spawn(mesh_ring, Transform3D(b, pos), col, life, "burst", Vector3(r0, 1, r0), Vector3(r1, 1.6, r1))
func flash(pos: Vector3, col: Color, size: float, life: float) -> void:
	spawn(mesh_sphere, Transform3D(Basis(), pos), col, life, "flash", Vector3.ONE * size, Vector3.ONE * size * 1.2)
func impact_star(pos: Vector3, col: Color, size: float, life: float, mix:= false) -> void:
	var rot:= Basis(Vector3.BACK, _rng.randf() * TAU)
	spawn(mesh_star, Transform3D(rot, pos), col, life, "spin", Vector3.ONE * size * 0.45, Vector3.ONE * size * 1.25, true, mix)
func slash(pos: Vector3, dir: Vector3, col: Color, length: float, width: float, life: float, tilt:= 0.0) -> void:
	if dir.length_squared() < 1e-06 or length < 0.01:
		return
	var d:= dir.normalized()
	var b:= Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.FORWARD, tilt)
	spawn(mesh_slash, Transform3D(b, pos), col, life, "line", Vector3(width * 1.4, width * 0.45, length * 0.32), Vector3(width * 0.22, width * 0.1, length))
func bolt(a: Vector3, b: Vector3, col: Color, life: float, width:= 1.0, mix:= false) -> void:
	var d:= b - a
	if d.length() < 0.01:
		return
	var bas:= Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
	bas = bas * Basis(Vector3.UP, PI * 0.5)
	var s:= Vector3(d.length(), width * 2.0, width * 2.0)
	spawn(mesh_bolts[_rng.randi() % mesh_bolts.size()], Transform3D(bas, a), col, life, "flash", s, s, false, mix)
func sparks(pos: Vector3, col: Color, strength:= 1.0) -> void:
	if recorder:
		recorder.ev("spark", [pos, col, strength])
	var p:= _parts[_part_i]
	_part_i = (_part_i + 1) % _parts.size()
	p.global_position = pos
	p.color = col
	p.initial_velocity_max = 14.5 * clampf(strength, 0.4, 2.0)
	var want:= maxi(6, int(28 * amount_mult))
	if p.amount != want:
		p.amount = want
	p.set_meta("channel",channel)
	p.visible=not muted.get(channel,false)
	p.restart()
	p.emitting = true
func dust(pos: Vector3, col:= Color(0.55, 0.53, 0.5, 0.55)) -> void:
	if recorder:
		recorder.ev("dustfx", [pos, col])
	var p:= _dust[_dust_i]
	_dust_i = (_dust_i + 1) % _dust.size()
	p.global_position = pos
	p.color = col
	var want:= maxi(4, int(16 * amount_mult))
	if p.amount != want:
		p.amount = want
	p.set_meta("channel",channel)
	p.visible=not muted.get(channel,false)
	p.restart()
	p.emitting = true
func telegraph_circle(pos: Vector3, radius: float, life: float, col:= Color(1, 0.15, 0.1, 0.45)) -> Dictionary:
	return spawn(mesh_disc, Transform3D(Basis(), pos + Vector3(0, 0.05, 0)), col, life, "hold", Vector3(radius, 1, radius), Vector3(radius, 1, radius))
func telegraph_ring(pos: Vector3, radius: float, life: float, col:= Color(1, 0.85, 0.6, 0.9)) -> Dictionary:
	return spawn(mesh_ring, Transform3D(Basis(), pos + Vector3(0, 0.08, 0)), col, life, "hold", Vector3(radius, 1, radius), Vector3(radius, 1, radius))
func telegraph_line(from: Vector3, dir: Vector3, length: float, width: float, life: float, col:= Color(1, 0.1, 0.1, 0.5)) -> Dictionary:
	var d:= Vector3(dir.x, 0, dir.z).normalized()
	var b:= Basis.looking_at(d, Vector3.UP)
	var mid:= from + d * length * 0.5 + Vector3(0, 0.06, 0)
	return spawn(mesh_box, Transform3D(b, mid), col, life, "hold", Vector3(width, 0.02, length), Vector3(width, 0.02, length))
func clear() -> void:
	channel="other"
	muted.clear()
	for it in _add + _mix:
		it["active"] = false
		(it["mi"] as MeshInstance3D).visible = false
	for p in _parts + _dust:
		p.emitting = false
		p.visible = false
func tick(dt: float) -> void:
	for pool in [_add, _mix]:
		for it: Dictionary in pool:
			if not it["active"]:
				continue
			var t: float = it["t"] + dt
			it["t"] = t
			var life: float = it["life"]
			var mi: MeshInstance3D = it["mi"]
			if t >= life:
				it["active"] = false
				mi.visible = false
				continue
			var p:= t / life
			var col: Color = it["col"]
			var a:= col.a
			match it["anim"]:
				"coil":
					mi.scale = (it["s0"] as Vector3).lerp(it["s1"], p * (2.0 - p))
					mi.rotate_object_local(Vector3.UP, dt * 4.5)
					a = col.a * (1.0 - p * p)
				"spin":
					var es:= 1.0 - pow(1.0 - p, 4.0)
					mi.scale = (it["s0"] as Vector3).lerp(it["s1"], es)
					a = col.a * (1.0 - p) * (1.0 - p)
				"burst":
					var e:= 1.0 - pow(1.0 - p, 3.0)
					mi.scale = (it["s0"] as Vector3).lerp(it["s1"], e)
					a = col.a * (1.0 - p) * (1.0 - p)
				"flash":
					a = col.a * (1.0 - p)
				"line":
					var e2:= minf(1.0, p * 5.5)
					var sc0: Vector3 = it["s0"]
					var sc1: Vector3 = it["s1"]
					mi.scale = Vector3(lerpf(sc0.x, sc1.x, p), lerpf(sc0.y, sc1.y, p), lerpf(sc0.z, sc1.z, e2))
					a = col.a * (1.0 - p)
				"hold":
					a = col.a * (0.6 + 0.4 * sin(t * 18.0)) * minf(1.0, (life - t) * 6.0)
			(it["mat"] as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, a)
			if it["face"]:
				_face(mi)
				if it["anim"] == "spin":
					mi.rotate_object_local(Vector3.BACK, t * 4.2)
func warmup(at: Vector3) -> void:
	burst(at, Color(0.3, 0.6, 1.0), 0.5, 0.6, 0.3)
	ring(at, Color(1, 0.3, 0.2), 1.0, 1.2, 0.3)
	slash(at, Vector3.FORWARD, Color.WHITE, 2.0, 0.3, 0.3)
	impact_star(at, Color.WHITE, 0.8, 0.2)
	bolt(at, at + Vector3(1, 0.5, 0), Color.RED, 0.3)
	bolt(at, at + Vector3(1, -0.5, 0), Color.BLACK, 0.3, 1.0, true)
	telegraph_circle(at, 1.0, 0.3)
	spawn(mesh_crescent, Transform3D(Basis(), at), Color.WHITE, 0.3, "flash", Vector3.ONE, Vector3.ONE)
	spawn(mesh_arrow, Transform3D(Basis(), at), Color.WHITE, 0.3, "flash", Vector3.ONE, Vector3.ONE)
	spawn(mesh_fuga_bow, Transform3D(Basis(), at), Color.WHITE, 0.3, "flash", Vector3.ONE, Vector3.ONE)
	spawn(mesh_quad, Transform3D(Basis(), at), Color(0.2, 0.2, 0.2, 0.5), 0.3, "flash", Vector3.ONE, Vector3.ONE, true, true)
	sparks(at, Color.WHITE)
	dust(at)

func _flame_arrow() -> ArrayMesh:
	# Canonical Shibuya/Shinjuku Kamino Fuga jagged broadhead flame arrow (-Z tip, +Z nock, single surface)
	var k:= MeshKit.new()
	var c_hot:= Color(1.0, 0.99, 0.86, 1.0)
	var c_gold:= Color(1.0, 0.78, 0.24, 0.96)
	var c_orange:= Color(1.0, 0.44, 0.08, 0.88)
	var c_red:= Color(0.98, 0.16, 0.03, 0.0)
	# 1. Central 4-ridge diamond broadhead spine & blazing shaft (-1.08 -> +0.96)
	var prof:= [
		[-1.08, 0.002], [-0.94, 0.068], [-0.74, 0.135], [-0.52, 0.168],
		[-0.30, 0.112], [-0.16, 0.048], [0.22, 0.036], [0.68, 0.030], [0.96, 0.018]
	]
	for pi in prof.size() - 1:
		var z0: float = prof[pi][0]; var r0: float = prof[pi][1]
		var z1: float = prof[pi + 1][0]; var r1: float = prof[pi + 1][1]
		var col0:= c_hot if z0 < -0.25 else c_gold
		var col1:= c_hot if z1 < -0.25 else c_gold
		for s in 6:
			var a0:= TAU * s / 6.0
			var a1:= TAU * (s + 1) / 6.0
			var d0:= Vector3(cos(a0), sin(a0) * 0.78, 0.0)
			var d1:= Vector3(cos(a1), sin(a1) * 0.78, 0.0)
			k._quad_c(d0 * r0 + Vector3(0, 0, z0), d1 * r0 + Vector3(0, 0, z0), d1 * r1 + Vector3(0, 0, z1), d0 * r1 + Vector3(0, 0, z1), (d0 + d1).normalized(), col0, col0, col1, col1)
	# 2. Eight swept-back jagged phoenix/broadhead flame wings (4 cardinal + 4 diagonal barbs)
	for w in 8:
		var ang:= TAU * w / 8.0
		var cardinal:= (w % 2 == 0)
		var horiz:= (w % 4 == 0)
		var span_scale:= 0.48 if horiz else (0.35 if cardinal else 0.27)
		var r_dir:= Vector3(cos(ang), sin(ang), 0.0)
		var n_dir:= Vector3(-sin(ang), cos(ang), 0.0)
		# Three layered jagged swept-back flame teeth per wing
		for tooth in 3:
			var z_root0:= -0.96 + tooth * 0.23
			var z_root1:= z_root0 + 0.26
			var w_reach:= span_scale * (0.62 + 0.24 * tooth)
			var z_mid:= z_root0 + 0.24 + tooth * 0.08
			var z_tip:= z_root1 + 0.30 + tooth * 0.11
			var p_r0:= r_dir * 0.03 + Vector3(0, 0, z_root0)
			var p_r1:= r_dir * 0.04 + Vector3(0, 0, z_root1)
			var p_m0:= r_dir * (w_reach * 0.56) + n_dir * (0.024 * (1 if tooth % 2 == 0 else -1)) + Vector3(0, 0, z_mid)
			var p_m1:= r_dir * (w_reach * 0.48) + Vector3(0, 0, z_root1 + 0.14)
			var p_tip:= r_dir * w_reach + n_dir * (0.035 * sin(w * 1.7 + tooth)) + Vector3(0, 0, z_tip)
			k._quad_c(p_r0, p_r1, p_m1, p_m0, n_dir, c_hot, c_gold, c_orange, c_gold)
			k._tri_c(p_m0, p_m1, p_tip, n_dir, c_gold, c_orange, c_red)
	# 3. Three helical flame ribbons wrapping the shaft + 4 flaring nock fletching tongues
	for h in 3:
		var a_base:= TAU * h / 3.0
		var prev_in:= Vector3.ZERO
		var prev_out:= Vector3.ZERO
		var prev_col:= c_gold
		for si in 17:
			var u:= float(si) / 16.0
			var zz:= lerpf(-0.26, 0.94, u)
			var ha:= a_base + u * TAU * 1.45
			var rd:= Vector3(cos(ha), sin(ha), 0.0)
			var env:= sin(u * PI)
			var p_in:= rd * 0.028 + Vector3(0, 0, zz)
			var p_out:= rd * (0.045 + 0.115 * env) + Vector3(0, 0, zz + 0.06 * env)
			var cc:= Color(1.0, lerpf(0.82, 0.34, u), lerpf(0.32, 0.06, u), 0.85 * env)
			if si > 0:
				k._quad_c(prev_in, p_in, p_out, prev_out, rd, prev_col, cc, c_red, c_red)
			prev_in = p_in
			prev_out = p_out
			prev_col = cc
	for nf in 4:
		var na:= TAU * nf / 4.0 + PI * 0.25
		var nd:= Vector3(cos(na), sin(na), 0.0)
		var nn:= Vector3(-sin(na), cos(na), 0.0)
		var f0:= nd * 0.024 + Vector3(0, 0, 0.62)
		var f1:= nd * 0.020 + Vector3(0, 0, 0.90)
		var ft:= nd * 0.19 + Vector3(0, 0, 1.04)
		k._tri_c(f0, f1, ft, nn, c_gold, c_orange, c_red)
	return k.commit()

func _fuga_bow_mesh() -> ArrayMesh:
	# Sweeping curved upper & lower flame bow limbs centered at bow-hand (hand_l)
	var k:= MeshKit.new()
	var c_hot:= Color(1.0, 0.98, 0.84, 1.0)
	var c_gold:= Color(1.0, 0.72, 0.20, 0.92)
	var c_orange:= Color(1.0, 0.38, 0.07, 0.78)
	var c_fade:= Color(0.98, 0.14, 0.02, 0.0)
	for limb: float in [-1.0, 1.0]:
		for plane in 2:
			var prev_c:= Vector3.ZERO
			var prev_a:= Vector3.ZERO
			var prev_b:= Vector3.ZERO
			var prev_col:= c_hot
			for i in 17:
				var u:= float(i) / 16.0
				var yy:= limb * u * (1.02 if limb > 0.0 else 0.96)
				var zz:= 0.36 * u * u + 0.04 * sin(u * PI * 3.0)
				var xx:= 0.025 * sin(u * 7.0) * limb
				var spine_p:= Vector3(xx, yy, zz)
				var w:= (0.16 * pow(sin(maxf(0.04, u) * PI * 0.92), 0.62) + 0.02) * (1.0 - 0.35 * u)
				var side:= Vector3(w, 0, 0) if plane == 0 else Vector3(0, 0, w * 1.15)
				var nrm:= Vector3.BACK if plane == 0 else Vector3.RIGHT
				var col:= Color(1.0, lerpf(0.96, 0.38, u), lerpf(0.78, 0.06, u), pow(1.0 - u * 0.88, 0.65))
				var pa:= spine_p - side * 0.45
				var pb:= spine_p + side * (1.25 if plane == 1 else 1.0)
				if i > 0:
					k._quad_c(prev_a, pa, spine_p, prev_c, nrm, c_fade, c_fade, col, prev_col)
					k._quad_c(prev_c, spine_p, pb, prev_b, nrm, prev_col, col, c_fade, c_fade)
				prev_c = spine_p
				prev_a = pa
				prev_b = pb
				prev_col = col
		# Jagged outer flame barbs flaring off each bow limb
		for jb in 4:
			var fu:= 0.20 + jb * 0.19
			var root:= Vector3(0.0, limb * fu * 0.96, 0.36 * fu * fu)
			var barb_tip:= root + Vector3(0.07 * (1 if jb % 2 == 0 else -1), limb * (0.20 + 0.04 * jb), 0.22 + 0.05 * jb)
			var barb_mid:= root + Vector3(0.0, limb * 0.09, -0.07)
			k._tri_c(root, barb_mid, barb_tip, Vector3.RIGHT, c_gold, c_orange, c_fade)
	return k.commit()

func fuga_bow(hand_l: Vector3, hand_r: Vector3, aim_dir: Vector3, progress: float, t: float, big:= false) -> void:
	var sc:= 1.24 if big else 1.0
	var dir:= aim_dir.normalized() if aim_dir.length_squared() > 0.001 else Vector3.BACK
	var up:= Vector3.UP if absf(dir.y) < 0.96 else Vector3.RIGHT
	var bas:= Basis.looking_at(dir, up)
	if progress < 0.18:
		# Stage 1: Igniting & sandwiching condensed furnace flame between Sukuna's palms
		var mid:= hand_l.lerp(hand_r, 0.5)
		var ign:= clampf(progress / 0.18, 0.0, 1.0)
		var pulse:= 1.0 + 0.14 * sin(t * 38.0)
		flash(mid, Color(1.0, 0.94, 0.72, 0.92), (0.16 + 0.20 * ign) * sc * pulse, 0.075)
		flash(mid, Color(1.0, 0.42, 0.08, 0.75), (0.28 + 0.32 * ign) * sc * pulse, 0.085)
		if fmod(t, 0.07) < 0.032:
			spawn(flare, Transform3D(Basis(Vector3.UP, t * 7.5), mid - Vector3(0, 0.12, 0)), Color("ff7a1ad8"), 0.18, "coil", Vector3.ONE * 0.16 * sc, Vector3(0.52, 0.85, 0.52) * sc)
		return
	# Stage 2 & 3: Splitting hands into sideways archer bow-draw, forming barbed flame arrow & curved bow limbs
	var draw:= clampf((progress - 0.16) / 0.46, 0.0, 1.0)
	var span:= clampf(hand_l.distance_to(hand_r), 0.35, 1.35)
	var flk:= 1.0 + 0.055 * sin(t * 43.0) + 0.03 * cos(t * 67.0)
	var arrow_dir:= (hand_l - hand_r)
	if arrow_dir.length_squared() > 0.04:
		var blended:= (dir * 0.68 + arrow_dir.normalized() * 0.32).normalized()
		bas = Basis.looking_at(blended, Vector3.UP if absf(blended.y) < 0.96 else Vector3.RIGHT)
		dir = blended
	# Position arrow so shaft passes right through hand_l, nock sits at hand_r, and jagged broadhead juts forward past hand_l
	var arrow_len:= (0.72 + 0.62 * draw) * sc
	var arrow_w:= (0.58 + 0.54 * draw) * sc * flk
	var arrow_center:= hand_l + dir * (0.14 * arrow_len)
	var roll_b:= bas * Basis(Vector3.FORWARD, sin(t * 21.0) * 0.06)
	spawn(mesh_arrow, Transform3D(roll_b, arrow_center), Color(1.0, 0.62, 0.16, 0.95), 0.084, "flash", Vector3(arrow_w, arrow_w, arrow_len), Vector3(arrow_w * 1.04, arrow_w * 1.04, arrow_len))
	spawn(mesh_arrow, Transform3D(roll_b, arrow_center + dir * 0.03), Color(1.0, 0.97, 0.82, 0.90), 0.078, "flash", Vector3(arrow_w * 0.54, arrow_w * 0.54, arrow_len * 0.94), Vector3(arrow_w * 0.56, arrow_w * 0.56, arrow_len * 0.94))
	# Curved upper & lower flame bow limbs erupting from bow-hand (hand_l)
	var bow_h:= (0.38 + 0.76 * draw) * sc * flk
	var bow_w:= (0.55 + 0.50 * draw) * sc
	spawn(mesh_fuga_bow, Transform3D(bas, hand_l), Color(1.0, 0.58, 0.14, 0.90 * draw), 0.084, "flash", Vector3(bow_w, bow_h, bow_w), Vector3(bow_w, bow_h * 1.03, bow_w))
	# Taut blazing flame bowstrings from upper/lower bow tips to drawn right hand knuckles (hand_r)
	if draw > 0.18:
		var bow_up:= bas * Vector3.UP
		var tip_hi:= hand_l + bow_up * (0.88 * bow_h) - dir * (0.28 * bow_w)
		var tip_lo:= hand_l - bow_up * (0.84 * bow_h) - dir * (0.26 * bow_w)
		bolt(tip_hi, hand_r, Color(1.0, 0.78, 0.28, 0.88 * draw), 0.080, 0.55 * sc)
		bolt(tip_lo, hand_r, Color(1.0, 0.56, 0.14, 0.84 * draw), 0.080, 0.55 * sc)
		bolt(hand_r, hand_l + dir * (0.86 * arrow_len), Color(1.0, 0.96, 0.76, 0.92), 0.078, 0.65 * sc)
	# Searing flame collar around splayed left palm + draw-knuckle flame on right fist
	flash(hand_l + dir * 0.08, Color(1.0, 0.86, 0.44, 0.88), (0.20 + 0.14 * draw) * sc * flk, 0.084)
	flash(hand_r, Color(1.0, 0.64, 0.18, 0.86), (0.13 + 0.09 * draw) * sc * flk, 0.084)
	if fmod(t, 0.085) < 0.032:
		impact_star(hand_l + dir * (0.82 * arrow_len), Color(1.0, 0.92, 0.62, 0.85), (0.34 + 0.36 * draw) * sc, 0.09)
		var foot:= Vector3(hand_l.x - dir.x * 0.55, maxf(0.12, hand_l.y - 1.38), hand_l.z - dir.z * 0.55)
		spawn(flare, Transform3D(Basis(Vector3.UP, t * 5.4), foot), Color("ff6e18b8"), 0.24, "coil", Vector3(0.45, 0.3, 0.45) * sc, Vector3(1.45, 1.85, 1.45) * sc)
	if fmod(t, 0.16) < 0.032 and span > 0.4:
		sparks(hand_l + dir * 0.35, Color("ffb84d"), 1.25 * sc)

var whirl: ArrayMesh
var flare: ArrayMesh
func _ribbon(fire: bool) -> ArrayMesh:
	# Single-surface feathered anime energy ribbons (4 arms for whirl, 12 multi-tone arms for Fuga fire)
	var mb:= MeshKit.new()
	var arms:= 12 if fire else 4
	for arm in arms:
		var a:= TAU * arm / float(arms)
		var left:= Vector3.ZERO
		var right:= Vector3.ZERO
		var prev_c:= Color(1, 1, 1, 0)
		for i in 33:
			var u:= float(i) / 32.0
			var angle:= a + (u * 2.9 + sin(9.0 * u + arm) * 0.24 if fire else 4.6 * u)
			var axis:= Vector3(cos(angle), 0, sin(angle))
			var env:= pow(sin(PI * u * 0.999), 0.72)
			var span:= 0.006 + env * (0.24 if fire else 0.072)
			var mid:= axis * (0.30 + u * 0.78) + Vector3.UP * 0.125 * sin(3.0 * angle + u * 4.2)
			var edge:= (axis + Vector3.UP * 0.62) * span
			var cur_c:= Color(1.0, 1.0, 1.0, env)
			if fire:
				mid = axis * (0.95 - 0.74 * u + 0.072 * sin(arm + u * 13.0)) + Vector3.UP * u * (0.86 + 0.18 * sin(arm * 19.0))
				edge = axis.cross(Vector3.UP) * span
				# Multi-tone flame gradient: blazing white-gold base -> vivid orange mid -> ember crimson tip
				cur_c = Color(1.0, lerpf(1.0, 0.42, u), lerpf(0.85, 0.10, u), env)
			if i > 0:
				mb._quad_c(left, right, mid + edge, mid - edge, axis if fire else Vector3.UP, prev_c, prev_c, cur_c, cur_c)
			left = mid - edge
			right = mid + edge
			prev_c = cur_c
	return mb.commit()

func vortex(pos: Vector3, kind: String, radius: float, t: float, dir: Vector3) -> void:
	var pull:= kind.begins_with("blue")
	var both:= kind == "purple"
	var hot:= kind == "fuga"
	var c:= Color("24a6ffe8") if pull else (Color("ff9216e6") if hot else Color("ff183ee6"))
	var center:= Color("c8f2ffe0") if pull else Color("fff4bcc6")
	if both:
		center = Color("e2b4ffc8")
	var axis:= dir.normalized() if dir.length_squared() > 0.01 else Vector3.UP
	var orient:= Basis(Quaternion(Vector3.UP, axis))
	var r:= radius * (1.0 + 0.068 * sin(t * 24.0))
	var layers:= 3 if both else 2
	for layer in layers:
		var spin:= (1 if layer % 2 == 0 else -1) * (t * 11.5 + 0.76 * layer)
		var base:= orient * Basis(Vector3.UP, spin) * Basis(Vector3.RIGHT, 0.32 + 0.86 * layer)
		var col:= (Color("4884ffec") if layer == 0 else (Color("ff447ece") if layer == 1 else Color("bc74ffe2"))) if both else (c if layer == 0 else center)
		var size:= r * (1.72 + layer * 0.34)
		var large:= Vector3.ONE * size * 1.28
		var small:= Vector3.ONE * size * 0.56
		spawn(whirl, Transform3D(base, pos), col, 0.20 if pull else 0.145, "coil", large if pull else small, small if pull else large)
	if radius < 0.28:
		return
	var d:= orient * Vector3(cos(t * 31.0), 0, sin(t * 31.0))
	if both or hot:
		var tail:= pos - axis * r * (4.3 if hot else 2.6)
		bolt(pos + d * r * 0.55, tail - d * r * 0.72, c if hot else Color("9e9cffd4"), 0.16, 1.35)
		bolt(pos - d * r * 0.60, tail + d * r * 0.75, center, 0.13, 0.72)
	elif pull:
		bolt(pos + d * r * 2.4, pos, Color("7ce0ffba"), 0.11, 0.64)
	else:
		ring(pos, Color("ff584a94"), 0.3 * r, 2.1 * r, 0.19, axis)
	flash(pos, center, r * 0.48, 0.11)
	if both or hot:
		impact_star(pos, center, r * 0.85, 0.10)

func furnace(pos: Vector3, radius: float) -> void:
	var foot:= Vector3(pos.x, 0.15, pos.z)
	ring(foot, Color("fffbe0ff"), 0.8, radius * 1.08, 0.76)
	ring(foot, Color("ff4b1ed6"), radius * 0.22, radius * 1.15, 1.12)
	impact_star(foot + Vector3(0, 1.4, 0), Color("fff0b8ff"), radius * 0.75, 0.45)
	for i in 3:
		var c:= [Color("ff4217c4"), Color("ff9a1ed8"), Color("ffebb8dc")][i] as Color
		var r:= radius * (0.98 - 0.26 * i)
		spawn(flare, Transform3D(Basis(Vector3.UP, i * 2.18), foot), c, 1.18 - i * 0.15, "coil", Vector3(r * 0.14, 1, r * 0.14), Vector3(r, radius * (0.94 + i * 0.42), r))
		spawn(whirl, Transform3D(Basis(Vector3.UP, i * 1.1), foot + Vector3.UP * (0.4 + i * 1.6)), c, 0.92, "coil", Vector3(0.9, 0.1, 0.9), Vector3(radius * 1.05, 5.2, radius * 1.05))
	var count:= maxi(6, int(14 * amount_mult))
	for i in count:
		var axis:= Vector3.RIGHT.rotated(Vector3.UP, i * TAU / count)
		var base:= foot + axis * radius * (0.35 + 0.44 * absf(cos(i * 8.0)))
		var top:= base + Vector3.UP * radius * (0.26 + 0.26 * sin(i * 12.9)) + axis * 3.0
		bolt(base, top, Color("ffac38f4"), 0.48, 2.2)
		spawn(flare, Transform3D(Basis(Vector3.UP, float(i)), base), Color("ff741bc4"), 0.60 + 0.17 * cos(i * 2.0), "coil", Vector3(0.9, 1, 0.9), Vector3(3.3, top.y + 3.2, 3.3))
		if i % 3 == 0:
			sparks(base + Vector3.UP, Color("ffd27c"), 1.85)

func shrine_dust(center: Vector3, radius: float, dust_k: float, t: float, igniting:= false) -> void:
	var k:= clampf(dust_k, 0.0, 1.0)
	var foot:= Vector3(center.x, 0.16, center.z)
	if igniting:
		# Temporarily sealed barrier trapping glowing explosive cursed dust across the Domain
		ring(foot + Vector3(0, 0.14, 0), Color(1.0, 0.66, 0.20, 0.80), radius * 0.99, radius * 1.01, 0.16)
		var n_ign:= maxi(4, int(8.0 * amount_mult))
		for i in n_ign:
			var ang:= t * 2.1 + i * TAU / float(n_ign)
			var rr:= radius * (0.24 + 0.68 * absf(sin(i * 3.7 + t * 0.9)))
			var p:= foot + Vector3(cos(ang) * rr, 0.6 + 2.8 * absf(cos(i * 2.3 + t)), sin(ang) * rr)
			var pull_to:= p.lerp(foot + Vector3(0, 1.8, 0), 0.24)
			bolt(p, pull_to, Color(1.0, 0.72, 0.24, 0.78), 0.13, 0.62)
			flash(p, Color(1.0, 0.84, 0.38, 0.82), 0.32 + 0.22 * k, 0.13)
		return
	if k <= 0.04:
		return
	var n_motes:= maxi(3, int((4.0 + 6.0 * k) * amount_mult))
	var ember_col:= Color(0.66, 0.56, 0.48, 0.40).lerp(Color(1.0, 0.58, 0.16, 0.82), k)
	for i in n_motes:
		var ang:= t * 0.85 + i * TAU / float(n_motes) + sin(i * 4.1) * 0.5
		var rr:= radius * (0.18 + 0.72 * fposmod(i * 0.37 + t * 0.11, 1.0))
		var h:= 0.35 + (1.8 + 2.6 * k) * absf(sin(t * 1.7 + i * 2.9))
		var p:= foot + Vector3(cos(ang) * rr, h, sin(ang) * rr)
		flash(p, ember_col, 0.22 + 0.24 * k, 0.24)
	if k >= 0.45:
		spawn(whirl, Transform3D(Basis(Vector3.UP, t * 1.6), foot + Vector3(0, 0.35, 0)), Color(1.0, 0.50, 0.14, 0.24 * k), 0.28, "coil", Vector3(radius * 0.45, 0.5, radius * 0.45), Vector3(radius * 0.92, 1.8, radius * 0.92))
	if k >= 0.70 and int(t * 10.0) % 3 == 0:
		var sa:= t * 3.3
		sparks(foot + Vector3(cos(sa) * radius * 0.42, 1.1, sin(sa) * radius * 0.42), Color("ff9e3d"), 1.0 + 0.6 * k)

func thermobaric_furnace(center: Vector3, impact: Vector3, radius: float, dust_k:= 1.0) -> void:
	var k:= clampf(dust_k, 0.25, 1.0)
	var foot:= Vector3(center.x, 0.18, center.z)
	var imp:= Vector3(impact.x, maxf(0.3, impact.y), impact.z)
	# 1. Core Furnace eruption + chain bridge if arrow struck away from Shrine center
	furnace(center, radius)
	if imp.distance_to(foot) > 4.0:
		impact_star(imp + Vector3(0, 0.8, 0), Color(1.0, 0.97, 0.80, 1.0), 4.5, 0.36)
		bolt(imp + Vector3(0, 1.0, 0), foot + Vector3(0, 1.6, 0), Color(1.0, 0.88, 0.48, 0.96), 0.38, 3.2)
	# 2. Vacuum decompression pull -> triple supersonic overpressure Mach rings across entire Domain
	ring(foot + Vector3(0, 0.55, 0), Color(1.0, 0.96, 0.84, 0.92), radius * 0.96, radius * 0.14, 0.18)
	ring(foot + Vector3(0, 0.28, 0), Color(1.0, 0.92, 0.68, 0.96), 1.4, radius * 1.18, 0.62)
	ring(foot + Vector3(0, 5.2, 0), Color(1.0, 0.64, 0.22, 0.88), 1.2, radius * 1.06, 0.72)
	ring(foot + Vector3(0, 12.0, 0), Color(1.0, 0.38, 0.10, 0.80), 1.0, radius * 0.92, 0.84)
	# 3. Expanding thermobaric pressure dome & event-horizon fire corona
	spawn(mesh_sphere, Transform3D(Basis(), foot), Color(1.0, 0.66, 0.22, 0.38), 0.64, "flash", Vector3(2.2, 1.5, 2.2), Vector3(radius * 1.92, radius * 1.18, radius * 1.92))
	spawn(eclipse, Transform3D(Basis(), foot + Vector3(0, 1.2, 0)), Color(1.0, 0.82, 0.38, 0.90), 0.78, "coil", Vector3.ONE * 1.6, Vector3(radius * 1.35, radius * 0.45, radius * 1.35))
	# 4. Towering Shibuya/Shinjuku central thermobaric fire column
	var col_h:= radius * (1.32 + 0.38 * k)
	spawn(flare, Transform3D(Basis(), foot), Color(1.0, 0.94, 0.74, 0.94), 1.35, "coil", Vector3(radius * 0.12, 1.5, radius * 0.12), Vector3(radius * 0.48, col_h, radius * 0.48))
	spawn(flare, Transform3D(Basis(Vector3.UP, 1.57), foot), Color(1.0, 0.48, 0.12, 0.88), 1.48, "coil", Vector3(radius * 0.22, 1.2, radius * 0.22), Vector3(radius * 0.82, col_h * 0.88, radius * 0.82))
	# 5. Deflagration-to-detonation chain reaction across suspended dust pockets throughout the sealed Shrine
	var pockets:= maxi(8, int((10.0 + 6.0 * k) * amount_mult))
	for i in pockets:
		var ang:= i * TAU / float(pockets) + 0.27 * sin(i * 2.3)
		var dist_f:= 0.32 + 0.60 * absf(cos(i * 5.1))
		var p:= foot + Vector3(cos(ang), 0.0, sin(ang)) * (radius * dist_f)
		var p_air:= p + Vector3(0, 1.2 + 4.5 * absf(sin(i * 3.7)), 0)
		bolt(imp + Vector3(0, 1.1, 0), p_air, Color(1.0, 0.82, 0.34, 0.90), 0.32, 2.0)
		burst(p_air, Color(1.0, 0.56, 0.14, 0.76), 0.8, 5.2 + 3.4 * k, 0.48)
		spawn(flare, Transform3D(Basis(Vector3.UP, float(i) * 0.9), p), Color(1.0, 0.44, 0.10, 0.82), 0.92, "coil", Vector3(1.1, 1.0, 1.1), Vector3(4.6, 14.0 + 12.0 * k, 4.6))
		if i % 2 == 0:
			impact_star(p_air, Color(1.0, 0.92, 0.62, 0.92), 2.6, 0.26)

# A body-sized event horizon, with the corona drawn outside its silhouette.
func hollow_sky(p: Vector3, path: Vector3, r: float, t: float, wave:= false) -> void:
	var front:= path.normalized()
	if front.length_squared() < 0.99:
		front = Vector3.FORWARD
	var basis:= Basis(Quaternion(Vector3.UP, front))
	var palette:= [Color("3a80fff2"), Color("ff3268e2"), Color("b256fff5"), Color("fcf2fff2")]
	if wave:
		spawn(eclipse, Transform3D(basis, p), Color("e27effd8"), 0.84, "coil", Vector3.ONE * 0.9, Vector3.ONE * r * 2.2)
		ring(p, Color("f8d6ffe4"), 0.3, r * 2.45, 0.78, front)
		ring(Vector3(p.x, 0.2, p.z), Color("b86effe6"), 1.0, r * 2.8, 0.94)
		burst(p, Color("c898ff72"), 0.7, r * 1.55, 0.52)
		impact_star(p, Color("f5d6ffff"), r * 1.45, 0.42)
		for i in 12:
			var d:= basis * Vector3(cos(i * PI / 6.0), 0.35 * sin(i * 1.5), sin(i * PI / 6.0))
			bolt(p + d * r * 0.42, p + d * r * (1.38 + 0.52 * absf(sin(i * 13.0))), palette[i % 4], 0.34, 3.8)
			if i % 3 == 0:
				sparks(p + d * r * 0.67, palette[i % 4], 2.6)
		return
	var count:= 4 if amount_mult >= 0.65 else 3
	for i in count:
		var a:= (1 if i % 2 == 0 else -1) * (t * 4.8 + i * 1.4)
		var xf:= basis * Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.17 + 0.32 * i)
		var size:= r * (1.22 + 0.16 * i + 0.08 * sin(9.0 * t + i))
		spawn(whirl, Transform3D(xf, p), palette[i], 0.23, "coil", Vector3.ONE * size, Vector3.ONE * size * (0.67 if i % 2 == 0 else 1.24))
		var tip:= xf * Vector3.RIGHT * r
		var tail:= p - front * r * 1.55 + tip.rotated(front, 0.81) * 1.35
		bolt(p + tip * 0.87, tail, palette[i], 0.18, 2.6)
		if i < 2:
			flash(p + tip * 0.82, palette[i], r * 0.13, 0.20)
	ring(p, Color("f2e2ffb8"), r * 0.68, r * 1.20, 0.22, front)
var eclipse: ArrayMesh
func _eclipse() -> ArrayMesh:
	# Single-surface event horizon corona: blazing inner rim + staggered torn arcs + radial shards
	var m:= MeshKit.new()
	var c_in:= Color(1.0, 1.0, 1.0, 1.0)
	var c_out:= Color(1.0, 1.0, 1.0, 0.0)
	for i in 32:
		var a0:= TAU * i / 32.0
		var a1:= TAU * (i + 1) / 32.0
		var d0:= Vector3(cos(a0), 0, sin(a0))
		var d1:= Vector3(cos(a1), 0, sin(a1))
		m._quad_c(d0 * 0.62, d1 * 0.62, d1 * 0.76, d0 * 0.76, Vector3.UP, c_out, c_out, c_in, c_in)
		m._quad_c(d0 * 0.76, d1 * 0.76, d1 * 0.90, d0 * 0.90, Vector3.UP, c_in, c_in, c_out, c_out)
	for layer in 3:
		var bands:= 12 if layer < 2 else 44
		for i in bands:
			var base:= (i + 0.43 * layer) * TAU / bands
			var span:= (0.66 + 0.2 * sin(i * 4.6)) * TAU / bands
			var l:= Vector3.ZERO
			var h:= Vector3.ZERO
			var prev_a:= 0.0
			var n:= 9 if layer < 2 else 3
			for j in n + 1:
				var t:= j / float(n)
				var a:= base + t * span
				var v:= Vector3(cos(a), 0, sin(a))
				var r:= 0.68 + layer * 0.105 + 0.036 * sin(9.0 * a + t) + 0.018 * cos(27.0 * a)
				var q:= v * r + Vector3.UP * 0.085 * sin(7.0 * a + layer)
				var env:= sin(PI * t)
				var width:= (0.082 if layer < 2 else 0.125 + 0.12 * sin(i * 2.7)) * env
				var out:= q + v * width + v.cross(Vector3.UP) * 0.35 * width
				if j > 0:
					m._quad_c(l, h, out, q, Vector3.UP, Color(1, 1, 1, prev_a), c_out, c_out, Color(1, 1, 1, env))
				l = q
				h = out
				prev_a = env
	return m.commit()

