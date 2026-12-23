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

# Stations are (x, height above chin, depth, half-width) in head space.
# Transport an elliptical frame along the lock so it can bend behind the
# shoulders and turn out again at the tip without flipping its highlights.
static func _tress(k: MeshKit, path: Array, tone: Color, aspect:=0.55, axis:=Vector3.RIGHT) -> void:
	const STEPS:=9
	const SIDES:=26
	var pts: Array[Vector4]=[]
	for node: Array in path:
		pts.append(Vector4(node[0],node[1],node[2],node[3]))
	var prev:=PackedVector3Array()
	var last:=Vector3.ZERO
	var count:=(pts.size()-1)*STEPS
	for j in count+1:
		var i:=mini(j/STEPS,pts.size()-2)
		var f:=(j-i*STEPS)/float(STEPS)
		var a:=pts[maxi(i-1,0)]
		var b:=pts[i]
		var c:=pts[i+1]
		var d:=pts[mini(i+2,pts.size()-1)]
		var p:=b.cubic_interpolate(c,a,d,f)
		var v:=b.cubic_interpolate(c,a,d,f+0.005)-b.cubic_interpolate(c,a,d,f-0.005)
		var tangent:=Vector3(v.x,v.y,v.z).normalized()
		axis=(axis-axis.dot(tangent)*tangent).normalized()
		var normal:=tangent.cross(axis)
		var center:=Vector3(p.x,p.y,p.z)*UNIT
		var width:=maxf(p.w,0.12)*UNIT
		var row:=PackedVector3Array()
		var t:=float(j)/count
		for l in SIDES:
			var ang:=TAU*l/SIDES
			var rad:=axis*cos(ang)+normal*sin(ang)*aspect
			row.append(center+width*rad)
		for l in SIDES:
			var next:=(l+1)%SIDES
			var ang:=TAU*(l+0.5)/SIDES
			var rim:=smoothstep(0.64,1,absf(cos(ang)))
			var col:=tone.lerp(LILAC,0.13*(1.0-t)+0.50*rim)
			if l in [4,17]:
				col=col.lightened(0.25)
			if l in [10,23]:
				col=col.lerp(LOCK,0.20)
			col.a=0.60
			if j>0:
				k._quad(prev[l],prev[next],row[next],row[l],prev[l]+prev[next]-2*last,col)
			if j==0 or j==count:
				k._tri(center,row[l],row[next],-tangent if j==0 else tangent,col)
		prev=row
		last=center

static func _hair(k: MeshKit) -> void:
	# Parted crown. The front follows the temples, the back reaches the nape.
	var last:=PackedVector3Array()
	const N:=144
	for i in 30:
		var row:=PackedVector3Array()
		var v:=i/29.0
		for j in N:
			var a:=TAU*j/N
			var front:=cos(a)
			var edge:=77+40*front+3.0*sin(5*a)-4.0*pow(absf(sin(6*a)),3)
			var phi:=lerpf(asin((edge-92)/73),PI/2,v)
			var ridge:=1.2*cos(19*a+0.8*sin(5*a)+2*v)*cos(phi)
			row.append(Vector3(sin(a)*(57+ridge)*cos(phi),92+73*sin(phi),front*(70+ridge)*cos(phi)-6)*UNIT)
		if i:
			for j in N:
				var f:=(j+1)%N
				var a:=TAU*(j+0.5)/N
				var shade:=0.20*(1-v)+0.10*(1-cos(19*a+0.8*sin(5*a)+2*v))*(1-v)
				k._quad(last[j],last[f],row[f],row[j],Vector3(sin(a),v,cos(a)),PINK.lerp(LILAC,shade))
		last=row
	# Long, overlapping S curves. The inner locks rest on the shoulder
	# blades. The outer locks fan around them, with staggered curled ends.
	var shadow:=PINK.lerp(LILAC,0.26)
	_tress(k,[[0,146,-32,19],[0,99,-57,40],[0,21,-57,49],[2,-59,-84,54],[-8,-144,-100,56],[3,-222,-106,46],[25,-286,-121,24],[9,-335,-116,0.2]],shadow,0.42)
	_tress(k,[[-10,154,-20,13],[-14,110,-68,34],[-21,45,-77,36],[-30,-39,-98,37],[-24,-123,-116,36],[3,-213,-131,32],[-13,-296,-135,19],[-49,-320,-115,5],[-58,-308,-107,0.2]],PINK,0.50)
	_tress(k,[[17,150,-27,15],[26,99,-65,32],[32,29,-72,34],[45,-58,-97,34],[40,-141,-117,37],[31,-205,-126,32],[46,-268,-119,21],[63,-299,-95,9],[60,-323,-75,0.2]],Color("ffd7ef"),0.56)
	_tress(k,[[5,145,-44,8],[7,88,-82,15],[0,9,-92,20],[16,-95,-128,19],[3,-175,-145,18],[-21,-238,-151,10],[-13,-277,-155,0.2]],Color("ffdaef"))
	for sd: float in [-1,1]:
		var drop:=16*sd
		_tress(k,[[sd*29,125,-20,14],[sd*46,74,-42,24],[sd*51,14,-54,29],[sd*64,-60,-78,33],
			[sd*80,-135,-90,30],[sd*79,-191+drop,-95,22],[sd*54,-253+drop,-98,12],[sd*65,-280+drop,-106,0.2]],shadow,0.69)
		_tress(k,[[sd*17,140,7,16],[sd*42,112,-28,19],[sd*58,53,-38,19],[sd*61,-12,-57,23],
			[sd*82,-73,-76,24],[sd*104,-130+drop,-79,21],[sd*112,-193+drop,-73,15],
			[sd*98,-228+drop,-55,7],[sd*104,-246+drop,-48,0.1]],PINK,0.68)
		# Temple locks follow the ear and leave the gold hoops visible.
		_tress(k,[[sd*25,121,30,10],[sd*44,111,22,18],[sd*54,83,5,16],[sd*58,55,-15,14],
			[sd*61,7,-33,13],[sd*81,-32,-51,10],[sd*108,-38,-58,4],[sd*117,-23,-56,0.1]],Color("ffd2ec"),0.63,Vector3.BACK)
		_tress(k,[[sd*29,117,34,6],[sd*45,103,32,9],[sd*50,85,24,6],[sd*46,66,22,0.2]],PINK,0.51,Vector3.BACK)
	# Uneven hairline and two sweeping forelocks with the same pink/lilac
	# colour break as the long curls.
	_tress(k,[[-12,124,50,5],[2,141,47,15],[28,146,29,19],[49,122,8,18],[57,94,-12,13],[62,63,-28,5],[66,40,-20,0.2]],PINK,0.60,Vector3.UP)
	_tress(k,[[-8,122,52,3],[-23,134,47,12],[-43,126,27,15],[-55,101,7,15],[-59,82,-19,10],[-66,79,-39,0.2]],Color("ffdaee"),0.54,Vector3.UP)
	_tress(k,[[3,131,48,4],[-9,121,57,7],[-17,105,54,4],[-14,95,59,0.1]],PINK,0.44)
	_tress(k,[[19,130,42,6],[31,123,49,7],[38,109,41,4],[37,99,41,0.1]],PINK,0.45)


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
	var thigh:= _shape([[-269,26,29,4,Color(SKIN,0.02)],[-250,31,34,3,Color(SKIN,0.44)],[-221,33,38,0],[-196,36.3,42,-2.6],[-177,39.5,45,-3]],88)
	_oval(thigh,Vector3(0,-257,3),Vector3(31.2,32.5,33),Color(SKIN,0.48),Vector3.ZERO,24)
	p["hip_"+side]=thigh
	var shin:= _shape([[-307,19.5,18,-4,Color(SKIN,0.05)],[-273,20,21,-9],[-242,19,21,-9],[-205,19.5,24,-12],
		[-151,27,31,-12],[-102,34,39,-12],[-67,36,41,-9],[-33,32,32,-2],[-10,30,31,0,Color(SKIN,0.42)],[8,28,30,0,Color(SKIN,0.02)]],80)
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
# Horizontal sections shared by the hips and upper legs. Each side is
# one half of the waist ring at the top and a complete leg ring below.
# Width is measured to the outside of the thigh, not from its joint.
const LOWER:=[
	[-188,97.5,45,-3],[-151,104,55,-5],[-116,110,64,-6],[-88,113,71,-8],
	[-64,115,77,-10],[-38,116,80,-10],[-14,115,79,-10],[7,112,76,-8],
	[27,106,72,-6],[46,98,68,-4],[63,88,64,-2],[80,77,59,0],[96,69,56,1]]
const SIDES:=88
const ROWS:=132
const BIND:=["hips","spine","hip_l","hip_r"]

static func _lower_point(y: float, i: int, sd: float, sec: Vector3, split: float, peak: float) -> Vector3:
	var a:=PI*i/SIDES
	var t:=sin(a) if i>0 and i<SIDES else 0.0
	var inner:=maxf(0.0,116.0-sec.x)*(1.0-smoothstep(-90,-70,y))
	var x:=sd*lerpf(sec.x*t,inner+(sec.x-inner)*t*t,split)
	var z:=sec.z+sec.y*cos(a)*lerpf(1.0,2*t,split)/peak
	var p:=Vector3(x,y,z)
	if y>52:
		var upper:=_section(RIBS,y-48)
		var top:=_surface(sd*upper.x*t,y-48,cos(a)>=0,upper,0.0)
		var blend:=smoothstep(52,96,y)
		p.x=lerpf(x,top.x,blend)
		p.z=lerpf(z,top.z,blend)
	return p*UNIT

static func _lower_body() -> ArrayMesh:
	var pts:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var weights:=PackedFloat32Array()
	var bones:=PackedInt32Array()
	var colors:=PackedColorArray()
	var indices:=PackedInt32Array()
	# Derive the weights from height and distance to the midline. Shared
	# vertices on either side of the join receive identical transforms.
	for sd: float in [1,-1]:
		for h in ROWS+1:
			var y:=lerpf(-188.0,96.0,float(h)/ROWS)
			var sec:=_section(LOWER,y)
			var split:=1.0-smoothstep(-70,26,y)
			# Normalise depth across the split so the side profile remains
			# the authored curve even while a ring separates into two.
			var b:=1.0-split
			var peak_t:=4*split/(b+sqrt(b*b+32*split*split))
			var peak:=sqrt(1.0-peak_t*peak_t)*(b+2*split*peak_t)
			for i in SIDES+1:
				var p:=_lower_point(y,i,sd,sec,split,peak)
				var q:=pts.size()
				pts.append(p)
				normals.append(Vector3.ZERO)
				colors.append(SKIN)
				var spine:=smoothstep(18,91,y)
				var leg:=1.0-smoothstep(-134,18,y)
				var fade:=lerpf(12,26,smoothstep(-180,-90,y))
				var left:=smoothstep(-fade,fade,p.x/UNIT)
				bones.append_array(PackedInt32Array([0,1,2,3]))
				weights.append_array(PackedFloat32Array([1.0-spine-leg,spine,leg*left,leg*(1-left)]))
				if h>0 and i>0:
					var a:=q-SIDES-2
					if sd>0:
						indices.append_array(PackedInt32Array([a,q,a+1,a,q-1,q]))
					else:
						indices.append_array(PackedInt32Array([a,a+1,q,a,q,q-1]))
	# Merge normals around the leg and across the centreline below.
	for j in range(0,indices.size(),3):
		var a:=indices[j]
		var b:=indices[j+1]
		var c:=indices[j+2]
		var n:=(pts[c]-pts[a]).cross(pts[b]-pts[a])
		normals[a]+=n
		normals[b]+=n
		normals[c]+=n
	var half:=(ROWS+1)*(SIDES+1)
	for h in ROWS+1:
		var row:=h*(SIDES+1)
		var leg:=pts[row].y<=-70*UNIT
		for i in 2:
			var a:=row+i*(half if leg else SIDES)
			var b:=a+(SIDES if leg else half)
			normals[a]+=normals[b]
			normals[b]=normals[a]
	for j in normals.size():
		normals[j]=normals[j].normalized()
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=pts
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_BONES]=bones
	data[Mesh.ARRAY_WEIGHTS]=weights
	data[Mesh.ARRAY_INDEX]=indices
	var out:=ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return out

static func _bind_lower(r) -> void:
	var root: Node3D=r.joints.hips
	var mesh: MeshInstance3D=root.get_child(0)
	var sk:=Skeleton3D.new()
	sk.name="LowerRig"
	root.add_child(sk)
	var skin:=Skin.new()
	for i in BIND.size():
		var rest:=Transform3D.IDENTITY
		if i>0:
			rest.origin=r.joints[BIND[i]].position
		sk.add_bone(BIND[i])
		sk.set_bone_rest(i,rest)
		sk.set_bone_pose(i,rest)
		skin.add_bind(i,rest.affine_inverse())
	mesh.skin=skin
	mesh.skeleton=NodePath("../LowerRig")
	r.extras.lower_rig=sk

static func sync_lower(r) -> void:
	var sk: Skeleton3D=r.extras.lower_rig
	for i in range(1,BIND.size()):
		sk.set_bone_pose(i,r.joints[BIND[i]].transform)


# Additional depth measured along the chest wall, from the lower fold
# through the rounded profile and back to the clavicle.
const CHEST:=[
	[114,0,0,0],[121,1.8,0,0],[129,9,0,0],[137,23,0,0],
	[146,34,0,0],[156,40,0,0],[167,42,0,0],[179,41,0,0],
	[192,36,0,0],[208,26,0,0],[224,14,0,0],[241,4,0,0],[257,0,0,0]]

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

static func _surface(x: float,y: float,front: bool,section: Vector3,depth: float) -> Vector3:
	var u:=absf(x)
	var edge:=sqrt(maxf(0,1-pow(x/section.x,2)))
	var z:=section.z+section.y*edge*(1.0 if front else -1.0)
	if front:
		var lateral:=(sqrt(x*x+64.0)-43.0)/51.0
		var lift:=depth*pow(maxf(0,1-lateral*lateral),0.78)
		var rib:=2.5*_bell((u-46)/34,(y-117)/16)
		var upper:=2.6*_bell((u-37)/40,(y-262)/7)
		var abdomen:=4.7*_bell(u/51,(y-41)/45)-2.1*_bell(u/9,(y-70)/41)
		z+=(lift+rib+upper+abdomen)*smoothstep(0,0.57,edge)
	else:
		var blade:=6.8*_bell((u-41)/29,(y-213)/53)
		var hollow:=4.6*_bell(u/12,(y-172)/105)+5.3*_bell(u/62,(y-77)/56)
		z+=(hollow-blade)*edge
	return Vector3(x,y,z)

static func _trunk() -> MeshKit:
	var rows:=RIBS
	var k:=_mesh()
	var n:=SIDES*2
	var count:=168
	var prev:=PackedVector3Array()
	var previous:=PackedColorArray()
	for h in count+1:
		var y:=lerpf(48.0,rows.back()[0],float(h)/count)
		var section:=_section(rows,y)
		var depth:=_section(CHEST,y).x
		var row:=PackedVector3Array()
		var colors:=PackedColorArray()
		for i in n:
			var a:=TAU*i/n
			var x:=section.x*sin(a)
			var p:=_surface(x,y,cos(a)>=0,section,depth)
			var pigment:=SKIN
			if cos(a)>0:
				var shadow:=0.23*_bell((absf(x)-41)/33,(y-135)/12)+0.24*_bell(absf(x)/21,(y-282)/16)
				pigment=SKIN.lerp(Color("c68579"),shadow)
			row.append(p*UNIT)
			colors.append(pigment)
		if h>0:
			for i in n:
				var j:=(i+1)%n
				var a:=TAU*(i+0.5)/n
				k._quad_c(prev[i],prev[j],row[j],row[i],Vector3(sin(a),0,cos(a)),
					previous[i],previous[j],colors[j],colors[i])
		if h==count:
			for i in n:
				k._tri(row[i],row[(i+1)%n],Vector3(0,y,section.z)*UNIT,Vector3.UP,SKIN)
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
			var p:=_surface(v.x*sd,v.y,front,_section(RIBS,v.y),_section(CHEST,v.y).x)
			line.append(Vector4(p.x,p.y,p.z+(0.52 if front else -0.52),v.z))
	_sweep(k,line,tint,8,0.50)

static func _torso() -> MeshKit:
	var k:=_trunk()
	for side: float in [-1,1]:
		_contour(k,[[4,255,0.1],[12,263,1.2],[26,267,1.05],[44,266,0.85],[66,264,0.09]],side,Color("875854",0))
		_contour(k,[[20,294,0.1],[22,285,0.83],[28,278,0.74],[39,271,0.1]],side,SKETCH)
		_contour(k,[[17,136,0.1],[29,132,0.64],[40,131,0.73],[53,132,0.47],[65,137,0.1]],side,Color("a87566",0))
		_contour(k,[[34,96,0.12],[37,72,0.78],[41,57,1.0],[42,48,0.15]],side,Color("bd8e7c",0))
		_contour(k,[[21,254,0.1],[39,239,0.74],[52,217,0.5],[51,200,0.1]],side,Color("dbafa0",0),false)
		_contour(k,[[22,106,0.08],[26,81,0.61],[36,49,0.14]],side,Color("d3a293",0),false)
	_contour(k,[[0,260,0.07],[0,215,0.55],[0,186,0.56],[0,164,0.09]],1,Color("d8ab9c",0),false)
	_contour(k,[[-1.7,65,0.1],[0,53,1.25],[0.3,51,1.07],[0,48,0.13]],1,SKETCH)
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
	p.hips=_lower_body()
	for side: String in ["l","r"]:
		_leg(p,side)
		var length:= 171 if side=="l" else 138
		var arm:= _shape([[-length-6,21,22,0],[-length+14,22.5,23,0],[-length+47,24,26,1],
			[-56,27,30,2],[-34,29,32,2,Color(SKIN,0.61)],[-11,31,34,0,Color(SKIN,0.34)],[4,30,32,0,Color(SKIN,0.24)],
			[17,25,26,-1,Color(SKIN,0.18)],[26,16,16,-1,Color(SKIN,0.12)],[31,5,5,0,Color(SKIN,0.06)]],64)
		_oval(arm,Vector3(0,-length,0),Vector3(22,23,22),SKIN,Vector3.ZERO,20)
		p["sh_"+side]=arm
		var fore:= _shape([[-165,14,13,0],[-149,15,14,0],[-130,15,15,1],[-94,18,18,0],
			[-57,23,23,0],[-37,24,24,0],[-16,23,23,0],[4,21,21,0]],64)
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
	_bind_lower(r)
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
