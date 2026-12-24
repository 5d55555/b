class_name Recorder
extends RefCounted
const RATE:= 20.0
const MAX_T:= 180.0
const SLOTS:= 6
const ALLY_KINDS:= ["rika", "dog", "nue", "maho", "dogb", "agito","geto"]
const COSMETIC:= ["debris", "dustfx", "spark", "sfx", "ann", "sub", "flash", "num", "slash", "fade", "title"]
var map_id:= "shinjuku"
var active:= false
var clock:= 0.0
var frames: Array[PackedFloat32Array] = []
var times:= PackedFloat32Array()
var gtimes:= PackedFloat32Array()
var events: Array = []
var meshes: Array[Mesh] = []
var _mesh_id:= {}
var props:= {}
var _live:= {}
var _seen:= {}
var _next_prop:= 0
var _next_t:= 0.0
var _trim_at:= 0.0
func start() -> void:
	active = true
	clock = 0.0
	_next_t = 0.0
func stop() -> void:
	active = false
func length() -> float:
	return 0.0 if times.is_empty() else times[times.size() - 1] - times[0]
func ev(kind: String, args: Array = []) -> void:
	if not active:
		return
	var e:= [clock, kind]
	e.append_array(args)
	events.append(e)
func track(node: Node3D, kind: String, inf: Dictionary) -> void:
	if not active or node == null:
		return
	var id:= _next_prop
	_next_prop += 1
	props[id] = {"kind": kind, "inf": inf.duplicate()}
	_live[id] = node
func mesh_id(m: Mesh) -> int:
	if _mesh_id.has(m):
		return _mesh_id[m]
	meshes.append(m)
	_mesh_id[m] = meshes.size() - 1
	return meshes.size() - 1
static func put_xf(a: PackedFloat32Array, t: Transform3D) -> void:
	a.append(t.basis.x.x); a.append(t.basis.x.y); a.append(t.basis.x.z)
	a.append(t.basis.y.x); a.append(t.basis.y.y); a.append(t.basis.y.z)
	a.append(t.basis.z.x); a.append(t.basis.z.y); a.append(t.basis.z.z)
	a.append(t.origin.x); a.append(t.origin.y); a.append(t.origin.z)
static func put_v3(a: PackedFloat32Array, v: Vector3) -> void:
	a.append(v.x); a.append(v.y); a.append(v.z)
static func put_col(a: PackedFloat32Array, c: Color) -> void:
	a.append(c.r); a.append(c.g); a.append(c.b); a.append(c.a)
func advance(delta: float) -> void:
	if active:
		clock += minf(delta, 0.15)
func snap(b: Node, force:= false) -> void:
	if not active:
		return
	if clock < _next_t - 0.0005 and not force:
		return
	_next_t = maxf(_next_t + 1.0 / RATE, clock + 0.25 / RATE)
	var a:= PackedFloat32Array()
	var cam: Camera3D = b.cam
	put_xf(a, cam.global_transform)
	a.append(cam.fov)
	a.append(float(b.view_mode) if b.state=="fight" else 0.0)
	_put_vm(a, b.vm)
	var al: Array = [b.geto] if b.summer else (b.roster.allies if b.roster != null else [])
	for i in 2:
		a.append(float(ALLY_KINDS.find("geto" if b.summer else (al[i] as Rika).kind)) if i < al.size() and is_instance_valid(al[i]) else -1.0)
	a.append(float(ALLY_KINDS.find("agito")) if b.agito else -1.0)
	for f: Fighter in [b.gojo, b.sukuna, b.mahoraga, al[0] if al.size() > 0 else null, al[1] if al.size() > 1 else null,b.agito]:
		_put_fighter(a, f, b)
	_put_fx(a, b.fx)
	_put_props(a, b.vm)
	frames.append(a)
	times.append(clock)
	gtimes.append(float(b.t_total))
	if clock - _trim_at > 10.0:
		_trim_at = clock
		_trim()
func _put_vm(a: PackedFloat32Array, vm: Viewmodel) -> void:
	a.append(1.0 if vm.visible else 0.0)
	put_xf(a, vm.transform)
	put_xf(a, vm.arm_l.transform)
	put_xf(a, vm.arm_r.transform)
	var keys:= Viewmodel.SHAPES.keys()
	a.append(float(maxi(0, keys.find(vm._shape_l))))
	a.append(float(maxi(0, keys.find(vm._shape_r))))
	for gl: MeshInstance3D in [vm.glow_l, vm.glow_r]:
		a.append(1.0 if gl.visible else 0.0)
		put_xf(a, gl.transform)
	put_col(a, vm._gl_mat.albedo_color)
	put_col(a, vm._gr_mat.albedo_color)
	a.append(vm.wound_l)
	a.append(vm.wound_r)
	a.append(1.0 if vm.sword_on else 0.0)
func _put_fighter(a: PackedFloat32Array, f: Fighter, b: Node) -> void:
	var here: bool = f != null and is_instance_valid(f) and f.is_inside_tree() and f.visible
	if here and f != b.gojo and f != b.sukuna:
		here = f.rig.visible
	a.append(1.0 if here else 0.0)
	if not here:
		return
	var r: Rig = f.rig
	a.append(1.0 if (f==b.gojo and b.gojo.kit=="sukuna_true") or (f==b.sukuna and b.sukuna.reformed) else 0.0)
	put_xf(a, r.global_transform)
	put_v3(a, r.body.position)
	put_v3(a, r.body.rotation)
	for j: String in Rig.JOINTS:
		put_v3(a, (r.joints[j] as Node3D).rotation)
	a.append(float(r.dangles.size()))
	for d: Dictionary in r.dangles:
		put_v3(a, (d["n"] as Node3D).rotation)
	var lid:= 0.0
	if not r.lids.is_empty() and r.lids[0].visible:
		lid = r.lids[0].scale.y
	a.append(lid)
	a.append(r.mouth_node.scale.y if r.mouth_node != null and r.mouth_node.visible else 0.0)
	for side: String in ["l", "r"]:
		var h: Dictionary = r._hands.get(side, {})
		a.append(1.0 if h.has("fist") and (h["fist"] as Node3D).visible else 0.0)
	if r.extras.has("wheel"):
		var wheel: Node3D = r.extras["wheel"]
		put_v3(a,Vector3(wheel.rotation.y,wheel.scale.x,1.0 if wheel.visible else 0.0))
	else:
		put_v3(a,Vector3.ZERO)
	a.append(r.flash)
	put_v3(a, Vector3(r.flash_color.r, r.flash_color.g, r.flash_color.b))
	a.append(1.0 if (r.joints["spine"] as Node3D).visible else 0.0)
	a.append(1.0 if f == b.gojo and b._cut_cap != null and is_instance_valid(b._cut_cap) else 0.0)
	var sh: MeshInstance3D = f.shadow
	var sv: bool = sh != null and is_instance_valid(sh) and sh.visible
	a.append(1.0 if sv else 0.0)
	put_xf(a, sh.global_transform if sv else Transform3D())
	var sky = r.sky_effect
	put_v3(a,Vector3(1.0 if sky.enabled else 0.0,sky.elapsed,sky.strength) if sky else Vector3.ZERO)
	put_v3(a,r.extras.uro_hair.rotation if sky else Vector3.ZERO)
	a.append(f.hp)
	a.append(f.max_hp)
func _put_fx(a: PackedFloat32Array, fx: Fx) -> void:
	var at:= a.size()
	a.append(0.0)
	var n:= 0
	for pool_i in 2:
		var pool: Array[Dictionary] = fx._add if pool_i == 0 else fx._mix
		for i in pool.size():
			var it: Dictionary = pool[i]
			var mi: MeshInstance3D = it["mi"]
			if not it["active"] or not mi.visible or mi.mesh == null:
				continue
			a.append(float(i + pool_i * 1000))
			a.append(float(mesh_id(mi.mesh)) + (0.5 if it["face"] else 0.0))
			put_xf(a, mi.global_transform)
			put_col(a, (it["mat"] as StandardMaterial3D).albedo_color)
			n += 1
	a[at] = float(n)
func _put_props(a: PackedFloat32Array, vm: Node) -> void:
	var at:= a.size()
	a.append(0.0)
	var n:= 0
	for id: int in _live.keys():
		# A thrown prop may be freed between two recorded frames.
		if not is_instance_valid(_live[id]) or not _live[id].is_inside_tree():
			_live.erase(id)
			continue
		var node: Node3D = _live[id]
		_seen[id] = clock
		a.append(float(id))
		a.append(1.0 if node.is_visible_in_tree() else 0.0)
		a.append(1.0 if node.get_parent() == vm else 0.0)
		put_xf(a, node.global_transform)
		n += 1
	a[at] = float(n)
func _trim() -> void:
	if times.is_empty() or clock - times[0] <= MAX_T:
		return
	var cut:= 0
	while cut < times.size() and clock - times[cut] > MAX_T:
		cut += 1
	frames = frames.slice(cut)
	times = times.slice(cut)
	gtimes = gtimes.slice(cut)
	var t0:= times[0] if not times.is_empty() else clock
	for id: int in props.keys():
		if float(_seen.get(id, -1.0)) < t0 and not _live.has(id):
			props.erase(id)
			_seen.erase(id)
	var keep: Array = []
	for e: Array in events:
		if float(e[0]) >= t0 or not (str(e[1]) in COSMETIC):
			keep.append(e)
	events = keep
class Reader:
	var a: PackedFloat32Array
	var i:= 0
	func _init(arr: PackedFloat32Array) -> void:
		a = arr
	func f() -> float:
		i += 1
		return a[i - 1]
	func v3() -> Vector3:
		i += 3
		return Vector3(a[i - 3], a[i - 2], a[i - 1])
	func col() -> Color:
		i += 4
		return Color(a[i - 4], a[i - 3], a[i - 2], a[i - 1])
	func xf() -> Transform3D:
		i += 12
		return Transform3D(Basis(Vector3(a[i - 12], a[i - 11], a[i - 10]), Vector3(a[i - 9], a[i - 8], a[i - 7]), Vector3(a[i - 6], a[i - 5], a[i - 4])),
			Vector3(a[i - 3], a[i - 2], a[i - 1]))
static func decode(arr: PackedFloat32Array) -> Dictionary:
	var r:= Reader.new(arr)
	var out:= {}
	out["cam"] = r.xf()
	out["fov"] = r.f()
	out["view"] = int(r.f())
	var vm:= {}
	vm["vis"] = r.f() > 0.5
	vm["xf"] = r.xf()
	vm["l"] = r.xf()
	vm["r"] = r.xf()
	vm["sl"] = int(r.f())
	vm["sr"] = int(r.f())
	vm["gl_vis"] = r.f() > 0.5
	vm["gl"] = r.xf()
	vm["gr_vis"] = r.f() > 0.5
	vm["gr"] = r.xf()
	vm["gl_col"] = r.col()
	vm["gr_col"] = r.col()
	vm["wl"] = r.f()
	vm["wr"] = r.f()
	vm["sw"] = r.f() > 0.5
	out["vm"] = vm
	out["ally"] = [int(r.f()), int(r.f()), int(r.f())]
	var fs: Array = []
	for s in SLOTS:
		if r.f() < 0.5:
			fs.append({})
			continue
		var d:= {}
		d["true_form"] = r.f()>0.5
		d["xf"] = r.xf()
		d["bp"] = r.v3()
		d["br"] = r.v3()
		var js: Array[Vector3] = []
		for j in Rig.JOINTS.size():
			js.append(r.v3())
		d["j"] = js
		var dn:= int(r.f())
		var ds: Array[Vector3] = []
		for k in dn:
			ds.append(r.v3())
		d["dg"] = ds
		d["lid"] = r.f()
		d["mouth"] = r.f()
		d["fist_l"] = r.f() > 0.5
		d["fist_r"] = r.f() > 0.5
		d["wheel"] = r.v3()
		d["flash"] = r.f()
		d["flash_col"] = r.v3()
		d["spine"] = r.f() > 0.5
		d["cut"] = r.f() > 0.5
		d["sh_vis"] = r.f() > 0.5
		d["sh"] = r.xf()
		d["sky"] = r.v3()
		d["hair"] = r.v3()
		d["hp"] = r.f()
		d["mhp"] = r.f()
		fs.append(d)
	out["f"] = fs
	var fxd:= {}
	var n:= int(r.f())
	for k in n:
		var key:= int(r.f())
		var m:= r.f()
		fxd[key] = [int(m), fmod(m, 1.0) > 0.25, r.xf(), r.col()]
	out["fx"] = fxd
	var pr:= {}
	var np:= int(r.f())
	for k in np:
		var id:= int(r.f())
		var vis:= r.f() > 0.5
		var held:= r.f() > 0.5
		pr[id] = [vis, r.xf(), held]
	out["props"] = pr
	return out
