class_name Fx
extends Node3D
const ADD_POOL:= 64
const MIX_POOL:= 24
const PARTICLES:= 8
var cam: Camera3D
var amount_mult:= 1.0
var mesh_sphere: ArrayMesh
var mesh_ring: ArrayMesh
var mesh_disc: ArrayMesh
var mesh_box: ArrayMesh
var mesh_crescent: ArrayMesh
var mesh_quad: ArrayMesh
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
	eclipse = _mk("fx_eclipse",_eclipse)
	whirl = _mk("fx_whirl", func () -> ArrayMesh: return _ribbon(false))
	flare = _mk("fx_flare", func () -> ArrayMesh: return _ribbon(true))
	_rng.seed = 99
	mesh_sphere = _mk("fx_sphere", func () -> ArrayMesh: return MeshKit.new().sphere(Transform3D(), 1.0, 12, 8, Color.WHITE).commit())
	mesh_ring = _mk("fx_ring", func () -> ArrayMesh:
		var rk:= MeshKit.new()
		for i in 32:
			var a:= TAU * (i + 0.5) / 32.0
			rk.box(Transform3D(Basis(Vector3.UP, - a + PI * 0.5), Vector3(cos(a), 0, sin(a)) * 0.93), Vector3(0.2, 0.02, 0.14), Color.WHITE)
		return rk.commit())
	mesh_disc = _mk("fx_disc", func () -> ArrayMesh: return MeshKit.new().cyl(Transform3D(), 1.0, 1.0, 0.01, 28, Color.WHITE).commit())
	mesh_box = _mk("fx_box", func () -> ArrayMesh: return MeshKit.new().box(Transform3D(), Vector3.ONE, Color.WHITE).commit())
	mesh_quad = _mk("fx_quad", func () -> ArrayMesh: return MeshKit.new().quad2(Transform3D(), 1.0, 1.0, Color.WHITE).commit())
	mesh_crescent = _mk("fx_crescent", func () -> ArrayMesh:
		var ck:= MeshKit.new()
		for i in 12:
			var a0:= lerpf(-1.1, 1.1, i / 12.0)
			var a1:= lerpf(-1.1, 1.1, (i + 1) / 12.0)
			var p0:= Vector3(sin(a0), 0, cos(a0) - 1.0)
			var p1:= Vector3(sin(a1), 0, cos(a1) - 1.0)
			var mid:= (p0 + p1) * 0.5
			var th:= 0.05 + 0.09 * (1.0 - absf(a0 + a1) / 2.2)
			ck.box(Transform3D(Basis(Vector3.UP, atan2(p1.x - p0.x, p1.z - p0.z) - PI * 0.5), mid), Vector3(p0.distance_to(p1) * 1.08, 0.02, th), Color.WHITE)
		return ck.commit())
	for b in 4:
		mesh_bolts.append(_mk("fx_bolt_%d" % b, func () -> ArrayMesh:
			var br:= RandomNumberGenerator.new()
			br.seed = 990 + b
			var bk:= MeshKit.new()
			var prev:= Vector3.ZERO
			for i in 7:
				var nx:= Vector3((i + 1) / 7.0, br.randf_range(-0.12, 0.12) if i < 6 else 0.0, br.randf_range(-0.08, 0.08) if i < 6 else 0.0)
				var mid:= (prev + nx) * 0.5
				var d:= nx - prev
				var bas:= Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
				bk.box(Transform3D(bas, mid), Vector3(0.03, 0.03, d.length() * 1.05), Color.WHITE)
				prev = nx
			return bk.commit()))
	for i in ADD_POOL:
		_add.append(_make_item(false))
	for i in MIX_POOL:
		_mix.append(_make_item(true))
	var spark_mat:= add_material(Color.WHITE)
	var dust_mat:= add_material(Color.WHITE, true)
	var small:= _mk("fx_spark", func () -> ArrayMesh: return MeshKit.new().box(Transform3D(), Vector3(0.09, 0.09, 0.09), Color.WHITE).commit())
	var puff:= _mk("fx_puff", func () -> ArrayMesh: return MeshKit.new().sphere(Transform3D(), 0.35, 6, 4, Color.WHITE).commit())
	for i in PARTICLES:
		_parts.append(_make_emitter(small, spark_mat, 24, 0.55, 5.0, 13.0, Vector3(0, -14, 0)))
	for i in 4:
		_dust.append(_make_emitter(puff, dust_mat, 14, 0.9, 1.5, 4.0, Vector3(0, 1.0, 0)))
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
	p.scale_amount_max = 1.4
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
	mi.visible = true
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
		mi.global_transform.basis = Basis.looking_at(- to.normalized(), Vector3.UP)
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
func slash(pos: Vector3, dir: Vector3, col: Color, length: float, width: float, life: float, tilt:= 0.0) -> void:
	if dir.length_squared() < 1e-06 or length < 0.01:
		return
	var d:= dir.normalized()
	var b:= Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.FORWARD, tilt)
	spawn(mesh_box, Transform3D(b, pos), col, life, "line", Vector3(width, width * 0.25, length * 0.3), Vector3(width * 0.15, width * 0.05, length))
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
	p.initial_velocity_max = 13.0 * clampf(strength, 0.4, 2.0)
	var want:= maxi(6, int(24 * amount_mult))
	if p.amount != want:
		p.amount = want
	p.visible = true
	p.restart()
	p.emitting = true
func dust(pos: Vector3, col:= Color(0.55, 0.53, 0.5, 0.55)) -> void:
	if recorder:
		recorder.ev("dustfx", [pos, col])
	var p:= _dust[_dust_i]
	_dust_i = (_dust_i + 1) % _dust.size()
	p.global_position = pos
	p.color = col
	var want:= maxi(4, int(14 * amount_mult))
	if p.amount != want:
		p.amount = want
	p.visible = true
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
					mi.scale = (it["s0"] as Vector3).lerp(it["s1"], p*(2.0-p))
					mi.rotate_object_local(Vector3.UP,dt*4.0)
					a = col.a*(1.0-p*p)
				"burst":
					var e:= 1.0 - pow(1.0 - p, 3.0)
					mi.scale = (it["s0"] as Vector3).lerp(it["s1"], e)
					a = col.a * (1.0 - p) * (1.0 - p)
				"flash":
					a = col.a * (1.0 - p)
				"line":
					var e2:= minf(1.0, p * 5.0)
					var sc0: Vector3 = it["s0"]
					var sc1: Vector3 = it["s1"]
					mi.scale = Vector3(lerpf(sc0.x, sc1.x, p), lerpf(sc0.y, sc1.y, p), lerpf(sc0.z, sc1.z, e2))
					a = col.a * (1.0 - p)
				"hold":
					a = col.a * (0.6 + 0.4 * sin(t * 18.0)) * minf(1.0, (life - t) * 6.0)
			(it["mat"] as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, a)
			if it["face"]:
				_face(mi)
func warmup(at: Vector3) -> void:
	burst(at, Color(0.3, 0.6, 1.0), 0.5, 0.6, 0.3)
	ring(at, Color(1, 0.3, 0.2), 1.0, 1.2, 0.3)
	slash(at, Vector3.FORWARD, Color.WHITE, 2.0, 0.3, 0.3)
	bolt(at, at + Vector3(1, 0.5, 0), Color.RED, 0.3)
	bolt(at, at + Vector3(1, -0.5, 0), Color.BLACK, 0.3, 1.0, true)
	telegraph_circle(at, 1.0, 0.3)
	spawn(mesh_crescent, Transform3D(Basis(), at), Color.WHITE, 0.3, "flash", Vector3.ONE, Vector3.ONE)
	spawn(mesh_quad, Transform3D(Basis(), at), Color(0.2, 0.2, 0.2, 0.5), 0.3, "flash", Vector3.ONE, Vector3.ONE, true, true)
	sparks(at, Color.WHITE)
	dust(at)

var whirl: ArrayMesh
var flare: ArrayMesh
func _ribbon(fire: bool) -> ArrayMesh:
	var mb:= MeshKit.new()
	for arm in (9 if fire else 3):
		var a:= TAU*arm/(9.0 if fire else 3.0)
		var left:= Vector3.ZERO
		var right:= Vector3.ZERO
		for i in 33:
			var u:= float(i)/32
			var angle:= a+(u*2.7+sin(9*u+arm)*0.22 if fire else 4.3*u)
			var axis:= Vector3(cos(angle),0,sin(angle))
			var span:= 0.005+pow(sin(PI*u*0.999),0.78)*(0.23 if fire else 0.063)
			var mid:= axis*(0.33+u*0.73)+Vector3.UP*0.115*sin(3*angle+u*4)
			var edge:= (axis+Vector3.UP*0.6)*span
			if fire:
				mid = axis*(0.93-0.72*u+0.068*sin(arm+u*13))+Vector3.UP*u*(0.83+0.17*sin(arm*19))
				edge = axis.cross(Vector3.UP)*span
			if i>0:
				mb._quad(left,right,mid+edge,mid-edge,axis if fire else Vector3.UP,Color.WHITE)
			left = mid-edge
			right = mid+edge
	return mb.commit()

func vortex(pos: Vector3, kind: String, radius: float, t: float, dir: Vector3) -> void:
	var pull:= kind.begins_with("blue")
	var both:= kind=="purple"
	var hot:= kind=="fuga"
	var c:= Color("27a0ffe0") if pull else (Color("ff9118df") if hot else Color("ff183adf"))
	var center:= Color("bdedffdb") if pull else Color("fff1aeba")
	if both:
		center = Color("dbaaffbb")
	var axis:= dir.normalized() if dir.length_squared()>0.01 else Vector3.UP
	var orient:= Basis(Quaternion(Vector3.UP,axis))
	var r:= radius*(1.0+0.063*sin(t*23))
	var layers:= 3 if both else 2
	for layer in layers:
		var spin:= (1 if layer%2==0 else -1)*(t*11+0.72*layer)
		var base:= orient*Basis(Vector3.UP,spin)*Basis(Vector3.RIGHT,0.32+0.86*layer)
		var col:= (Color("5282ffe8") if layer==0 else (Color("ff5285c5") if layer==1 else Color("b671ffda"))) if both else (c if layer==0 else center)
		var size:= r*(1.7+layer*0.32)
		var large:= Vector3.ONE*size*1.27
		var small:= Vector3.ONE*size*0.58
		spawn(whirl,Transform3D(base,pos),col,0.19 if pull else 0.137,"coil",large if pull else small,small if pull else large)
	if radius<0.28:
		return
	var d:= orient*Vector3(cos(t*31),0,sin(t*31))
	if both or hot:
		var tail:= pos-axis*r*(4.2 if hot else 2.5)
		bolt(pos+d*r*0.55,tail-d*r*0.7,c if hot else Color("9698ffca"),0.15,1.25)
		bolt(pos-d*r*0.6,tail+d*r*0.73,center,0.12,0.65)
	elif pull:
		bolt(pos+d*r*2.3,pos,Color("74d8ffae"),0.1,0.57)
	else:
		ring(pos,Color("ff574986"),0.3*r,2.0*r,0.18,axis)
	flash(pos,center,r*0.47,0.11)

func furnace(pos: Vector3, radius: float) -> void:
	var foot:= Vector3(pos.x,0.15,pos.z)
	ring(foot,Color("fff9c3ff"),0.8,radius,0.74)
	ring(foot,Color("ff4b21cd"),radius*0.24,radius,1.08)
	for i in 3:
		var c:= [Color("ff4217b3"),Color("ff961acc"),Color("ffe6aece")][i] as Color
		var r:= radius*(0.95-0.264*i)
		spawn(flare,Transform3D(Basis(Vector3.UP,i*2.18),foot),c,1.12-i*0.15,"coil",Vector3(r*0.14,1,r*0.14),Vector3(r,radius*(0.89+i*0.39),r))
		spawn(whirl,Transform3D(Basis(Vector3.UP,i*1.1),foot+Vector3.UP*(0.4+i*1.5)),c,0.88,"coil",Vector3(0.9,0.1,0.9),Vector3(radius,5,radius))
	var count:= maxi(6,int(14*amount_mult))
	for i in count:
		var axis:= Vector3.RIGHT.rotated(Vector3.UP,i*TAU/count)
		var base:= foot+axis*radius*(0.35+0.44*absf(cos(i*8)))
		var top:= base+Vector3.UP*radius*(0.24+0.24*sin(i*12.9))+axis*3
		bolt(base,top,Color("ffa835ed"),0.47,2.0)
		spawn(flare,Transform3D(Basis(Vector3.UP,float(i)),base),Color("ff721bb8"),0.58+0.17*cos(i*2), "coil",Vector3(0.9,1,0.9),Vector3(3.2,top.y+3.0,3.2))
		if i%3==0:
			sparks(base+Vector3.UP,Color("ffc771"),1.7)


# A body-sized event horizon, with the corona drawn outside its silhouette.
func hollow_sky(p: Vector3, path: Vector3, r: float, t: float, wave:= false) -> void:
	var front:= path.normalized()
	if front.length_squared()<0.99:
		front = Vector3.FORWARD
	var basis:= Basis(Quaternion(Vector3.UP,front))
	var palette:= [Color("377bffeb"),Color("ff3266d9"),Color("a953ffef"),Color("faeeffec")]
	if wave:
		spawn(eclipse,Transform3D(basis,p),Color("dc76ffcb"),0.79,"coil",Vector3.ONE*0.9,Vector3.ONE*r*2.1)
		ring(p,Color("f5d1ffdc"),0.3,r*2.35,0.75,front)
		ring(Vector3(p.x,0.2,p.z),Color("b06bffdf"),1,r*2.7,0.91)
		burst(p,Color("c294ff66"),0.7,r*1.5,0.5)
		for i in 12:
			var d:= basis*Vector3(cos(i*PI/6),0.35*sin(i*1.5),sin(i*PI/6))
			bolt(p+d*r*0.42,p+d*r*(1.34+0.5*absf(sin(i*13))),palette[i%4],0.32,3.7)
			if i%3==0:
				sparks(p+d*r*0.67,palette[i%4],2.5)
		return
	var count:= 4 if amount_mult>=0.65 else 3
	for i in count:
		var a:= (1 if i%2==0 else -1)*(t*4.7+i*1.4)
		var xf:= basis*Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,0.17+0.32*i)
		var size:= r*(1.20+0.16*i+0.08*sin(9*t+i))
		spawn(whirl,Transform3D(xf,p),palette[i],0.22,"coil",Vector3.ONE*size,Vector3.ONE*size*(0.67 if i%2==0 else 1.21))
		var tip:= xf*Vector3.RIGHT*r
		var tail:= p-front*r*1.5+tip.rotated(front,0.81)*1.32
		bolt(p+tip*0.87,tail,palette[i],0.17,2.5)
		if i<2:
			flash(p+tip*0.82,palette[i],r*0.12,0.19)
	ring(p,Color("efdfffaa"),r*0.68,r*1.17,0.22,front)
var eclipse: ArrayMesh
func _eclipse() -> ArrayMesh:
	# Two staggered torn arcs and an uneven band of radial fragments.
	var m:= MeshKit.new()
	for layer in 3:
		var bands:= 11 if layer<2 else 41
		for i in bands:
			var base:= (i+0.43*layer)*TAU/bands
			var span:= (0.65+0.2*sin(i*4.6))*TAU/bands
			var l:= Vector3.ZERO
			var h:= Vector3.ZERO
			var n:= 9 if layer<2 else 3
			for j in n+1:
				var t:= j/float(n)
				var a:= base+t*span
				var v:= Vector3(cos(a),0,sin(a))
				var r:= 0.68+layer*0.102+0.034*sin(9*a+t)+0.018*cos(27*a)
				var q:= v*r+Vector3.UP*0.08*sin(7*a+layer)
				var width:= (0.078 if layer<2 else 0.12+0.116*sin(i*2.7))*sin(PI*t)
				var out:= q+v*width+v.cross(Vector3.UP)*0.35*width
				if j>0:
					m._quad(l,h,out,q,Vector3.UP,Color.WHITE)
				l = q
				h = out
	return m.commit()

