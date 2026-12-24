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


# Indexed grids preserve the small curves of fingertips and toenails. Build
# normals from neighbouring samples, including across the wrap of each ring.
class Detail:
	var pos:=PackedVector3Array()
	var norm:=PackedVector3Array()
	var tint:=PackedColorArray()
	var ids:=PackedInt32Array()

	func put(p: Vector3,c: Color) -> void:
		pos.append(p*UNIT)
		tint.append(c)

	func grid(base: int, cols: int, wrap:=true, close_ends:=false) -> void:
		var rows: int=(pos.size()-base)/cols
		var width:=cols if wrap else cols-1
		norm.resize(pos.size())
		for i in rows:
			var offset:=base+i*cols
			for j in cols:
				var q:=offset+j
				var next:=offset+((j+1)%cols if wrap else mini(j+1,cols-1))
				var prev:=offset+((j+cols-1)%cols if wrap else maxi(j-1,0))
				var u:=pos[next]-pos[prev]
				var v:=pos[q+cols if i<rows-1 else q]-pos[q-cols if i>0 else q]
				norm[q]=u.cross(v).normalized()
				if i>0 and j<width:
					ids.append_array(PackedInt32Array([q-cols,q,next-cols,next-cols,q,next]))
		if close_ends:
			for end in [0,rows-1]:
				var first: int=base+end*cols
				var middle:=Vector3.ZERO
				for j in cols:
					middle+=pos[first+j]
				var center:=pos.size()
				pos.append(middle/cols)
				tint.append(tint[first])
				norm.append((pos[first]-pos[first+(cols if end==0 else -cols)]).normalized())
				for j in cols:
					var a:=first+j
					var b:=first+(j+1)%cols
					ids.append_array(PackedInt32Array([center,a,b] if end==0 else [center,b,a]))

	func finish(extra: ArrayMesh=null) -> ArrayMesh:
		if extra:
			var a:=extra.surface_get_arrays(0)
			var start:=pos.size()
			pos.append_array(a[Mesh.ARRAY_VERTEX])
			norm.append_array(a[Mesh.ARRAY_NORMAL])
			tint.append_array(a[Mesh.ARRAY_COLOR])
			if a[Mesh.ARRAY_INDEX]!=null:
				for j in a[Mesh.ARRAY_INDEX]:
					ids.append(start+j)
			else:
				for j in range(start,pos.size()):
					ids.append(j)
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=pos
		arrays[Mesh.ARRAY_NORMAL]=norm
		arrays[Mesh.ARRAY_COLOR]=tint
		arrays[Mesh.ARRAY_INDEX]=ids
		var result:=ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return result

# Transport the nail-facing direction from knuckle to tip, including for a
# clenched hand. The pad flattens on the underside, the nail follows the
# terminal phalanx instead of pointing in a fixed world direction.
static func digit(g: Detail, path: PackedVector3Array, radius: float, dorsal: Vector3, toe:=false, fp:=false) -> void:
	var seg:=24 if fp else (36 if toe else 40)
	var steps:=30 if fp else (48 if toe else 66)
	var base:=g.pos.size()
	var nail:=Detail.new()
	var nail_cols:=13 if fp else 21
	var nail_start:=roundi(steps*(0.61 if toe else 0.74))
	var nail_end:=steps-2
	var last_axis:=Vector3.ZERO
	for i in steps+1:
		var t:=float(i)/steps
		var u:=3*t
		var j:=mini(int(u),2)
		var a:=path[j-1] if j else 2*path[0]-path[1]
		var b:=path[j]
		var c:=path[j+1]
		var d:=path[j+2] if j<2 else 2*c-b
		var f:=u-j
		var center:=b.cubic_interpolate(c,a,d,f)
		var tangent:=(b.cubic_interpolate(c,a,d,f+0.002)-b.cubic_interpolate(c,a,d,f-0.002)).normalized()
		if i>0:
			dorsal=Quaternion(last_axis,tangent)*dorsal
		dorsal=dorsal.slide(tangent).normalized()
		var across:=dorsal.cross(tangent)
		last_axis=tangent
		# The two joint bulges have different widths. Keep a soft, rounded
		# distal pad with a domed end whether the finger is spread or bent.
		var joints:=0.095*exp(-pow((u-1)/0.21,2))+0.085*exp(-pow((u-2)/0.19,2))
		var profile:=1.05-0.29*t+float(joints)+0.10*smoothstep(0.70,0.82,t)
		if toe:
			profile=0.97-0.06*t+float(joints)*0.74+0.075*smoothstep(0.64,0.80,t)
		var cap:=clampf((t-(0.79 if toe else 0.87))/(0.21 if toe else 0.13),0.0,1.0)
		var w:=radius*profile*sqrt(maxf(0.001,1-cap*cap))
		var h:=w*(0.93 if toe else 0.90)
		var crease:=exp(-pow((u-1.065)/0.046,2))+0.66*exp(-pow((u-2.075)/0.049,2))
		var ink:=0.34 if fp else (0.39 if toe else 0.48)
		for k in seg:
			var angle:=TAU*k/seg
			var v:=sin(angle)
			var pad:=1.0-0.11*pow(maxf(0,-v),5) if toe else 1.0+0.10*maxf(0,-v)
			var tone:=SKIN.lerp(Color("ce9387"),float(crease)*pow(absf(v),5)*0.44+0.08*cap)
			g.put(center+across*(w*cos(angle))+dorsal*(h*v*pad),Color(tone,ink*smoothstep(0.0,0.34,t)))
		if i>=nail_start and i<=nail_end:
			var s:=float(i-nail_start)/(nail_end-nail_start)
			var span:=(0.72 if toe else 0.76)*sqrt(maxf(0.12,1-pow(2*s-1,6)))
			for k in nail_cols:
				var q:=2.0*k/(nail_cols-1)-1.0
				var angle:=q*span
				var lift:=0.13+radius*0.055*(1-q*q)*sin(s*PI)
				var shade:=NAIL.lerp(Color("652551"),0.45*absf(q))
				var highlight:=exp(-pow((q+0.39)/0.14,2)-pow((s-0.52)/0.30,2))
				nail.put(center-across*((w+lift)*sin(angle))+dorsal*((h+lift)*cos(angle)),Color(shade.lightened(0.43*highlight),0.0))
	g.grid(base,seg,true,true)
	var nail_base:=g.pos.size()
	g.pos.append_array(nail.pos)
	g.tint.append_array(nail.tint)
	g.grid(nail_base,nail_cols,false)

# The wrist, palm and metacarpal heads form one curved shell. Spread
# fingers and folded fingers both use the same four joint landmarks.
static func _hand(right: bool, closed: bool) -> ArrayMesh:
	var g:=Detail.new()
	var sd:=1.0 if right else -1.0
	var lean:=0.0 if closed else (-8.0 if right else 3.0)
	var pivot:=Vector3(0,-155,0)
	var palm:=[[ -9,13.6,12.0,0],[0,14,11.6,0],[11,15.4,11.3,0],[22,19.0,11.2,0.4],
		[35,22.3,10.3,0.9],[45,23.5,9.4,1.1],[52,22.2,8.2,1.5],[57,19,6.9,1.9],[62,12.6,5.3,2.0],[64,2,1.9,2]]
	for i in 57:
		var y:=lerpf(-9,64,i/56.0)
		var section:=_section(palm,y)
		for j in 64:
			var a:=TAU*j/64
			var x:=section.x*cos(a)
			var v:=sin(a)
			var pad:=3.2*_bell((x*sd-11)/9,(y-24)/17)*maxf(0,-v)
			var tendons:=cos((x*sd+4)*0.56+0.4*sin(y*0.05))
			var ridge:=smoothstep(5,45,y)*maxf(0,v)*(0.5+0.55*tendons)
			var z:=section.z+v*section.y-pad+ridge
			var web:=4.7*_bell((y-31)/16,0)*pow(maxf(0,sd*cos(a)),3)
			var p:=Vector3(x+web*sd+lean*smoothstep(0,54,y),-y,z)
			var shadow:=0.12*maxf(0,-tendons)*smoothstep(19,44,y)*maxf(v,0)
			g.put(pivot+p,Color(SKIN.lerp(ROSE,shadow),0.56))
	g.grid(0,64,true,true)
	var open: Array=[
		[[8,14,-3],[21,30,-5],[35,45,-2],[41,59,5]],
		[[15,45,2],[26,73,4],[30,94,7],[25,111,9]],
		[[5,51,3],[5,81,6],[0,104,5],[-11,121,1]],
		[[-6,49,2],[-17,76,5],[-29,94,4],[-42,106,0]],
		[[-16,44,1],[-30,63,1],[-44,75,-3],[-57,84,-6]]
	] if right else [
		[[8,14,-3],[22,32,-6],[29,47,-5],[35,62,-1]],
		[[15,46,2],[19,73,3],[23,91,2],[30,107,-3]],
		[[5,49,3],[5,79,6],[8,102,5],[15,120,0]],
		[[-6,48,2],[-10,77,4],[-12,96,4],[-11,113,1]],
		[[-16,43,0],[-23,65,2],[-27,81,1],[-31,96,-2]]
	]
	for i in 5:
		var path:=PackedVector3Array()
		var width: float=[7.4,5.48,5.6,5.28,4.72][i]
		var up:=Vector3(0.63*sd,0,0.78).normalized() if i==0 else Vector3.BACK
		if closed and i==0:
			for point in [Vector3(8,-16,-3),Vector3(24,-32,-11),Vector3(17,-52,-24),Vector3(-3,-56,-27)]:
				path.append(pivot+Vector3(point.x*sd,point.y,point.z))
			up=Vector3(sd,0,0)
		elif closed:
			var x:float=[0,16.4,5.4,-5.6,-16.0][i]*sd
			var y:float=[0,54,56,54,49][i]
			path.append(pivot+Vector3(x,-y+8,4))
			path.append(pivot+Vector3(x,-y-12,3))
			path.append(pivot+Vector3(x*0.96,-y-13,-14))
			path.append(pivot+Vector3(x*0.87,-y+5,-17))
		else:
			for a: Array in open[i]:
				path.append(pivot+Vector3(a[0]*sd+lean*smoothstep(0,54,a[1]),-a[1],a[2]))
		digit(g,path,width,up)
	return g.finish()

# Lower thigh sections end on the same circle as the skinned upper thigh.
# The outer quadriceps and lower medial head taper on different diagonals.
static func _thigh(sd: float) -> ArrayMesh:
	var g:=Detail.new()
	var shape:=[[-285,5,7,1],[-282,15,17,1],[-275,25,25,2],[-266,29.4,30.8,3],[-257,30.6,32.3,4],
		[-247,31.2,34,3.8],[-234,32,36,1],[-218,34.4,38.5,-0.5],[-195,37,42,-2],[-177,39.5,45,-3]]
	for i in 133:
		var y:=lerpf(-285,-177,i/132.0)
		var r:=_section(shape,y)
		for j in SIDES:
			var a:=TAU*j/SIDES
			var outer:=cos(a)*sd
			var front:=-sin(a)
			var quads:=_bell((outer+0.54)/0.32,(y+224)/24)+0.6*_bell((outer-0.71)/0.40,(y+203)/26)
			var patella:=_bell(outer/0.58,(y+254)/15)
			var taper:=1-smoothstep(-204,-177,y)
			var x:=cos(a)*(r.x+1.65*quads*taper)
			var z:=r.z+front*(r.y+maxf(0,front)*(2.8*quads*taper+3.2*patella))
			# Round the inner teardrop above the knee. Separate its lower
			# edge from the fascia next to the kneecap with a shallow groove.
			var medial:=_bell((outer+0.56)/0.28,(y+237-outer*6)/13)
			var crease:=_bell((outer-0.47)/0.16,(y+251-outer*13)/13)
			var hollow:=_bell((outer+0.46)/0.24,(y+255+5*outer)/7.5)
			var mask:=smoothstep(0.22,0.81,front)
			z+=mask*(2.2*medial-1.52*crease-1.43*hollow)
			x-=sd*1.1*medial*mask
			var colour:=SKIN.lerp(ROSE,mask*(0.13*patella+0.34*crease+0.21*hollow))
			# Pigment is baked into each side of the kneecap, with no
			# detached ink geometry that could float when the knee folds.
			var fold:=_bell((outer+0.45+(y+244)*0.012)/0.052,(y+243)/9.3)
			var rim:=_bell((outer-0.51-0.014*(y+248))/0.045,(y+249)/7.4)
			colour=colour.lerp(Color("824f4a"),(0.64*fold+0.47*rim)*mask)
			g.put(Vector3(x,y,z),Color(colour,0.16+0.84*smoothstep(-269,-227,y)))
	g.grid(0,SIDES)
	return g.finish()

# Heel, instep, ankle and shin share one surface. Section depth and
# centre move together to describe the long arch on the inside of the foot.
const INSTEP:=[
	[-81,22,49,17],[-79,28,55,18],[-75,32.5,59.0,19],[-69,35,61,20],[-63,35.5,60,20],
	[-58,34,56,17],[-52,31,46,8],[-44,27,36,1],[-34,23,29,-3],
	[-24,20,24,-5],[-12,19,22,-7],[0,19,21,-9]]
const CALF:=[
	[-274,19,21,-9],[-251,18.2,20.8,-9],[-224,19,22,-10],[-199,21,25,-11],
	[-163,26,30,-13],[-126,31,36,-13],[-93,35,39,-12],[-71,35.6,40,-9],
	[-51,33.7,37,-5],[-27,30,32,-1],[-12,29.8,31.7,0],[1,28.6,30,1.5],[12,24,24,2],[19,11,11,0]]

static func _leg(p: Dictionary, side: String) -> void:
	var sd:=1.0 if side=="l" else -1.0
	p["hip_"+side]=_thigh(sd)
	var g:=Detail.new()
	# Compensate the resting bend of each ankle, leaving the heel and
	# metatarsal pads on one ground plane while the toes turn outwards.
	var flat:=Basis(Vector3.FORWARD,0.117 if sd>0 else 0.0)*Basis(Vector3.RIGHT,-0.08 if sd>0 else -0.06)
	var foot:=flat*Basis(Vector3.UP,0.10 if sd>0 else -0.40)
	var ankle:=Vector3(0,-274,0)
	const RES:=160
	for i in 286:
		var low:=i<120
		var y:=lerpf(-81,0,i/120.0) if low else lerpf(-274,19,(i-120)/165.0)
		var r:=_section(INSTEP if low else CALF,y)
		for j in RES:
			var a:=TAU*j/RES
			var x:=r.x*cos(a)
			var z:=r.z-r.y*sin(a)
			var outer:=cos(a)*sd
			var tone:=SKIN
			var ink:=0.88
			var v:=Vector3(x,y,z)
			if low:
				var arch:=_bell((z-12)/26,0)*(0.20+0.8*smoothstep(-9,22,-sd*x))
				var ball:=smoothstep(10,55,z)*(1.0-smoothstep(-56,-16,y))
				v.x*=0.80+0.29*ball-0.17*arch
				v.y+=12.8*arch*(1.0-smoothstep(-79,-48,y))
				v.z+=4.1*ball*(-outer)-1.4*outer
				var tendon:=maxf(0,-sin(a))*_bell((y+46)/16,0)
				v.z+=0.85*tendon*cos(x*0.52)
				tone=SKIN.lerp(ROSE,0.27*(1.0-smoothstep(-81,-71,y)))
				v=ankle+(foot*v).lerp(Vector3(x,y,z),smoothstep(-42,0,y))
			else:
				var bone:=_bell((absf(outer)-1.0)/0.20,(y+260+outer*4)/13)
				var belly:=_bell((outer+0.56)/0.40,(y+101)/40)
				v.x+=cos(a)*(2.2*bone+2.5*belly+1.2*_bell(outer/0.5,(y+25)/19))
				v.z-=sin(a)*2.1*belly
				v.z+=2.0*_bell(outer/0.64,(y+20)/12)*smoothstep(0.0,0.7,sin(a))
				ink=1.0-0.90*smoothstep(-31,4,y)
				var shin:=_bell((outer-0.075+0.00075*y)/0.25,(y+111)/95)
				var soleus:=_bell((outer-0.37)/0.43,(y+105)/57)
				var tendon:=_bell(outer/0.29,(y+225)/47)
				var inner:=_bell((outer+0.47)/0.23,(y+19-12*outer)/15)
				v.z+=maxf(0,-sin(a))*(1.38*shin-1.72*inner)-maxf(0,sin(a))*(1.62*soleus+1.47*tendon)
				tone=SKIN.lerp(ROSE,bone*0.14+0.25*inner*maxf(0,-sin(a)))
				var under:=_bell((outer+0.33+0.01*(y+21))/0.076,(y+22)/10)
				tone=tone.lerp(Color("a97664"),0.48*under*maxf(0,-sin(a)))
			g.put(v,Color(tone,ink))
	g.grid(0,RES,true,true)
	# Bases overlap the ball. Individual joints, pads, rounded ends and
	# curved nail beds follow five separate arcs, mirrored on the other side.
	var toes:=[
		[-18.0,-24.1,56,108,9.9],[-6.0,-6.1,62,105,7.45],[6.0,8.2,60,99,6.55],
		[15.4,20.9,54,91.5,5.85],[22.1,32.0,49,83.0,5.15]]
	for i in toes.size():
		var spec: Array=toes[i]
		var radius: float=spec[4]
		var path:=PackedVector3Array()
		for h in 4:
			var u:=h/3.0
			var x:=sd*lerpf(spec[0],spec[1],smoothstep(0,0.85,u))
			var y:float=-80.1+radius*0.80+[5.0,2.4,0.0,0.9][h]
			path.append(ankle+foot*Vector3(x,y,lerpf(spec[2],spec[3],u)))
		digit(g,path,radius,foot*Vector3.UP,true)
	p["kn_"+side]=g.finish()


# The profiles use drawing units. Shape the front, back and sides independently
# around a common ring so the three-quarter silhouette has no overlapping shells.
const RIBS:=[
	[-58,83,61,-1],[-29,85,64,-1],[8,80,61,0],[35,72,57,1],[59,67,55,2],
	[75,66,55,2],[96,69,58,3],[121,78,63,4],[138,83,66,5],[158,86,68,5],
	[178,88,69,5],[198,89,68,4],[216,90,66,3],[235,91,61,1],[248,101,54,0],
	[256,101,49,0],[265,88,43,-1],[272,66,39,-2],[278,47,35,-1],[286,33,30,0],
	[296,26,25,-1],[314,25,24,-1],[331,24,23,-1],[358,23,21,0]]
# Horizontal sections shared by the hips and upper legs. Each side is
# one half of the waist ring at the top and a complete leg ring below.
# Width is measured to the outside of the thigh, not from its joint.
const LOWER:=[
	[-188,97.5,45,-3],[-151,104,55.5,-5],[-116,110,64.5,-6],[-88,113,71,-8],
	[-64,115,77,-10],[-38,116,80,-10],[-14,115,79,-10],[7,112,76,-8],
	[27,106,72,-6],[46,98,68,-4],[63,88,64,-2],[80,77,59,0],[96,69,56,1]]
const SIDES:=192
const ROWS:=378
const BIND:=["hips","spine","hip_l","hip_r"]

static func _lower_point(y: float, i: int, sd: float, sec: Vector3, split: float, peak: float) -> Vector3:
	var a:=PI*i/SIDES
	var t:=sin(a) if i>0 and i<SIDES else 0.0
	var inner:=maxf(0.0,116.0-sec.x)*(1.0-smoothstep(-90,-70,y))
	var x:=sd*lerpf(sec.x*t,inner+(sec.x-inner)*t*t,split)
	var z:=sec.z+sec.y*cos(a)*lerpf(1.0,2*t,split)/peak
	var p:=Vector3(x,y,z)
	if y < -28:
		var outer:=(sd*x-58)/55.0
		var taper:=smoothstep(-188,-146,y)*(1-smoothstep(-78,-28,y))
		var front:=smoothstep(-6,45,z)
		var quad:=_bell((outer-0.33)/0.52,(y+134)/68)
		p.z+=taper*(3.1*quad*front-2.6*_bell((outer+0.27)/0.6,(y+112)/58)*(1-front))
		p.x+=sd*2.7*taper*smoothstep(0.18,1.0,outer)
		var lateral:=_bell((outer-0.62)/0.39,(y+121-22*outer)/60)
		var rectus:=_bell((outer+0.065)/0.31,(y+154)/72)
		var line:=_bell((outer+0.59+(y+136)*0.002)/0.17,(y+132)/68)
		var hamstring:=_bell((outer-0.15)/0.49,(y+116)/61)
		p.z+=taper*(front*(1.81*rectus+1.12*lateral-1.44*line)-(1-front)*2.36*hamstring)
		p.x+=sd*1.38*lateral*taper
	# A wide pelvic arc, with the iliac crest blending into the upper thigh.
	var crest:=_bell((absf(x)-83)/22,(y-36+0.32*(absf(x)-83))/22)
	var bridge:=_bell((absf(x)-56)/48,(y+35)/51)
	p.x+=sd*1.24*crest*smoothstep(0,22,absf(x))
	p.z-=(2.96*bridge+1.11*crest)*smoothstep(18,69,-z)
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
	[112,0,0,0],[119,2,0,0],[125,9,0,0],[131,24.5,0,0],[137,35,0,0],
	[145,43.5,0,0],[156,49.5,0,0],[166,51,0,0],[177,49.2,0,0],
	[189,45.5,0,0],[201,38.5,0,0],[213,27.3,0,0],[224,15,0,0],
	[237,5.8,0,0],[250,1.4,0,0],[261,0,0,0]]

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
		var lateral:=(sqrt(x*x+110.0)-44.0)/52.0
		var lift:=depth*pow(maxf(0,1-lateral*lateral),0.84)
		var rib:=2.5*_bell((u-46)/34,(y-117)/16)
		var upper:=2.6*_bell((u-37)/40,(y-262)/7)
		var abdomen:=4.7*_bell(u/51,(y-41)/45)-2.1*_bell(u/9,(y-70)/41)
		# Clavicle and neck tendon widen at the shoulder. Keep hollows
		# and highlights on the same surface as the projected ink.
		var collar_y:=260.0+7.0*smoothstep(3,29,u)-5.2*smoothstep(35,83,u)
		var collar:=_bell((u-40)/36,(y-collar_y)/4.1)
		var notch:=_bell(u/8.4,(y-259)/6.7)
		var tendon:=_bell((u-20+0.47*(y-286))/3.7,(y-285)/18)
		var hollow:=_bell((u-46)/22,(y-272)/5.2)
		var taper:=smoothstep(0.0,0.63,edge)
		var flank:=_bell((u-37+0.11*(y-75))/4.4,(y-75)/26)
		var center:=_bell(u/2.5,(y-59)/10.6)
		var rectus:=_bell((u-21)/15,(y-73)/32)
		var arch:=_bell((u-31)/22,(y-118-0.36*(u-31))/6.1)
		z+=(lift+rib+upper+abdomen)*smoothstep(0,0.57,edge)
		z+=taper*(2.3*collar-1.8*notch+1.32*tendon-1.38*hollow-1.43*flank-2.24*center+1.6*rectus+1.48*arch)
	else:
		var blade:=6.8*_bell((u-41)/29,(y-213)/53)
		var hollow:=4.6*_bell(u/12,(y-172)/105)+5.3*_bell(u/62,(y-77)/56)
		var scapula:=_bell((u-39-0.24*(y-220))/7,(y-222)/28)
		var erector:=_bell((u-20)/10,(y-109)/61)
		z+=(hollow-blade-1.37*scapula-1.21*erector)*edge
	return Vector3(x,y,z)

static func _trunk() -> Detail:
	var g:=Detail.new()
	var n:=SIDES*2
	var count:=344
	for h in count+1:
		var y:=lerpf(48.0,RIBS.back()[0],float(h)/count)
		var section:=_section(RIBS,y)
		var depth:=_section(CHEST,y).x
		for i in n:
			var a:=TAU*i/n
			var u:=section.x*sin(a)
			var front:=cos(a)>0
			var p:=_surface(u,y,front,section,depth)
			var pigment:=SKIN
			if front:
				var shadow:=0.23*_bell((absf(u)-41)/33,(y-128)/11)+0.24*_bell(absf(u)/21,(y-282)/16)
				shadow+=0.24*_bell((absf(u)-38)/5,(y-73)/26)+0.36*_bell(u/3,(y-56)/8)
				pigment=SKIN.lerp(Color("c68579"),shadow)
			g.put(p,pigment)
	# The waist is joined to a four-bone skinned surface, so cap only the neck.
	g.grid(0,n)
	var center:=g.pos.size()
	g.put(Vector3(0,358,0),SKIN)
	g.norm.append(Vector3.UP)
	for j in n:
		g.ids.append_array(PackedInt32Array([center,center-n+(j+1)%n,center-n+j]))
	return g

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

static func _torso() -> ArrayMesh:
	var k:=_mesh()
	for side: float in [-1,1]:
		_contour(k,[[3,256,0.1],[12,262,1.02],[26,266,0.96],[44,266,0.65],[72,263,0.06]],side,Color("875854",0))
		_contour(k,[[20,294,0.1],[22,285,0.83],[28,278,0.74],[39,271,0.1]],side,SKETCH)
		_contour(k,[[10,127,0.08],[18,125,0.74],[24,119,0.92],[32,116,0.53],[42,115,0.09]],side,Color("a87566",0))
		_contour(k,[[34,99,0.07],[36,84,0.63],[37.2,71,0.98],[39.2,58,0.75],[40,48,0.08]],side,Color("996a60",0))
		_contour(k,[[21,254,0.1],[39,239,0.74],[52,217,0.5],[51,200,0.1]],side,Color("dbafa0",0),false)
		_contour(k,[[22,106,0.08],[26,81,0.61],[36,49,0.14]],side,Color("d3a293",0),false)
	_contour(k,[[0,260,0.07],[0,215,0.55],[0,186,0.56],[0,164,0.09]],1,Color("d8ab9c",0),false)
	_contour(k,[[-1.7,65,0.1],[0,53,1.25],[0.3,51,1.07],[0,48,0.13]],1,SKETCH)
	_sweep(k,[Vector4(0,297,-1,27),Vector4(0,299,-1,28),Vector4(0,310,-1,28),Vector4(0,312,-1,26)],BLACK,40)
	_sweep(k,[Vector4(-20,307,19,0.1),Vector4(-12,307,25,0.64),Vector4(1,307,27.2,0.68),Vector4(12,307,25,0.14)],Color("584050",0),7)
	return _trunk().finish(k.commit())

# The end of the deltoid, biceps groove, elbow and wrist all travel
# along the arm. Both upper arms share the profile but retain their own
# socket lengths so the raised palm lands on the original cast position.
const BRACHIUM:=[
	[-22,1.1,2,0],[-20,10,11,0],[-13,17,18,-1],[-4,21,21,-1],
	[6,21.5,22,0],[18,20,21,0],[36,21.1,23,1],
	[52,22.9,24.3,1],[71,23.8,25.7,0],[84,24.2,26.4,0],
	[102,24.9,27.1,0],[122,27.4,28.6,0],[140,28.9,29.4,0],
	[154,27.9,28,0],[163,24,24,-1],[171,16,16,-1],[175,8,8,-1],[176,0.6,0.6,-1]]
const FOREARM:=[
	[-165,14.0,13,0],[-156,14.2,13.7,0],[-142,14.4,14,0],[-128,14.8,14.9,0.7],
	[-111,15.9,16,0.8],[-91,17.8,18,0.8],[-64,20.7,21.9,1.2],
	[-44,21.8,23,0.8],[-25,21.6,22.6,0],[-8,20.8,21.1,0],[9,19.5,19.6,0]]
const CUFF:=[
	[-159.2,14.7,14.7,0],[-158.8,18.2,18.2,0],[-157.6,20,20,0],
	[-155.8,20.6,20.6,0],[-149.3,20.7,20.7,0],[-146.6,20.4,20.4,0],
	[-144.8,19.2,19.2,0],[-144,14.7,14.7,0]]

static func _limb(sd:float,length:float,upper:bool)->ArrayMesh:
	var g:=Detail.new()
	var steps:=155 if upper else 143
	for i in steps+1:
		var f:=float(i)/steps
		var h:=lerpf(-22,176,f) if upper else lerpf(-165,9,f)
		var r:=_section(BRACHIUM if upper else FOREARM,h)
		var y:=lerpf(-length-22,26,f) if upper else h
		for j in 128:
			var a:=TAU*j/128.0
			var out:=sd*cos(a)
			var front:=-sin(a)
			var v:=Vector3(r.x*cos(a),y,r.z+front*r.y)
			var tint:=0.0
			var ink:=1.0
			if upper:
				var shoulder:=_bell((out-0.82)/0.46,(h-137+front*10)/26)
				var groove:=_bell((out-0.77)/0.24,(h-97-16*front)/11)
				var biceps:=_bell((out+0.17)/0.52,(h-76)/33)
				var elbow:=_bell(out/0.56,(h-1)/11)
				v.x+=sd*(1.28*shoulder-0.75*groove+0.94*out*_bell((absf(out)-1)/0.19,(h-6)/8))
				v.z+=front*((1.83*biceps if front>0 else 2.45*elbow)-0.62*groove)
				if front>0:
					v.z-=1.29*_bell(out/0.78,(h-10-3*out)/4.6)
				tint=0.23*elbow+0.1*groove
				ink=1-0.9*smoothstep(101,176,h)
			else:
				var wrist:=_bell((absf(out)-0.9)/0.19,(h+134+out*3)/10)
				var ridge:=_bell((out-0.70+0.004*(h+38))/0.33,(h+53)/36)
				var tendon:=_bell((out+0.22)/0.09,(h+118)/29)+0.6*_bell((out-0.15)/0.10,(h+126)/24)
				v.x+=sd*(0.91*ridge+out*0.89*wrist)
				v.z+=front*(0.56*tendon+1.21*ridge-0.76*_bell(out/0.58,(h+9-3*out)/4))
				tint=0.08*wrist+0.19*_bell(out/0.74,(h+11)/8)
				ink=1-0.84*smoothstep(-21,9,h)
			g.put(v,Color(SKIN.lerp(ROSE,tint),ink))
	g.grid(0,128,true,true)
	if not upper:
		var base:=g.pos.size()
		for i in 17:
			var y:=lerpf(-159.2,-144.0,i/16.0)
			var r:=_section(CUFF,y)
			for j in 62:
				var a:=TAU*j/62.0
				var sheen:=0.10*_bell((y+156)/1.6,0)+0.06*_bell((y+148)/0.9,cos(a)-0.65)
				g.put(Vector3(r.x*cos(a),y+1.1*sin(a),-r.y*sin(a)),BLACK.lightened(sheen))
		g.grid(base,62)
	return g.finish()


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
		var sd:=1.0 if side=="l" else -1.0
		p["sh_"+side]=_limb(sd,length,true)
		p["el_"+side]=_limb(sd,length,false)
		p["hand_"+side+"_open"]=_hand(side=="r",false)
		p["hand_"+side+"_fist"]=_hand(side=="r",true)

static func arrange(r) -> void:
	var j: Dictionary = r.joints
	j.hips.position.y=621*UNIT
	j.spine.position.y=48*UNIT
	j.head.position=Vector3(1,316,3)*UNIT
	j.sh_l.position=Vector3(94,239,0)*UNIT
	j.sh_r.position=Vector3(-94,239,0)*UNIT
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
		"hips":Vector3(0,-0.072,-0.01),"spine":Vector3(0,0.072,-0.045),"head":Vector3(-0.012,0,0.052),
		"sh_r":Vector3(-0.36,0,-0.939),"el_r":Vector3(0.125,0.465,-2.024),
		"sh_l":Vector3(0.038,0,0.30),"el_l":Vector3(-0.12,0,-0.053),
		"hip_r":Vector3(-0.12,-0.095,0.056),"kn_r":Vector3(0.18,0,-0.052),
		"hip_l":Vector3(-0.032,0.15,0.094),"kn_l":Vector3(0.113,0,0.034)}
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
