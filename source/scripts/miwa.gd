extends RefCounted
## Miwa. Dimensions in millimetres in the shared armature's local frames.
## The crown and free lengths are siblings of the face, never part of a coat.
const Form=preload("res://scripts/uro_form.gd")
const SKIN=Color("ffdfcb")
const NAVY=Color("24273f")
const EDGE=Color("393e5a")
const WHITE=Color("faf5ef")
const HAIR=Color("81bfdf")
const DARK=Color("41638f")
const INK=Color("231c32",0)
const MATTE=Color("202038")
const GOLD=Color("e2be70")
const FACE=[[4,4,7,68],[16,27,32,46],[40,53,55,34],[67,72,77,18],[94,82,90,8],[124,85,94,4],[158,86,93,1],[195,75,83,0],[226,51,58,0],[237,24,29,0],[240,2,4,0]]
const COAT=[[-45,159,110,0],[12,154,108,0],[85,140,101,0],[157,133,98,0],[190,134,101,0],[275,151,119,4],[352,172,130,3],[418,179,114,0],[463,202,93,0],[489,184,83,0],[514,102,77,0],[528,63,65,0]]
const TAILS=11

static func spec() -> Dictionary:
	var ds:=[]
	for i in TAILS:
		var a:float=(i-5)*0.223
		ds.append(["hair_back%d"%i,"head",Vector3(0.091*sin(a),0.155,-0.087*cos(a)),Vector3.ZERO,0.82,2.0+0.12*cos(i),0.71,26.0,0.009])
	ds.append(["hair_side","head",Vector3(-0.082,0.155,0.055),Vector3.ZERO,0.48,2.45,0.62,20.0,0.008])
	ds.append(["tie","spine",Vector3(0,0.461,0.116),Vector3.ZERO,0.58,3.1,0.62,14.0,0.006])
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
		for j in n:
			var a:=TAU*j/n
			var f:=cos(a)
			var x:=sin(a)
			var yy:=y
			var shift:=0.0
			var z:=r.z+f*r.y
			var c:=col
			match mode:
				"face":
					var nose:=bell(x*r.x/8)*bell((y-75)/12)
					z+=maxf(f,0)*nose*6.8
					c=col.lerp(Color("f49b96"),0.17*bell((absf(x)*r.x-50)/19)*bell((y-77)/11)*maxf(f,0))
				"coat","hem","arm","leg":
					var fold:=0.0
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
					c=col.lerp(EDGE,shine).darkened(0.18*seam+0.055*maxf(0,-pleat))
			g.pos.append(Vector3(x*r.x+shift,yy,z)*0.001)
			g.tint.append(c)
	g.grid(base,n,true,true)

static func depth(rows:Array,x:float,y:float) -> float:
	var s:=Form._section(rows,y)
	return s.z+s.y*sqrt(maxf(0.0,1-pow(x/s.x,2)))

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

static func face() -> ArrayMesh:
	var g:=Form.Detail.new()
	loft(g,FACE,SKIN,192,156,"face")
	var k:=MeshKit.new()
	for sd:float in [-1.0,1.0]:
		k.sphere(MeshKit.t(Vector3(sd*0.081,0.082,0.006)),0.018,30,22,SKIN,Vector3(0.63,1.64,0.95))
		k.sphere(MeshKit.t(Vector3(sd*0.087,0.082,0.013)),0.010,24,18,Color("d79987"),Vector3(0.64,1.84,0.86))
		# Curved eye patch follows the cheek. Iris, limbal ring and reflected
		# light are sampled on the patch itself, keeping its side profile thin.
		var base:=g.pos.size()
		for i in 57:
			for j in 97:
				var u:=j/48.0-1.0
				var x:=sd*33.5+u*20
				var h:=sqrt(maxf(0.0001,1-u*u))
				var v:=i/56.0
				var y:=101.0+u*sd*2.6+h*lerpf(-12.6,15.8,v)
				var z:=depth(FACE,x,y)+2.4+2*h*sin(v*PI)
				var iris:=Vector2((x-sd*31)/12.1,(y-103)/14.0)
				var hue:=Color("fffbfa")
				if iris.length()<1:
					hue=Color("8ba8ce").lerp(Color("242441"),smoothstep(-0.85,0.31,iris.y))
					if iris.length()>0.87 or (iris*Vector2(1.9,1.4)).length()<1: hue=Color("201c36")
					if iris.distance_to(Vector2(-0.38,0.42))<0.18 or iris.distance_to(Vector2(0.46,-0.42))<0.095: hue=Color.WHITE
				if v>0.87 or v<0.042: hue=Color("302336")
				g.pos.append(Vector3(x,y,z)*0.001)
				g.tint.append(Color(hue,0))
		g.grid(base,97,false)
		stroke(k,FACE,[[13,100,0.12],[18,109,0.62],[24,113,0.86],[34,115,0.9],[44,114,1.1],[51,109,1.18],[58,114,0.05]],INK,2.5,4,sd)
		stroke(k,FACE,[[48,111,1],[54,119,0.07]],INK,1.1,4,sd)
		stroke(k,FACE,[[12,129,0.16],[23,133,1],[40,137,0.84],[54,135,0.08]],Color("43516a",0),1.9,3,sd)
	stroke(k,FACE,[[-15,45,0.1],[-8,43.5,0.85],[0,43,1],[8,43.7,0.8],[15,45,0.09]],Color("854e50",0),1.05)
	stroke(k,FACE,[[-5,72,0.3],[-1,69,1],[3,70,0.08]],Color("bc806b",0),0.92,8)
	loft(g,[[-56,47,46,0],[8,43,43,0],[64,46,43,0]],SKIN,54,24)
	return g.finish(k.commit())

static func crown() -> ArrayMesh:
	var g:=Form.Detail.new()
	# Cut the fringe into an ascending line towards the visible ear.
	for i in 125:
		for j in 288:
			var a:=TAU*j/288
			var x:=sin(a)
			var z:=cos(a)
			var cut:=smoothstep(0.51,0.62,z)
			var lip:=lerpf(61.0,147.0+19*x+4*sin(14*a)+6*pow(absf(sin(10*a)),18),cut)
			if x>0.72: lip+=23*bell((z-0.16)/0.26)
			var angle:=lerpf(acos(clampf((lip-142)/116,-1,1)),0.006,i/124.0)
			var ridge:=sin(28*a+angle)*1.1+0.47*cos(65*a+angle)
			var radius:=sin(angle)*(1+0.09*maxf(angle-1.45,0))
			var pt:=Vector3((98+ridge)*radius*x,142+116*cos(angle),(110+ridge)*radius*z-2)
			var col:=HAIR.lerp(DARK,0.1+0.25*pow(sin(14*a+0.4),8)+0.24*maxf(0,angle-1.38))
			var specular:=bell((angle-0.95-0.069*sin(6*a))/0.10)*smoothstep(-0.3,0.4,z)
			g.pos.append(pt*0.001)
			g.tint.append(col.lerp(Color("ccf1ff"),specular*0.67))
	g.grid(0,288)
	# Separate tapered locks trace the fringe, with a short lock by the ear.
	for j in range(-4,5):
		var b:=g.pos.size()
		var x:=float(j)*17.8
		var low:=147+0.29*x+4*sin(j*1.7)
		if j==4: low=84.0
		for i in 69:
			var t:=i/68.0
			var y:=lerpf(low,228,t)
			var w:=12.3*(0.68+0.32*smoothstep(0,0.08,t))*(1-0.55*t)
			var cx:=x*(1-0.48*t*t)+14*t
			for l in 32:
				var a:=TAU*l/32
				var xx:=cx+w*sin(a)
				var yy:=y+sin(a)*2.6*(1-t)
				var zz:=113*sqrt(maxf(0.015,1-pow(xx/103,2)-pow((maxf(135,yy)-141)/121,2)))+cos(a)*4
				g.pos.append(Vector3(xx,yy,zz)*0.001)
				g.tint.append(HAIR.lerp(DARK,0.38*pow(absf(sin(a)),12)+0.21*(1-t)).lerp(Color("def8ff"),0.48*bell((yy-211-3*sin(xx*0.22))/7)))
		g.grid(b,32,true,true)
	return g.finish()

static func lock(i:int) -> ArrayMesh:
	var g:=Form.Detail.new()
	var side:=i<0
	var a:=0.223*(i-5) if not side else 0.0
	var length:=399.0 if side else 615-55*absf(sin(a))+24*cos(2.4*i)
	for k in 153:
		var t:=1-k/152.0
		var radius:=1.0-0.96*smoothstep(0.83+0.06*sin(i),1.006,t)
		var flare:=smoothstep(0,0.53,t)
		for j in 60:
			var th:=TAU*j/60
			var u:=sin(th)
			var v:=cos(th)
			var w:=(20.0 if side else 16.8)*(1+0.44*flare)*radius
			var xx:=w*u
			var zz:=(9.0+3*flare)*v*radius
			var p:=Vector3(sin(a)*(36*flare-zz)+xx*cos(a),-length*t,-(91*flare-zz)*cos(a)+xx*sin(a)-63*absf(sin(a))*flare)
			if side:
				p=Vector3(-9*flare+xx+25*t*t,-length*t,59*flare+zz+30*t)
			p.z+=9*sin(t*5+i)*t*t
			var pigment:=HAIR.lerp(DARK,clampf(0.09+0.27*pow(absf(u),6)+0.13*sin(7*u+i)+0.20*t,0.0,0.8))
			g.pos.append(p*0.001)
			g.tint.append(pigment)
	g.grid(0,60,true,true)
	return g.finish()


# Follow the fitted jacket instead of drawing lapels on a flat card.
static func panel(g:Form.Detail,a:Vector2,b:Vector2,c:Vector2,d:Vector2,col:Color,layer:float) -> void:
	var offset:=g.pos.size()
	for i in 53:
		var t:=i/52.0
		for j in 25:
			var u:=j/24.0
			var p:=a.lerp(c,t).lerp(b.lerp(d,t),u)
			g.pos.append(0.001*Vector3(p.x,p.y,depth(COAT,p.x,p.y)+layer+sin(PI*u)*2))
			g.tint.append(col.darkened(0.18*pow(absf(2*u-1),8)))
	g.grid(offset,25,false)

static func uniform(p:Dictionary) -> void:
	var g:=Form.Detail.new()
	var k:=MeshKit.new()
	loft(g,COAT,NAVY,168,144,"coat")
	panel(g,Vector2(-4,314),Vector2(4,314),Vector2(-65,515),Vector2(65,515),WHITE,5)
	for sd:float in [-1.0,1.0]:
		var a:=Vector2(0,324)
		var b:=Vector2(sd*36,356)
		var c:=Vector2(sd*69,510)
		var d:=Vector2(sd*119,445)
		var e:=Vector2(sd*3,474)
		var f:=Vector2(sd*53,432)
		if sd<0:
			panel(g,b,a,d,c,EDGE,9)
			panel(g,f,e,Vector2(-66,533),Vector2(-4,491),WHITE,12)
		else:
			panel(g,a,b,c,d,EDGE,9)
			panel(g,e,f,Vector2(4,491),Vector2(66,533),WHITE,12)
		stroke(k,COAT,[[62,68,1],[76,70,1],[91,72,1],[103,75,1],[115,77,1]],MATTE,4,4,sd)
	stroke(k,COAT,[[4,7,0.4],[4,88,1],[4,160,1],[4,198,1],[4,275,1],[4,326,0.6]],INK,1.3,3)
	for y:float in [79.0,172.0,262.0]:
		var pivot:=Vector3(9,y,depth(COAT,9,y)+5)*0.001
		k.sphere(MeshKit.t(pivot),0.011,24,16,MATTE,Vector3(1,1,0.55))
		k.sphere(MeshKit.t(pivot+Vector3(0,0,0.004)),0.008,24,16,GOLD,Vector3(1,1,0.68))
	p.spine=g.finish(k.commit())
	g=Form.Detail.new()
	loft(g,[[-163,13,6,24],[-134,24,6,23],[-41,10,6,10],[-24,8,6,4],[-22,18,10,4],[1,22,10,-3],[15,8,5,-11]],Color("171831"),48,55)
	p.dg_tie=g.finish()
	g=Form.Detail.new()
	loft(g,[[-173,203,145,0],[-135,196,139,0],[-45,166,117,0],[-14,149,104,0]],Color("30334d"),140,56,"hem")
	p.dg_hem=g.finish()
	g=Form.Detail.new()
	loft(g,[[-84,151,99,0],[-42,162,114,0],[61,147,107,0],[99,129,88,0]],MATTE,88,56)
	p.hips=g.finish()
	for side:String in ["l","r"]:
		var sd:=1.0 if side=="l" else -1.0
		g=Form.Detail.new()
		loft(g,[[-341,34,33,1],[-313,50,53,0],[-261,54,56,3],[-128,62,66,4],[-40,67,67,0],[5,65,67,0],[32,49,51,0],[48,9,21,0]],NAVY,96,120,"arm",sd)
		p["sh_"+side]=g.finish()
		g=Form.Detail.new()
		loft(g,[[-246,46,48,0],[-221,47,48,0],[-111,54,55,3],[-75,55,56,6],[-22,50,52,6],[18,44,42,0]],NAVY,96,113,"arm",sd)
		loft(g,[[-262,37,37,0],[-253,40,39,0],[-238,39,39,0]],WHITE,56,12)
		p["el_"+side]=g.finish()
		g=Form.Detail.new()
		loft(g,[[-486,42,41,2],[-456,54,60,4],[-396,60,64,4],[-294,71,72,1],[-189,81,87,-4],[-86,90,105,-7],[7,89,107,-4],[64,55,67,0]],Color("1e2036"),122,159,"leg",sd)
		p["hip_"+side]=g.finish()
		g=Form.Detail.new()
		loft(g,[[-407,57,62,1],[-388,60,65,-3],[-361,55,59,0],[-223,54,65,-8],[-142,62,71,-12],[-41,56,59,1],[0,55,60,4],[32,44,42,3]],Color("1e2036"),122,157,"leg",sd)
		loft(g,[[-453,60,133,60],[-441,64,136,60],[-432,63,135,60]],Color("261d23"),94,16)
		loft(g,[[-434,62,134,59],[-409,63,131,58],[-397,60,118,49],[-374,52,69,5],[-363,50,59,0]],Color("764237"),124,85)
		loft(g,[[-413,60,33,115],[-400,61,33,111],[-388,51,24,98],[-381,40,12,90]],Color("9e5940"),70,23)
		p["kn_"+side]=g.finish()

static func parts() -> Dictionary:
	var p:={"head":face(),"crown":crown(),"dg_hair_side":lock(-1)}
	for i in TAILS: p["dg_hair_back%d"%i]=lock(i)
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
