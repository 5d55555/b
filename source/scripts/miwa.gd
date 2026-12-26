extends RefCounted
## Miwa. Dimensions in millimetres in the shared armature's local frames.
## The crown and free lengths are siblings of the face, never part of a coat.
const Form=preload("res://scripts/uro_form.gd")
const SKIN=Color("ffdfcb")
const NAVY=Color("24273f")
const EDGE=Color("393e5a")
const WHITE=Color("faf5ef")
const HAIR=Color("77bede")
const DARK=Color("354876")
const INK=Color("231c32",0)
const MATTE=Color("202038")
const GOLD=Color("e2be70")
const FACE=[[4,4,7,68],[16,27,32,46],[40,53,55,34],[67,72,77,18],[94,82,90,8],[124,85,94,4],[158,86,93,1],[195,75,83,0],[226,51,58,0],[237,24,29,0],[240,2,4,0]]
# Miwa only. Parameter, transverse radius, sagittal radius and centre in mm.
# These rings advance across the underside first, then up to the lower lip.
const CHIN:=[[4,1.2,1.1,56],[8,12,11,55],[12,21.5,21.5,51],[16,28.75,31.0,45.6],
	[24,39,40.5,40.9],[32,47,48,37.4],[40,53,55,34],[67,72,77,18]]
const COAT=[[-45,159,110,0],[12,154,108,0],[85,140,101,0],[157,133,98,0],[190,134,101,0],[275,154,116,4],[352,163,116,3],[401,164,104,1],[435,171,91,0],[451,177,86,0],[467,165,82,0],[486,131,78,0],[506,89,71,0],[528,47,49,0]]
const TAILS=11

static func spec() -> Dictionary:
	var ds:=[]
	for i in TAILS:
		var a:float=(i-5)*0.223
		ds.append(["hair_back%d"%i,"head",Vector3(0.091*sin(a),0.155,-0.087*cos(a)),Vector3.ZERO,0.82,2.0+0.12*cos(i),0.71,26.0,0.009])
	ds.append(["hair_side","head",Vector3(-0.082,0.155,0.055),Vector3.ZERO,0.48,2.45,0.62,20.0,0.008])
	ds.append(["tie","spine",Vector3(0,0.479,0.102),Vector3.ZERO,0.58,3.1,0.69,4.5,0.002])
	ds.append(["hem","spine",Vector3(0,0,0),Vector3.ZERO,0.6,2.6,0.64,16.0,0.007])
	return {"dangles":ds}

static func bell(x:float) -> float:
	return exp(-x*x)

# Sample a loft on true sections. Folds travel obliquely across the sleeve,
# knee and ankle. The bottom of the jacket splits at the centre seam.
static func loft(g:Form.Detail, rows:Array, col:Color, n:int, m:int, mode:="",side:=1.0) -> void:
	var base:=g.pos.size()
	for i in m+1:
		var t:=float(i)/m
		var y:=lerpf(rows[0][0],rows.back()[0],t)
		var r:=Form._section(rows,y)
		var at_chin:=mode=="jaw" and y<40.0
		if at_chin:
			r=r.lerp(Form._section(CHIN,y),1.0-smoothstep(28.0,40.0,y))
		for j in n:
			var a:=TAU*j/n
			var f:=cos(a)
			var x:=sin(a)
			var yy:=y
			var shift:=0.0
			var z:=r.z+f*r.y
			var c:=col
			match mode:
				"face","jaw":
					var nose:=bell(x*r.x/8)*bell((y-75)/12)
					z+=maxf(f,0)*(nose*8.3+2.6*bell(x*r.x/10)*bell((y-91)/19)+1.3*bell((y-45)/7)*bell(x*r.x/16))
					c=col.lerp(Color("f2a09b"),0.14*bell((absf(x)*r.x-48)/19)*bell((y-79)/13)*maxf(f,0))
					c=c.lerp(Color("f49b96"),0.17*bell((absf(x)*r.x-50)/19)*bell((y-77)/11)*maxf(f,0))
					if at_chin:
						# Zero slope at the tip and a tangent match onto the old cheek.
						var back:=0.5*(1-f)
						var rise:=maxf(0.0,1.0-(y-4.0)/20.4)
						var under:=smoothstep(4.0,17.0,y)*(1-smoothstep(22.0,40.0,y))
						yy+=6.8*rise*rise*rise+3.0*back*under
						var shade:=0.27*back*under+0.13*(1.0-smoothstep(5.0,15.0,y))
						c=c.lerp(Color("cb8978"),shade)
				"coat","hem","arm","leg":
					var fold:=0.0
					if mode=="coat":z+=drape(x*r.x,y)*smoothstep(0.0,0.35,f)-hollow(y,f)
					if mode=="arm":
						fold=(bell((y+37+17*x)/7)-0.7*bell((y+50+18*x)/8)+bell((y+255+16*f)/10))*3.2
					if mode=="leg":
						fold=3.7*(bell((y+374+18*x)/10)-0.8*bell((y+390+18*x)/9)+bell((y+35-18*x)/9))
						shift=side*4.4*sin(PI*t)
					if mode=="hem":
						yy+=71.0*pow(maxf(f,0),34)*(1-t)
						shift=side*0.5*x
					var seam:=pow(absf(x),230)
					var pleat:float=sin(5*a+2*t)*1.25+sin(9*a-t)*0.42+fold
					z+=pleat*f
					shift+=pleat*x
					var shine:=0.25*pow(maxf(0,cos(a-0.73)),8)+0.14*pow(maxf(0,cos(a+1.15)),14)
					c=col.lerp(col.lightened(0.18),shine).darkened(0.18*seam+0.055*maxf(0,-pleat))
					if mode=="coat" and f>0.0:
						var u:=absf(x)*r.x
						var tension:=y-224.0-u*0.32
						var dart:=bell((u-77.0-0.00044*pow(y-164,2))/1.55)*bell((y-205)/98)
						var broad:=bell((y-359.0+0.26*u)/48.0)*bell((u-92.0)/63.0)
						var shadow:=0.17*bell(tension/8.0)*bell((u-79.0)/51.0)
						shadow+=0.19*dart+0.19*bell((y-259)/34.0)*bell((u-91)/51.0)
						c=c.lerp(Color("96a6df"),0.33*broad*smoothstep(0,0.64,f)*clampf(1.0-col.r,0,1)).darkened(shadow)
			g.pos.append(Vector3(x*r.x+shift,yy,z)*0.001)
			g.tint.append(c)
	g.grid(base,n,true,true)

static func depth(rows:Array,x:float,y:float) -> float:
	var s:=Form._section(rows,y)
	var front:=sqrt(maxf(0.0,1-pow(x/s.x,2)))
	return s.z+s.y*front+(drape(x,y)-hollow(y,front) if rows==COAT else 0.0)

static func stroke(k:MeshKit,rows:Array,pts:Array,col:Color,r:float,offset:=2.0,sd:=1.0) -> void:
	var prev:=Vector3.ZERO
	var rad:=0.0
	for pt:Array in pts:
		var x:float=sd*pt[0]
		var q:=Vector3(x,pt[1],depth(rows,x,pt[1])+offset)*0.001
		var rr:float=r*0.001*pt[2]
		if prev!=Vector3.ZERO:
			Rig._seg(k,prev,q,rad,rr,10,col)
		prev=q
		rad=rr

static func face(shoko:=false) -> ArrayMesh:
	var g:=Form.Detail.new()
	loft(g,FACE,SKIN,320,240,"face" if shoko else "jaw")
	var k:=MeshKit.new()
	for sd:float in [-1.0,1.0]:
		if not shoko:
			auricle(g,sd)
		else:
			k.sphere(MeshKit.t(Vector3(sd*0.081,0.082,0.006)),0.018,30,22,SKIN,Vector3(0.63,1.64,0.95))
			k.sphere(MeshKit.t(Vector3(sd*0.087,0.082,0.013)),0.010,24,18,Color("d79987"),Vector3(0.64,1.84,0.86))
		# Curved eye patch follows the cheek. Iris, limbal ring and reflected
		# light are sampled on the patch itself, keeping its side profile thin.
		var base:=g.pos.size()
		for i in 111:
			for j in 177:
				var u:=j/88.0-1.0
				var x:=sd*34.0+u*20.0
				var edge:=u*sd
				var h:=pow(maxf(0.0001,1-u*u),0.61 if shoko else 0.69)
				var v:=i/110.0
				var y:=102.0+edge*(-1.6 if shoko else 3.55)+h*lerpf(-9.5 if shoko else -11.4,11.1 if shoko else 13.1,v)
				var z:=depth(FACE,x,y)+1.55+2.8*h*sin(v*PI)
				var iris:=Vector2((x-sd*32.4+0.95)/(10.3 if shoko else 11.8),(y-104)/(11.3 if shoko else 13.95))
				var hue:=Color("fffcf9").lerp(Color("aba2ae"),0.46*smoothstep(0.57,0.9,v))
				if iris.length()<1:
					var shade:=Color("402323") if shoko else Color("221c42")
					var light:=Color("df9164") if shoko else Color("aaa7ff")
					hue=light.lerp(shade,smoothstep(-0.93,0.14,iris.y))
					hue=hue.lerp(light,0.10*pow(sin(atan2(iris.y,iris.x)*13),2)*maxf(0,-iris.y))
					if iris.length()>0.88 or (iris*Vector2(2.02,1.34)).length()<1: hue=Color("24191c") if shoko else Color("1b172d")
					if not shoko:
						var rim:=bell((iris.length()-0.73)/0.14)*smoothstep(-0.25,0.71,-iris.y)
						hue=hue.lerp(Color("ccdfff"),rim*0.7)
						if iris.distance_to(Vector2(0.57,0.17))<0.129: hue=Color("d6eaff")
					if iris.distance_to(Vector2(-0.43,0.31))<0.18 or iris.distance_to(Vector2(0.39,-0.49))<0.089: hue=Color.WHITE
				if v>0.89-0.04*edge or (v<0.026 and edge>0.31): hue=Color("2c1f2a")
				g.pos.append(Vector3(x,y,z)*0.001)
				g.tint.append(Color(hue,0))
		g.grid(base,177,false)
		var upper:=112.0 if shoko else 115.0
		if not shoko:
			stroke(k,FACE,[[13,98,0.06],[17,106,0.62],[25,112,0.88],[35,115,0.9],[44,115,1.08],[50,112,1.14],[57,114,0.11]],INK,1.93,3.1,sd)
		else:
			stroke(k,FACE,[[13,100,0.08],[17,107,0.51],[24,upper-1.4,0.74],[34,upper,0.88],[43,upper-0.7,1.08],[51,107,1.06],[57,110,0.05]],INK,1.93,3.1,sd)
		for j in 4:
			var x:=38+j*4
			var y:=upper-0.061*(x-38)*(x-38) if shoko else upper-0.032*(x-40)*(x-40)
			stroke(k,FACE,[[x,y,0.85],[x+3+j*0.48,y+5,0.03]],INK,1.06 if shoko else 1.26,3.9,sd)
		stroke(k,FACE,[[18,upper+3,0.07],[26,upper+6,0.59],[38,upper+6,0.62],[49,upper+3,0.08]],Color("a3706a",0),0.84,2.3,sd)
		stroke(k,FACE,[[41,92,0.1],[47,94,0.81],[51,96,0.08]] if shoko else [[41,93,0.1],[47,96,0.77],[51,100,0.04]],Color("694647",0),0.82,2,sd)
		stroke(k,FACE,[[12,129,0.16],[22,132,1],[35,135,0.86],[45,135,0.59],[55,132,0.06]] if shoko else [[10,125,0.2],[21,128,0.86],[35,135,0.85],[45,137,0.52],[55,136,0.06]],Color("593331" if shoko else "404462",0),1.94,2,sd)
	if shoko:
		k.sphere(MeshKit.t(Vector3(-48,87,depth(FACE,-48,87)+2.6)*0.001),0.0024,8,5,Color("33222a",0))
		stroke(k,FACE,[[-20,49,0.1],[-10,46,0.8],[0,45,0.92],[12,47,0.79],[20,50,0.06]],Color("753e40",0),1.09)
	else:
		stroke(k,FACE,[[-15,44,0.1],[-7,45.5,0.76],[1,45.1,0.9],[9,45.8,0.65],[15,44.7,0.05]],Color("794141",0),0.97)
	stroke(k,FACE,[[-6,39,0.2],[0,38.6,0.87],[6,39,0.06]],Color("ce8e7a",0),0.73)
	stroke(k,FACE,[[-5,74,0.1],[-2,70,0.8],[1,69,0.08]],Color("ae6b57",0),0.89,9)
	stroke(k,FACE,[[4,71,0.12],[6,71.6,0.82],[8,72.1,0.09]],Color("bd8064",0),0.75,7)
	if shoko:loft(g,[[-56,47,46,0],[8,43,43,0],[64,46,43,0]],SKIN,54,24)
	return g.finish(k.commit())

static func crown() -> ArrayMesh:
	var g:=Form.Detail.new()
	# Cut the fringe into an ascending line towards the visible ear.
	for i in 182:
		for j in 432:
			var a:=TAU*j/432
			var x:=sin(a)
			var z:=cos(a)
			var cut:=smoothstep(0.49,0.65,z)
			var lip:=lerpf(72.0,151.0+15*x+21*bell((x-0.37)/0.19),cut)
			if absf(x)>0.72: lip+=62*bell((z-0.072)/0.224)
			var angle:=lerpf(acos(clampf((lip-142)/116,-1,1)),0.0002,i/181.0)
			var ridge:=sin(28*a+angle)*1.1+0.47*cos(65*a+angle)
			var radius:=sin(angle)*(1+0.09*maxf(angle-1.45,0))
			var pt:=Vector3((98+ridge)*radius*x,142+116*cos(angle),(110+ridge)*radius*z-2)
			var col:=HAIR.lerp(DARK,0.05+0.19*pow(sin(14*a+angle*1.2),8)+0.29*maxf(0,angle-1.21))
			var specular:=bell((angle-0.83-0.068*sin(6*a)-0.03*cos(34*a))/0.185)*smoothstep(-0.3,0.4,z)
			g.pos.append(pt*0.001)
			g.tint.append(col.lerp(Color("ccf1ff"),specular*0.67))
	g.grid(0,432)
	# Separate tapered locks trace the fringe, with a short lock by the ear.
	for j in range(-4,5):
		var b:=g.pos.size()
		var x:float=[-59,-64,-50,-33,-21,-8,9,57,52][j+4]
		var low:float=[52,95,116,118,131,120,129,113,65][j+4]
		var root:=float(j)*6.0+7.0
		for i in 90:
			var t:=i/89.0
			var y:=lerpf(low,252,t)
			var tip:=smoothstep(0,0.36 if absi(j)==4 else 0.26,t)
			var w:=(18.7 if absi(j)<4 else 11.0)*(0.022+0.978*tip)*(1-0.52*t)
			var cx:=lerpf(x,root,t)+(-1.0 if j<3 else 1.0)*(29 if absi(j)==4 else (21 if absi(j)==3 else 6))*sin(t*PI)
			for l in 44:
				var a:=TAU*l/44
				var xx:=cx+w*sin(a)+9.8*(1-t)*sin(PI*t*1.9)
				var yy:=y+sin(a)*7.7*tip*(1-t)
				var zz:=113*sqrt(maxf(0.02,1-pow(xx/104,2)-pow((maxf(135,yy)-141)/121,2)))+cos(a)*4.3
				g.pos.append(Vector3(xx,yy,zz+1.6-20*smoothstep(0.66,0.98,t)-12*bell((yy-80)/45)+1.7*cos(j*2.1))*0.001)
				var base:=HAIR.lerp(DARK,0.42*pow(absf(sin(a)),9)+0.29*(1-t)+0.14*pow(absf(cos(6*a+1.2*t)),16))
				var highlight:=bell((yy-218-7*sin(xx*0.11)-6*cos(a*5))/21)
				g.tint.append(Color(base.lerp(Color("d7fcff"),0.73*highlight),0.55+0.15*tip))
		g.grid(b,44,true,true)
	# Fine, swept cheek tendrils, in front of the ear and tucked behind the locks.
	for sd:float in [-1.0,1.0]:
		for n in 2:
			var base:=g.pos.size()
			for i in 91:
				var t:=1-i/90.0
				var w:=(3.1 if n else 5.1)*(1-0.99*smoothstep(0.47,1,t))
				var cx:=69.0+11*sin(PI*t)-((32 if sd<0 else 13)*pow(t,4))
				var y:=187-(162 if sd<0 else 119)*t+20*pow(t,12)
				var z:=56.0+(29.0 if sd<0 else 16.0)*t
				if n:
					cx=77+20*sin(t*PI)-(12 if sd<0 else 23)*pow(t,3)
					y=183-(284 if sd<0 else 134)*t+22*pow(t,9)
					z=42+(87 if sd<0 else 12)*t
				for j in 10:
					var a:=j*TAU/10
					g.pos.append(Vector3(sd*cx+w*sin(a),y,z+w*0.65*cos(a))*0.001)
					g.tint.append(Color(HAIR.lerp(Color("d6fbff"),t*t*0.85),0.33*(1-t*t)+0.08))
			g.grid(base,10,true,true)
	return g.finish()

static func lock(i:int) -> ArrayMesh:
	var g:=Form.Detail.new()
	var side:=i<0
	var a:=0.223*(i-5) if not side else 0.0
	var length:=381.0 if side else 615-55*absf(sin(a))+24*cos(2.4*i)
	for k in 195:
		var t:=1-k/194.0
		var radius:=1.0-0.96*smoothstep(0.73+0.08*sin(i),1.006,t)
		var flare:=smoothstep(0,0.53,t)
		for j in 84:
			var th:=TAU*j/84
			var u:=sin(th)
			var v:=cos(th)
			var w:=(12.5 if side else 17.5)*(1+0.39*flare)*radius
			var xx:=w*u
			var zz:=(9.0+3*flare)*v*radius
			var p:=Vector3(sin(a)*(36*flare-zz)+xx*cos(a),-length*t,-(91*flare-zz)*cos(a)+xx*sin(a)-63*absf(sin(a))*flare)
			if side:
				p=Vector3(xx-23*sin(t*PI*1.17)+13*sin(t*TAU)-16*t,-length*t,53*flare+zz+41*t-18*bell(t/0.15))
				p.x+=26*bell((t-0.64)/0.21)+30*smoothstep(0.82,1.0,t)
			else:
				p.x+=t*t*(31*sin(a*2)+12*sin(t*6+i*0.45))
				p.z-=18*sin(t*PI)*flare
			p.z+=9*sin(t*5+i)*t*t
			var pigment:=HAIR.lerp(DARK,clampf(0.09+0.27*pow(absf(u),6)+0.13*sin(7*u+i)+0.20*t,0.0,0.8))
			g.pos.append(p*0.001)
			g.tint.append(Color(pigment.lerp(Color("a9edff"),0.42*bell((t-0.75-0.08*u)/0.08)),lerpf(0.79,0.18,smoothstep(0.74,1.0,t))))
	g.grid(0,84,true,true)
	return g.finish()


# In the spine's coordinate system. The nape continues up into the skull.
# The elliptical stations narrow gently below the jaw and flare into the
# sternocleidomastoid attachments behind the shirt stand.
const NECK:=[[475,71,74,7],[487,60,72,10],[496,54,65,8],[504,50,57,6],
	[518,45,49,3],[538,40.5,44,1],[553,39,42,0],[576,40,42,-0.5],
	[599,44,44,-1],[612,43,41,-2],[632,32,32,-1]]

static func neckline(x:float,y:float)->float:
	var s:=Form._section(NECK,y)
	return s.z+s.y*sqrt(maxf(0.0,1-pow(x/s.x,2)))

static func hollow(y:float,front:float)->float:
	return 42.0*smoothstep(482.0,528.0,y)*pow(maxf(0,front),1.8)

static func neck_skin(x:float,y:float,front:float)->Color:
	var band:=absf(x)-lerpf(11.0,39.0,smoothstep(490,584,y))
	var sinew:=bell(band/5.4)*bell((y-525)/34)
	var shadow:=smoothstep(533.0,580.0,y+0.42*absf(x))
	var occlusion:=0.12*bell((y-500.0)/13.0)+0.16*sinew+0.56*shadow
	var tone:=SKIN.lerp(Color("b8665d"),clampf(occlusion*(0.68+0.26*front),0,0.69))
	return Color(tone,0.55)

static func neck_mesh()->ArrayMesh:
	var g:=Form.Detail.new()
	for i in 49:
		var y:=lerpf(475.0,632.0,i/48.0)
		var r:=Form._section(NECK,y)
		for j in 80:
			var a:=j*TAU/80
			var x:=r.x*sin(a)
			var f:=cos(a)
			var z:=r.z+f*r.y
			var line:=absf(x)-lerpf(11.0,39.0,smoothstep(490,584,y))
			z+=1.25*maxf(f,0)*bell(line/7.0)*bell((y-540)/38.0)
			g.pos.append(Vector3(x,y,z)*0.001)
			g.tint.append(neck_skin(x,y,f))
	g.grid(0,80,true,true)
	return g.finish()

# The shirt curves around the nape and crests at the rear. Both collar tips
# turn down and out across the chest. The neckline closes under the knot.
static func collar(g:Form.Detail,cotton:Color,grad:bool,shirt:bool)->void:
	var base:=g.pos.size()
	for i in 15:
		var t:=i/14.0
		for j in 65:
			var a:=lerpf(0.54,TAU-0.54,j/64.0)
			var f:=cos(a)
			var y:=lerpf(500.0-6*f,541.0-6*f-22.0*smoothstep(0.18,0.8,f),t)
			var r:=Form._section(NECK,y)
			var roll:=9.0+11*(1-t)+1.4*bell((t-0.87)/0.10)
			var pt:=Vector3((r.x+roll)*sin(a),y,r.z+(r.y+roll)*f)
			g.pos.append(pt*0.001)
			g.tint.append(Color(cotton.darkened(0.19*(1-t)+0.09*bell((t-0.77)/0.08)),0.54))
	g.grid(base,65,false)
	# Triangular opening. The top blends into the same surface as the neck.
	base=g.pos.size()
	var bottom:=427.0 if grad else (463.0 if shirt else 482.0)
	for i in 30:
		var t:=i/29.0
		var y:=lerpf(bottom,511,t)
		var half_width:=lerpf(0.3,42.0 if grad else 34.0,t)
		for j in 25:
			var x:=half_width*(j/12.0-1.0)
			var depth0:=depth(COAT,x,y)+9.0
			var z:=lerpf(depth0+1.0,neckline(x,y)-0.7,smoothstep(491,511,y))
			g.pos.append(Vector3(x,y,z)*0.001)
			g.tint.append(Color(neck_skin(x,y,1.0),0.08))
	g.grid(base,25,false)
	for sd:float in [-1,1]:
		base=g.pos.size()
		# Fold the fabric around the neck in closed sections. A second face
		# also covers the reverse when seen across the far shoulder.
		for i in 32:
			var t:=i/31.0
			for j in 40:
				var back:=j>=20
				var u:float=(39-j if back else j)/19.0
				if sd<0:u=1.0-u
				var inside:=Vector2(14,444) if grad else Vector2(12,466)
				if shirt and not grad:inside=Vector2(10,473)
				var corner:=Vector2(61,422 if grad else 430)
				var throat:=Vector2(25,511) if grad else Vector2(1.0,492)
				if shirt and not grad:throat=Vector2(18,502)
				var top:=throat.lerp(Vector2(50,538),u)
				top.x+=6.0*sin(PI*u)
				var p:=inside.lerp(corner,u).lerp(top,t)
				p.x+=7*u*bell((t-0.73)/0.19)
				var z:=maxf(depth(COAT,p.x,p.y)+17.0,neckline(p.x,p.y)+7.5)
				z=lerpf(z,14.0,smoothstep(518.0,541.0,p.y)*u)
				z+=sin(PI*u)*(4.0+1.8*t)
				if back:
					z-=lerpf(3.0,17.0,smoothstep(0.12,0.6,t))
					p.y+=1.9-4.0*t
					p.x-=1.6
				g.pos.append(Vector3(sd*p.x,p.y,z)*0.001)
				var crease:=0.16*pow(absf(u*2-1),12)+0.13*t*t
				g.tint.append(Color(cotton.lightened(0.13).darkened(0.24 if back else crease),0.44))
		g.grid(base,40,true,true)

static func drape(x:float,y:float)->float:
	# One continuous cloth surface for jacket, pleats, lapels and tie.
	var u:=absf(x)
	var fall:=1.0-smoothstep(73.0,161.0,u)
	var profile:=bell((y-322.0)/(71.0 if y<322.0 else 96.0))
	var ease:=40.0+19.0*bell((u-73.0)/46.0)
	var tension:=y-224.0-u*0.32
	var fold:=3.3*bell((tension-8.0)/9.0)-2.4*bell(tension/7.0)
	return (profile*ease+fold*smoothstep(9.0,79.0,u))*fall

static func cut(g:Form.Detail,points:Array,col:Color,layer:float)->void:
	var base:=g.pos.size()
	for i in 53:
		var t:=i/52.0
		for j in 25:
			var u:=j/24.0
			var p:Vector2=points[0].lerp(points[2],t).lerp(points[1].lerp(points[3],t),u)
			g.pos.append(0.001*Vector3(p.x,p.y,depth(COAT,p.x,p.y)+layer+sin(PI*u)*1.9))
			g.tint.append(col.darkened(0.17*pow(absf(2*u-1),8)))
	g.grid(base,25,false)

static func flap(g:Form.Detail,sd:float,a:Vector2,b:Vector2,c:Vector2,d:Vector2,col:Color,layer:float)->void:
	var sign2:=Vector2(sd,1)
	cut(g,[a,b,c,d] if sd>0 else [b*sign2,a*sign2,d*sign2,c*sign2],col,layer)

static func tailoring(p:Dictionary,grad:bool,shirt:bool)->void:
	var g:=Form.Detail.new()
	var k:=MeshKit.new()
	var outer:=Color("263a48") if grad else NAVY
	var edge:=Color("395461") if grad else Color("40475f")
	var cotton:=Color("f9f1e7") if grad else Color("e1edf5")
	var fastener:=Color("c7d4d5") if grad else GOLD
	var suit:=cotton if shirt else outer
	loft(g,([[7,147,104,0]]+COAT.slice(1)) if shirt else COAT,suit,84 if shirt else 150,84 if shirt else 136,"coat")
	if not shirt:
		cut(g,[Vector2(-3,245),Vector2(3,245),Vector2(-55,482),Vector2(55,482)],cotton,5)
	collar(g,cotton,grad,shirt)
	for sd:float in [-1.0,1.0]:
		if not shirt:
			flap(g,sd,Vector2(0,243),Vector2(27,273),Vector2(58,499),Vector2(120,413),edge,9)
			flap(g,sd,Vector2(53,435),Vector2(113,434),Vector2(58,513),Vector2(76,504),edge.lightened(0.05),10)
			stroke(k,COAT,[[62,65,1],[76,67,1],[91,70,1],[103,73,1],[115,77,1]],edge,4,4,sd)
			stroke(k,COAT,[[65,61,0.5],[83,64,1],[104,69,1],[116,73,0.5]],MATTE,1.6,5,sd)
		if grad:
			stroke(k,COAT,[[0.1,438,1],[6,447,1],[11,457,1],[16,470,1],[23,486,1],[27,496,0.4]],GOLD,1.35,14,sd)
	if grad:
		k.sphere(MeshKit.t(Vector3(0,0.436,(depth(COAT,0,436)+18.0)*0.001)),0.006,16,12,GOLD,Vector3(0.77,1.2,0.5))
	var seam_col:=cotton.darkened(0.22) if shirt else MATTE
	var top:=412 if shirt else 239
	cut(g,[Vector2(1,12),Vector2(4,12),Vector2(1,top),Vector2(4,top)],seam_col,5.5)
	for y:float in ([66.0,123.0,180.0,237.0,294.0,351.0,408.0] if shirt else [78.0,160.0,234.0]):
		var pivot:=Vector3(8,y,depth(COAT,8,y)+5)*0.001
		var radius:=0.0059 if shirt else 0.009
		k.sphere(MeshKit.t(pivot),radius,20,14,seam_col,Vector3(1,1,0.5))
		k.sphere(MeshKit.t(pivot+Vector3(0,0,0.003)),radius*0.78,24,16,cotton.lightened(0.2) if shirt else fastener,Vector3(1,1,0.6))
	p.spine=g.finish(k.commit())
	if not grad and not shirt:
		g=Form.Detail.new()
		var tie:=[]
		for row:Array in [[-211,2],[-185,21],[-161,20],[-136,18],[-111,16],[-85,15],[-60,12],[-40,11],[-12,10],[-8,13],[10,18],[21,19],[29,14],[32,2]]:
			var y:float=row[0]
			tie.append([y-18,row[1],6 if y< -12 else 10,depth(COAT,0,461+y)-102+17])
		loft(g,tie,Color("232344"),44,60)
		p.dg_tie=g.finish()
	g=Form.Detail.new()
	if not shirt:
		loft(g,[[-144,200,146,0],[-106,193,143,0],[-47,171,126,0],[-14,153,107,0]],outer,140,56,"hem")
		p.dg_hem=g.finish()
	else:
		# Trunk and waist use different bones. Overlap the belt under the
		# trouser rise to keep the stitch closed in a guard pose.
		loft(g,[[-87,124,79,0],[-67,150,101,0],[-32,169,122,0],[62,163,120,0],[108,151,111,0]],Color("202138"),68,38)
		loft(g,[[77,166,124,0],[81,168,126,0],[107,163,122,0],[112,158,117,0]],Color("51332b") if grad else Color("22253a"),72,15)
		var buckle:=MeshKit.new()
		buckle.box(MeshKit.t(Vector3(0,0.094,0.127)),Vector3(0.048,0.032,0.008),fastener)
		buckle.box(MeshKit.t(Vector3(0,0.094,0.132)),Vector3(0.036,0.020,0.005),Color("453232"))
		p.hips=g.finish(buckle.commit())
	for side:String in ["l","r"]:
		var sd:=1.0 if side=="l" else -1.0
		g=Form.Detail.new()
		loft(g,[[-340,23,25,0],[-318,38,38,0],[-282,39,40,2],[-218,39,41,2],[-123,42,44,2],[-48,45,47,0],[0,44,46,0],[20,39,40,0],[36,24,29,0],[42,4,11,0]],suit,68 if shirt else 128,76 if shirt else 162,"arm",sd)
		p["sh_"+side]=g.finish()
		g=Form.Detail.new()
		if shirt:
			loft(g,[[-279,21,23,1],[-237,24,25,1],[-180,29,31,1],[-105,35,36,2],[-59,33,34,2],[13,30,31,0]],SKIN,64,60)
			var stop:=-76.0 if grad else -122.0
			loft(g,[[stop,42,42,1],[stop+8,43,44,1],[stop+27,42,43,1],[stop+30,39,40,2],[-20,40,41,1],[15,35,36,0]],suit,72,58,"arm",sd)
			loft(g,[[stop,42,43,1],[stop+3,43,44,1],[stop+21,43,44,1],[stop+24,42,43,1]],suit.darkened(0.085),68,12)
		else:
			loft(g,[[-248,35,37,0],[-220,36,37,0],[-152,38,39,2],[-83,42,43,3],[-40,41,42,3],[0,39,39,2],[18,34,34,0]],suit,128,153,"arm",sd)
			loft(g,[[-263,30,30,0],[-254,32,32,0],[-237,32,32,0]],cotton,56,12)
		p["el_"+side]=g.finish()

static func uniform(p:Dictionary)->void:
	tailoring(p,false,false)
	var g:=Form.Detail.new()

	loft(g,[[-84,151,99,0],[-42,162,114,0],[61,147,107,0],[99,129,88,0]],MATTE,88,56)
	p.hips=g.finish()
	for side:String in ["l","r"]:
		var sd:=1.0 if side=="l" else -1.0
		g=Form.Detail.new()
		loft(g,[[-486,42,41,2],[-456,54,60,4],[-396,60,64,4],[-294,71,72,1],[-189,81,87,-4],[-86,88,98,-6],[7,78,90,-4],[64,51,61,0]],Color("1e2036"),156,196,"leg",sd)
		p["hip_"+side]=g.finish()
		g=Form.Detail.new()
		loft(g,[[-407,57,62,1],[-388,60,65,-3],[-361,55,59,0],[-223,54,65,-8],[-142,62,71,-12],[-41,56,59,1],[0,55,60,4],[32,44,42,3]],Color("1e2036"),156,192,"leg",sd)
		loft(g,[[-453,60,133,60],[-441,64,136,60],[-432,63,135,60]],Color("261d23"),94,16)
		loft(g,[[-434,62,134,59],[-409,63,131,58],[-397,60,118,49],[-374,52,69,5],[-363,50,59,0]],Color("764237"),124,85)
		loft(g,[[-413,60,33,115],[-400,61,33,111],[-388,51,24,98],[-381,40,12,90]],Color("9e5940"),70,23)
		p["kn_"+side]=g.finish()

static func parts(shoko:=false) -> Dictionary:
	var p:={"head":face(shoko),"crown":bob() if shoko else crown()}
	if not shoko:
		p.neck=neck_mesh()
		p.dg_hair_side=lock(-1)
		for i in TAILS:p["dg_hair_back%d"%i]=lock(i)
	for side:String in ["l","r"]:
		for state:String in ["open","fist"]:
			var m:=Form._hand(side=="r",state=="fist")
			var a:=m.surface_get_arrays(0)
			var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var colors:PackedColorArray=a[Mesh.ARRAY_COLOR]
			for j in v.size():
				v[j].y+=0.005
				if colors[j].g<0.43: colors[j]=Color("dea8a0")
			a[Mesh.ARRAY_VERTEX]=v
			a[Mesh.ARRAY_COLOR]=colors
			var hand:=ArrayMesh.new()
			hand.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
			p["hand_%s_%s"%[side,state]]=hand
	if shoko:
		student(p)
		return p
	uniform(p)
	var blade:=MeshKit.character()
	Rig._katana(blade,Color("e0f2ff"),Color("413741"),Color("843237"),0.91)
	p.weapon=blade.commit()
	var sheath:=MeshKit.character()
	var point:=Vector3(0.187,0.08,0.13)
	var dir:=Vector3(0.23,-0.33,-0.92).normalized()
	Rig._seg(sheath,point,point+dir*0.95,0.023,0.016,16,Color("502d31"))
	for f:float in [0.0,0.055,0.906]:
		Rig._seg(sheath,point+dir*f,point+dir*(f+0.023),0.024,0.024,16,GOLD if f==0 else Color("392036"))
	p.sheath=sheath.commit()
	return p

# Bob with a part over the right eye and underturned tips at the jaw.
static func bob() -> ArrayMesh:
	var g:=Form.Detail.new()
	var auburn:=Color("6e3834")
	var shadow:=Color("361f24")
	for i in 217:
		var t:=float(i)/216
		for j in 448:
			var a:=TAU*j/448
			var u:=sin(a)
			var f:=cos(a)
			var cut:=smoothstep(0.51,0.635,f)
			var low:=lerpf(18+6*pow(sin(10*a),2),155-28*u+35*bell((u+0.31)/0.24),cut)
			var y:=lerpf(low,257.99,1-pow(1-t,1.65))
			var r:=sqrt(maxf(0,1-pow(maxf(0,y-153)/105,2)))*(1.0-0.15*bell((y-13)/46))
			var ridge:=1.4*sin(21*a+3*t)+0.4*sin(a*46+t)
			var x:=u*(104+ridge)*r
			var z:=f*(116+ridge)*r-6
			var c:=auburn.lerp(shadow,0.35*(1-t)+0.36*pow(absf(sin(11*a+1.4*t)),12))
			c=c.lerp(Color("be7963"),0.44*bell((y-191-9*cos(6*a))/6)*pow(sin(a*7.0),4))
			g.pos.append(Vector3(x,y,z)*0.001)
			g.tint.append(c)
	g.grid(0,448)
	for i in 8:
		var start:=g.pos.size()
		for j in 97:
			var t:=float(j)/96
			var x:float=lerpf([18,52,76,86,88,-80,-84,-87][i],-36+3*i,t)+sin(t*PI)*([0.0,9.0,13.0,38.0,49.0,-21.0,-24.0,-22.0][i] as float)
			var y:float=lerpf([131,126,122,87,22,102,48,20][i],227,t)
			for n in 48:
				var a:=TAU*n/48
				var xx:=x+sin(a)*(10+2*i%3)*smoothstep(-0.06,0.26,t)
				var z:=119*sqrt(maxf(0.035,1-pow(xx/107,2)-pow(maxf(y-152,0)/115,2)))+cos(a)*3-i*1.05-31*smoothstep(0.52,0.99,t)-15*bell((y-30)/55)
				var c:=auburn.lerp(shadow,0.24+0.54*pow(sin(a),8))
				g.pos.append(Vector3(xx,y,z)*0.001)
				g.tint.append(c.lerp(Color("c18066"),bell((t-0.53)/0.045)*0.38*pow(cos(a),6)))
		g.grid(start,48,true,true)
	return g.finish()

static func student(p:Dictionary) -> void:
	var g:=Form.Detail.new()
	var k:=MeshKit.new()
	var cloth:=Color("22253f")
	loft(g,COAT,cloth,178,151,"coat")
	loft(g,[[455,102,94,0],[480,100,97,4],[508,107,98,3],[528,103,94,1],[532,101,90,0]],cloth,128,54,"coat")
	stroke(k,COAT,[[-36,500,0.85],[47,452,1],[110,407,1.0],[110,330,1],[92,196,1],[88,78,0.8]],INK,1.65,3)
	for y:float in [168,307,406,510]:
		var x:=89.0 if y<200 else 110.0
		if y>500:x=73
		var at:=Vector3(x,y,depth(COAT,x,y)+6 if y<500 else 91.0)*0.001
		k.sphere(MeshKit.t(at),0.011,28,17,GOLD,Vector3(1,1,0.45))
		k.sphere(MeshKit.t(at+Vector3(0,0,0.005)),0.0057,24,12,Color("836338"),Vector3(1,1,0.36))
	p.spine=g.finish(k.commit())
	g=Form.Detail.new()
	loft(g,[[-130,177,132,0],[-61,178,141,0],[16,159,124,0],[75,148,103,0]],cloth,90,49)
	p.hips=g.finish()
	g=Form.Detail.new()
	loft(g,[[-295,224,165,0],[-271,219,159,0],[-118,195,153,0],[-46,183,141,0],[0,165,132,0]],cloth,147,75,"coat")
	p.dg_skirt=g.finish()
	for side:String in ["l","r"]:
		var sd:=1.0 if side=="l" else -1.0
		g=Form.Detail.new()
		loft(g,[[-340,32,34,0],[-305,54,55,0],[-241,57,54,2],[-110,65,65,1],[-20,65,69,0],[23,54,52,0],[50,5,9,0]],cloth,128,155,"arm",sd)
		p["sh_"+side]=g.finish()
		g=Form.Detail.new()
		loft(g,[[-254,44,43,0],[-215,46,45,0],[-90,54,57,4],[-28,52,49,1],[18,42,40,0]],cloth,128,149,"arm",sd)
		p["el_"+side]=g.finish()
		g=Form.Detail.new()
		loft(g,[[-481,41,40,1],[-445,55,54,4],[-365,60,62,2],[-229,78,84,1],[-118,90,99,-5],[-16,90,105,-6],[56,59,72,0]],Color("2d2936"),133,160)
		p["hip_"+side]=g.finish()
		g=Form.Detail.new()
		loft(g,[[-399,34,37,0],[-355,35,38,-4],[-287,40,48,-8],[-157,54,66,-11],[-93,55,63,-9],[-36,48,54,1],[6,50,53,3],[29,40,39,1]],Color("302c38"),128,152)
		loft(g,[[-453,61,130,55],[-439,63,131,55],[-431,61,130,56]],Color("201d29"),96,16)
		loft(g,[[-434,61,132,56],[-410,62,129,57],[-393,55,110,40],[-376,45,61,4],[-366,43,53,0]],Color("533132"),118,81)
		p["kn_"+side]=g.finish()

# A swept pinna in millimetres. Positive u points towards the back of the
# head. The fold into the underside shares the outer rim with the front.
static func auricle(g:Form.Detail,side:float) -> void:
	const N:=192
	const STEPS:=132
	var base:=g.pos.size()
	for i in STEPS+1:
		var angle:=lerpf(0.0003,PI*0.5,i/103.0) if i<=103 else lerpf(PI*0.5,PI-0.0003,(i-103.0)/29.0)
		var r:=sin(angle)
		for j in N:
			var a:float=-side*TAU*j/N
			var v:=r*sin(a)
			var u:=r*cos(a)
			var y:=v*30.8
			var x:=u*(17.5+2.3*v-1.9*bell((v+0.59)/0.21))+4.9*v
			var outer:=smoothstep(-0.88,-0.42,v)*(1.0-0.67*smoothstep(0.57,0.97,-u))
			var rim:=bell((r-0.844)/0.127)*outer
			var groove:=bell((r-0.718)/0.032)*outer
			var lobe:=bell((v+0.71)/0.29)*bell((u+0.06)/0.5)
			var bowl:=bell((u+0.14)/0.39)*bell((v+0.15)/0.35)
			# Antihelix bows around the concha and forks into two crura.
			var line:float=0.095+0.37*bell((v-0.018)/0.229)-0.088*bell((v+0.48)/0.12)
			var stem:=bell((u-line)/0.143)*smoothstep(-0.57,-0.39,v)*(1.0-smoothstep(0.13,0.31,v))
			var fork:=bell((v-0.272+0.31*u+0.16*u*u)/0.10)*smoothstep(-0.53,-0.29,u)*(1.0-smoothstep(0.21,0.45,u))
			var upper:=bell((u-0.22+1.04*(v-0.23))/0.129)*smoothstep(0.15,0.27,v)*(1-smoothstep(0.5,0.66,v))
			var ridge:=maxf(stem,maxf(upper,fork))
			var tragus:=bell((u+0.55)/0.20)*bell((v+0.16)/0.19)
			var notch:=bell((u+0.30)/0.145)*bell((v+0.21)/0.174)
			var linework:=bell((u-line+0.158)/0.052)*smoothstep(-0.53,-0.38,v)*(1-smoothstep(0.04,0.19,v))
			var hook:=bell((v-0.173+0.33*u+0.21*u*u)/0.034)*smoothstep(-0.5,-0.36,u)*(1-smoothstep(0.07,0.3,u))
			var crus:=bell((v-0.381+0.27*u-0.19*u*u)/0.027)*smoothstep(-0.45,-0.26,u)*(1-smoothstep(0.37,0.52,u))
			var fold:=bell((v+0.14+0.25*u+2.4*(u+0.25)*(u+0.25))/0.035)*smoothstep(-0.6,-0.46,u)*(1-smoothstep(-0.14,0.05,u))
			var shade:=Color("ffdcca")
			var h:=7.1*cos(angle)
			if i<=103:
				h+=smoothstep(0,0.18,cos(angle))*(4.4*rim-1.3*groove+3.26*ridge+3.25*tragus-0.56*crus-0.7*fold+2.7*lobe-4.1*bowl-1.2*notch)
				var occlusion:=clampf(0.48*bowl+0.33*notch+0.18*(1-r)-0.21*ridge-0.20*tragus+0.14*groove,0,1)
				shade=shade.lerp(Color("b36f63"),occlusion)
				shade=shade.lerp(Color("623b3a"),clampf(0.66*crus+0.57*fold+0.78*groove+0.92*linework+0.86*hook+0.24*notch+0.48*bell((r-0.963)/0.019)*outer,0,0.85))
				shade=shade.lerp(Color("fff1e1"),0.44*rim+0.24*ridge)
			else:
				h*=1.42
				shade=shade.darkened(0.10)
			var pos:=Vector3(side*(88.6+0.48*x+0.877*h),98.2+y,8.5-0.877*x+0.48*h)
			g.pos.append(pos*0.001)
			g.tint.append(Color(shade,0.245))
	g.grid(base,N,true,true)

