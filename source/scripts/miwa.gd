extends RefCounted
## Miwa. Dimensions in millimetres in the shared armature's local frames.
## The crown and free lengths are siblings of the face, never part of a coat.
const Form=preload("res://scripts/uro_form.gd")
const SKIN=Color("ffdfcb")
const NAVY=Color("24273f")
const EDGE=Color("393e5a")
const WHITE=Color("faf5ef")
const HAIR=Color("77b8d9")
const DARK=Color("3b557d")
const INK=Color("231c32",0)
const MATTE=Color("202038")
const GOLD=Color("e2be70")
const FACE=[[4,4,7,68],[16,27,32,46],[40,53,55,34],[67,72,77,18],[94,82,90,8],[124,85,94,4],[158,86,93,1],[195,75,83,0],[226,51,58,0],[237,24,29,0],[240,2,4,0]]
const COAT=[[-45,159,110,0],[12,154,108,0],[85,140,101,0],[157,133,98,0],[190,134,101,0],[275,151,119,4],[352,157,121,3],[401,160,104,1],[435,171,91,0],[451,177,86,0],[467,165,82,0],[486,131,78,0],[506,89,71,0],[528,61,62,0]]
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
					z+=maxf(f,0)*(nose*8.3+2.6*bell(x*r.x/10)*bell((y-91)/19)+1.3*bell((y-45)/7)*bell(x*r.x/16))
					c=col.lerp(Color("f2a09b"),0.14*bell((absf(x)*r.x-48)/19)*bell((y-79)/13)*maxf(f,0))
					c=c.lerp(Color("f49b96"),0.17*bell((absf(x)*r.x-50)/19)*bell((y-77)/11)*maxf(f,0))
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

static func face(shoko:=false) -> ArrayMesh:
	var g:=Form.Detail.new()
	loft(g,FACE,SKIN,320,240,"face")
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
				var h:=pow(maxf(0.0001,1-u*u),0.61)
				var v:=i/110.0
				var y:=102.0+edge*(-1.6 if shoko else 1.05)+h*lerpf(-9.5 if shoko else -11.4,11.1 if shoko else 14.0,v)
				var z:=depth(FACE,x,y)+1.55+2.8*h*sin(v*PI)
				var iris:=Vector2((x-sd*32.4+0.95)/(10.3 if shoko else 11.8),(y-104)/(11.3 if shoko else 13.95))
				var hue:=Color("fffcf9").lerp(Color("aba2ae"),0.46*smoothstep(0.57,0.9,v))
				if iris.length()<1:
					var shade:=Color("402323") if shoko else Color("282541")
					var light:=Color("df9164") if shoko else Color("929dc9")
					hue=light.lerp(shade,smoothstep(-0.93,0.14,iris.y))
					hue=hue.lerp(light,0.10*pow(sin(atan2(iris.y,iris.x)*13),2)*maxf(0,-iris.y))
					if iris.length()>0.88 or (iris*Vector2(2.02,1.34)).length()<1: hue=Color("24191c") if shoko else Color("1b172d")
					if iris.distance_to(Vector2(-0.43,0.31))<0.18 or iris.distance_to(Vector2(0.39,-0.49))<0.089: hue=Color.WHITE
				if v>0.89-0.04*edge or (v<0.026 and edge>0.31): hue=Color("2c1f2a")
				g.pos.append(Vector3(x,y,z)*0.001)
				g.tint.append(Color(hue,0))
		g.grid(base,177,false)
		var upper:=112.0 if shoko else 115.0
		stroke(k,FACE,[[13,100,0.08],[17,107,0.51],[24,upper-1.4,0.74],[34,upper,0.88],[43,upper-0.7,1.08],[51,107,1.06],[57,110,0.05]],INK,1.93,3.1,sd)
		for j in 4:
			var x:=38+j*4
			var y:=upper-0.061*(x-38)*(x-38)
			stroke(k,FACE,[[x,y,0.85],[x+3+j*0.48,y+5,0.03]],INK,1.06,3.9,sd)
		stroke(k,FACE,[[18,upper+3,0.07],[26,upper+6,0.59],[38,upper+6,0.62],[49,upper+3,0.08]],Color("a3706a",0),0.84,2.3,sd)
		stroke(k,FACE,[[41,92,0.1],[47,94,0.81],[51,96,0.08]],Color("694647",0),0.82,2,sd)
		stroke(k,FACE,[[12,129,0.16],[22,132,1],[35,135,0.86],[45,135,0.59],[55,132,0.06]],Color("593331" if shoko else "404462",0),1.94,2,sd)
	if shoko:
		k.sphere(MeshKit.t(Vector3(-48,87,depth(FACE,-48,87)+2.6)*0.001),0.0024,8,5,Color("33222a",0))
		stroke(k,FACE,[[-20,49,0.1],[-10,46,0.8],[0,45,0.92],[12,47,0.79],[20,50,0.06]],Color("753e40",0),1.09)
	else:
		stroke(k,FACE,[[-15,46,0.1],[-7,44.5,0.91],[1,44.1,0.93],[9,44.7,0.63],[15,45.7,0.05]],Color("794141",0),0.97)
	stroke(k,FACE,[[-6,39,0.2],[0,38.6,0.87],[6,39,0.06]],Color("ce8e7a",0),0.73)
	stroke(k,FACE,[[-5,74,0.1],[-2,70,0.8],[1,69,0.08]],Color("ae6b57",0),0.89,9)
	stroke(k,FACE,[[4,71,0.12],[6,71.6,0.82],[8,72.1,0.09]],Color("bd8064",0),0.75,7)
	loft(g,[[-56,47,46,0],[8,43,43,0],[64,46,43,0]],SKIN,54,24)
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
			var lip:=lerpf(72.0,143.0+20*x+19*bell((x-0.4)/0.15),cut)
			if absf(x)>0.72: lip+=62*bell((z-0.072)/0.224)
			var angle:=lerpf(acos(clampf((lip-142)/116,-1,1)),0.0002,i/181.0)
			var ridge:=sin(28*a+angle)*1.1+0.47*cos(65*a+angle)
			var radius:=sin(angle)*(1+0.09*maxf(angle-1.45,0))
			var pt:=Vector3((98+ridge)*radius*x,142+116*cos(angle),(110+ridge)*radius*z-2)
			var col:=HAIR.lerp(DARK,0.1+0.25*pow(sin(14*a+0.4),8)+0.24*maxf(0,angle-1.38))
			var specular:=bell((angle-0.95-0.069*sin(6*a))/0.10)*smoothstep(-0.3,0.4,z)
			g.pos.append(pt*0.001)
			g.tint.append(col.lerp(Color("ccf1ff"),specular*0.67))
	g.grid(0,432)
	# Separate tapered locks trace the fringe, with a short lock by the ear.
	for j in range(-4,5):
		var b:=g.pos.size()
		var x:=float(j)*17.8
		var low:=136+0.217*x+2*sin(j*2.1)+26*bell((j-2.1)/0.76)
		if j==4: low=72.0
		if j==-2:low-=5.0
		if j==1:low-=7.0
		for i in 100:
			var t:=i/99.0
			var y:=lerpf(low,242,t)
			var taper:=0.08 if j in [-2,1,4] else 0.51
			var w:=10.6*lerpf(taper,1.0,smoothstep(0,0.13 if j==4 else 0.066,t))*(1-0.55*t)
			var cx:=x*(1-0.48*t*t)+12*t+3*sin(PI*t)
			for l in 44:
				var a:=TAU*l/44
				var xx:=cx+w*sin(a)
				var yy:=y+sin(a)*(5.9 if j in [-1,3,4] else 2.6)*(1-t)
				var zz:=112*sqrt(maxf(0.015,1-pow(xx/103,2)-pow((maxf(135,yy)-141)/121,2)))+cos(a)*4
				g.pos.append(Vector3(xx,yy,zz+1-27*smoothstep(0.48,0.94,t)-13*bell((yy-80)/45))*0.001)
				g.tint.append(HAIR.lerp(DARK,0.43*pow(absf(sin(a)),10)+0.21*(1-t)).lerp(Color("def8ff"),0.48*bell((yy-211-3*sin(xx*0.22))/7)))
		g.grid(b,44,true,true)
	return g.finish()

static func lock(i:int) -> ArrayMesh:
	var g:=Form.Detail.new()
	var side:=i<0
	var a:=0.223*(i-5) if not side else 0.0
	var length:=399.0 if side else 615-55*absf(sin(a))+24*cos(2.4*i)
	for k in 195:
		var t:=1-k/194.0
		var radius:=1.0-0.96*smoothstep(0.83+0.06*sin(i),1.006,t)
		var flare:=smoothstep(0,0.53,t)
		for j in 84:
			var th:=TAU*j/84
			var u:=sin(th)
			var v:=cos(th)
			var w:=(20.0 if side else 16.8)*(1+0.44*flare)*radius
			var xx:=w*u
			var zz:=(9.0+3*flare)*v*radius
			var p:=Vector3(sin(a)*(36*flare-zz)+xx*cos(a),-length*t,-(91*flare-zz)*cos(a)+xx*sin(a)-63*absf(sin(a))*flare)
			if side:
				p=Vector3(-4*flare+xx*(0.62+0.38*flare)+25*t*t,-length*t,49*flare+zz+30*t-25*bell(t/0.15))
			p.z+=9*sin(t*5+i)*t*t
			var pigment:=HAIR.lerp(DARK,clampf(0.09+0.27*pow(absf(u),6)+0.13*sin(7*u+i)+0.20*t,0.0,0.8))
			g.pos.append(p*0.001)
			g.tint.append(pigment)
	g.grid(0,84,true,true)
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
		loft(g,[[-341,34,33,1],[-313,47,48,0],[-261,48,51,3],[-128,51,55,4],[-40,55,59,0],[3,54,57,0],[21,46,50,0],[37,24,33,0],[41,6,12,0]],NAVY,128,162,"arm",sd)
		p["sh_"+side]=g.finish()
		g=Form.Detail.new()
		loft(g,[[-246,46,48,0],[-221,47,48,0],[-111,54,55,3],[-75,55,56,6],[-22,50,52,6],[18,44,42,0]],NAVY,128,153,"arm",sd)
		loft(g,[[-262,37,37,0],[-253,40,39,0],[-238,39,39,0]],WHITE,56,12)
		p["el_"+side]=g.finish()
		g=Form.Detail.new()
		loft(g,[[-486,42,41,2],[-456,54,60,4],[-396,60,64,4],[-294,71,72,1],[-189,81,87,-4],[-86,90,105,-7],[7,89,107,-4],[64,55,67,0]],Color("1e2036"),156,196,"leg",sd)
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

