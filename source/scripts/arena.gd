class_name Arena
extends Node3D
const Sendai:= preload("res://scripts/sendai.gd")
var sendai: Sendai
var map_id:= "shinjuku"
const CHUNK:= 64.0
const ROAD_HALF:= 10.0
const WORLD_SEED:= 20181224
const R_UNLOAD:= 4
const MAX_PAGES:= (2 * R_UNLOAD + 1) * (2 * R_UNLOAD + 1)
const K_B:= 4
const K_R:= 8
const K_S:= 4
const K_RUB:= 6
const K_CAR:= 2
const K_LAMP:= 2
const PLAY_R:= 1000000000.0
const HIDE:= Transform3D(Basis(Vector3(0.0001, 0, 0), Vector3(0, 0.0001, 0), Vector3(0, 0, 0.0001)), Vector3(0, -500, 0))
var env: Environment
var sun: DirectionalLight3D
var ground_mat: StandardMaterial3D
var paint_mat: StandardMaterial3D
var _rubble_mat: StandardMaterial3D
var bld: MultiMeshInstance3D
var ground: MeshInstance3D
var _bld_mat_win: ShaderMaterial
var _bld_mat_plain: StandardMaterial3D
var _city: Array[Node3D] = []
var void_sphere: MeshInstance3D
var shrine: Node3D
var _sky_mat: PanoramaSkyMaterial
var mode:= "normal"
var quality:= 1
var load_r:= 3
var _rng:= RandomNumberGenerator.new()
var _chunks:= {}
var _free_pages: Array[int] = []
var _used_pages:= {}
var _ruins:= {}
var _lifted:= {}
var _dust:= {}
const PULVERIZE:= 400.0
const DUST:= 100.0
var recorder: Recorder
var quiet:= false
var _b_col: Array[Color] = []
var _sign_col0: Array[Color] = []
var _roof_mat: StandardMaterial3D
var _neon_mat: StandardMaterial3D
var _lift_shader: Shader
var _stream_at:= Vector2i(1 << 30, 0)
var loaded_count:= 0
var _center:= Vector3.ZERO
var _bmm: MultiMesh
var _roof_mm: MultiMesh
var _sign_mm: MultiMesh
var _rub_mm: MultiMesh
var _car_mm: MultiMesh
var _lamp_mm: MultiMesh
var _mark_mm: MultiMesh
var _crater_mm: MultiMesh
var _pile_mm: MultiMesh
var _props:= {}
var _taken:= {}
var car_mesh: Mesh
var rubble_mesh: Mesh
var prop_mat: Material
var _b_on: Array[bool] = []
var _b_key: Array[Vector2i] = []
var _b_xf: Array[Transform3D] = []
var _b_inv: Array[Transform3D] = []
var _b_c: Array[Vector3] = []
var _b_rad: Array[float] = []
var _b_hp: Array[float] = []
var _b_t: Array[float] = []
var b_now: Array[Transform3D] = []
var _b_push: Array[Vector3] = []
var _b_roofs: Array = []
var _b_signs: Array = []
var _roof_xf0: Array[Transform3D] = []
var _sign_xf0: Array[Transform3D] = []
var _falling: Array[int] = []
var _deb_mm: MultiMesh
var _deb: Array[Dictionary] = []
var _deb_next:= 0
var _deb_active:= 0
var fx_ref: Node
var destroyed:= 0
const DEBRIS:= 120
const DEB_R:= 0.85
const DEB_REST:= 0.35
var _deb_scale:= 1.0
const COLLAPSE_T:= 2.6
const TEX_SKY:= preload("res://assets/tex/sky_dusk.png")
const TEX_SHRINE:= preload("res://assets/tex/shrine_sky.png")
const TEX_VOID:= preload("res://assets/tex/void_sky.png")
const TEX_FACADE:= preload("res://assets/tex/facade_atlas.png")
const TEX_ASPHALT:= preload("res://assets/tex/asphalt.png")
const TEX_RUBBLE:= preload("res://assets/tex/rubble.png")
const GROUND_GAIN:= 2.3
const SKY_TOP:= Color("3a4862")
const SKY_HORIZON:= Color("b08f78")
const FOG:= Color("8a7f7a")
const BG:= Color("6d7584")
const WINDOW_SHADER:= "\nshader_type spatial;\nrender_mode cull_back, specular_disabled;\nuniform sampler2D facade : source_color, filter_linear_mipmap, repeat_enable;\nuniform float lit_amount = 0.14;\nvarying vec3 wpos;\nvarying vec3 wnorm;\nvoid vertex() {\n\twpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\n\twnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);\n}\nfloat hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }\nvoid fragment() {\n\tfloat side = step(abs(wnorm.y), 0.5);\n\tfloat u = abs(wnorm.x) > abs(wnorm.z) ? wpos.z : wpos.x;\n\tvec2 uv = vec2(u, -wpos.y) / 16.0;\n\tfloat tile = floor(fract(COLOR.r * 13.7 + COLOR.g * 7.3 + COLOR.b * 3.1) * 4.0);\n\tvec2 off = vec2(mod(tile, 2.0), floor(tile * 0.5)) * 0.5;\n\tvec2 f = fract(uv) * 0.49 + 0.005 + off;\n\tvec3 tex = textureGrad(facade, f, dFdx(uv) * 0.49, dFdy(uv) * 0.49).rgb;\n\tfloat lum = dot(tex, vec3(0.3, 0.59, 0.11));\n\tfloat lit = step(1.0 - lit_amount, hash(floor(uv * 6.0) + floor(wpos.xz * 0.05)));\n\tALBEDO = mix(COLOR.rgb * 0.75, tex * mix(vec3(1.0), COLOR.rgb * 1.5, 0.3), side);\n\tEMISSION = side * lit * step(lum, 0.3) * step(2.5, wpos.y) * vec3(1.0, 0.78, 0.45) * 0.6;\n\tROUGHNESS = 0.85;\n}\n"
const LIFTED_SHADER:= "\nshader_type spatial;\nrender_mode cull_back, specular_disabled;\nuniform sampler2D facade : source_color, filter_linear_mipmap, repeat_enable;\nuniform vec3 tint = vec3(0.7);\nuniform vec3 size = vec3(10.0, 30.0, 10.0);\nuniform vec2 seed = vec2(0.0);\nuniform float lit_amount = 0.14;\nvarying vec3 lpos;\nvarying vec3 lnorm;\nvoid vertex() {\n\tlpos = VERTEX * size;\n\tlnorm = NORMAL;\n}\nfloat hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }\nvoid fragment() {\n\tfloat side = step(abs(lnorm.y), 0.5);\n\tfloat u = abs(lnorm.x) > abs(lnorm.z) ? lpos.z : lpos.x;\n\tvec2 uv = vec2(u + seed.x, -lpos.y) / 16.0;\n\tfloat tile = floor(fract(tint.r * 13.7 + tint.g * 7.3 + tint.b * 3.1) * 4.0);\n\tvec2 off = vec2(mod(tile, 2.0), floor(tile * 0.5)) * 0.5;\n\tvec2 f = fract(uv) * 0.49 + 0.005 + off;\n\tvec3 tex = textureGrad(facade, f, dFdx(uv) * 0.49, dFdy(uv) * 0.49).rgb;\n\tfloat lum = dot(tex, vec3(0.3, 0.59, 0.11));\n\tfloat lit = step(1.0 - lit_amount, hash(floor(uv * 6.0) + seed));\n\tALBEDO = mix(tint * 0.75, tex * mix(vec3(1.0), tint * 1.5, 0.3), side);\n\tEMISSION = side * lit * step(lum, 0.3) * step(2.5, lpos.y) * vec3(1.0, 0.78, 0.45) * 0.6;\n\tROUGHNESS = 0.85;\n}\n"
const VOID_SHADER:= "\nshader_type spatial;\nrender_mode unshaded, cull_front, depth_draw_never, fog_disabled, shadows_disabled;\nuniform sampler2D pano : source_color, filter_linear, repeat_enable;\nvarying vec3 dir;\nvoid vertex() { dir = VERTEX; }\nvoid fragment() {\n\tvec3 d = normalize(dir);\n\tvec2 uv = vec2(atan(d.z, d.x) / 6.2831853 + 0.5 + TIME * 0.004, acos(clamp(d.y, -1.0, 1.0)) / 3.14159265);\n\tvec3 c = texture(pano, uv).rgb;\n\tfloat tw = 0.88 + 0.12 * sin(TIME * 3.0 + uv.x * 400.0 + uv.y * 170.0);\n\tALBEDO = c * tw * 1.25;\n}\n"
func setup(environment: Environment, light: DirectionalLight3D, q: int) -> void:
	env = environment
	sun = light
	_rng.seed = WORLD_SEED
	_build_ground()
	_build_pools()
	_build_void()
	_build_shrine()
	apply_quality(q)
	set_mode("normal")
	update_stream(Vector3.ZERO, 999)
func select_map(id: String) -> void:
	var next:= "sendai" if id=="sendai" else "shinjuku"
	if next==map_id:
		return
	# Remove bindings while the previous map still owns its slots.
	for key: Vector2i in _chunks.keys():
		_unload(key)
	map_id = next
	if next=="sendai":
		sendai = Sendai.new()
		add_child(sendai)
		_city.append(sendai)
		sendai.quality(quality)
	else:
		_city.erase(sendai)
		sendai.visible = false
		sendai.queue_free()
		sendai = null
	_stream_at = Vector2i(1 << 30, 0)

func apply_quality(q: int, full:= true) -> void:
	quality = q
	if sendai:
		sendai.quality(q)
	_deb_scale = 0.5 if q == 0 else 1.0
	load_r = 2 if q == 0 else 3
	_stream_at = Vector2i(1 << 30, 0)
	bld.material_override = _bld_mat_win if q >= 1 else _bld_mat_plain
	if full:
		ground_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX if q == 0 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	sun.shadow_enabled = q >= 2
	env.glow_enabled = q >= 2
	env.fog_depth_begin = 55.0 if q == 0 else 70.0
	env.fog_depth_end = 190.0 if q == 0 else 270.0
	_apply_sky()
func _apply_sky() -> void:
	if mode != "normal":
		return
	env.background_mode = Environment.BG_SKY
func _build_ground() -> void:
	var m:= MeshKit.baked("arena_ground_v6")
	if m == null:
		var n:= 40
		var size:= CHUNK * 10.0
		var verts:= PackedVector3Array()
		var cols:= PackedColorArray()
		var norms:= PackedVector3Array()
		var idx:= PackedInt32Array()
		var uvs:= PackedVector2Array()
		for j in n + 1:
			for i in n + 1:
				var x:= - size * 0.5 + size * i / n
				var z:= - size * 0.5 + size * j / n
				var g:= 0.21 + 0.025 * sin(TAU * x / CHUNK) * sin(TAU * z / CHUNK + 1.3)
				cols.append(Color(g, g, g * 1.04))
				verts.append(Vector3(x, 0, z))
				norms.append(Vector3.UP)
				uvs.append(Vector2(x, z) / (CHUNK / 9.0))
		for j in n:
			for i in n:
				var a:= j * (n + 1) + i
				idx.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
		var arr:= []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_INDEX] = idx
		m = ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		MeshKit.bake("arena_ground_v6", m)
	ground_mat = StandardMaterial3D.new()
	ground_mat.vertex_color_use_as_albedo = true
	ground_mat.roughness = 0.95
	ground_mat.albedo_texture = TEX_ASPHALT
	ground_mat.albedo_color = Color(GROUND_GAIN, GROUND_GAIN, GROUND_GAIN)
	paint_mat = StandardMaterial3D.new()
	paint_mat.vertex_color_use_as_albedo = true
	paint_mat.roughness = 0.95
	ground = MeshInstance3D.new()
	ground.mesh = m
	ground.material_override = ground_mat
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
func _mm(mesh: Mesh, count: int, mat: Material) -> MultiMeshInstance3D:
	var mm:= MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, HIDE)
		mm.set_instance_color(i, Color.WHITE)
	mm.visible_instance_count = 0
	var mi:= MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1000000.0, -600.0, -1000000.0), Vector3(2000000.0, 1200.0, 2000000.0))
	add_child(mi)
	_city.append(mi)
	return mi
func _build_pools() -> void:
	var unit:= MeshKit.baked("arena_unit")
	if unit == null:
		unit = MeshKit.bake("arena_unit", MeshKit.new().box(Transform3D(Basis(), Vector3(0, 0.5, 0)), Vector3.ONE, Color.WHITE).commit())
	_bld_mat_win = ShaderMaterial.new()
	var sh:= Shader.new()
	sh.code = WINDOW_SHADER
	_bld_mat_win.shader = sh
	_bld_mat_win.set_shader_parameter("facade", TEX_FACADE)
	_bld_mat_plain = StandardMaterial3D.new()
	_bld_mat_plain.vertex_color_use_as_albedo = true
	_bld_mat_plain.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	_bld_mat_plain.roughness = 0.9
	bld = _mm(unit, MAX_PAGES * K_B, _bld_mat_win)
	_bmm = bld.multimesh
	var roof_mat:= StandardMaterial3D.new()
	roof_mat.vertex_color_use_as_albedo = true
	roof_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	_roof_mat = roof_mat
	_roof_mm = _mm(unit, MAX_PAGES * K_R, roof_mat).multimesh
	var neon_mat:= StandardMaterial3D.new()
	neon_mat.vertex_color_use_as_albedo = true
	neon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_neon_mat = neon_mat
	_lift_shader = Shader.new()
	_lift_shader.code = LIFTED_SHADER
	var sign_mesh:= MeshKit.baked("arena_sign")
	if sign_mesh == null:
		sign_mesh = MeshKit.bake("arena_sign", MeshKit.new().box(Transform3D(), Vector3.ONE, Color.WHITE).commit())
	_sign_mm = _mm(sign_mesh, MAX_PAGES * K_S, neon_mat).multimesh
	var pm:= StandardMaterial3D.new()
	pm.vertex_color_use_as_albedo = true
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	pm.roughness = 0.8
	var rubble:= MeshKit.baked("arena_rubble")
	if rubble == null:
		var rk:= MeshKit.new()
		rk.box(Transform3D(Basis.from_euler(Vector3(0.3, 0.5, 0.2)), Vector3(0, 0.3, 0)), Vector3(1, 0.7, 0.8), Color.WHITE)
		rk.box(Transform3D(Basis.from_euler(Vector3(-0.2, 1.1, 0.4)), Vector3(0.35, 0.2, 0.2)), Vector3(0.7, 0.5, 0.6), Color(0.85, 0.85, 0.85))
		rubble = MeshKit.bake("arena_rubble", rk.commit())
	_rubble_mat = pm.duplicate() as StandardMaterial3D
	_rubble_mat.albedo_texture = TEX_RUBBLE
	_rubble_mat.uv1_triplanar = true
	_rubble_mat.uv1_world_triplanar = true
	_rubble_mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
	_rubble_mat.albedo_color = Color(1.6, 1.6, 1.6)
	_deb_mm = _mm(rubble, DEBRIS, _rubble_mat).multimesh
	_deb_mm.visible_instance_count = -1
	for i in DEBRIS:
		_deb.append({"on": false, "p": Vector3.ZERO, "v": Vector3.ZERO, "r": Vector3.ZERO, "w": Vector3.ZERO, "s": 1.0})
		_deb_mm.set_instance_color(i, Color(0.55, 0.53, 0.5))
	_rub_mm = _mm(rubble, MAX_PAGES * K_RUB, _rubble_mat).multimesh
	var car:= MeshKit.baked("arena_car")
	# Regenerate the old six-box car once per world if a v20.2 cache is present.
	if car == null or car.get_aabb().size.z < 4.3:
		car = MeshKit.bake("arena_car",_sedan())
	_car_mm = _mm(car, MAX_PAGES * K_CAR, pm).multimesh
	car_mesh = car
	rubble_mesh = rubble
	prop_mat = pm
	_pile_mm = _mm(rubble, MAX_PAGES * K_B, _rubble_mat).multimesh
	var lamp:= MeshKit.baked("arena_lamp")
	if lamp == null or lamp.get_aabb().size.y < 7.1:
		var lk:= MeshKit.new()
		lk.cyl(Transform3D(), 0.12, 0.09, 7.0, 6, Color(0.3, 0.32, 0.35))
		lk.box(Transform3D(Basis(), Vector3(0, 6.6, 0.9)), Vector3(0.3, 0.3, 2.0), Color(0.3, 0.32, 0.35))
		lk.box(Transform3D(Basis(), Vector3(0, 6.3, 1.8)), Vector3(0.5, 0.25, 0.6), Color(0.9, 0.9, 0.8))
		lk.cyl(Transform3D(),0.235,0.168,0.88,8,Color("424657"))
		lk.cyl(MeshKit.t(Vector3.UP*6.96),0.146,0.103,0.22,8,Color("8b979e"))
		lk.box(MeshKit.t(Vector3(0,6.05,0.63),Vector3(0.82,0,0)),Vector3(0.1,1.7,0.1),Color("6b727d"))
		lk.box(MeshKit.t(Vector3(0,6.48,1.8)),Vector3(0.62,0.16,0.86),Color("454c57"))
		lamp = MeshKit.bake("arena_lamp", lk.commit())
	_lamp_mm = _mm(lamp, MAX_PAGES * K_LAMP, pm).multimesh
	var marks:= MeshKit.baked("arena_roadmarks")
	if marks == null:
		marks = MeshKit.bake("arena_roadmarks", _road_marks_mesh())
	_mark_mm = _mm(marks, MAX_PAGES, paint_mat).multimesh
	var crater:= MeshKit.baked("arena_crater")
	if crater == null:
		crater = MeshKit.bake("arena_crater", _crater_mesh())
	_crater_mm = _mm(crater, MAX_PAGES, paint_mat).multimesh
	_b_on.resize(MAX_PAGES * K_B)
	_b_key.resize(MAX_PAGES * K_B)
	_b_xf.resize(MAX_PAGES * K_B)
	_b_inv.resize(MAX_PAGES * K_B)
	_b_c.resize(MAX_PAGES * K_B)
	_b_rad.resize(MAX_PAGES * K_B)
	_b_hp.resize(MAX_PAGES * K_B)
	_b_t.resize(MAX_PAGES * K_B)
	b_now.resize(MAX_PAGES * K_B)
	_b_push.resize(MAX_PAGES * K_B)
	_b_roofs.resize(MAX_PAGES * K_B)
	_b_signs.resize(MAX_PAGES * K_B)
	_b_col.resize(MAX_PAGES * K_B)
	_roof_xf0.resize(MAX_PAGES * K_R)
	_sign_xf0.resize(MAX_PAGES * K_S)
	_sign_col0.resize(MAX_PAGES * K_S)
	for i in MAX_PAGES * K_B:
		_b_on[i] = false
		_b_t[i] = 99.0
		_b_roofs[i] = []
		_b_signs[i] = []
	for p in MAX_PAGES:
		_free_pages.append(MAX_PAGES - 1 - p)
func _sedan() -> ArrayMesh:
	# One shared surface for parked vehicles and thrown cars. +Z is the bonnet.
	var k:= MeshKit.new()
	var rubber:= Color("24242c")
	var glass:= Color("53677c")
	k.box(MeshKit.t(Vector3(0,0.55,0)),Vector3(1.8,0.66,4.2),Color.WHITE)
	k.box(MeshKit.t(Vector3(0,0.27,0)),Vector3(1.82,0.13,4.3),Color("898b93"))
	var low:= [Vector3(-0.83,0.88,-1.57),Vector3(0.83,0.88,-1.57),Vector3(0.83,0.88,1.18),Vector3(-0.83,0.88,1.18)]
	var high:= [Vector3(-0.7,1.42,-0.96),Vector3(0.7,1.42,-0.96),Vector3(0.7,1.42,0.46),Vector3(-0.7,1.42,0.46)]
	for i in 4:
		var j:= (i+1)%4
		var normal: Vector3 = [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT][i]
		k._quad_c(low[i],low[j],high[j],high[i],normal,glass,glass,glass.lightened(0.31),glass.lightened(0.31))
	k.box(MeshKit.t(Vector3(0,1.44,-0.25)),Vector3(1.43,0.07,1.47),Color.WHITE)
	for side: float in [-1.0,1.0]:
		var rot:= Vector3(0,0,-side*PI/2)
		for z: float in [-1.32,1.33]:
			k.cyl(MeshKit.t(Vector3(side*0.76,0.35,z),rot),0.35,0.35,0.19,10,rubber)
			k.cyl(MeshKit.t(Vector3(side*0.95,0.35,z),rot),0.203,0.188,0.026,8,Color("cbd1d9"))
		k.box(MeshKit.t(Vector3(side*0.78,1.15,-0.24),Vector3(0,0,side*0.235)),Vector3(0.054,0.567,0.101),rubber)
		k.box(MeshKit.t(Vector3(side*0.917,0.997,0.774)),Vector3(0.24,0.115,0.15),Color.WHITE)
		k.box(MeshKit.t(Vector3(side*0.627,0.704,2.105)),Vector3(0.465,0.184,0.056),Color("fff5bf"))
		k.box(MeshKit.t(Vector3(side*0.635,0.71,-2.105)),Vector3(0.433,0.188,0.055),Color("ff5752"))
		k.box(MeshKit.t(Vector3(0,0.479,side*2.124)),Vector3(0.45,0.18,0.08),Color("d4d8da"))
	k.box(MeshKit.t(Vector3(0,0.705,2.108)),Vector3(0.746,0.211,0.045),rubber)
	return k.commit()

func _road_marks_mesh() -> ArrayMesh:
	var k:= MeshKit.new()
	var white:= Color("7e7b75")
	var yellow:= Color("8a7238")
	for side in 2:
		var b:= Basis() if side == 0 else Basis(Vector3.UP, PI * 0.5)
		for s in 10:
			var off:= -9.0 + s * 2.0
			for at: float in [ROAD_HALF + 2.5, CHUNK - ROAD_HALF - 2.5]:
				k.flat(Transform3D(b, b * Vector3(off, 0.02, at)), 1.0, 4.0, white)
		for d in 4:
			var at2:= ROAD_HALF + 8.0 + d * 8.0
			k.flat(Transform3D(b, b * Vector3(0.0, 0.02, at2)), 0.25, 3.5, yellow)
			k.flat(Transform3D(b, b * Vector3(5.0, 0.02, at2)), 0.2, 3.0, white)
			k.flat(Transform3D(b, b * Vector3(-5.0, 0.02, at2)), 0.2, 3.0, white)
	return k.commit()
func _crater_mesh() -> ArrayMesh:
	var k:= MeshKit.new()
	var r:= RandomNumberGenerator.new()
	r.seed = 77
	var dark:= Color("141416")
	k.disc(Vector3(0, 0.018, 0), 3.2, 12, Color("232326"))
	for i in 9:
		var a:= TAU * i / 9.0 + r.randf_range(-0.2, 0.2)
		var l:= r.randf_range(4.0, 9.0)
		var p:= Vector3(cos(a), 0.0, sin(a)) * (2.5 + l * 0.5) + Vector3(0, 0.025, 0)
		k.flat(Transform3D(Basis(Vector3.UP, - a), p), l, r.randf_range(0.12, 0.3), dark)
	return k.commit()
static func chunk_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CHUNK), floori(p.z / CHUNK))
static func _chunk_seed(key: Vector2i) -> int:
	return (key.x * 73856093) ^ (key.y * 19349663) ^ WORLD_SEED
func update_stream(center: Vector3, budget:= 1) -> void:
	_center = center
	var c:= chunk_of(center)
	ground.position = Vector3(c.x * CHUNK + CHUNK * 0.5, 0.0, c.y * CHUNK + CHUNK * 0.5)
	if mode == "void":
		void_sphere.global_position = Vector3(center.x, 0.0, center.z)
	if c == _stream_at:
		return
	_stream_at = Vector2i(1 << 30, 0)
	for key: Vector2i in _chunks.keys():
		if maxi(absi(key.x - c.x), absi(key.y - c.y)) > load_r + 1:
			_unload(key)
	var n:= 0
	for ring in load_r + 1:
		for dx in range(- ring, ring + 1):
			for dz in range(- ring, ring + 1):
				if maxi(absi(dx), absi(dz)) != ring:
					continue
				var key:= Vector2i(c.x + dx, c.y + dz)
				if _chunks.has(key):
					continue
				if n >= budget:
					return
				_load(key)
				n += 1
	_stream_at = c
func _gen(key: Vector2i) -> Dictionary:
	var r:= RandomNumberGenerator.new()
	r.seed = _chunk_seed(key)
	var x0:= key.x * CHUNK
	var z0:= key.y * CHUNK
	var palette:= [Color("7a7d84"), Color("908b83"), Color("5c636e"), Color("a0978a"), Color("4b5562"), Color("848e99"), Color("6c6258"), Color("aaa59c")]
	var neon:= [Color(1.0, 0.25, 0.6), Color(0.2, 0.9, 1.0), Color(1.0, 0.85, 0.2), Color(0.5, 1.0, 0.4), Color(1.0, 0.4, 0.2)]
	var plaza:= key.x in [-1, 0] and key.y in [-1, 0]
	var tall:= 1.0 + clampf((- x0 - 100.0) / 300.0, 0.0, 1.5)
	var spots:= []
	var kind:= r.randf()
	var lo:= x0 + ROAD_HALF + 2.0
	var q:= [Vector2(lo + 10.0, z0 + ROAD_HALF + 12.0), Vector2(lo + 30.0, z0 + ROAD_HALF + 12.0),
		Vector2(lo + 10.0, z0 + ROAD_HALF + 32.0), Vector2(lo + 30.0, z0 + ROAD_HALF + 32.0)]
	var lot:= false
	if plaza:
		var far:= Vector2(x0 + (CHUNK - ROAD_HALF - 12.0 if key.x >= 0 else ROAD_HALF + 12.0), z0 + (CHUNK - ROAD_HALF - 12.0 if key.y >= 0 else ROAD_HALF + 12.0))
		if r.randf() < 0.85:
			spots.append([far.x, far.y, 14.0, "shop"])
	elif kind < 0.16:
		lot = true
	elif kind < 0.36:
		spots.append([x0 + CHUNK * 0.5, z0 + CHUNK * 0.5, 30.0, "tower"])
	else:
		for i in 4:
			if r.randf() < 0.72:
				spots.append([q[i].x + r.randf_range(-1.5, 1.5), q[i].y + r.randf_range(-1.5, 1.5), 15.0, "mid"])
	var blds:= []
	for s: Array in spots:
		var px: float = s[0]
		var pz: float = s[1]
		var fmax: float = s[2]
		var w:= r.randf_range(fmax * 0.62, fmax)
		var d:= r.randf_range(fmax * 0.62, fmax)
		var h:= 0.0
		match s[3]:
			"shop":
				h = r.randf_range(6.0, 13.0)
			"tower":
				h = r.randf_range(40.0, 75.0) * tall
			_:
				h = r.randf_range(14.0, 40.0) * tall + (40.0 if r.randf() < 0.12 else 0.0)
		var rot:= Vector3(0, r.randf_range(-0.08, 0.08), 0)
		var sink:= 0.0
		var dmg:= r.randf()
		if s[3] == "mid" and h < 35.0 and dmg < 0.12:
			rot.x = r.randf_range(-0.09, 0.09)
			rot.z = r.randf_range(-0.09, 0.09)
			sink = r.randf_range(2.0, 5.0)
		elif s[3] != "shop" and dmg < 0.22:
			h = r.randf_range(4.0, 9.0)
		var xf:= Transform3D(Basis.from_euler(rot) * Basis.from_scale(Vector3(w, h, d)), Vector3(px, - sink, pz))
		var roofs:= []
		if h > 12.0 and r.randf() < 0.7:
			for k in r.randi_range(1, 2):
				var top:= xf * Vector3(r.randf_range(-0.3, 0.3), 1.0, r.randf_range(-0.3, 0.3))
				roofs.append(Transform3D(Basis.from_euler(rot) * Basis.from_scale(Vector3(r.randf_range(1.5, 4.0), r.randf_range(1.0, 3.0), r.randf_range(1.5, 4.0))), top))
		var sgn = null
		var sgc:= Color.WHITE
		if h > 8.0 and r.randf() < 0.55:
			var dists:= [px - x0, x0 + CHUNK - px, pz - z0, z0 + CHUNK - pz]
			var best:= 0
			for i in 4:
				if dists[i] < dists[best]:
					best = i
			var face: Vector3 = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][best]
			var half:= (w if best < 2 else d) * 0.5
			var shh:= r.randf_range(4.0, minf(h - 2.0, 18.0))
			var vertical:= r.randf() < 0.5
			var sz:= Vector3(1.1, r.randf_range(5.0, 9.0), 0.3) if vertical else Vector3(r.randf_range(4.0, 8.0), 1.4, 0.3)
			var rb:= Basis.from_euler(rot)
			var at_local:= face * (half + 0.25) + Vector3(0, shh, 0)
			sgn = Transform3D(rb * Basis(Vector3.UP, atan2(face.x, face.z)) * Basis.from_scale(sz), Vector3(px, - sink, pz) + rb * at_local)
			sgc = neon[r.randi() % neon.size()]
		blds.append({"xf": xf, "col": palette[r.randi() % palette.size()], "roofs": roofs, "sign": sgn, "sign_col": sgc})
	if sendai:
		sendai.lots(key,blds)
	var rub:= []
	var invs:= []
	for b: Dictionary in blds:
		invs.append((b["xf"] as Transform3D).affine_inverse())
	for i in K_RUB:
		var on_lot:= lot and i < 5
		var p:= Vector3(x0 + r.randf_range(0.0, CHUNK), -0.1, z0 + r.randf_range(0.0, CHUNK))
		var sc:= r.randf_range(1.2, 3.4) if on_lot else (r.randf_range(0.4, 1.1) if plaza else r.randf_range(0.5, 1.8))
		if on_lot:
			p = Vector3(x0 + r.randf_range(16.0, 48.0), -0.1, z0 + r.randf_range(16.0, 48.0))
		elif i < 3 and blds.size() > 0:
			var bx: Transform3D = (blds[i % blds.size()] as Dictionary)["xf"]
			var face:= r.randi_range(0, 3)
			var lp:= Vector3(r.randf_range(-0.5, 0.5), 0.0, r.randf_range(-0.5, 0.5))
			if face < 2:
				lp.x = 0.5 if face == 0 else -0.5
			else:
				lp.z = 0.5 if face == 2 else -0.5
			var wp:= bx * lp
			var outward:= (Vector3(wp.x, 0, wp.z) - Vector3(bx.origin.x, 0, bx.origin.z)).normalized()
			p = Vector3(wp.x, -0.1, wp.z) + outward * (sc + 1.0)
		for tries in 8:
			var inside:= false
			for k in invs.size():
				var bsc: Vector3 = (blds[k]["xf"] as Transform3D).basis.get_scale()
				var l: Vector3 = invs[k] * p
				if absf(l.x) < 0.5 + (sc + 0.5) / bsc.x and absf(l.z) < 0.5 + (sc + 0.5) / bsc.z:
					inside = true
					break
			if not inside:
				break
			p = Vector3(x0 + r.randf_range(-6.0, 6.0) + (0.0 if r.randf() < 0.5 else CHUNK * 0.5), -0.1, z0 + r.randf_range(ROAD_HALF + 2.0, CHUNK - ROAD_HALF - 2.0))
			if r.randf() < 0.5:
				p = Vector3(p.z - z0 + x0, -0.1, p.x - x0 + z0)
		var g:= r.randf_range(0.35, 0.6)
		rub.append([Transform3D(Basis.from_euler(Vector3(r.randf() * 3.0, r.randf() * 6.0, r.randf() * 3.0)) * Basis.from_scale(Vector3.ONE * sc), p), Color(g, g * 0.98, g * 0.95)])
	var car_cols:= [Color("b23a3a"), Color("e8e6e0"), Color("2c3c66"), Color("1d1d22"), Color("c8a33a"), Color("5f6a74")]
	var cars:= []
	for i in r.randi_range(0, K_CAR):
		var along:= r.randf_range(ROAD_HALF + 6.0, CHUNK - ROAD_HALF - 6.0)
		var across:= r.randf_range(-7.0, 7.0)
		var on_x:= r.randf() < 0.5
		var p:= Vector3(x0 + along, 0.0, z0 + across) if on_x else Vector3(x0 + across, 0.0, z0 + along)
		var b:= Basis(Vector3.UP, (PI * 0.5 if on_x else 0.0) + r.randf_range(-0.5, 0.5))
		var flip:= r.randf() < 0.25
		if flip:
			b = b * Basis(Vector3.FORWARD, PI * r.randf_range(0.4, 1.0))
			p.y = 0.9
		cars.append([Transform3D(b, p), car_cols[r.randi() % car_cols.size()]])
	if sendai and key.y==-1 and key.x in [0,-1]:
		cars.clear()
	if sendai and key.y==1 and key.x in [-2,-1,0,1]:
		for car: Array in cars:
			var xf: Transform3D = car[0]
			if absf(xf.origin.z-z0)<4:
				xf.origin.z = z0 + 6.8
				car[0] = xf
	var lamps:= []
	for i in K_LAMP:
		var sx:= 1.0 if i == 0 else -1.0
		var sz2:= 1.0 if i == 0 else -1.0
		var p:= Vector3(x0 + sx * (ROAD_HALF + 1.0), 0.0, z0 + sz2 * (ROAD_HALF + 1.0))
		var b:= Basis(Vector3.UP, atan2(- sx, - sz2))
		if r.randf() < 0.2:
			b = b * Basis(Vector3.RIGHT, r.randf_range(0.3, 0.6))
		var has_signal:= sendai != null and absf(p.x)<12 and absf(p.z)<12
		lamps.append(HIDE if has_signal else Transform3D(b,p))
	var crater = null
	if lot or r.randf() < 0.3:
		crater = Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis.from_scale(Vector3.ONE * r.randf_range(0.7, 1.4)), Vector3(x0 + r.randf_range(4.0, 60.0), 0.0, z0 + r.randf_range(4.0, 60.0)))
	return {"blds": blds, "rub": rub, "cars": cars, "lamps": lamps, "crater": crater, "marks": Transform3D(Basis(), Vector3(x0, 0.0, z0))}
func _load(key: Vector2i) -> void:
	var page: int = _free_pages.pop_back()
	_chunks[key] = page
	_used_pages[page] = true
	loaded_count = _chunks.size()
	var d:= _gen(key)
	var blds: Array = d["blds"]
	var ruins: Dictionary = _ruins.get(key, {})
	var lifted: Dictionary = _lifted.get(key, {})
	for j in K_B:
		var slot:= page * K_B + j
		for k in 2:
			_roof_mm.set_instance_transform(page * K_R + j * 2 + k, HIDE)
		_sign_mm.set_instance_transform(page * K_S + j, HIDE)
		_b_roofs[slot] = []
		_b_signs[slot] = []
		if j >= blds.size():
			_b_on[slot] = false
			_b_t[slot] = 99.0
			_bmm.set_instance_transform(slot, HIDE)
			continue
		var b: Dictionary = blds[j]
		if sendai:
			sendai.bind_slot(key,j,slot)
		var xf: Transform3D = b["xf"]
		_b_on[slot] = true
		_b_key[slot] = key
		_b_xf[slot] = xf
		_b_inv[slot] = xf.affine_inverse()
		_b_c[slot] = xf * Vector3(0, 0.5, 0)
		_b_rad[slot] = xf.basis.get_scale().length() * 0.5
		_b_hp[slot] = 260.0 + xf.basis.get_scale().y * 22.0
		_b_t[slot] = -1.0
		_b_push[slot] = Vector3.ZERO
		b_now[slot] = xf
		_bmm.set_instance_color(slot, b["col"])
		_b_col[slot] = b["col"]
		var roofs: Array = b["roofs"]
		for k in roofs.size():
			var ri:= page * K_R + j * 2 + k
			_roof_xf0[ri] = roofs[k]
			_roof_mm.set_instance_color(ri, Color("777b80"))
			(_b_roofs[slot] as Array).append(ri)
		if b["sign"] != null:
			var si:= page * K_S + j
			_sign_xf0[si] = b["sign"]
			_sign_mm.set_instance_color(si, b["sign_col"])
			_sign_col0[si] = b["sign_col"]
			(_b_signs[slot] as Array).append(si)
		if (_dust.get(key, {}) as Dictionary).has(j):
			_b_t[slot] = DUST
			_hide_all(slot)
		elif lifted.has(j):
			_b_t[slot] = 99.0
			_hide_lifted(slot)
		elif ruins.has(j):
			_b_t[slot] = 99.0
			_b_push[slot] = ruins[j]
			_place_building(slot, 1.0)
		else:
			_place_building(slot, 0.0)
	var taken: Dictionary = _taken.get(key, {})
	var rub: Array = d["rub"]
	var rec_rub:= []
	for i in K_RUB:
		var gone:= taken.has("rub:%d" % i)
		_rub_mm.set_instance_transform(page * K_RUB + i, HIDE if gone else rub[i][0])
		_rub_mm.set_instance_color(page * K_RUB + i, rub[i][1])
		rec_rub.append(null if gone else rub[i])
	var cars: Array = d["cars"]
	var rec_car:= []
	for i in K_CAR:
		if i < cars.size() and not taken.has("car:%d" % i):
			_car_mm.set_instance_transform(page * K_CAR + i, cars[i][0])
			_car_mm.set_instance_color(page * K_CAR + i, cars[i][1])
			rec_car.append(cars[i])
		else:
			_car_mm.set_instance_transform(page * K_CAR + i, HIDE)
			rec_car.append(null)
	_props[page] = {"car": rec_car, "rub": rec_rub, "key": key}
	var lamps: Array = d["lamps"]
	for i in K_LAMP:
		_lamp_mm.set_instance_transform(page * K_LAMP + i, lamps[i])
	_mark_mm.set_instance_transform(page, d["marks"])
	_mark_mm.set_instance_color(page, Color.WHITE)
	_crater_mm.set_instance_transform(page, d["crater"] if d["crater"] != null else HIDE)
	_crater_mm.set_instance_color(page, Color.WHITE)
	_update_visible()
func _unload(key: Vector2i) -> void:
	var page: int = _chunks[key]
	for j in K_B:
		var slot:= page * K_B + j
		if sendai:
			sendai.detach(slot)
		if _b_on[slot] and _b_t[slot] >= 0.0 and _b_t[slot] < 99.0:
			_falling.erase(slot)
		_b_on[slot] = false
		_b_t[slot] = 99.0
		_bmm.set_instance_transform(slot, HIDE)
		for k in 2:
			_roof_mm.set_instance_transform(page * K_R + j * 2 + k, HIDE)
		_sign_mm.set_instance_transform(page * K_S + j, HIDE)
	for i in K_RUB:
		_rub_mm.set_instance_transform(page * K_RUB + i, HIDE)
	for i in K_CAR:
		_car_mm.set_instance_transform(page * K_CAR + i, HIDE)
	for j in K_B:
		_pile_mm.set_instance_transform(page * K_B + j, HIDE)
	_props.erase(page)
	for i in K_LAMP:
		_lamp_mm.set_instance_transform(page * K_LAMP + i, HIDE)
	_mark_mm.set_instance_transform(page, HIDE)
	_crater_mm.set_instance_transform(page, HIDE)
	_chunks.erase(key)
	_used_pages.erase(page)
	_free_pages.append(page)
	_free_pages.sort_custom(func (a: int, b: int) -> bool: return a > b)
	loaded_count = _chunks.size()
	_update_visible()
func _update_visible() -> void:
	var top:= -1
	for p: int in _used_pages:
		top = maxi(top, p)
	var n:= top + 1
	_bmm.visible_instance_count = n * K_B
	_roof_mm.visible_instance_count = n * K_R
	_sign_mm.visible_instance_count = n * K_S
	_rub_mm.visible_instance_count = n * K_RUB
	_car_mm.visible_instance_count = n * K_CAR
	_lamp_mm.visible_instance_count = n * K_LAMP
	_mark_mm.visible_instance_count = n
	_crater_mm.visible_instance_count = n
	_pile_mm.visible_instance_count = n * K_B
func active_slots() -> Array[int]:
	var out: Array[int] = []
	for i in _b_on.size():
		if _b_on[i]:
			out.append(i)
	return out
func _slots_near(p: Vector3, reach: float) -> Array[int]:
	var out: Array[int] = []
	var a:= chunk_of(p - Vector3(reach, 0, reach))
	var b:= chunk_of(p + Vector3(reach, 0, reach))
	for cx in range(a.x, b.x + 1):
		for cz in range(a.y, b.y + 1):
			var key:= Vector2i(cx, cz)
			if not _chunks.has(key):
				continue
			var page: int = _chunks[key]
			for j in K_B:
				var s: int = page * K_B + j
				if _b_on[s]:
					out.append(s)
	return out
var last_hit:= -1
var landed:= false
func push_out(p: Vector3, r: float, vy:= 0.0) -> Vector3:
	last_hit = -1
	landed = false
	if mode == "void":
		return p
	if sendai and vy<=0:
		var deck_y:= sendai.floor_at(p)
		if deck_y>=0 and p.y>=deck_y-1.15 and p.y<=deck_y+0.05:
			p.y = deck_y
			landed = true
	for pass_i in 2:
		var moved:= false
		for s in _slots_near(p, r + 20.0):
			if _b_t[s] >= 0.0:
				if _b_t[s] < DUST:
					var h:= heap_height(s, p, r)
					if h > p.y:
						p.y = h
						if vy <= 0.0:
							landed = true
				continue
			if p.distance_to(_b_c[s]) > _b_rad[s] + r + 1.0:
				continue
			var xf: Transform3D = _b_xf[s]
			var sc:= xf.basis.get_scale()
			var l: Vector3 = _b_inv[s] * p
			if l.y > 1.0 + 0.05 / sc.y or l.y < -0.5:
				continue
			var hx:= 0.5 + r / sc.x
			var hz:= 0.5 + r / sc.z
			if absf(l.x) >= hx or absf(l.z) >= hz:
				continue
			var top:= (xf * Vector3(l.x, 1.0, l.z)).y
			if vy <= 0.0 and absf(l.x) < 0.5 and absf(l.z) < 0.5 and p.y >= top - 1.2:
				p.y = top
				landed = true
				continue
			var px:= (hx - absf(l.x)) * sc.x
			var pz:= (hz - absf(l.z)) * sc.z
			if px < pz:
				l.x = signf(l.x if l.x != 0.0 else 1.0) * hx
			else:
				l.z = signf(l.z if l.z != 0.0 else 1.0) * hz
			var out:= xf * l
			p = Vector3(out.x, p.y, out.z)
			last_hit = s
			moved = true
		if not moved:
			break
	return p
func replay_event(kind: String, key: Vector2i, j: int, extra: Variant, age: float) -> void:
	var s:= -1
	if _chunks.has(key):
		s = int(_chunks[key]) * K_B + j
	match kind:
		"collapse":
			if s >= 0:
				if not _b_on[s] or _b_t[s] >= 0.0:
					return
				collapse(s, extra)
				if age > 0.0:
					_b_t[s] = minf(age, COLLAPSE_T)
					_place_building(s, clampf(age / COLLAPSE_T, 0.0, 1.0))
					if age >= COLLAPSE_T:
						_b_t[s] = 99.0
						_falling.erase(s)
			else:
				if not _ruins.has(key):
					_ruins[key] = {}
				(_ruins[key] as Dictionary)[j] = extra
				destroyed += 1
		"lift":
			if s >= 0:
				lift_building(s)
			else:
				if not _lifted.has(key):
					_lifted[key] = {}
				(_lifted[key] as Dictionary)[j] = true
		"dust", "dice":
			if s >= 0 and _b_on[s]:
				if kind == "dice" or _b_t[s] < 0.0:
					dice(s)
				else:
					pulverize(s)
			else:
				if not _dust.has(key):
					_dust[key] = {}
				(_dust[key] as Dictionary)[j] = true
		"take":
			var typ: String = extra[0]
			var i: int = extra[1]
			if _chunks.has(key):
				take_prop({"type": typ, "page": _chunks[key], "i": i, "key": key})
			else:
				if not _taken.has(key):
					_taken[key] = {}
				(_taken[key] as Dictionary)["%s:%d" % [typ, i]] = true
func resume_collapse(s: int, age: float) -> void:
	if s < 0 or not _b_on[s] or _b_t[s] < 99.0 or _b_t[s] >= DUST or age >= COLLAPSE_T:
		return
	_b_t[s] = maxf(0.0, age)
	if not (s in _falling):
		_falling.append(s)
	_place_building(s, clampf(age / COLLAPSE_T, 0.0, 1.0))
func heap_height(s: int, p: Vector3, r:= 0.0) -> float:
	if _b_t[s] < 0.0 or _b_t[s] >= DUST or not _b_on[s]:
		return -1.0
	if p.distance_to(_b_c[s]) > _b_rad[s] + r + 2.0:
		return -1.0
	var sc:= (_b_xf[s] as Transform3D).basis.get_scale()
	var l: Vector3 = _b_inv[s] * p
	var ex:= maxf(absf(l.x) - r / sc.x, 0.0) * sc.x / maxf(sc.x * 0.58, 0.1)
	var ez:= maxf(absf(l.z) - r / sc.z, 0.0) * sc.z / maxf(sc.z * 0.58, 0.1)
	var e:= maxf(ex, ez)
	if e >= 1.0:
		return -1.0
	var top:= heap_top(s)
	if _b_t[s] < 99.0:
		top *= clampf(_b_t[s] / COLLAPSE_T, 0.0, 1.0)
	return top * clampf((1.0 - e) / 0.45, 0.0, 1.0)
func heap_top(s: int) -> float:
	var k: Vector2i = _b_key[s]
	if (_lifted.get(k, {}) as Dictionary).has(s % K_B):
		return 0.7
	return minf((_b_xf[s] as Transform3D).basis.get_scale().y * 0.2, 8.0)
func pulverize(s: int) -> bool:
	if s < 0 or not _b_on[s] or _b_t[s] < 0.0 or _b_t[s] >= DUST:
		return false
	_falling.erase(s)
	if recorder:
		recorder.ev("dust", [_b_key[s], s % K_B])
	var xf: Transform3D = _b_xf[s]
	var sc:= xf.basis.get_scale()
	var top:= heap_top(s)
	_b_t[s] = DUST
	_mark_dust(s)
	_hide_all(s)
	for k in int(10 * _deb_scale):
		_debris(xf * Vector3(_rng.randf_range(-0.5, 0.5), 0.0, _rng.randf_range(-0.5, 0.5)) + Vector3(0, _rng.randf_range(0.2, top), 0),
			Vector3(_rng.randf_range(-7, 7), _rng.randf_range(3, 10), _rng.randf_range(-7, 7)), _rng.randf_range(0.2, 0.5))
	if fx_ref:
		for k in 5:
			_dust_fx(xf.origin + Vector3(_rng.randf_range(- sc.x, sc.x) * 0.45, 0.6, _rng.randf_range(- sc.z, sc.z) * 0.45), Color(0.62, 0.6, 0.56, 0.9))
	pulverized += 1
	return true
var pulverized:= 0
func dice(s: int) -> bool:
	if s < 0 or not _b_on[s] or _b_t[s] >= DUST:
		return false
	var xf: Transform3D = _b_xf[s]
	var sc:= xf.basis.get_scale()
	var was_standing:= _b_t[s] < 0.0
	if recorder:
		recorder.ev("dice", [_b_key[s], s % K_B])
	_falling.erase(s)
	_b_t[s] = DUST
	_mark_dust(s)
	_hide_all(s)
	if was_standing:
		destroyed += 1
	var n:= int(26 * _deb_scale)
	for k in n:
		var l:= Vector3(_rng.randf_range(-0.45, 0.45), _rng.randf_range(0.02, 0.98), _rng.randf_range(-0.45, 0.45))
		_debris(xf * l, Vector3(_rng.randf_range(-3, 3), _rng.randf_range(-1, 3), _rng.randf_range(-3, 3)),
			clampf(sc.x / 8.0, 0.9, 2.4) * _rng.randf_range(0.8, 1.2))
	if fx_ref:
		for k in 6:
			_dust_fx(xf * Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(0.0, 0.6), _rng.randf_range(-0.5, 0.5)), Color(0.6, 0.57, 0.52, 0.85))
	_sfx("break", 4.0, 0.7, 0.1)
	return true
func _mark_dust(s: int) -> void:
	var k: Vector2i = _b_key[s]
	if not _dust.has(k):
		if _dust.size() >= 4096:
			_dust.erase(_dust.keys()[0])
		_dust[k] = {}
	(_dust[k] as Dictionary)[s % K_B] = true
func _hide_all(s: int) -> void:
	if sendai:
		sendai.detach(s)
	_bmm.set_instance_transform(s, HIDE)
	b_now[s] = HIDE
	_pile_mm.set_instance_transform(s, HIDE)
	for ri: int in _b_roofs[s]:
		_roof_mm.set_instance_transform(ri, HIDE)
	for si: int in _b_signs[s]:
		_sign_mm.set_instance_transform(si, HIDE)
func pulverize_at(p: Vector3, radius: float, amount: float) -> int:
	if amount < PULVERIZE or mode == "void":
		return 0
	var n:= 0
	for s in _slots_near(p, radius + 20.0):
		if _b_t[s] < 0.0 or _b_t[s] >= DUST:
			continue
		var l: Vector3 = _b_inv[s] * p
		var top:= heap_top(s) / maxf((_b_xf[s] as Transform3D).basis.get_scale().y, 0.1)
		var near: Vector3 = _b_xf[s] * Vector3(clampf(l.x, -0.55, 0.55), clampf(l.y, 0.0, top), clampf(l.z, -0.55, 0.55))
		if near.distance_to(p) <= radius and pulverize(s):
			n += 1
	return n
func pulverize_along(a: Vector3, b: Vector3, r: float) -> int:
	var n:= 0
	var steps:= clampi(ceili(a.distance_to(b) / maxf(r, 2.0)), 1, 60)
	for k in steps + 1:
		n += pulverize_at(a.lerp(b, float(k) / float(steps)), r, PULVERIZE)
	return n
func wreck_props_along(a: Vector3, b: Vector3, r: float) -> int:
	var n:= 0
	for inf: Dictionary in _throwables_near((a + b) * 0.5, a.distance_to(b) * 0.5 + r + 4.0):
		var c: Vector3 = inf["centre"]
		if c.distance_to(Geometry3D.get_closest_point_to_segment(c, a, b)) <= r + 1.2 and take_prop(inf):
			spray(c, Vector3.UP, 6, 0.8)
			n += 1
	return n
func _place_building(i: int, k: float) -> void:
	var xf: Transform3D = _b_xf[i]
	var nxf:= xf
	if k > 0.0:
		var e:= k * k
		var sc:= xf.basis.get_scale()
		var push: Vector3 = _b_push[i]
		var tilt:= Basis(Vector3(push.z, 0, - push.x).normalized() if push.length() > 0.01 else Vector3.RIGHT, -0.32 * e)
		nxf = Transform3D(tilt * xf.basis, xf.origin + Vector3(0, - sc.y * 0.82 * e, 0) + push * 2.0 * e)
	_bmm.set_instance_transform(i, nxf)
	b_now[i] = nxf
	if k <= 0.0:
		_pile_mm.set_instance_transform(i, HIDE)
	else:
		var sc0:= xf.basis.get_scale()
		var ph:= minf(sc0.y * 0.22, 9.0) * minf(1.0, k * 1.6)
		var yaw:= xf.basis.get_euler().y
		_pile_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(sc0.x * 1.1, ph * 1.4, sc0.z * 1.1)), Vector3(xf.origin.x, -0.2, xf.origin.z)))
		_pile_mm.set_instance_color(i, Color(0.52, 0.5, 0.47))
	var delta:= nxf * xf.affine_inverse()
	if sendai:
		sendai.place(i,delta,_b_t[i]>=0)
	for ri: int in _b_roofs[i]:
		_roof_mm.set_instance_transform(ri, delta * _roof_xf0[ri])
	for si: int in _b_signs[i]:
		_sign_mm.set_instance_transform(si, delta * _sign_xf0[si])
func reset_destruction(center:= Vector3.ZERO) -> void:
	if _bmm == null:
		return
	_ruins.clear()
	_lifted.clear()
	_dust.clear()
	_taken.clear()
	_falling.clear()
	for key: Vector2i in _chunks.keys():
		_unload(key)
	_stream_at = Vector2i(1 << 30, 0)
	update_stream(center, 999)
	for d: Dictionary in _deb:
		d["on"] = false
		d["p"] = Vector3(0, -500, 0)
	_deb_active = 0
	for i in DEBRIS:
		_deb_mm.set_instance_transform(i, HIDE)
	destroyed = 0
func building_at(p: Vector3, r: float) -> int:
	for i in _slots_near(p, r + 20.0):
		if _b_t[i] >= 0.0:
			continue
		if p.distance_to(_b_c[i]) > _b_rad[i] + r:
			continue
		var sc:= (_b_xf[i] as Transform3D).basis.get_scale()
		var l: Vector3 = _b_inv[i] * p
		var rx:= r / sc.x
		var ry:= r / sc.y
		var rz:= r / sc.z
		if absf(l.x) <= 0.5 + rx and absf(l.z) <= 0.5 + rz and l.y >= - ry and l.y <= 1.0 + ry:
			return i
	return -1
func damage_at(p: Vector3, radius: float, amount: float) -> int:
	var hit:= 0
	pulverize_at(p, radius, amount)
	for i in _slots_near(p, radius + 20.0):
		if _b_t[i] >= 0.0:
			continue
		if p.distance_to(_b_c[i]) > _b_rad[i] + radius:
			continue
		var xf: Transform3D = _b_xf[i]
		var l: Vector3 = _b_inv[i] * p
		var near:= xf * Vector3(clampf(l.x, -0.5, 0.5), clampf(l.y, 0.0, 1.0), clampf(l.z, -0.5, 0.5))
		if near.distance_to(p) > radius:
			continue
		hit += 1
		damage_slot(i, amount, p)
	return hit
func _surface_point(i: int, roof_ok:= false) -> Array:
	var xf: Transform3D = b_now[i] if roof_ok else _b_xf[i]
	var face:= _rng.randi_range(0, 4 if roof_ok else 3)
	var n:= [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD, Vector3.UP][face] as Vector3
	var l:= Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(0.25, 1.0), _rng.randf_range(-0.5, 0.5))
	match face:
		0: l.x = 0.52
		1: l.x = -0.52
		2: l.z = 0.52
		3: l.z = -0.52
		4: l.y = 1.02
	return [xf * l, (xf.basis * n).normalized()]
func punch_through(i: int, at: Vector3, dir: Vector3, amount: float) -> void:
	if i < 0 or not _b_on[i] or _b_t[i] >= 0.0:
		return
	var lo: Vector3 = _b_inv[i] * at
	var ld: Vector3 = _b_inv[i].basis * dir
	var through:= 60.0
	for ax in 3:
		var lo_min:= -0.5 if ax != 1 else 0.0
		var lo_max:= 0.5 if ax != 1 else 1.0
		if absf(ld[ax]) > 1e-06:
			through = minf(through, maxf((lo_min - lo[ax]) / ld[ax], (lo_max - lo[ax]) / ld[ax]))
	through = clampf(through, 0.5, 60.0)
	for k in int(8 * _deb_scale):
		var side:= -1.0 if k % 2 == 0 else 1.0
		var base:= at + dir * (0.0 if side < 0.0 else through)
		_debris(base + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1)),
			dir * side * _rng.randf_range(4.0, 12.0) + Vector3(_rng.randf_range(-3, 3), _rng.randf_range(1, 5), _rng.randf_range(-3, 3)),
			_rng.randf_range(0.4, 1.1))
	if fx_ref:
		_dust_fx(at, Color(0.6, 0.55, 0.5, 0.8))
		_dust_fx(at + dir * through, Color(0.6, 0.55, 0.5, 0.8))
	damage_slot(i, amount, at - dir * 4.0)
func _throwable_info(page: int, typ: String, i: int) -> Dictionary:
	var rec: Dictionary = _props.get(page, {})
	if rec.is_empty():
		return {}
	var arr: Array = rec[typ]
	if i >= arr.size() or arr[i] == null:
		return {}
	var xf: Transform3D = arr[i][0]
	var size:= 2.2 if typ == "car" else xf.basis.get_scale().x
	if typ == "rub" and size < 0.8:
		return {}
	var centre:= xf.origin + Vector3(0, 0.6 * (1.0 if typ == "car" else size * 0.5), 0)
	return {"type": typ, "page": page, "i": i, "key": rec["key"], "xf": xf, "col": arr[i][1], "size": size, "centre": centre}
func _throwables_near(p: Vector3, reach: float) -> Array:
	var out:= []
	var a:= chunk_of(p - Vector3(reach, 0, reach))
	var b:= chunk_of(p + Vector3(reach, 0, reach))
	for cx in range(a.x, b.x + 1):
		for cz in range(a.y, b.y + 1):
			var key:= Vector2i(cx, cz)
			if not _chunks.has(key):
				continue
			var page: int = _chunks[key]
			for i in K_CAR:
				var inf:= _throwable_info(page, "car", i)
				if not inf.is_empty():
					out.append(inf)
			for i in K_RUB:
				var inf2:= _throwable_info(page, "rub", i)
				if not inf2.is_empty():
					out.append(inf2)
	return out
func find_throwable(eye: Vector3, dir: Vector3, reach:= 4.5) -> Dictionary:
	var best:= {}
	var bd:= INF
	for inf: Dictionary in _throwables_near(eye, reach + 3.0):
		var c: Vector3 = inf["centre"]
		var to:= c - eye
		var along:= to.dot(dir)
		var size: float = inf["size"]
		if along < -0.5 or to.length() > reach + size * 0.6:
			continue
		var off:= (to - dir * along).length()
		if off > size * 0.8 + 1.2:
			continue
		var score:= to.length() + off * 2.0
		if score < bd:
			bd = score
			best = inf
	return best
func find_throwable_near(p: Vector3, radius: float) -> Dictionary:
	var best:= {}
	var bd:= INF
	for inf: Dictionary in _throwables_near(p, radius):
		var d:= Vector2((inf["centre"] as Vector3).x - p.x, (inf["centre"] as Vector3).z - p.z).length()
		if d < radius and d < bd:
			bd = d
			best = inf
	return best
func _ray_box(i: int, o: Vector3, d: Vector3) -> float:
	var lo: Vector3 = _b_inv[i] * o
	var ld: Vector3 = _b_inv[i].basis * d
	var t0:= - INF
	var t1:= INF
	for ax in 3:
		var mn:= -0.5 if ax != 1 else 0.0
		var mx:= 0.5 if ax != 1 else 1.0
		if absf(ld[ax]) < 1e-09:
			if lo[ax] < mn or lo[ax] > mx:
				return INF
			continue
		var ta:= (mn - lo[ax]) / ld[ax]
		var tb:= (mx - lo[ax]) / ld[ax]
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
	if t1 < maxf(t0, 0.0):
		return INF
	return t0
func find_building(eye: Vector3, dir: Vector3, reach:= 7.0) -> int:
	if mode == "void":
		return -1
	var best:= -1
	var bt:= INF
	for i in _slots_near(eye, reach + 25.0):
		if _b_t[i] >= 0.0 or _under(i, eye, 1.5):
			continue
		var t:= _ray_box(i, eye, dir)
		if t >= -0.5 and t <= reach and t < bt:
			bt = t
			best = i
	return best
func find_building_near(p: Vector3, radius: float, keep_clear:= Vector3.INF) -> int:
	if mode == "void":
		return -1
	var best:= -1
	var bd:= INF
	for i in _slots_near(p, radius + 20.0):
		if _b_t[i] >= 0.0:
			continue
		if keep_clear != Vector3.INF:
			var sc0:= _b_xf[i].basis.get_scale()
			var c0: Vector3 = _b_xf[i].origin
			if Vector2(keep_clear.x - c0.x, keep_clear.z - c0.z).length() < sc0.y * 0.5 + maxf(sc0.x, sc0.z) * 0.75 + 4.0:
				continue
		var l: Vector3 = _b_inv[i] * p
		var near:= _b_xf[i] * Vector3(clampf(l.x, -0.5, 0.5), clampf(l.y, 0.0, 1.0), clampf(l.z, -0.5, 0.5))
		var d:= Vector2(near.x - p.x, near.z - p.z).length()
		if d <= radius and d < bd:
			bd = d
			best = i
	return best
func _under(i: int, p: Vector3, margin: float) -> bool:
	var l: Vector3 = _b_inv[i] * p
	var sc:= _b_xf[i].basis.get_scale()
	return absf(l.x) < 0.5 + margin / sc.x and absf(l.z) < 0.5 + margin / sc.z and l.y > 0.5
func buildings_along(a: Vector3, b: Vector3, r: float) -> Array[int]:
	var out: Array[int] = []
	if mode == "void":
		return out
	var mid:= (a + b) * 0.5
	var n:= clampi(ceili(a.distance_to(b) / maxf(r * 0.5, 1.0)) + 1, 2, 24)
	for i in _slots_near(mid, a.distance_to(b) * 0.5 + r + 20.0):
		if _b_t[i] >= 0.0:
			continue
		if _b_c[i].distance_to(Geometry3D.get_closest_point_to_segment(_b_c[i], a, b)) > _b_rad[i] + r:
			continue
		var xf: Transform3D = _b_xf[i]
		for k in n:
			var p:= a.lerp(b, float(k) / float(n - 1))
			var l: Vector3 = _b_inv[i] * p
			var near:= xf * Vector3(clampf(l.x, -0.5, 0.5), clampf(l.y, 0.0, 1.0), clampf(l.z, -0.5, 0.5))
			if near.distance_to(p) <= r:
				out.append(i)
				break
	return out
func lift_building(i: int, key:= Vector2i(1 << 30, 0)) -> Dictionary:
	if i < 0 or i >= _b_on.size() or not _b_on[i] or _b_t[i] >= 0.0:
		return {}
	if key.x != (1 << 30) and _b_key[i] != key:
		return {}
	var xf: Transform3D = _b_xf[i]
	var inf:= {"type": "building", "slot": i, "key": _b_key[i], "xf": xf, "col": _b_col[i], "roofs": [], "signs": [],
		"size": xf.basis.get_scale().y}
	for ri: int in _b_roofs[i]:
		(inf["roofs"] as Array).append(_roof_xf0[ri])
	for si: int in _b_signs[i]:
		(inf["signs"] as Array).append([_sign_xf0[si], _sign_col0[si]])
	var k: Vector2i = _b_key[i]
	if not _lifted.has(k):
		if _lifted.size() >= 4096:
			_lifted.erase(_lifted.keys()[0])
		_lifted[k] = {}
	(_lifted[k] as Dictionary)[i % K_B] = true
	if recorder:
		recorder.ev("lift", [k, i % K_B])
	_b_t[i] = 99.0
	_hide_lifted(i)
	destroyed += 1
	var sc:= xf.basis.get_scale()
	if fx_ref:
		for c in 6:
			_dust_fx(xf * Vector3(_rng.randf_range(-0.55, 0.55), 0.0, _rng.randf_range(-0.55, 0.55)) + Vector3(0, 0.6, 0), Color(0.55, 0.52, 0.48, 0.85))
	for c in int(14 * _deb_scale):
		var sp:= _surface_point(i)
		var at: Vector3 = sp[0]
		_debris(Vector3(at.x, _rng.randf_range(0.5, 4.0), at.z), (sp[1] as Vector3) * _rng.randf_range(3.0, 7.0) + Vector3(0, _rng.randf_range(4, 9), 0),
			_rng.randf_range(0.7, 1.8) * clampf(sc.x / 10.0, 0.6, 1.4))
	return inf
func _hide_lifted(i: int) -> void:
	if sendai:
		sendai.detach(i)
	var xf: Transform3D = _b_xf[i]
	_bmm.set_instance_transform(i, HIDE)
	b_now[i] = HIDE
	for ri: int in _b_roofs[i]:
		_roof_mm.set_instance_transform(ri, HIDE)
	for si: int in _b_signs[i]:
		_sign_mm.set_instance_transform(si, HIDE)
	var sc:= xf.basis.get_scale()
	var yaw:= xf.basis.get_euler().y
	_pile_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(sc.x * 1.05, 1.6, sc.z * 1.05)), Vector3(xf.origin.x, -0.7, xf.origin.z)))
	_pile_mm.set_instance_color(i, Color(0.42, 0.4, 0.38))
func make_lifted_node(inf: Dictionary) -> MeshInstance3D:
	var xf: Transform3D = inf["xf"]
	var sc:= xf.basis.get_scale()
	var col: Color = inf["col"]
	var mi:= MeshInstance3D.new()
	mi.mesh = _bmm.mesh
	if quality >= 1:
		var m:= ShaderMaterial.new()
		m.shader = _lift_shader
		m.set_shader_parameter("facade", TEX_FACADE)
		m.set_shader_parameter("tint", Vector3(col.r, col.g, col.b))
		m.set_shader_parameter("size", sc)
		m.set_shader_parameter("seed", Vector2(fmod(absf(xf.origin.x), 97.0), fmod(absf(xf.origin.z), 89.0)))
		mi.material_override = m
	else:
		var pm:= _bld_mat_plain.duplicate() as StandardMaterial3D
		pm.vertex_color_use_as_albedo = false
		pm.albedo_color = col
		mi.material_override = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var inv:= xf.affine_inverse()
	var rm:= _roof_mat.duplicate() as StandardMaterial3D
	rm.vertex_color_use_as_albedo = false
	rm.albedo_color = Color("777b80")
	for r0: Transform3D in inf["roofs"]:
		var r:= MeshInstance3D.new()
		r.mesh = _roof_mm.mesh
		r.material_override = rm
		r.transform = inv * r0
		mi.add_child(r)
	for s0: Array in inf["signs"]:
		var s:= MeshInstance3D.new()
		s.mesh = _sign_mm.mesh
		var nm:= _neon_mat.duplicate() as StandardMaterial3D
		nm.vertex_color_use_as_albedo = false
		nm.albedo_color = s0[1]
		s.material_override = nm
		s.transform = inv * (s0[0] as Transform3D)
		mi.add_child(s)
	mi.transform = xf
	return mi
func take_prop(inf: Dictionary) -> bool:
	if inf.is_empty() or not _props.has(inf["page"]):
		return false
	var rec: Dictionary = _props[inf["page"]]
	var arr: Array = rec[inf["type"]]
	var i: int = inf["i"]
	if arr[i] == null or rec["key"] != inf["key"]:
		return false
	arr[i] = null
	var key: Vector2i = inf["key"]
	if recorder:
		recorder.ev("take", [key, str(inf["type"]), i])
	if not _taken.has(key):
		_taken[key] = {}
	(_taken[key] as Dictionary)["%s:%d" % [inf["type"], i]] = true
	if inf["type"] == "car":
		_car_mm.set_instance_transform(int(inf["page"]) * K_CAR + i, HIDE)
	else:
		_rub_mm.set_instance_transform(int(inf["page"]) * K_RUB + i, HIDE)
	return true
func spray(at: Vector3, dir: Vector3, n: int, size: float) -> void:
	for k in int(n * _deb_scale):
		_debris(at + Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf_range(0.0, 0.8), _rng.randf_range(-0.5, 0.5)),
			dir * _rng.randf_range(2.0, 7.0) + Vector3(_rng.randf_range(-4, 4), _rng.randf_range(2, 7), _rng.randf_range(-4, 4)), _rng.randf_range(0.3, 0.8) * size)
func damage_slot(i: int, amount: float, from: Vector3) -> void:
	if i < 0 or not _b_on[i] or _b_t[i] >= 0.0:
		return
	var xf: Transform3D = _b_xf[i]
	_b_hp[i] -= amount
	if amount >= 25.0 or _rng.randf() < 0.2:
		_chip(i, from)
	if _b_hp[i] <= 0.0:
		var flat:= Vector2(from.x - xf.origin.x, from.z - xf.origin.z)
		collapse(i, Vector3(- flat.x, 0, - flat.y).normalized() if flat.length() > 0.1 else Vector3.FORWARD)
func slice_line(origin: Vector3, dir: Vector3, length: float, half_w: float) -> int:
	var n:= 0
	var side:= Vector3(- dir.z, 0, dir.x)
	for i in active_slots():
		if _b_t[i] >= 0.0:
			continue
		var xf: Transform3D = _b_xf[i]
		var sc:= xf.basis.get_scale()
		var rel:= Vector3(xf.origin.x - origin.x, 0, xf.origin.z - origin.z)
		var along:= rel.dot(dir)
		if along < 0.0 or along > length:
			continue
		if absf(rel.dot(side)) <= half_w + maxf(sc.x, sc.z) * 0.55:
			collapse(i, side * (1.0 if rel.dot(side) >= 0.0 else -1.0))
			n += 1
	return n
func collapse(i: int, push: Vector3) -> void:
	if not _b_on[i] or _b_t[i] >= 0.0:
		return
	if recorder:
		recorder.ev("collapse", [_b_key[i], i % K_B, push])
	_b_t[i] = 0.0
	_b_push[i] = push
	_falling.append(i)
	destroyed += 1
	var key: Vector2i = _b_key[i]
	if not _ruins.has(key):
		if _ruins.size() >= 4096:
			_ruins.erase(_ruins.keys()[0])
		_ruins[key] = {}
	(_ruins[key] as Dictionary)[i % K_B] = push
	var xf: Transform3D = _b_xf[i]
	var sc:= xf.basis.get_scale()
	for k in int(14 * _deb_scale):
		var sp:= _surface_point(i)
		_debris(sp[0], (sp[1] as Vector3) * _rng.randf_range(3.0, 8.0) + push * _rng.randf_range(2.0, 6.0) + Vector3(0, _rng.randf_range(1, 5), 0),
			_rng.randf_range(0.8, 2.2) * clampf(sc.x / 10.0, 0.6, 1.6))
	if fx_ref:
		for k in 4:
			_dust_fx(xf.origin + Vector3(_rng.randf_range(- sc.x, sc.x) * 0.5, 0.5, _rng.randf_range(- sc.z, sc.z) * 0.5), Color(0.55, 0.52, 0.48, 0.8))
	_sfx("slam", 2.0, _rng.randf_range(0.7, 0.85), 0.15)
func _chip(i: int, p: Vector3) -> void:
	var xf: Transform3D = _b_xf[i]
	var l: Vector3 = _b_inv[i] * p
	l = Vector3(clampf(l.x, -0.5, 0.5), clampf(l.y, 0.05, 1.0), clampf(l.z, -0.5, 0.5))
	var at:= xf * l
	for k in int(3 * _deb_scale):
		_debris(at, Vector3(_rng.randf_range(-4, 4), _rng.randf_range(1, 6), _rng.randf_range(-4, 4)), _rng.randf_range(0.3, 0.8))
func _debris(p: Vector3, v: Vector3, s: float) -> void:
	if quiet:
		return
	if recorder:
		recorder.ev("debris", [p, v, s])
	debris_raw(p, v, s)
func _dust_fx(p: Vector3, col: Color) -> void:
	if fx_ref and not quiet:
		fx_ref.dust(p, col)
func _sfx(name: String, vol:= 0.0, pitch:= 1.0, gap:= 0.04) -> void:
	if not quiet:
		Sfx.play(name, vol, pitch, gap)
func debris_raw(p: Vector3, v: Vector3, s: float) -> void:
	var d: Dictionary = _deb[_deb_next]
	_deb_next = (_deb_next + 1) % DEBRIS
	if not d["on"]:
		_deb_active += 1
	d["on"] = true
	d["p"] = p
	d["v"] = v
	d["r"] = Vector3(_rng.randf() * TAU, _rng.randf() * TAU, _rng.randf() * TAU)
	d["w"] = Vector3(_rng.randf_range(-5, 5), _rng.randf_range(-5, 5), _rng.randf_range(-5, 5))
	d["s"] = s
func tick_destruction(dt: float) -> void:
	if _bmm == null:
		return
	var keep: Array[int] = []
	for i in _falling:
		if not _b_on[i]:
			continue
		_b_t[i] += dt
		var t: float = _b_t[i]
		_place_building(i, clampf(t / COLLAPSE_T, 0.0, 1.0))
		var xf: Transform3D = _b_xf[i]
		var sc:= xf.basis.get_scale()
		if fmod(t, 0.3) < dt and t < COLLAPSE_T and fx_ref and _rng.randf() < _deb_scale:
			_dust_fx(xf.origin + Vector3(_rng.randf_range(- sc.x, sc.x) * 0.5, 0.4, _rng.randf_range(- sc.z, sc.z) * 0.5), Color(0.55, 0.52, 0.48, 0.7))
			var sp2:= _surface_point(i, true)
			_debris(sp2[0], (sp2[1] as Vector3) * _rng.randf_range(2.0, 6.0) + Vector3(0, 2.0, 0), _rng.randf_range(0.6, 1.6))
		if t < COLLAPSE_T:
			keep.append(i)
		else:
			_b_t[i] = 99.0
	_falling = keep
	if _deb_active == 0:
		return
	for idx in DEBRIS:
		var d: Dictionary = _deb[idx]
		if not d["on"]:
			continue
		var v: Vector3 = d["v"]
		var p: Vector3 = d["p"]
		v.y -= 22.0 * dt
		p += v * dt
		var s: float = d["s"]
		var hit_b:= building_at(p, DEB_R * s)
		if hit_b >= 0:
			var bx: Transform3D = _b_xf[hit_b]
			var top:= (bx * Vector3((_b_inv[hit_b] * p).x, 1.0, (_b_inv[hit_b] * p).z)).y
			if v.y < 0.0 and p.y > top - 0.8:
				p.y = top + DEB_REST * s
				v = Vector3(v.x * 0.4, - v.y * 0.2, v.z * 0.4)
			else:
				var out:= push_out(p, DEB_R * s)
				p = Vector3(out.x, p.y, out.z)
				v = Vector3(- v.x * 0.3, v.y, - v.z * 0.3)
		if p.y < DEB_REST * s:
			p.y = DEB_REST * s
			v = Vector3(v.x * 0.4, - v.y * 0.25, v.z * 0.4)
			if absf(v.y) < 1.0 and Vector2(v.x, v.z).length() < 0.6:
				d["on"] = false
				_deb_active -= 1
		d["v"] = v
		d["p"] = p
		d["r"] = (d["r"] as Vector3) + (d["w"] as Vector3) * dt
		_deb_mm.set_instance_transform(idx, Transform3D(Basis.from_euler(d["r"]) * Basis.from_scale(Vector3.ONE * s), p))
func _build_void() -> void:
	var sm:= SphereMesh.new()
	sm.radius = 130.0
	sm.height = 260.0
	sm.radial_segments = 32
	sm.rings = 16
	void_sphere = MeshInstance3D.new()
	void_sphere.mesh = sm
	var mat:= ShaderMaterial.new()
	var sh:= Shader.new()
	sh.code = VOID_SHADER
	mat.shader = sh
	mat.set_shader_parameter("pano", TEX_VOID)
	void_sphere.material_override = mat
	void_sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	void_sphere.visible = false
	add_child(void_sphere)
func _build_shrine() -> void:
	var shrine_mesh:= MeshKit.baked("arena_shrine")
	if shrine_mesh == null:
		var k:= MeshKit.new()
		var wood:= Color("3a1c1c"); var wood2:= Color("5a2a24"); var bone:= Color("d8ccb4"); var red:= Color("8a1520")
		k.box(Transform3D(Basis(), Vector3(0, 1.0, 0)), Vector3(18, 2.0, 12), wood)
		k.box(Transform3D(Basis(), Vector3(0, 2.5, 0)), Vector3(15, 1.0, 10), wood2)
		for x in [-6.0, -2.0, 2.0, 6.0]:
			k.cyl(Transform3D(Basis(), Vector3(x, 3.0, 4.0)), 0.6, 0.55, 10.0, 8, wood)
			k.cyl(Transform3D(Basis(), Vector3(x, 3.0, -4.0)), 0.6, 0.55, 10.0, 8, wood)
		k.box(Transform3D(Basis(), Vector3(0, 13.5, 0)), Vector3(17, 1.2, 11), wood2)
		k.box(Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 15.5, 3.5)), Vector3(22, 0.8, 9), wood)
		k.box(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 15.5, -3.5)), Vector3(22, 0.8, 9), wood)
		for sx in [-1.0, 1.0]:
			k.box(Transform3D(Basis(Vector3.FORWARD, 0.4 * sx), Vector3(11.5 * sx, 16.5, 0)), Vector3(3.5, 0.6, 9.5), wood)
		k.box(Transform3D(Basis(), Vector3(0, 8.0, 5.0)), Vector3(9, 7.0, 0.6), red)
		for i in 7:
			var x:= -3.6 + i * 1.2
			k.cyl(Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x, 11.4, 5.4)), 0.4, 0.0, 2.2, 5, bone)
			k.cyl(Transform3D(Basis(), Vector3(x + 0.6, 4.6, 5.4)), 0.4, 0.0, 2.0, 5, bone)
		for i in 14:
			var a:= TAU * i / 14.0
			k.sphere(Transform3D(Basis(), Vector3(cos(a) * 10.5, 0.5, sin(a) * 7.5)), 0.7, 6, 4, bone)
		shrine_mesh = MeshKit.bake("arena_shrine", k.commit())
	shrine = Node3D.new()
	var mi:= MeshInstance3D.new()
	mi.mesh = shrine_mesh
	var mat:= StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mi.material_override = mat
	shrine.add_child(mi)
	shrine.visible = false
	add_child(shrine)
func make_sky() -> Sky:
	_sky_mat = PanoramaSkyMaterial.new()
	_sky_mat.panorama = TEX_SKY
	var s:= Sky.new()
	s.sky_material = _sky_mat
	s.radiance_size = Sky.RADIANCE_SIZE_32
	return s
func set_mode(m: String, shrine_pos:= Vector3.ZERO, shrine_face:= Vector3.FORWARD, rules:= true) -> void:
	if recorder:
		recorder.ev("mode", [m, shrine_pos, shrine_face, rules])
	if rules:
		mode = m
	for n in _city:
		n.visible = m != "void"
	void_sphere.visible = m == "void"
	shrine.visible = m == "shrine"
	match m:
		"normal":
			ground_mat.albedo_color = Color(GROUND_GAIN, GROUND_GAIN, GROUND_GAIN)
			_sky_mat.panorama = TEX_SKY
			env.fog_light_color = FOG
			env.ambient_light_color = Color("8d96a8")
			env.ambient_light_energy = 0.55
			sun.light_color = Color("ffd9b0")
			sun.light_energy = 1.45
			if sendai:
				env.fog_light_color = Color("b2bec3")
				env.ambient_light_color = Color("bccad9")
				env.ambient_light_energy = 0.82
				sun.light_color = Color("fff0ce")
				sun.light_energy = 1.65
			_apply_sky()
		"void":
			void_sphere.global_position = Vector3(_center.x, 0.0, _center.z)
			ground_mat.albedo_color = Color(0.55, 0.55, 0.75) * GROUND_GAIN
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color.BLACK
			env.fog_light_color = Color("100820")
			env.ambient_light_color = Color("6050a0")
			env.ambient_light_energy = 0.9
			sun.light_color = Color("cfd8ff")
			sun.light_energy = 0.7
		"shrine":
			ground_mat.albedo_color = Color(0.55, 0.3, 0.3) * GROUND_GAIN
			_sky_mat.panorama = TEX_SHRINE
			env.background_mode = Environment.BG_SKY
			env.fog_light_color = Color("4a0a0e")
			env.ambient_light_color = Color("8a5a5a")
			env.ambient_light_energy = 0.7
			sun.light_color = Color("ffd0b8")
			sun.light_energy = 1.1
			var f:= shrine_face.normalized()
			shrine.position = shrine_pos - f * 22.0
			shrine.rotation = Vector3(0, atan2(f.x, f.z), 0)
		"sky_domain","granite_domain":
			var sky:= m=="sky_domain"
			ground_mat.albedo_color = (Color("81c9e0") if sky else Color("8872ae")) * GROUND_GAIN
			_sky_mat.panorama = TEX_SKY if sky else TEX_SHRINE
			env.background_mode = Environment.BG_SKY
			env.fog_light_color = Color("96e1ff") if sky else Color("391557")
			env.ambient_light_color = Color("afd9fc") if sky else Color("b085d2")
			env.ambient_light_energy = 0.91 if sky else 0.78
			sun.light_color = Color("fff4ff") if sky else Color("ffbf96")
			sun.light_energy = 1.25
		"ydomain":
			ground_mat.albedo_color = Color(0.75, 0.6, 0.55) * GROUND_GAIN
			_sky_mat.panorama = TEX_SKY
			env.background_mode = Environment.BG_SKY
			env.fog_light_color = Color("5a3040")
			env.ambient_light_color = Color("b08a90")
			env.ambient_light_energy = 0.75
			sun.light_color = Color("ffb27a")
			sun.light_energy = 1.25
		"tdomain":
			ground_mat.albedo_color = Color(0.85, 0.86, 0.92) * GROUND_GAIN
			_sky_mat.panorama = TEX_SKY
			env.background_mode = Environment.BG_SKY
			env.fog_light_color = Color("d9deea")
			env.ambient_light_color = Color("c4cce4")
			env.ambient_light_energy = 0.95
			sun.light_color = Color("ffffff")
			sun.light_energy = 1.6
		"mdomain":
			ground_mat.albedo_color = Color(0.18, 0.16, 0.26) * GROUND_GAIN
			_sky_mat.panorama = TEX_SKY
			env.background_mode = Environment.BG_SKY
			env.fog_light_color = Color("1c1830")
			env.ambient_light_color = Color("5a5080")
			env.ambient_light_energy = 0.7
			sun.light_color = Color("b8b0ff")
			sun.light_energy = 0.9
		"court":
			ground_mat.albedo_color = Color(0.45, 0.36, 0.28) * GROUND_GAIN
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color("0d0c12")
			env.fog_light_color = Color("1a1626")
			env.ambient_light_color = Color("8a7a6a")
			env.ambient_light_energy = 0.8
			sun.light_color = Color("ffe2b0")
			sun.light_energy = 1.0
