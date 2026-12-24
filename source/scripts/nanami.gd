extends RefCounted
## Kento Nanami. Millimetre profiles on common Rig sockets.
const Form=preload("res://scripts/uro_form.gd")
const Tailor=preload("res://scripts/miwa.gd")
const CLOTH=Color("cfc3bc")
const EDGE=Color("e0d4cd")
const DARK=Color("716762")
const BLUE=Color("2d5878")
const LINES=Color("223847")
const SKIN=Color("f4d1b4")
const HAIR=Color("d5c17b")
const INK=Color("362b29")
const HIDE=Color("623329")
const HEAD=[[3,12,16,66],[14,30,36,46],[35,54,59,25],[65,72,75,13],[96,79,88,4],[132,82,94,2],[163,84,96,-1],[189,78,90,-3],[216,59,68,-4],[232,27,33,0],[238,1,1,0]]
const JACKET=[[-140,198,140,-3],[-83,193,137,-2],[23,178,124,0],[124,161,115,0],[198,168,119,0],[272,188,129,3],[355,206,138,5],[411,212,119,2],[451,219,105,0],[474,203,98,0],[495,139,86,-2],[520,76,71,-1],[535,56,60,0]]
const STEEL=Color("8a9ca1")
const OLIVE=Color("92854c")
const LENS=Color("545732",0.12)

static func build(lite:bool)->Rig:
	var p:=MeshKit.group("body_nanami")
	if p.is_empty():
		p=Rig._bake_parts("nanami",parts())
	var ds:=[["tie","spine",Vector3(0,0.466,0.114),Vector3.ZERO,0.26,3.4,0.73,4,0.002]]
	var r:=Rig._finish_rig("nanami",p,1.84/1.835,{"dangles":ds},"relaxed",213,lite,true)
	r.joints.sh_l.position=Vector3(0.201,0.434,0)
	r.joints.sh_r.position=Vector3(-0.201,0.434,0)
	r._pose_cache.relaxed={
		"hips":Vector3(0,-0.1,0),"spine":Vector3(0,0.15,-0.02),"head":Vector3(-0.045,-0.07,0.0),
		"sh_r":Vector3(-0.13,0.24,-0.20),"el_r":Vector3(-0.25,-0.98,0.045),
		"sh_l":Vector3(0.08,0,0.16),"el_l":Vector3(-0.15,-0.18,-0.09),
		"hip_r":Vector3(-0.07,0,-0.06),"kn_r":Vector3(0.08,0,0),
		"hip_l":Vector3(-0.02,0.14,0.09),"kn_l":Vector3(0.02,0,0)}
	r.set_base("relaxed")
	r.pose("relaxed")
	r.snap()
	r._set_hand("r","fist")
	r.mat=Form.material()
	if not lite:r.mat.next_pass=Rig.outline_material(0.0017)
	r._apply_mat(r.body)
	return r

static func parts()->Dictionary:
	var p:={"head":portrait(),"crown":hair(),"weapon":cleaver(Vector3(0,-0.311,0.021),Vector3(0,-0.26,1).normalized())}
	outfit(p,false)
	trousers(p)
	p.dg_tie=tie()
	for side:String in ["l","r"]:
		var sd:=1.0 if side=="l" else -1.0
		var palm:=Vector3(0,-0.255,0)
		var open:=MeshKit.character()
		var fist:=MeshKit.character()
		Rig._hand(open,palm,SKIN,Color("edbba0"),1.04,sd)
		Rig._fist(fist,palm,SKIN,Color("edbba0"),1.04,sd)
		p["hand_"+side+"_open"]=open.commit()
		p["hand_"+side+"_fist"]=fist.commit()
	return p

static func shirt(r:Rig)->Dictionary:
	var p:={}
	outfit(p,true)
	for id:String in ["hips","hip_l","hip_r","kn_l","kn_r"]:
		p[id]=r.garment[id].mesh
	return p

static func portrait()->ArrayMesh:
	var g:=Form.Detail.new()
	Tailor.loft(g,HEAD,SKIN,175,174,"face")
	Tailor.loft(g,[[-64,59,51,0],[-12,52,49,-2],[46,54,49,-3],[75,57,44,-5]],SKIN,66,28)
	var k:=MeshKit.new()
	# Brow plane, cheekbone, nose and stern mouth. Opaque, bevelled lenses.
	for sd:float in [-1.0,1.0]:
		Tailor.auricle(g,sd)
		Tailor.stroke(k,HEAD,[[9,127,0.24],[17,135,1.0],[32,144,1.2],[48,148,0.97],[62,146,0.08]],Color("625236"),2.55,3.1,sd)
		Tailor.stroke(k,HEAD,[[7,132,0.1],[10,143,0.76],[16,153,0.09]],Color("af8266"),0.96,2.2,sd)
		Tailor.stroke(k,HEAD,[[11,113,0.3],[28,123,1],[47,125,0.66],[60,124,0.1]],INK,1.65,2.1,sd)
		Tailor.stroke(k,HEAD,[[46,91,0.05],[52,88,0.67],[61,85,0.1]],Color("be9175"),1.12,2.6,sd)
		var center:=Vector3(sd*0.036,0.108,0.098)
		var turn:=Basis(Vector3.UP,sd*0.33)*Basis(Vector3.FORWARD,-sd*0.18)
		var f:=turn*Vector3.BACK
		var tr:=Transform3D(turn*Basis(Vector3.RIGHT,PI/2),center-f*0.012)
		k.cyl(tr,0.025,0.0235,0.017,44,LINES)
		k.cyl(Transform3D(tr.basis,center+f*0.004),0.0243,0.0235,0.004,52,STEEL)
		k.cyl(Transform3D(tr.basis,center+f*0.008),0.0208,0.020,0.002,48,LINES)
		k.sphere(Transform3D(turn,center+f*0.010),0.0199,40,18,LENS,Vector3(1,1,0.22))
		var rim:=center+f*0.014
		Rig._seg(k,rim+turn*Vector3(-0.015,0.005,0),rim+turn*Vector3(0,0.016,0),0.0022,0.0007,10,Color("d4e0c1",0))
		var ear:=Vector3(sd*0.087,0.13,0.005)
		var bridge:=center+turn*Vector3(sd*0.022,0.002,-0.004)
		Rig._seg(k,bridge,ear,0.009,0.0031,12,LINES)
		Rig._seg(k,bridge+Vector3.UP*0.005,ear+Vector3.UP*0.002,0.0061,0.0021,12,STEEL)
		for i in 3:
			var pin:=bridge.lerp(ear,0.13+i*0.095)+Vector3(sd*0.005,0.002,0)
			k.sphere(MeshKit.t(pin),0.0028,8,6,LINES)
	Rig._seg(k,Vector3(-0.018,0.11,0.107),Vector3(0.018,0.11,0.107),0.0035,0.0035,12,LINES)
	Rig._seg(k,Vector3(-0.018,0.111,0.109),Vector3(0.018,0.111,0.109),0.0017,0.0017,10,STEEL)
	Rig._seg(k,Vector3(0,0.117,0.092),Vector3(0,0.075,0.101),0.005,0.007,20,SKIN)
	Rig._seg(k,Vector3(-0.008,0.077,0.097),Vector3(0.0,0.070,0.104),0.0005,0.0012,10,Color("a77359"))
	Tailor.stroke(k,HEAD,[[-24,47,0.01],[-11,48,0.95],[0,49,1.0],[12,48,0.95],[24,48,0.04]],Color("634137"),1.42,2.6)
	Tailor.stroke(k,HEAD,[[-12,42,0.03],[0,40,1.0],[12,41,0.03]],Color("c39076"),1.35,2.6)
	return g.finish(k.commit())

# Curved, flattened locks swept back from a seven-three part.
static func sweep(g:Form.Detail,a:Vector3,b:Vector3,c:Vector3,d:Vector3,w:float,sun:Vector3,col:Color)->void:
	var base:=g.pos.size()
	for i in 54:
		var t:=i/53.0
		var q:=1-t
		var axis:=(q*q*(b-a)+2*q*t*(c-b)+t*t*(d-c)).normalized()
		var side:=axis.cross(sun).normalized()
		var up:=side.cross(axis).normalized()
		var point:=a*q*q*q+b*3*t*q*q+c*3*q*t*t+d*t*t*t
		var width:=w*(0.34+0.74*sin(PI*pow(t,0.71)))*(1-smoothstep(0.72,1.02,t))
		for j in 30:
			var ang:=TAU*j/30
			var u:=sin(ang)
			var shine:=0.24*Tailor.bell((u-0.4)/0.27)+0.28*Tailor.bell((t-0.29)/0.055)
			var streak:=0.31*pow(absf(u),8)+0.09*sin(u*12)
			g.pos.append((point+side*width*u+up*width*0.53*cos(ang))*0.001)
			g.tint.append(col.lightened(shine).darkened(streak))
	g.grid(base,30,true,true)

static func hair()->ArrayMesh:
	var g:=Form.Detail.new()
	for row in 78:
		for j in 154:
			var a:=TAU*j/154.0
			var z:=cos(a)
			var x:=sin(a)
			var low:=lerpf(64,180,smoothstep(-0.42,0.45,z))-13*Tailor.bell((x+0.34)/0.22)*maxf(0,z)
			var phi:=lerpf(acos((low-146.0)/111.0),0.0001,row/77.0)
			g.pos.append(Vector3(92*x*sin(phi),146+111*cos(phi),111*z*sin(phi)-9)*0.001)
			g.tint.append(HAIR.darkened(0.17+0.095*cos(39*a)-0.13*cos(phi)))
	g.grid(0,154)
	for i in 20:
		var t:=i/19.0
		var x:=lerpf(-77,76,t)
		var y:=174+8*sin(4*t)-14*Tailor.bell((t-0.27)/0.15)
		var z:=91*sqrt(1.0-pow(x/86,2))
		var slope:=1.0-pow(x/92.0,2)
		var sd:=1.0 if i>5 else -1.0
		var color:=HAIR.lightened(0.093*cos(i*2.8))
		sweep(g,Vector3(x,y,z),Vector3(x+sd*23,205+70*slope,z+19),Vector3(x*1.09+sd*22,184+97*slope,-63),Vector3(x*1.07,139+68*slope,-118-24*slope),13+3*slope,Vector3(sd*0.43,1,0.03),color)
	for sd:float in [-1,1]:
		for i in 8:
			var v:=i/7.0
			sweep(g,Vector3(sd*(65+9*v),178-45*v,56-15*v),Vector3(sd*100,220-66*v,7),Vector3(sd*98,166-55*v,-88),Vector3(sd*70,190-103*v,-125),11,Vector3(sd,0.3,0),HAIR.darkened(0.17*v))
	for i in 3:
		sweep(g,Vector3(-42+4*i,163,81),Vector3(-24,219+4*i,122),Vector3(49,214,88),Vector3(76+6*i,151-i*12,60),7-i,Vector3(0,0.24,1),HAIR)
	return g.finish()

static func panel(g:Form.Detail,sd:float,a:Vector2,b:Vector2,c:Vector2,d:Vector2,col:Color,layer:float)->void:
	var base:=g.pos.size()
	for i in 44:
		var t:=i/43.0
		for j in 23:
			var u:=j/22.0
			var p:=a.lerp(c,t).lerp(b.lerp(d,t),u if sd>0 else 1.0-u)
			var z:=Tailor.depth(JACKET,p.x,p.y)+layer+sin(PI*u)*1.4
			g.pos.append(Vector3(p.x*sd,p.y,z)*0.001)
			g.tint.append(col.darkened(0.24*pow(absf(u*2-1),9)))
	g.grid(base,23,false)

static func outfit(p:Dictionary,plain:bool)->void:
	var g:=Form.Detail.new()
	var k:=MeshKit.new()
	var cloth:=BLUE if plain else CLOTH
	var rows:Array=([[-4,171,120,0]]+JACKET.slice(2)) if plain else JACKET
	Tailor.loft(g,rows,cloth,124,102)
	Tailor.loft(g,[[460,79,79,0],[493,78,79,0],[524,70,76,0],[541,62,66,0]],BLUE,72,36)
	panel(g,1,Vector2(-56,477),Vector2(56,477),Vector2(-54,535),Vector2(54,535),BLUE,8)
	if plain:
		Tailor.loft(g,[[-99,179,133,0],[-72,184,134,0],[-20,181,130,0],[16,177,127,0]],CLOTH,88,40)
		Tailor.loft(g,[[0,179,129,0],[5,181,130,0],[34,180,129,0],[38,177,126,0]],HIDE,88,13)
	else:
		panel(g,1,Vector2(-82,15),Vector2(82,15),Vector2(-67,511),Vector2(67,511),BLUE,4)
		panel(g,1,Vector2(-94,-140),Vector2(94,-140),Vector2(-82,14),Vector2(82,14),CLOTH.darkened(0.11),4)
		panel(g,1,Vector2(105,347),Vector2(168,339),Vector2(105,356),Vector2(168,348),EDGE,5)
		for y:float in [57,186]:
			k.sphere(MeshKit.t(Vector3(-0.087,y*0.001,(Tailor.depth(JACKET,87,y)+4)*0.001)),0.009,16,12,DARK,Vector3(1,1,0.6))
	panel(g,1,Vector2(-83,1),Vector2(83,1),Vector2(-81,38),Vector2(81,38),HIDE,7)
	k.box(MeshKit.t(Vector3(0,0.019,0.137)),Vector3(0.068,0.04,0.006),STEEL)
	k.box(MeshKit.t(Vector3(0,0.019,0.141)),Vector3(0.056,0.028,0.004),HIDE)
	for sd:float in [-1.0,1.0]:
		if not plain:
			panel(g,sd,Vector2(67,180),Vector2(76,221),Vector2(64,488),Vector2(144,399),EDGE,8)
			panel(g,sd,Vector2(62,420),Vector2(117,428),Vector2(61,517),Vector2(85,494),CLOTH.lightened(0.24),9)
			panel(g,sd,Vector2(111,-9),Vector2(169,3),Vector2(111,24),Vector2(169,36),CLOTH.darkened(0.07),6)
			Tailor.stroke(k,JACKET,[[94,-138,0.6],[87,-71,1],[82,14,1],[77,80,1],[71,150,1],[67,180,0.6]],DARK,1.8,5.5,sd)
		panel(g,sd,Vector2(16,463),Vector2(56,400),Vector2(56,526),Vector2(77,493),BLUE.lightened(0.1),14)
	p.spine=g.finish(k.commit())
	for side:String in ["l","r"]:
		var sd:=1.0 if side=="l" else -1.0
		g=Form.Detail.new()
		Tailor.loft(g,[[-358,23,26,0],[-331,51,51,0],[-264,51,51,2],[-131,59,61,1],[-39,66,69,0],[2,63,65,0],[25,50,54,0],[41,29,31,0],[45,4,5,0]],cloth,68,82,"arm",sd)
		p["sh_"+side]=g.finish()
		g=Form.Detail.new()
		if plain:
			Tailor.loft(g,[[-277,31,30,0],[-240,30,32,0],[-160,40,39,0],[-78,49,48,1],[18,42,41,0]],SKIN,60,64)
			Tailor.loft(g,[[-89,57,57,2],[-81,58,58,1],[-54,55,57,2],[-49,54,54,0],[28,49,49,0]],BLUE,64,43,"arm",sd)
		else:
			Tailor.loft(g,[[-248,46,45,0],[-155,48,48,2],[-90,53,54,1],[-21,53,53,0],[20,45,45,0]],CLOTH,66,78,"arm",sd)
			Tailor.loft(g,[[-264,38,37,0],[-260,39,38,0],[-232,42,41,0]],BLUE,52,12)
		p["el_"+side]=g.finish()

static func trousers(p:Dictionary)->void:
	var g:=Form.Detail.new()
	Tailor.loft(g,[[-94,130,92,0],[-45,171,123,0],[-8,178,120,0],[64,164,112,0]],CLOTH,78,49)
	p.hips=g.finish()
	for side:String in ["l","r"]:
		var sd:=1.0 if side=="l" else -1.0
		g=Form.Detail.new()
		Tailor.loft(g,[[-487,35,46,0],[-470,67,72,4],[-416,70,79,6],[-241,81,94,2],[-128,89,99,0],[-65,91,108,-3],[14,84,104,0],[58,65,79,0]],CLOTH,80,96,"leg",sd)
		p["hip_"+side]=g.finish()
		g=Form.Detail.new()
		Tailor.loft(g,[[-407,66,76,11],[-392,70,78,7],[-364,66,70,0],[-330,66,72,0],[-193,72,78,-7],[-119,73,81,-5],[-37,68,74,1],[21,67,71,0]],CLOTH,78,87,"leg",sd)
		Tailor.loft(g,[[-450,67,140,62],[-439,69,141,62],[-433,68,140,62]],INK,68,9)
		Tailor.loft(g,[[-435,68,140,62],[-423,68,140,62],[-410,65,133,58],[-392,61,109,39],[-366,55,73,6]],HIDE,72,39)
		var k:=MeshKit.new()
		for i in 4:
			var center:=Vector3(0,-0.39-0.004*i,0.13+0.008*i)
			Rig._seg(k,center-Vector3.RIGHT*0.029,center+Vector3.RIGHT*0.029,0.003,0.003,8,INK)
		p["kn_"+side]=g.finish(k.commit())

static func tie()->ArrayMesh:
	var g:=Form.Detail.new()
	var k:=MeshKit.new()
	var rows:=[]
	for pt:Array in [[-410,1],[-373,28],[-289,26],[-184,22],[-76,19],[-35,13],[-30,21],[-5,27],[9,20],[14,5]]:
		var y:float=pt[0]
		rows.append([y,pt[1],10 if y>=-32 else 6,Tailor.depth(JACKET,0,466+y)-94])
	Tailor.loft(g,rows,OLIVE,52,96)
	for i in 44:
		var y:float=-387+8.94*i
		var s:=Form._section(rows,y)
		var x:=0.69*sin(i*4.811)
		k.sphere(MeshKit.t(Vector3(x*s.x,y,s.z+s.y*sqrt(1-x*x))*0.001),0.0035+0.0015*sin(i*3.5),10,7,INK,Vector3(1,1,0.55))
	return g.finish(k.commit())

static func cleaver(h:Vector3,d:Vector3)->ArrayMesh:
	var k:=MeshKit.new()
	var across:=Vector3.UP.cross(d).normalized()
	var up:=d.cross(across).normalized()
	var basis:=Basis(across,up,d)
	Rig._seg(k,h-d*0.155,h+d*0.11,0.023,0.019,22,Color("27232a"))
	Rig._seg(k,h-d*0.16,h-d*0.14,0.026,0.027,20,INK)
	k.box(Transform3D(basis,h+d*0.345),Vector3(0.029,0.091,0.506),Color("a69fa1"))
	for i in 12:
		var center:=h+d*(0.118+0.0415*i)
		var wrap:=basis*Basis(Vector3.RIGHT,0.13*sin(i*0.66)+0.1)
		k.box(Transform3D(wrap,center),Vector3(0.033,0.099,0.04),Color("e6e4e0").darkened(0.085*absf(sin(i*4.7))))
		for sd:float in [-1,1]:
			for j in 3:
				var t:=i*3.0+j
				var pos:=center+across*sd*0.0167+up*(0.031*sin(t*4.3))+d*(0.011*cos(t*5.3))
				k.sphere(Transform3D(wrap,pos),0.007+0.003*sin(t*2.3),9,6,Color("292431"),Vector3(0.23,1.21,0.92))
	return k.commit()

