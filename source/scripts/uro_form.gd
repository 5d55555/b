extends RefCounted
## Uro's character mesh. The dynamic sky has its own runtime component.
## +Z is forward. Use the supplied front view's proportions in drawing units.
const UNIT:= 1.0/600.0
const SKIN:= Color("fbe4d7")
const ROSE:= Color("eab9b1")
const SKETCH:= Color("945f58",0)
const INK:= Color("241c2b",0)
const BLACK:= Color("271c27")
const NAIL:= Color("952c7f")
const GOLD:= Color("ebac24")
const PINK:= Color("ffcfeb")
const LILAC:= Color("b271c4")
const LOCK:= Color("633764",0)

static func _mesh() -> MeshKit:
	var k:= MeshKit.new()
	k.smooth_angle=68.0
	return k

# Parallel-transport the cross section along the bend, including tight
# curls at the tips of locks. Each control point carries its own radius.
static func _sweep(k: MeshKit, line: Array, col: Color, steps:=8, depth:=1.0) -> void:
	var prev: Array[Vector3]=[]
	var side:= Vector3.ZERO
	var last:= Vector3.ZERO
	for i in line.size():
		var p: Vector4=line[i]
		var a: Vector4=line[maxi(0,i-1)]
		var b: Vector4=line[mini(line.size()-1,i+1)]
		var axis:= Vector3(b.x-a.x,b.y-a.y,b.z-a.z).normalized()
		if side.is_zero_approx():
			side=axis.cross(Vector3.BACK if absf(axis.z)<0.95 else Vector3.UP)
		side=(side-axis*axis.dot(side)).normalized()
		var normal:= side.cross(axis)
		var center:= Vector3(p.x,p.y,p.z)*UNIT
		var ring: Array[Vector3]=[]
		for j in steps:
			var ang:= TAU*j/steps
			ring.append(center+(side*cos(ang)+normal*depth*sin(ang))*maxf(p.w,0.04)*UNIT)
		for j in steps:
			var f:= (j+1)%steps
			if i:
				k._quad(prev[j],ring[j],ring[f],prev[f],prev[j]+prev[f]-2*last,col)
			else:
				k._tri(center,ring[j],ring[f],-axis,col)
			if i==line.size()-1:
				k._tri(center,ring[j],ring[f],axis,col)
		last=center
		prev=ring

static func _oval(k: MeshKit, pos: Vector3, extent: Vector3, color: Color, rot:=Vector3.ZERO, n:=16) -> void:
	k.sphere(MeshKit.t(pos*UNIT,rot),UNIT,n,maxi(6,n/2),color,extent)

static func _shape(rows: Array, seg:=32) -> MeshKit:
	var k:= _mesh()
	var p:= []
	for r: Array in rows:
		p.append([r[0]*UNIT,r[1]*UNIT,r[2]*UNIT,r[3]*UNIT,r[4] if r.size()>4 else SKIN])
	k.loft(Transform3D(),MeshKit._profile(MeshKit._profile(p)),seg)
	return k

# Face rings (height in the reference, width, center, depth). Project each
# eyebrow, eyelash and lip onto the cheek curvature even at oblique angles.
const FACE:=[
	[493,1.4,39,2],[491,6.3,40,7],[485,13.2,39,13],[476,23.4,34,20],
	[466,32.7,24,31],[452,41,9,45.5],[437,47,2,53],[426,48.5,0,55],
	[414,49.5,-1,56],[398,49,-1,58],[379,45.6,-1,53],[365,38,-1,42],
	[354,24,-2,29],[350,6,-2,9]]
static func _depth(x: float,y: float) -> float:
	for j in range(1,FACE.size()):
		var r: Array=FACE[j]
		var a: Array=FACE[j-1]
		if y>=r[0]:
			var t:=clampf(inverse_lerp(a[0],r[0],y),0,1)
			var w:=lerpf(a[1],r[1],t)
			return lerpf(a[2],r[2],t)+lerpf(a[3],r[3],t)*pow(maxf(0,1-pow(absf(x/w),2.36)),0.43)
	return 0

static func _ink(k: MeshKit, coords: Array, sd: float, tone: Color, lift:=1.1) -> void:
	var line:=[]
	for r: Array in coords:
		var x: float=r[0]*sd
		line.append(Vector4(x,493-r[1],_depth(x,r[1])+lift,r[2]))
	_sweep(k,line,tone,8,0.52)

static func _face(k: MeshKit) -> void:
	var prev:=[]
	var profile: Array = []
	for i in FACE.size():
		profile.append(FACE[i])
		if i+1<FACE.size():
			var mid: Array = []
			for l in 4:
				mid.append(lerpf(FACE[i][l],FACE[i+1][l],0.5))
			profile.append(mid)
	for r: Array in profile:
		var row:=[]
		for j in 88:
			var a:=TAU*j/88
			var x: float=r[1]*sin(a)
			var z: float=_depth(x,r[0]) if cos(a)>=0 else r[2]+r[3]*cos(a)
			row.append(Vector3(x,493-r[0],z)*UNIT)
		if prev.size():
			for j in 88:
				var f:=(j+1)%88
				var a:=TAU*(j+0.5)/88
				k._quad(prev[j],prev[f],row[f],row[j],Vector3(sin(a),0,cos(a)),SKIN)
		prev=row
	for sd: float in [-1,1]:
		_oval(k,Vector3(sd*48,63,0),Vector3(8.5,14,7),SKIN,Vector3(0,0,-sd*0.2))
		_sweep(k,[Vector4(sd*47,56,6,0.2),Vector4(sd*52,64,6.3,1.4),Vector4(sd*52,70,5,1.1),Vector4(sd*47,67,6,0.2)],SKETCH)
		_sweep(k,[Vector4(sd*51,63,6.6,0.1),Vector4(sd*47,65,7.5,1.04),Vector4(sd*48,60,7.7,1.4),Vector4(sd*50,57,6,0.1)],Color("cd9485",0))
		# Tapered sclera and ringed iris.
		var last:=[]
		for j in 25:
			var t:=j/24.0
			var x:=(11+29*t)*sd
			var top:=431.3-18.8*t-8.2*sin(PI*t)-1.4*sin(PI*t*2.0)
			var bottom:=432-18.5*pow(t,4.7)+2*sin(PI*t)
			var row:=[]
			for l in 5:
				var y:=lerpf(top,bottom,l/4.0)
				row.append(Vector3(x,493-y,_depth(x,y)+1.6+1.7*sin(PI*t)*sin(PI*l/4.0))*UNIT)
			if j:
				for l in 4:
					k._quad(last[l],last[l+1],row[l+1],row[l],Vector3.BACK,INK)
			last=row
		var iris:=Vector3(sd*24.2,68.5,_depth(24.2,424.8)+3.5)
		var tilt:=Vector3(0,sd*0.31,0)
		_oval(k,iris,Vector3(4.05,4.64,0.94),Color("8476a9",0),tilt,20)
		_oval(k,iris+Vector3(0,0,0.88),Vector3(2.79,3.08,0.8),Color("eddff5",0),tilt)
		_oval(k,iris+Vector3(0,0,1.68),Vector3(1.52,1.93,0.44),INK,tilt)
		_oval(k,iris+Vector3(-1.35,1.7,2.16),Vector3(1.09,1.14,0.5),Color(1,1,1,0))
		_oval(k,iris+Vector3(1.37,-1.48,2.2),Vector3(0.57,0.62,0.42),Color("e2eeff",0))
		_ink(k,[[10.9,432,0.08],[15,433.35,0.48],[24,433.7,0.64],[32,431.2,0.54],[36,426,0.1]],sd,Color("5b3951",0),2.1)
		_ink(k,[[14,419.5,0.1],[21,414,0.65],[29,412,0.1]],sd,Color("a57a7c",0),2.0)
		_ink(k,[[10,431,0.1],[15,424,1.9],[23,418,2.6],[32,415,2.3],[42,410,0.1]],sd,INK,2.6)
		for j in 5:
			var x:=22+j*3.8
			var y:=417.4-0.96*j
			_ink(k,[[x,y+1,1.48],[x+1.5,y-2,1.1],[x+1+j*1.28,y-7.6+j*0.22,0.1]],sd,INK,2.7)
		_ink(k,[[5,414,0.15],[10,410,2.24],[15,408,2.45],[22,405.2,1.86],[30,402.4,1.33],[39,398,0.1]],sd,INK)
		_ink(k,[[8,421,0.1],[12,416,0.8],[20,413,0.2]],sd,SKETCH)
		_ink(k,[[0.3,451,0.1],[2.2,449,0.88],[4.5,447,0.08]],sd,SKETCH)
		_oval(k,Vector3(sd*47,50,4),Vector3(4,4,4),GOLD)
		var rim:=[]
		for j in 49:
			var a:=TAU*j/48
			rim.append(Vector4(sd*(49+4.85*sin(a)+0.9*cos(a)),36+10.8*cos(a),6+10*sin(a),4.75-0.72*cos(a)))
		_sweep(k,rim,GOLD,18)
		_oval(k,Vector3(sd*47.5,49.5,7),Vector3(3.3,3.6,2.3),Color("ffe696",0))
		_sweep(k,[Vector4(sd*51.4,24.2,12,0.2),Vector4(sd*54.7,29,17,1.22),Vector4(sd*55,34,19.9,0.1)],Color("be6817",0))
		_sweep(k,[Vector4(sd*52,27,13,0.2),Vector4(sd*53,36,21,1.95),Vector4(sd*53,43,18,0.4)],Color("fff6a6",0))
	_ink(k,[[1.7,430,0.12],[3.6,438,0.72],[3,442,0.1]],1,Color("d4a093",0),3.8)
	_oval(k,Vector3(0,49,54),Vector3(3.6,7.2,4.7),Color(SKIN,0),Vector3(-0.1,0,0))
	_ink(k,[[-18,464,0.1],[-9,468,1.65],[0,469.2,1.8],[9,467.5,1.5],[19,462,0.05]],1,Color("b64962",0),2.0)
	_ink(k,[[-19,464,0.1],[-13,465.2,1.2],[-6,466.1,1.8],[0,466.2,1.92],[7,465.8,1.82],[13,464.5,1.2],[20,461.8,0.15]],1,INK,2.2)
	_ink(k,[[-5,472,0.1],[-1,471.6,0.66],[4,472,0.05]],1,Color("fff4e8",0),2.8)

# Each station holds x, y, half-width, depth. Flattened elliptical locks
# turn around their curved centerlines. Ink follows the face of each lock.
static func _lock(k: MeshKit, path: Array, tone: Color, grooves: Array, thick:=0.6) -> void:
	var prev:=[]
	var strokes:=[]
	var points: Array[Vector4]=[]
	for node: Array in path:
		points.append(Vector4(node[0],node[1],node[2],node[3]))
	for g in grooves:
		strokes.append([])
	const SEGMENTS:= 9
	const SIDES:= 28
	var steps:=(path.size()-1)*SEGMENTS
	for j in steps+1:
		var i:=mini(j/SEGMENTS,path.size()-2)
		var f:=(j-i*SEGMENTS)/float(SEGMENTS)
		var a:=points[maxi(0,i-1)]
		var b:=points[i]
		var c:=points[i+1]
		var d:=points[mini(i+2,path.size()-1)]
		var p:=b.cubic_interpolate(c,a,d,f)
		var v:=b.cubic_interpolate(c,a,d,f+0.004)-b.cubic_interpolate(c,a,d,f-0.004)
		var side:=Vector3(-v.y,-v.x,0).normalized()
		var t:=float(j)/steps
		var center:=Vector3(p.x-390,493-p.y,p.w)*UNIT
		var width:=maxf(0.18,p.z)*UNIT
		var row:=[]
		for l in SIDES:
			var ang:=TAU*l/SIDES
			var rad:=side*cos(ang)+Vector3.BACK*sin(ang)*thick
			var col:=tone.lerp(LILAC,0.15*(1-t)+0.74*smoothstep(0.61,1,absf(cos(ang))))
			if l in [8,20]:
				col=col.lightened(0.13)
			col.a=0.65
			row.append(center+rad*width)
			if j>0 and l>0:
				k._quad(prev[l-1],prev[l],row[l],row[l-1],rad,col)
		if j>0:
			k._quad(prev[SIDES-1],prev[0],row[0],row[SIDES-1],side,Color(LILAC,0.6))
		for h in grooves.size():
			var offset: float=grooves[h]+0.08*sin(5*t+h)
			var depth:=thick*sqrt(maxf(0,1-offset*offset))
			var q:=(center+width*(side*offset+Vector3.BACK*depth))/UNIT
			strokes[h].append(Vector4(q.x,q.y,q.z+0.4,0.68*pow(maxf(0,sin(PI*t)),0.6)))
		prev=row
	for pts in strokes:
		_sweep(k,pts,LOCK,5)

static func _hair(k: MeshKit) -> void:
	var last:=[]
	for i in 15:
		var row:=[]
		var v:=i/14.0
		for j in 144:
			var a:=TAU*j/144
			var z:=cos(a)
			var x:=sin(a)
			var base:=377+49*pow(absf(x),5.0)+65*maxf(0,-z)-5*absf(sin(6*a))+1.9*sin(24*a)
			var y:=lerpf(base,303,v)
			# Sculpt the roots into the scalp. Vary the ridge width as the locks fan out.
			var phase:= a*24+sin(a*4+v)*1.28+v*0.44
			var ridge:= (1.1+1.0*cos(phase))*sin(v*PI)
			row.append(Vector3(x*(lerpf(53.6,73,v)+ridge),493-y,z*(lerpf(61,53,v)+ridge)-3-23*v)*UNIT)
		if i:
			for j in 144:
				var f:=(j+1)%144
				var a:=TAU*(j+0.5)/144.0
				var root:=pow(0.5-0.5*cos(a*24+sin(a*4+v)*1.28+v*0.44),2)
				var shade:=0.17*(1-v)+0.29*root*sin(v*PI)
				k._quad(last[j],last[f],row[f],row[j],Vector3(sin(a),0,cos(a)),PINK.lerp(LILAC,shade))
		last=row
	# Overlapping fans extend to different bends on the back of the head.
	_lock(k,[[360,413,10,-34],[356,368,25,-50],[332,278,36,-59],[331,215,26,-52],[354,148,12,-35],[348,113,0.2,2]],PINK.lerp(LILAC,0.16),[],0.96)
	_lock(k,[[394,426,20,-39],[414,360,42,-44],[423,279,42,-53],[433,205,31,-52],[480,119,19,-35],[520,78,0.1,6]],PINK.lerp(LILAC,0.17),[],0.89)
	_lock(k,[[385,438,10,-38],[384,361,32,-64],[364,274,34,-71],[387,196,23,-73],[426,137,13,-41],[439,102,0.1,36]],PINK.lerp(LILAC,0.14),[],0.85)
	_lock(k,[[407,415,8,-42],[392,320,13,-84],[407,253,18,-80],[434,190,10,-71],[477,125,0.1,-31]],PINK.lerp(LILAC,0.12),[],0.7)
	_lock(k,[[364,397,14,-18],[315,355,24,-19],[240,331,16,-24],[226,278,4,-33],[243,236,5,-39],[260,227,3,-40],[260,240,0.2,-39]],PINK,[-0.4])
	_lock(k,[[421,397,14,-21],[460,345,16,-25],[523,286,6,-35],[575,238,13,-48],[570,185,7,-56],[553,191,3,-55],[544,211,0.2,-51]],PINK,[-0.36])
	_lock(k,[[366,393,20,-9],[333,337,44,2],[313,255,38,6],[336,180,28,11],[351,149,17,9],[346,99,11,6],[319,96,5,5],[303,121,0.1,0]],PINK,[-0.44,0.2],0.82)
	_lock(k,[[381,377,18,14],[364,315,38,21],[370,228,33,27],[404,162,22,34],[440,110,11,36],[433,79,10,36],[416,70,8,35],[407,100,5,35],[416,119,5,35],[422,105,0.2,35]],Color("ffd3ed"),[-0.34])
	_lock(k,[[408,390,23,-9],[410,316,49,6],[429,226,46,12],[464,137,33,15],[509,79,20,14],[546,58,8,9],[583,66,11,5],[564,91,7,6],[549,87,0.1,8]],PINK,[-0.32,0.28],0.94)
	_lock(k,[[400,373,15,37],[403,300,28,41],[421,219,22,44],[457,143,15,40],[500,96,8,35],[553,58,0.2,14]],Color("ffd8ef"),[0.21])
	_lock(k,[[353,387,8,29],[330,344,20,35],[313,264,16,39],[326,209,9,38],[350,162,0.2,24]],Color("ffd6ec"),[-0.23])


static func _hand(right: bool) -> MeshKit:
	# Local -Y runs from the elbow to the fingertips. Each long finger bends
	# at both knuckles, tapering to a separate polished nail.
	var k:= _mesh()
	var tips:= [
		[[5,25,1],[12,48,2],[18,75,2],[13,94,1]],
		[[5,56,0],[0,84,2],[-10,115,0],[-24,136,-4]],
		[[-4,63,2],[-19,91,5],[-39,105,5],[-56,116,0]],
		[[-16,60,2],[-37,78,4],[-55,84,2],[-74,92,0]],
		[[-27,50,0],[-38,62,-4],[-51,65,-7],[-65,76,-10]]
	] if right else [
		[[-3,13,-4],[-22,41,-8],[-25,60,-8],[-30,78,-3]],
		[[-6,46,2],[-6,68,3],[-13,83,3],[-26,95,0]],
		[[3,55,4],[1,85,7],[-6,107,8],[-17,118,3]],
		[[11,52,1],[13,80,2],[11,105,5],[5,120,5]],
		[[20,42,-2],[22,66,-1],[26,93,1],[29,103,1]]
	]
	var center:= func(a: Array, w: float): return Vector4(a[0],-155-a[1],a[2],w)
	_sweep(k,[Vector4(0,-147,0,14),Vector4(0,-161,0,15),Vector4(-4 if right else 0,-179,0,20),
		Vector4(-10 if right else 3,-195,0,23.4),Vector4(-13 if right else 5,-208,0,21.7),Vector4(-13 if right else 4,-216,0,12)],SKIN,24,0.59)
	for i in 5:
		var finger: Array=tips[i]
		var w:= 7.8 if i==0 else (4.35 if i==4 else 5.6)
		var tip: Vector4=center.call(finger[3],1)
		var curl: Vector4=center.call(finger[2],w*0.8)
		var point:= tip.lerp(curl,0.2)
		point.w=w*0.52
		var root: Vector4 = center.call(finger[0],w*1.09)
		var middle: Vector4 = center.call(finger[1],w)
		var knuckle:= middle.lerp(curl,0.15)
		knuckle.w=w*0.925
		_sweep(k,[root,root.lerp(middle,0.78),middle,knuckle,curl,point,tip],SKIN,16,0.91)
		var fold:= middle.lerp(curl,0.08)
		_sweep(k,[Vector4(fold.x-w*0.53,fold.y+0.6,fold.z+w*0.72,0.04),Vector4(fold.x,fold.y,fold.z+w*0.91,0.48),Vector4(fold.x+w*0.49,fold.y,fold.z+w*0.74,0.05)],Color("c48f87",0),6)
		var nail_base:= tip.lerp(curl,0.45)
		nail_base.w=w*0.39
		nail_base.z+=w*0.78
		var nail_mid:=point
		nail_mid.w=w*0.59
		nail_mid.z+=w*0.58
		tip.z+=1.3
		_sweep(k,[nail_base,nail_mid,tip],NAIL,14,0.4)
		var shine:= nail_base.lerp(nail_mid,0.86)
		_oval(k,Vector3(shine.x,shine.y,shine.z+w*0.23),Vector3(0.74,1.2,0.47),Color("ffc7e1",0),Vector3.ZERO,10)
	if right:
		for i in 3:
			var x: float=-i*6.5-3
			_sweep(k,[Vector4(x+3,-185,13,0.1),Vector4(x,-194,14,0.9),Vector4(x-3,-201,14,0.12)],SKETCH,6)
	return k

static func _leg(p: Dictionary, side: String) -> void:
	var sd:= 1.0 if side=="l" else -1.0
	var thigh:= _shape([[-269,26,29,4,Color(SKIN,0.02)],[-250,31,34,3,Color(SKIN,0.44)],[-221,33,38,0],[-184,38,44,-3],
		[-130,48.5,56,-4],[-88,54.5,64,-2],[-53,57,70,-3],[-22,57.8,72,-5],[7,55.7,68,-6],[34,47,50,-4],[49,23,26,-4]],62)
	_oval(thigh,Vector3(0,-257,3),Vector3(31.2,32.5,33),Color(SKIN,0.48),Vector3.ZERO,24)
	p["hip_"+side]=thigh
	var shin:= _shape([[-307,19.5,18,-4,Color(SKIN,0.05)],[-273,20,21,-9],[-242,19,21,-9],[-205,19.5,24,-12],
		[-151,27,31,-12],[-102,34,39,-12],[-67,36,41,-9],[-33,32,32,-2],[-10,30,31,0,Color(SKIN,0.42)],[8,28,30,0,Color(SKIN,0.02)]],56)
	_sweep(shin,[Vector4(sd*17,4,29,0.15),Vector4(sd*18,-12,27,1.2),Vector4(sd*21,-26,23,0.2)],Color("b58b7b",0))
	_sweep(shin,[Vector4(-sd*9,-5,31,0.2),Vector4(-sd*5,-19,31,2.1),Vector4(sd*4,-32,30,0.1)],Color("d5ad9c",0))
	_oval(shin,Vector3(sd*16.1,-269,-8),Vector3(6,12,9.5),Color(SKIN,0.26),Vector3.ZERO,18)
	_sweep(shin,[Vector4(sd*14,-261,7,0.1),Vector4(sd*16,-268,4,0.79),Vector4(sd*14,-275,6,0.18)],Color("d1a193",0))
	# Turn the planted foot out while retaining the shared knee pivot.
	var foot:= Transform3D(Basis.IDENTITY,Vector3(0,-274,0)*UNIT)
	var k:= _mesh()
	k.loft(Transform3D(),[[-73*UNIT,24*UNIT,49*UNIT,23*UNIT,ROSE],[-70*UNIT,31*UNIT,57*UNIT,23*UNIT,SKIN],
		[-60*UNIT,34*UNIT,59*UNIT,24*UNIT,SKIN],[-48*UNIT,30*UNIT,54*UNIT,20*UNIT,SKIN],
		[-33*UNIT,24*UNIT,41*UNIT,7*UNIT,SKIN],[-17*UNIT,21*UNIT,30*UNIT,-2*UNIT,SKIN],
		[0.0,20*UNIT,21*UNIT,-8*UNIT,SKIN]],42)
	for i in 3:
		var ridge:= (i*11.0-9)*sd
		_sweep(k,[Vector4(ridge*0.4,-28,38,0.08),Vector4(ridge*0.75,-42,62,0.68),Vector4(ridge,-53,75,0.1)],Color("d5a899",0))
	for j in 5:
		var x:= (j*13-21)*sd
		var w:= 9.3-j*0.98
		var z:= 82.0-j*j*1.08
		_oval(k,Vector3(x,-61+j*0.5,z),Vector3(w,10.0-j*0.68,20.0-j*1.6),SKIN)
		_oval(k,Vector3(x,-54+j*0.25,z+11-j*1.25),Vector3(w*0.57,1.6,5.8-j*0.65),NAIL,Vector3(0.37,0,0),12)
	foot.basis=Basis(Vector3.FORWARD,0.24 if side=="l" else 0.046)*Basis(Vector3.UP,0.05 if side=="l" else -0.58)
	for j in k.v.size():
		shin.v.append(foot*k.v[j])
		shin.n.append(foot.basis*k.n[j])
		shin.c.append(k.c[j])
	p["kn_"+side]=shin

# The profiles use drawing units. Shape the front, back and sides independently
# around a common ring so the three-quarter silhouette has no overlapping shells.
const RIBS:=[
	[-58,83,61,-1],[-29,85,64,-1],[8,80,61,0],[35,72,57,1],[59,67,55,2],
	[75,66,55,2],[96,69,58,3],[121,78,63,4],[138,83,66,5],[158,86,68,5],
	[178,88,69,5],[198,89,68,4],[216,90,66,3],[235,91,61,1],[248,99,54,0],
	[256,102,48,0],[265,92,43,-1],[272,71,39,-2],[278,51,35,-1],[286,33,30,0],
	[296,26,25,-1],[314,25,24,-1],[331,24,23,-1],[358,23,21,0]]
const PELVIS:=[
	[-53,37,41,0],[-47,60,54,-3],[-39,86,65,-6],[-25,102,74,-7],
	[-4,110,80,-8],[16,109,79,-7],[37,102,73,-5],[57,92,68,-3],
	[75,81,62,0],[89,71,55,1]]

# Hermite interpolation using the physical spacing of the sections.
static func _section(rows: Array, y: float) -> Vector3:
	for i in rows.size()-1:
		var b: Array=rows[i]
		var c: Array=rows[i+1]
		if y>c[0]:
			continue
		var a: Array=rows[maxi(0,i-1)]
		var d: Array=rows[mini(rows.size()-1,i+2)]
		var h: float=c[0]-b[0]
		var t:=clampf((y-b[0])/h,0,1)
		var result:=Vector3.ZERO
		for j in 3:
			var l:= j+1
			var u: float=(c[l]-a[l])*h/(c[0]-a[0])
			var v: float=(d[l]-b[l])*h/(d[0]-b[0])
			result[j]=lerpf(b[l],c[l],t*t*(3-2*t))+t*(1-t)*((1-t)*u-t*v)
		return result
	var last: Array=rows.back()
	return Vector3(last[1],last[2],last[3])

static func _bell(x: float,y: float) -> float:
	return exp(-x*x-y*y)

static func _surface(x: float,y: float,front: bool,hip: bool,section: Vector3) -> Vector3:
	var u:=absf(x)
	var edge:=sqrt(maxf(0,1-pow(x/section.x,2)))
	var z:=section.z+section.y*edge*(1.0 if front else -1.0)
	if hip:
		if front:
			z+=3.2*_bell(u/51,(y-26)/31)*edge
		else:
			z-=8.8*_bell((u-46)/43,(y+4)/41)*edge
	elif front:
		# Continuous transition from the shoulder girdle to the rib cage.
		var v:=(y-174)/(72.0 if y>174 else 45.0)
		v*=0.78+0.27*absf(v)
		var lung:=_bell((u-43)/46,v)+_bell((u+43)/46,v)
		var lift:=51.0*lung-16.0*_bell(u/17,(y-177)/45)
		var rib:=2.5*_bell((u-46)/34,(y-117)/16)
		var upper:=2.6*_bell((u-37)/40,(y-262)/7)
		var abdomen:=4.7*_bell(u/51,(y-41)/45)-2.1*_bell(u/9,(y-70)/41)
		z+=(lift+rib+upper+abdomen)*smoothstep(0,0.57,edge)
	else:
		var blade:=6.8*_bell((u-41)/29,(y-213)/53)
		var hollow:=4.6*_bell(u/12,(y-172)/105)+5.3*_bell(u/62,(y-77)/56)
		z+=(hollow-blade)*edge
	return Vector3(x,y,z)

static func _trunk(hip: bool) -> MeshKit:
	var rows:=PELVIS if hip else RIBS
	var k:=_mesh()
	var n:=96 if hip else 128
	var count:=52 if hip else 140
	var prev:=PackedVector3Array()
	var previous:=PackedColorArray()
	for h in count+1:
		var y:=lerpf(rows[0][0],rows.back()[0],float(h)/count)
		var section:=_section(rows,y)
		var row:=PackedVector3Array()
		var colors:=PackedColorArray()
		for i in n:
			var a:=TAU*i/n
			var x:=section.x*sin(a)
			var p:=_surface(x,y,cos(a)>=0,hip,section)
			var pigment:=SKIN
			if not hip and cos(a)>0:
				var shadow:=0.34*_bell((absf(x)-41)/31,(y-133)/10)+0.24*_bell(absf(x)/21,(y-282)/16)
				pigment=SKIN.lerp(Color("c68579"),shadow)
			row.append(p*UNIT)
			colors.append(pigment)
		if h>0:
			for i in n:
				var j:=(i+1)%n
				var a:=TAU*(i+0.5)/n
				k._quad_c(prev[i],prev[j],row[j],row[i],Vector3(sin(a),0,cos(a)),
					previous[i],previous[j],colors[j],colors[i])
		if h==0 or h==count:
			for i in n:
				k._tri(row[i],row[(i+1)%n],Vector3(0,y,section.z)*UNIT,Vector3.DOWN if h==0 else Vector3.UP,SKIN)
		prev=row
		previous=colors
	return k

# Project a tapered ink stroke onto the actual curved surface.
static func _contour(k: MeshKit,points: Array,sd: float,tint: Color,front:=true) -> void:
	var line:=[]
	for i in points.size()-1:
		var b:=Vector3(points[i][0],points[i][1],points[i][2])
		var c:=Vector3(points[i+1][0],points[i+1][1],points[i+1][2])
		for j in (7 if i==points.size()-2 else 6):
			var v:=b.lerp(c,j/6.0)
			var p:=_surface(v.x*sd,v.y,front,false,_section(RIBS,v.y))
			line.append(Vector4(p.x,p.y,p.z+(0.52 if front else -0.52),v.z))
	_sweep(k,line,tint,8,0.50)

static func _torso() -> MeshKit:
	var k:=_trunk(false)
	for side: float in [-1,1]:
		_contour(k,[[4,255,0.1],[12,263,1.2],[26,267,1.05],[44,266,0.85],[66,264,0.09]],side,Color("875854",0))
		_contour(k,[[20,294,0.1],[22,285,0.83],[28,278,0.74],[39,271,0.1]],side,SKETCH)
		_contour(k,[[15,139,0.1],[27,134,1.04],[40,132,1.08],[53,133,0.77],[65,138,0.1]],side,Color("a87566",0))
		_contour(k,[[34,96,0.12],[37,72,0.78],[41,53,1.0],[42,38,0.15]],side,Color("bd8e7c",0))
		_contour(k,[[21,254,0.1],[39,239,0.74],[52,217,0.5],[51,200,0.1]],side,Color("dbafa0",0),false)
		_contour(k,[[22,106,0.08],[26,81,0.61],[36,49,0.14]],side,Color("d3a293",0),false)
	_contour(k,[[0,260,0.07],[0,215,0.55],[0,186,0.56],[0,164,0.09]],1,Color("d8ab9c",0),false)
	_contour(k,[[-1.7,65,0.1],[0,53,1.25],[0.3,47,1.07],[0,39,0.13]],1,SKETCH)
	_sweep(k,[Vector4(0,297,-1,27),Vector4(0,299,-1,28),Vector4(0,310,-1,28),Vector4(0,312,-1,26)],BLACK,44)
	_sweep(k,[Vector4(-20,307,19,0.1),Vector4(-12,307,25,0.64),Vector4(1,307,27.2,0.68),Vector4(12,307,25,0.14)],Color("584050",0))
	return k

static func sculpt(p: Dictionary) -> void:
	var h:= _mesh()
	_face(h)
	var hair:=_mesh()
	_hair(hair)
	for i in hair.v.size():
		hair.v[i].y-=0.18
	p.hair=hair
	p.head=h
	p.lid=_mesh()
	_oval(p.lid,Vector3.ZERO,Vector3(17,11.6,4),SKIN)
	p.mouth=_mesh()
	_oval(p.mouth,Vector3.ZERO,Vector3(14,7,2.5),Color("622d40",0))
	p.spine=_torso()
	p.hips=_trunk(true)
	for side: String in ["l","r"]:
		_leg(p,side)
		var length:= 171 if side=="l" else 138
		var arm:= _shape([[-length-6,21,22,0],[-length+14,22.5,23,0],[-length+47,24,26,1],
			[-56,27,30,2],[-34,29,32,2],[-11,31,34,0],[4,30,32,0],[17,25,26,-1],[26,16,16,-1],[31,5,5,0]],48)
		_oval(arm,Vector3(0,-length,0),Vector3(22,23,22),SKIN,Vector3.ZERO,20)
		p["sh_"+side]=arm
		var fore:= _shape([[-165,14,13,0],[-149,15,14,0],[-130,15,15,1],[-94,18,18,0],
			[-57,23,23,0],[-37,24,24,0],[-16,23,23,0],[4,21,21,0]],44)
		_sweep(fore,[Vector4(0,-158,0,18),Vector4(0,-156,0,21),Vector4(0,-146,0,21),Vector4(0,-144,0,18)],BLACK,28)
		p["el_"+side]=fore
		p["hand_"+side+"_open"]=_hand(side=="r")

static func arrange(r) -> void:
	var j: Dictionary = r.joints
	j.hips.position.y=621*UNIT
	j.spine.position.y=48*UNIT
	j.head.position=Vector3(1,316,3)*UNIT
	j.sh_l.position=Vector3(96,241,0)*UNIT
	j.sh_r.position=Vector3(-96,241,0)*UNIT
	j.el_l.position.y=-171*UNIT
	j.el_r.position.y=-138*UNIT
	for side in ["r","l"]:
		j["hip_"+side].position=Vector3(58 if side=="l" else -58,-11,0)*UNIT
		j["kn_"+side].position.y=-257*UNIT
	for i in r.lids.size():
		var sd:= 1 if i else -1
		r.lids[i].rotation=Vector3(0,0.39*sd,sd*0.29)
		r.lids[i].set_meta("base",Vector3(sd*25,69,55)*UNIT)
	r.mouth_node.position=Vector3(0,25,56)*UNIT
	r._pose_cache.relaxed={
		"hips":Vector3(0,-0.072,0.051),"spine":Vector3(0,0.072,-0.106),"head":Vector3(-0.012,0,0.052),
		"sh_r":Vector3(-0.36,0,-0.939),"el_r":Vector3(0.125,0.465,-2.024),
		"sh_l":Vector3(0.038,0,0.30),"el_l":Vector3(-0.12,0,-0.053),
		"hip_r":Vector3(-0.12,-0.095,0.056),"kn_r":Vector3(0.18,0,-0.052),
		"hip_l":Vector3(-0.032,0.15,0.132),"kn_l":Vector3(0.113,0,0.091)}
	r.set_base("relaxed")
	r.pose("relaxed")
	r.snap()


# A two-tone portrait pass preserves the drawn eyes in bright arenas.
# Alpha in the vertex stream controls ink weight, never skin opacity.
const BODY_SHADER:="""
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec3 flash : source_color = vec3(0.0);
varying vec4 pigment;
void vertex(){
	pigment = COLOR;
}
void fragment(){
	vec3 n = normalize(NORMAL);
	vec3 c = pigment.rgb;
	float key = dot(n,vec3(-0.42,0.43,0.795));
	float ink = smoothstep(0.04,0.34,pigment.a);
	float shade = (1.0-smoothstep(-0.065,0.04,key))*ink;
	float rim = 1.0-clamp(dot(n,VIEW),0.0,1.0);
	vec3 base = c*mix(vec3(1.0),vec3(0.782,0.716,0.737),shade);
	base *= mix(1.0,0.916+0.084*smoothstep(-0.1,0.88,key),ink);
	base += vec3(0.045,0.043,0.048)*rim*rim*ink;
	ALBEDO = base+flash;
}
"""
static var _toon: Shader
static func material() -> ShaderMaterial:
	if _toon==null:
		_toon=Shader.new()
		_toon.code=BODY_SHADER
	var m:=ShaderMaterial.new()
	m.shader=_toon
	return m
