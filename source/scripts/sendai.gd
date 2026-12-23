extends Node3D
## The station is split on the chunk seam, so each wing is independently
## destructible. The skywalk and the station share the same lifetime.
const DECK:= 5.2
const STAIR_X:= 15.0
const INK:= Color("253541")
const STEEL:= Color("607482")
const IVORY:= Color("e2dccc")
const TERRACOTTA:= Color("b45936")
const GLASS:= Color("355365")
var mat:= StandardMaterial3D.new()
var landmarks:= {}
var slots:= {}
var decks:= {}
var trees: MultiMeshInstance3D
var foliage: Mesh
var sparse: Mesh

func _init() -> void:
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.87
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	for s: float in [-1.0, 1.0]:
		var key:= Vector2i(-1 if s<0 else 0,-1)
		_station(key,s)
		_tower(key,s)
	_boulevard()
	_street()
	_tree_rows()

func _block(k: MeshKit, p: Vector3, size: Vector3, c: Color, rz:=0.0) -> void:
	k.box(MeshKit.t(p,Vector3(0,0,rz)),size,c)

func _mesh(parent: Node3D, k: MeshKit) -> MeshInstance3D:
	var n:= MeshInstance3D.new()
	n.mesh = k.commit()
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func _label(parent: Node3D, caption: String, p: Vector3, h: float, ink:=Color.WHITE, yaw:=0.0) -> void:
	var n:= Label3D.new()
	n.text = caption
	n.font = ThemeDB.fallback_font
	n.font_size = 72
	n.pixel_size = h/72.0
	n.outline_size = 4
	n.outline_modulate = Color("263038")
	n.modulate = ink
	n.position = p
	n.rotation.y = yaw
	n.double_sided = false
	n.visibility_range_end = 138.0
	parent.add_child(n)

func _register(key: Vector2i, slot: int) -> Node3D:
	var holder:= Node3D.new()
	add_child(holder)
	holder.visible = false
	landmarks[Vector3i(key.x,key.y,slot)] = holder
	return holder

func _station(key: Vector2i, s: float) -> void:
	var wing:= _register(key,0)
	var k:= MeshKit.new()
	var x:= 20.0*s
	# West facade. Continuous orange tile courses frame the recessed glass bays.
	_block(k,Vector3(x,10,-41.92),Vector3(39.99,20,0.22),TERRACOTTA)
	for band: float in [2.7,7.7,15.1]:
		_block(k,Vector3(x,band,-41.77),Vector3(39.6,3.8,0.18),INK)
		for i in 16:
			var u:= s*(i*2.47+1.45)
			_block(k,Vector3(u,band,-41.62),Vector3(2.32,3.46,0.17),GLASS if i%4 else Color("486475"))
			_block(k,Vector3(u,band+0.88,-41.51),Vector3(2.32,0.12,0.08),STEEL)
		_block(k,Vector3(x,band+2,-41.45),Vector3(40,0.32,1.24),Color("7b3d2b"))
	for i in 8:
		_block(k,Vector3(s*(i*5+2.5),5.1,-41.1),Vector3(0.55,10.2,1.3),IVORY)
	for h: float in [10.0,19.9]:
		_block(k,Vector3(x,h,-41.1),Vector3(40,0.35,2.5),IVORY)
		_block(k,Vector3(x,h-0.27,-40.1),Vector3(40,0.18,0.6),INK)
	_block(k,Vector3(x,20.3,-52),Vector3(39.9,0.6,19.9),TERRACOTTA)
	_block(k,Vector3(x,21.4,-54),Vector3(34,1.8,8),STEEL)
	_block(k,Vector3(x,11.64,-41.46),Vector3(39.6,2.6,0.55),Color("984529"))
	if s<0:
		_label(wing,"仙 台 駅",Vector3(-11,11.65,-41.1),2.4)
		_label(wing,"SENDAI  STATION",Vector3(-27,11.65,-41.1),1.25,Color("ffe7bc"))
	else:
		# Analogue clock, brass rim and individual indices.
		var p:= Vector3(9,17.25,-40.0)
		for ring in 2:
			var r:= 2.24-ring*0.17
			k.cyl(MeshKit.t(p+Vector3.BACK*ring*0.12,Vector3(PI/2,0,0)),r,r,0.14,32,IVORY if ring else INK)
		for j in 12:
			var a:= TAU*j/12.0
			_block(k,p+Vector3(-sin(a)*1.77,cos(a)*1.77,0.28),Vector3(0.1,0.33,0.08),INK,a)
		_block(k,p+Vector3(-0.5,0.26,0.35),Vector3(0.16,1.3,0.08),INK,1.09)
		_block(k,p+Vector3(0.63,0.42,0.4),Vector3(0.11,1.65,0.08),INK,-0.98)
		_label(wing,"西口   WEST EXIT",Vector3(19,11.65,-41.1),1.45)
	_label(wing,"2F    ↑   SENDAI",Vector3(x,9.15,-39.65),0.68,Color("ffe9ab"))
	_mesh(wing,k)
	k = MeshKit.new()
	_block(k,Vector3(x,DECK-0.42,-36.5),Vector3(40,0.84,11),Color("afa899"))
	_block(k,Vector3(x,DECK-0.43,-30.95),Vector3(40,0.32,0.14),Color("597d80"))
	for i in 4:
		var u:= s*(5+10*i)
		_block(k,Vector3(u,2.2,-34),Vector3(0.86,4.4,1.2),IVORY)
		_block(k,Vector3(u,4,-34),Vector3(3,0.76,1.3),IVORY)
	for i in 21:
		var u:= s*i*2.0
		if absf(absf(u)-STAIR_X)<2.6:
			continue
		_block(k,Vector3(u,5.76,-31.15),Vector3(0.11,1.14,0.11),INK)
	for seg: Vector2 in [Vector2(6,12),Vector2(29,22)]:
		_block(k,Vector3(s*seg.x,6.32,-31.15),Vector3(seg.y,0.13,0.14),IVORY)
		_block(k,Vector3(s*seg.x,5.73,-31.15),Vector3(seg.y,0.41,0.08),STEEL)
	for i in 26:
		var p:= Vector3(s*STAIR_X,(i+0.5)*0.2,-20.8-i*0.4)
		_block(k,p,Vector3(6,0.2,0.42),IVORY if i%5==0 else Color("aaabac"))
		for edge: float in [-2.93,2.93]:
			_block(k,p+Vector3(edge,0.52,0),Vector3(0.13,1.1,0.43),STEEL)
			_block(k,p+Vector3(edge,1.08,0),Vector3(0.17,0.1,0.45),IVORY)
	_block(k,Vector3(x,DECK+0.012,-37.7),Vector3(40,0.02,0.33),Color("f8c049"))
	_mesh(wing,k)

func _tower(key: Vector2i, s: float) -> void:
	var root:= _register(key,1)
	var k:= MeshKit.new()
	var h:= 72.0 if s<0 else 36.0
	var x:= s*43
	var side:= x-s*10.15
	for i in int(h/4):
		var y:= i*4.0+2
		_block(k,Vector3(side,y,-21),Vector3(0.36,3.25,21.95),Color("47748b") if s<0 else GLASS)
		_block(k,Vector3(x,y,-9.85),Vector3(20,3.25,0.36),GLASS)
		_block(k,Vector3(x,y+1.77,-21),Vector3(21.2,0.46,23),IVORY if s<0 else STEEL)
	for i in 6:
		_block(k,Vector3(side-s*0.29,h*0.5,-31+i*4),Vector3(0.52,h,0.52),IVORY)
	_block(k,Vector3(x,h+1.2,-21),Vector3(17,2.4,17),STEEL)
	_block(k,Vector3(x,h+2.8,-21),Vector3(14,0.85,14),IVORY)
	_block(k,Vector3(side-s*0.4,h-6,-21),Vector3(0.8,5,17),INK)
	_label(root,"AER" if s<0 else "PARCO",Vector3(side-s*0.86,h-6,-21),3.1,Color.WHITE,-s*PI/2)
	_mesh(root,k)

func _boulevard() -> void:
	var k:= MeshKit.new()
	# Four rows of zelkova, paired lanes and a walkable median on Jozenji-dori.
	for cx in range(-2,2):
		var x:= cx*64.0+32
		k.flat(MeshKit.t(Vector3(x,0.033,64)),44,6.4,Color("998675"))
		for i in 11:
			k.flat(MeshKit.t(Vector3(x-20+4*i,0.038,64)),0.065,6.4,Color("685a55"))
		for s: float in [-1.0,1.0]:
			k.flat(MeshKit.t(Vector3(x,0.045,64+3.26*s)),44,0.21,IVORY)
			k.flat(MeshKit.t(Vector3(x,0.041,64+10.4*s)),44,1.4,STEEL)
			for dx: float in [-11.0,11.0]:
				var p:= Vector3(x+dx,0,64+1.9*s)
				for slat in 4:
					_block(k,p+Vector3(0,0.49,(slat-1.5)*0.14),Vector3(2.3,0.09,0.12),Color("b87548"))
				for leg: float in [-0.91,0.91]:
					_block(k,p+Vector3(leg,0.24,0),Vector3(0.12,0.48,0.5),INK)
	_mesh(self,k)
	_block_sign(Vector3(-9,4.5,60),"定禅寺通   JOZENJI-DORI")
	_block_sign(Vector3(22,4.5,-8),"↑   仙台駅   SENDAI STA.")

func _block_sign(p: Vector3, caption: String) -> void:
	var k:= MeshKit.new()
	_block(k,p-Vector3.UP*2.25,Vector3(0.16,4.5,0.16),STEEL)
	_block(k,p,Vector3(6.8,1.25,0.18),IVORY)
	_block(k,p+Vector3.BACK*0.1,Vector3(6.65,1.1,0.07),Color("1a4e85"))
	_label(self,caption,p+Vector3.BACK*0.16,0.54)
	_mesh(self,k)

func _street() -> void:
	var k:= MeshKit.new()
	for s: float in [-1.0,1.0]:
		for z: float in [-12.0,13.0]:
			var p:= Vector3(11*s,0,z)
			_block(k,p+Vector3.UP*2.8,Vector3(0.15,5.6,0.15),STEEL)
			_block(k,p+Vector3(-1.7*s,5.5,0),Vector3(3.6,0.14,0.15),STEEL)
			_block(k,p+Vector3(-3*s,5,0),Vector3(2.26,0.87,0.43),INK)
			for i in 3:
				var c:= Color("ff6953") if i==2 else Color("17262f")
				k.cyl(MeshKit.t(p+Vector3(-3*s+0.68*(i-1),5,0.2),Vector3(PI/2,0,0)),0.285,0.285,0.12,10,c)
		for j in 2:
			var p:= Vector3(s*23,0,-12+j*26)
			k.flat(MeshKit.t(p+Vector3.UP*0.018),19,5,Color("868382"))
			k.flat(MeshKit.t(p+Vector3(0,0.028,1.55)),18.9,0.32,Color("e1b651"))
			for i in 3:
				var at:= p+Vector3(-7+i*7,0,0)
				_block(k,at+Vector3.UP*0.28,Vector3(3.5,0.56,2.5),Color("a9a59e"))
				_block(k,at+Vector3.UP*0.68,Vector3(3.33,0.32,2.36),Color("47734b"))
				for f in 6:
					_block(k,at+Vector3(-1.3+f*0.51,0.89,0.88),Vector3(0.33,0.23,0.28),Color("da6b75") if f%2 else Color("ffe3ae"))
	_mesh(self,k)

func _canopy(lite: bool) -> Mesh:
	var k:= MeshKit.new()
	var bark:= Color("594336")
	k.cyl(Transform3D(),0.34,0.18,4.5,6,bark)
	var n:= 3 if lite else 6
	for i in n:
		var a:= TAU*i/n
		var direction:= Vector3(sin(a),0,cos(a))
		var p:= Vector3.UP*(2.54+i*0.22)
		var tip:= Vector3.UP*(6.0+i%3*0.76)+direction*1.99
		var b:= Basis(Quaternion(Vector3.UP,(tip-p).normalized()))
		k.cyl(Transform3D(b,p),0.15,0.065,tip.distance_to(p),4,bark,false)
		k.sphere(MeshKit.t(tip),2.48,5 if lite else 7,3 if lite else 4,[Color("487044"),Color("759547"),Color("96b552")][i%3],Vector3(1,0.85,1))
	k.sphere(MeshKit.t(Vector3.UP*8.1),2.4,6,3,Color("80a94d"))
	return k.commit()

func _tree_rows() -> void:
	sparse = _canopy(true)
	foliage = _canopy(false)
	var points: Array[Vector3] = []
	for cx in range(-2,2):
		for j in 5:
			for z: float in [53.6,61.5,66.5,74.4]:
				points.append(Vector3(cx*64+16+8*j,0,z))
	for side: float in [-1.0,1.0]:
		for i in 3:
			for z: float in [-12,14]:
				points.append(Vector3(side*(16+7*i),0.65,z))
		for j in 4:
			points.append(Vector3(side*10.4,0,21+8*j))
	var mm:= MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = foliage
	mm.instance_count = points.size()
	var rng:= RandomNumberGenerator.new()
	rng.seed = 2278
	for i in points.size():
		var size:= rng.randf_range(0.89,1.14)
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),points[i]))
		mm.set_instance_color(i,Color(1,1,1)*rng.randf_range(0.82,1.06))
	trees = MultiMeshInstance3D.new()
	trees.multimesh = mm
	trees.material_override = mat
	add_child(trees)

func quality(q: int) -> void:
	trees.multimesh.mesh = sparse if q==0 else foliage
	trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if q>=2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func lots(key: Vector2i, buildings: Array) -> void:
	if key.y!=-1 or key.x not in [-1,0]:
		return
	buildings.clear()
	var s:= -1.0 if key.x<0 else 1.0
	for spec: Array in [[Vector3(s*20,0,-52),Vector3(40,20,20),TERRACOTTA],
			[Vector3(s*43,0,-21),Vector3(20,72 if s<0 else 36,22),GLASS]]:
		buildings.append({"xf":Transform3D(Basis.from_scale(spec[1]),spec[0]),"col":spec[2],"roofs":[],"sign":null})

func bind_slot(key: Vector2i, j: int, slot: int) -> void:
	var id:= Vector3i(key.x,key.y,j)
	if landmarks.has(id):
		slots[slot] = landmarks[id]
		if j==0:
			decks[slot] = -1 if key.x<0 else 1

func detach(slot: int) -> void:
	if slots.has(slot):
		slots[slot].visible = false
		slots.erase(slot)
		decks.erase(slot)

func place(slot: int, delta: Transform3D, falling: bool) -> void:
	if slots.has(slot):
		slots[slot].transform = delta
		slots[slot].visible = true
		if falling:
			decks.erase(slot)

func floor_at(p: Vector3) -> float:
	if absf(p.x)>40 or p.z< -42 or p.z> -20.6:
		return -1
	for s: int in decks:
		if p.x*decks[s]<0:
			continue
		if p.z<= -31:
			return DECK
		if absf(absf(p.x)-STAIR_X)<=3.0:
			return clampf((-20.6-p.z)*0.5,0,DECK)
	return -1
