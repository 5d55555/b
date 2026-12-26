class_name MeshKit
extends RefCounted
const BAKE_DIR:= "res://baked/"
static var bake_mode:= false
static var force_build:= false
var v:= PackedVector3Array()
var n:= PackedVector3Array()
var c:= PackedColorArray()
var smooth_angle:= 0.0
# Opt in only for articulated characters and viewmodels. World, HUD and FX
# keep their independent tessellation budgets.
var sculpt:= false

static func character() -> MeshKit:
	var k:= MeshKit.new()
	k.sculpt = true
	k.smooth_angle = 62.0
	return k

# Monotone cubic midpoint of a profile. Limit tangents at each change in
# slope so narrow cuffs, fingers and ankles stay inside the authored extrema.
static func _mid(a: float,b: float,d: float,e: float) -> float:
	var step:= d-b
	var l:= b-a
	var r:= e-d
	var u:= 2*l*step/(l+step) if l*step>0.0 else 0.0
	var v1:= 2*r*step/(r+step) if r*step>0.0 else 0.0
	return (b+d)*0.5+(u-v1)*0.125

static func _profile(sections: Array) -> Array:
	var out:= []
	for i in sections.size()-1:
		var a: Array = sections[maxi(i-1,0)]
		var b: Array = sections[i]
		var d: Array = sections[i+1]
		var e: Array = sections[mini(i+2,sections.size()-1)]
		out.append(b)
		if absf(d[0]-b[0])<0.018:
			continue
		var row:= [(b[0]+d[0])*0.5]
		for j in range(1,4):
			row.append(_mid(a[j],b[j],d[j],e[j]))
		row.append((b[4] as Color).lerp(d[4],0.5))
		out.append(row)
	out.append(sections.back())
	return out

func _tri(a: Vector3, b: Vector3, d: Vector3, out_dir: Vector3, col: Color) -> void:
	var nn:= (b - a).cross(d - a)
	if nn.length_squared() < 1e-12:
		return
	if nn.dot(out_dir) > 0.0:
		var t:= b
		b = d
		d = t
		nn = - nn
	var normal:= - nn.normalized()
	v.append(a); v.append(b); v.append(d)
	n.append(normal); n.append(normal); n.append(normal)
	c.append(col); c.append(col); c.append(col)
func _tri_c(a: Vector3, b: Vector3, d: Vector3, out_dir: Vector3, ca: Color, cb: Color, cd: Color) -> void:
	var nn:= (b - a).cross(d - a)
	if nn.length_squared() < 1e-12:
		return
	if nn.dot(out_dir) > 0.0:
		var t:= b; b = d; d = t
		var tc:= cb; cb = cd; cd = tc
		nn = - nn
	var normal:= - nn.normalized()
	v.append(a); v.append(b); v.append(d)
	n.append(normal); n.append(normal); n.append(normal)
	c.append(ca); c.append(cb); c.append(cd)
func _quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, out_dir: Vector3, col: Color) -> void:
	_tri(a, b, d, out_dir, col)
	_tri(a, d, e, out_dir, col)
func _quad_c(a: Vector3, b: Vector3, d: Vector3, e: Vector3, out_dir: Vector3, ca: Color, cb: Color, cd: Color, ce: Color) -> void:
	_tri_c(a, b, d, out_dir, ca, cb, cd)
	_tri_c(a, d, e, out_dir, ca, cd, ce)
func loft(xf: Transform3D, sections: Array, seg: int, caps:= true) -> MeshKit:
	# sections: Array of [y, rx, rz, z_off, Color]
	if sections.size() < 2 or seg < 3:
		return self
	if sculpt:
		seg += ceili(seg*0.55)
		if sections.size()>=3:
			sections = _profile(sections)
	var rings: Array = []
	var centers: Array[Vector3] = []
	var cols: Array[Color] = []
	for s: Array in sections:
		var y: float = s[0]; var rx: float = s[1]; var rz: float = s[2]; var zo: float = s[3]
		var col: Color = s[4]
		var ring: Array[Vector3] = []
		for i in seg:
			var a:= TAU * i / float(seg)
			ring.append(xf * Vector3(cos(a) * rx, y, sin(a) * rz + zo))
		rings.append(ring)
		centers.append(xf * Vector3(0.0, y, zo))
		cols.append(col)
	for r in rings.size() - 1:
		var r0: Array[Vector3] = rings[r]; var r1: Array[Vector3] = rings[r + 1]
		var c0: Color = cols[r]; var c1: Color = cols[r + 1]
		var cen: Vector3 = (centers[r] + centers[r + 1]) * 0.5
		for i in seg:
			var j:= (i + 1) % seg
			var a: Vector3 = r0[i]; var b: Vector3 = r0[j]; var d: Vector3 = r1[j]; var e: Vector3 = r1[i]
			var out: Vector3 = (a + b + d + e) * 0.25 - cen
			_quad_c(a, b, d, e, out, c0, c0, c1, c1)
	if caps:
		var first: Array[Vector3] = rings[0]; var last: Array[Vector3] = rings[rings.size() - 1]
		var axis: Vector3 = (centers[centers.size() - 1] - centers[0]).normalized()
		if axis.length_squared() < 0.01:
			axis = Vector3.UP
		for i in seg:
			var j:= (i + 1) % seg
			_tri(centers[0], first[i], first[j], -axis, cols[0])
			_tri(centers[centers.size() - 1], last[j], last[i], axis, cols[cols.size() - 1])
	return self
func box(xf: Transform3D, size: Vector3, col: Color) -> MeshKit:
	var h:= size * 0.5
	var p:= []
	for i in 8:
		p.append(xf * Vector3(h.x if i & 1 else - h.x, h.y if i & 2 else - h.y, h.z if i & 4 else - h.z))
	var cen:= xf.origin
	var faces:= [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
	for f: Array in faces:
		var a: Vector3 = p[f[0]]; var b: Vector3 = p[f[1]]; var d: Vector3 = p[f[2]]; var e: Vector3 = p[f[3]]
		_quad(a, b, d, e, (a + b + d + e) * 0.25 - cen, col)
	return self
func cyl(xf: Transform3D, r_bot: float, r_top: float, h: float, seg: int, col: Color, caps:= true, col_top:= Color(0, 0, 0, 0)) -> MeshKit:
	if sculpt:
		seg += ceili(seg*(0.55 if maxf(r_bot,r_top)>0.01 else 0.34))
	var ct:= col if col_top.a == 0.0 else col_top
	var axis_c:= xf * Vector3(0, h * 0.5, 0)
	for i in seg:
		var a0:= TAU * i / seg
		var a1:= TAU * (i + 1) / seg
		var b0:= xf * Vector3(cos(a0) * r_bot, 0, sin(a0) * r_bot)
		var b1:= xf * Vector3(cos(a1) * r_bot, 0, sin(a1) * r_bot)
		var t0:= xf * Vector3(cos(a0) * r_top, h, sin(a0) * r_top)
		var t1:= xf * Vector3(cos(a1) * r_top, h, sin(a1) * r_top)
		var mid:= xf * Vector3(cos((a0 + a1) * 0.5), 0.0, sin((a0 + a1) * 0.5)) - xf.origin
		if r_top > 0.0001:
			_quad(b0, b1, t1, t0, mid, col.lerp(ct, 0.5))
		else:
			_tri(b0, b1, t0, (b0 + b1 + t0) / 3.0 - axis_c + mid * 0.01, col.lerp(ct, 0.5))
		if caps:
			var bc:= xf * Vector3.ZERO
			_tri(bc, b0, b1, bc - axis_c, col)
			if r_top > 0.0001:
				var tc:= xf * Vector3(0, h, 0)
				_tri(tc, t1, t0, tc - axis_c, ct)
	return self
func sphere(xf: Transform3D, r: float, seg: int, rings: int, col: Color, sc:= Vector3.ONE) -> MeshKit:
	if sculpt:
		var extra:= 0.42 if r>=0.012 else 0.27
		seg += ceili(seg*extra)
		rings += ceili(rings*extra)
	var cen:= xf.origin
	var pts:= []
	for j in rings + 1:
		var row:= []
		var phi:= PI * j / rings
		for i in seg + 1:
			var th:= TAU * (i%seg if sculpt else i) / seg
			row.append(xf * (Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th)) * r * sc))
		pts.append(row)
	for j in rings:
		for i in seg:
			var a: Vector3 = pts[j][i]; var b: Vector3 = pts[j][i + 1]
			var d: Vector3 = pts[j + 1][i + 1]; var e: Vector3 = pts[j + 1][i]
			var out:= (a + b + d + e) * 0.25 - cen
			if j == 0:
				_tri(a, d, e, out, col)
			elif j == rings - 1:
				_tri(a, b, d, out, col)
			else:
				_quad(a, b, d, e, out, col)
	return self
func quad2(xf: Transform3D, w: float, h: float, col: Color) -> MeshKit:
	var a:= xf * Vector3(- w * 0.5, - h * 0.5, 0)
	var b:= xf * Vector3(w * 0.5, - h * 0.5, 0)
	var d:= xf * Vector3(w * 0.5, h * 0.5, 0)
	var e:= xf * Vector3(- w * 0.5, h * 0.5, 0)
	var nz:= xf.basis.z
	_quad(a, b, d, e, nz, col)
	_quad(a, b, d, e, - nz, col)
	return self
func flat(xf: Transform3D, w: float, d: float, col: Color) -> MeshKit:
	var a:= xf * Vector3(- w * 0.5, 0, - d * 0.5)
	var b:= xf * Vector3(w * 0.5, 0, - d * 0.5)
	var e:= xf * Vector3(w * 0.5, 0, d * 0.5)
	var f:= xf * Vector3(- w * 0.5, 0, d * 0.5)
	_quad(a, b, e, f, xf.basis.y, col)
	return self
func disc(center: Vector3, r: float, seg: int, col: Color) -> MeshKit:
	for i in seg:
		var a0:= TAU * i / seg
		var a1:= TAU * (i + 1) / seg
		_tri(center, center + Vector3(cos(a0), 0, sin(a0)) * r, center + Vector3(cos(a1), 0, sin(a1)) * r, Vector3.UP, col)
	return self
func commit(existing: ArrayMesh = null) -> ArrayMesh:
	var m:= existing if existing else ArrayMesh.new()
	if v.is_empty():
		return m
	var arr:= []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = _smoothed() if smooth_angle > 0.0 else n
	arr[Mesh.ARRAY_COLOR] = c
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
func _smoothed() -> PackedVector3Array:
	var cos_lim:= cos(deg_to_rad(smooth_angle))
	var groups:= {}
	for i in v.size():
		var p:= v[i]
		var key:= Vector3i(roundi(p.x * 2000.0), roundi(p.y * 2000.0), roundi(p.z * 2000.0))
		if groups.has(key):
			(groups[key] as Array).append(i)
		else:
			groups[key] = [i]
	var out:= n.duplicate()
	for key in groups:
		var g: Array = groups[key]
		if g.size() < 2:
			continue
		for i: int in g:
			var acc:= Vector3.ZERO
			for k: int in g:
				if n[k].dot(n[i]) >= cos_lim:
					acc += n[k]
			out[i] = acc.normalized() if acc.length_squared() > 1e-08 else n[i]
	return out
static var bake_saved:= {}
static var bake_failed: Array[String] = []
static func baked(key: String) -> ArrayMesh:
	if bake_mode or force_build:
		return null
	var p:= BAKE_DIR + key + ".res"
	if ResourceLoader.exists(p):
		return load(p) as ArrayMesh
	return null
# HD portraits are stored separately. Require the full set for the rig.
const HD_BODIES:=["body_shoko","body_miwa"]
static func group(key: String) -> Dictionary:
	if bake_mode or force_build:
		return {}
	var result:=_read_group(key)
	if key=="body_uro":
		var limbs:=_read_group("body_uro_limbs")
		if not (result.has("spine") and result.has("hips") and limbs.has("sh_l") and limbs.has("kn_r")):return {}
		result.merge(limbs,true)
	if key in HD_BODIES:
		if key=="body_miwa" and not result.has("neck"):
			return {}
		var portrait:=_read_group(key+"_portrait")
		if result.is_empty() or not portrait.has("head") or not portrait.has("crown"):
			return {}
		result.merge(portrait,true)
	return result

static func _read_group(key:String) -> Dictionary:
	var path:= BAKE_DIR+key+".res"
	if ResourceLoader.exists(path):
		var lib:= load(path) as MeshLibrary
		if lib:
			var pieces:= {}
			for i in lib.get_item_list():
				pieces[lib.get_item_name(i)] = lib.get_item_mesh(i)
			return pieces
	return {}

static func bake_group(key: String, parts: Dictionary) -> void:
	if not bake_mode:
		return
	if key=="body_uro":
		# Keep the skinned pelvis with the spine. Limb meshes are independent
		# and can be cached without touching any skeleton state.
		var core:={}
		var limbs:={}
		for part:String in parts:
			if part in ["hips","spine","head","hair","lid","mouth"]:core[part]=parts[part]
			else:limbs[part]=parts[part]
		_write_group("body_uro_limbs",limbs)
		_write_group(key,core)
		return
	if key in HD_BODIES:
		var face:={}
		var rest:={}
		for part:String in parts:
			if part in ["head","crown"] or part.begins_with("dg_hair"):
				face[part]=parts[part]
			else:rest[part]=parts[part]
		_write_group(key+"_portrait",face)
		_write_group(key,rest)
	else:_write_group(key,parts)

static func _write_group(key:String,parts:Dictionary) -> void:
	var lib:= MeshLibrary.new()
	for part: String in parts:
		var id:= lib.get_last_unused_item_id()
		lib.create_item(id)
		lib.set_item_name(id,part)
		lib.set_item_mesh(id,parts[part])
	_save(key,lib,parts.size())

static func bake(key: String, m: ArrayMesh) -> ArrayMesh:
	if bake_mode:
		_save(key,m,1)
	return m

static func _save(key: String, m: Resource, count: int) -> void:
	if bake_mode:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BAKE_DIR))
		var err:= ResourceSaver.save(m, BAKE_DIR + key + ".res", ResourceSaver.FLAG_COMPRESS)
		if err == OK:
			bake_saved[key] = count
		else:
			bake_failed.append(key)
static func t(pos: Vector3, rot:= Vector3.ZERO, scl:= Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot) * Basis.from_scale(scl), pos)
