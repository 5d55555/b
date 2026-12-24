extends RefCounted
## Created after the body is loaded. Meshes and shaders are shared, but the
## clock, pressure of a cast and materials belong to one instance only.
static var _geometry: Array[ArrayMesh]=[]
static var _shaders: Dictionary={}
var panels: Array[MeshInstance3D]=[]
var material:= ShaderMaterial.new()
var elapsed:=0.0
var burst:=0.0
var strength:=0.0
var simple:=false
var enabled:=true
var displayed:=true

func show_effect(on:bool) -> void:
	displayed=on
	for panel in panels: panel.visible=on and enabled

func set_enabled(on: bool) -> void:
	if enabled==on:
		return
	enabled=on
	burst=0.0
	strength=0.0
	for panel in panels:
		panel.visible=on and displayed
	_sync()

func restore(value: Vector3) -> void:
	set_enabled(value.x>0.5)
	elapsed=value.y
	strength=value.z
	_sync()


# The inner shell is opaque. Pass a mobility weight in vertex alpha so
# the ragged perimeter moves freely while the two cores stay registered.
static func _shell(k: MeshKit, upper: bool) -> void:
	var prev:=[]
	var n:=96
	for j in 15:
		var row:=[]
		var v:=j/14.0
		var edge:=pow(absf(2*v-1),2.8)
		for i in n:
			var a:=TAU*i/n
			var x:=sin(a)
			var z:=cos(a)
			var chop:=0.014*sin(9*a+v*4)+0.009*sin(19*a-v*5)+0.007*sin(33*a+v*4.3)
			var rise:=0.012*sin(3*a+0.7)+0.008*sin(5*a-v*3)
			var y:=0.3+0.141*(v-0.5)+0.015*x-0.015*x*x+rise
			if not upper:
				y=-0.032+0.144*(v-0.5)+0.063*x*x+rise*0.7
			var width:=(0.199 if upper else 0.211)+0.018*edge+chop*edge
			var depth:=(0.181 if upper else 0.187)+0.008*sin(v*PI)+0.35*chop*edge
			# Keep the moving shell just ahead of the sculpted rib cage.
			var arc:=maxf(0,z)*(0.046+0.029*sin(v*PI)) if upper else -0.014
			row.append(Vector3(width*x,y+chop*edge,depth*z+arc))
		var weight:=Color(1,1,1,edge*0.94)
		if j:
			var c:=Color(1,1,1,pow(absf((j-1)/7.0-1),2.8)*0.94)
			for i in n:
				var f:=(i+1)%n
				var out:=Vector3(sin(TAU*i/n),0,cos(TAU*i/n))
				k._quad_c(prev[i],prev[f],row[f],row[i],out,c,c,weight,weight)
		if j in [0,14]:
			for i in n:
				k._tri_c(row[i],row[(i+1)%n],Vector3(0,0.30 if upper else -0.028,0),
					Vector3.DOWN if j==0 else Vector3.UP,weight,weight,Color(1,1,1,0))
		prev=row

# Swept folds with nonzero depth can be viewed from the sides and behind.
# The core near the trunk is stable. Outer folds trail the character's motion.
static func _fold(k: MeshKit, start: Vector3, tip: Vector3, bend: Vector3, width: float, phase: float) -> void:
	var last:=[]
	var old:=Color(1,1,1,0.0)
	var prev:=start
	for j in 29:
		var t:=j/28.0
		var center:=start.lerp(tip,t)+bend*sin(t*PI)
		var axis:=(tip-start+bend*PI*cos(t*PI)).normalized()
		var side:=axis.cross(Vector3.BACK).normalized()
		var deep:=axis.cross(side)
		var radius:=width*(0.88+0.34*sin(PI*t))*pow(1.0-t,0.46)
		var row:=[]
		var color:=Color(1,1,1,0.18+0.82*t)
		for i in 10:
			var a:=TAU*i/10+0.29*sin(3*t+phase)
			var rip:=1.0+0.14*sin(23*t+phase+i)+0.12*sin(51*t+1.9*i)
			row.append(center+radius*(side*cos(a)*rip+deep*sin(a)*0.47))
		if j:
			for i in 10:
				var f:=(i+1)%10
				k._quad_c(last[i],last[f],row[f],row[i],last[i]+last[f]-2*prev,old,old,color,color)
		prev=center
		last=row
		old=color

static func _make(upper: bool) -> ArrayMesh:
	var k:=MeshKit.new()
	_shell(k,upper)
	if upper:
		_fold(k,Vector3(-0.079,0.309,0.197),Vector3(-0.209,0.695,0.029),Vector3(-0.048,0.017,-0.02),0.071,1.4)
		_fold(k,Vector3(-0.106,0.335,-0.041),Vector3(-0.449,0.566,-0.104),Vector3(-0.062,0.004,-0.093),0.099,2.5)
		_fold(k,Vector3(0.01,0.302,0.203),Vector3(0.081,0.452,0.124),Vector3(0.017,0,0.031),0.041,4.2)
		_fold(k,Vector3(0.059,0.316,0.196),Vector3(0.291,0.343,0.033),Vector3(0.025,0.019,-0.019),0.062,3.9)
		_fold(k,Vector3(0.056,0.322,0.18),Vector3(0.151,0.215,0.158),Vector3(0.044,0.012,0.032),0.032,1.5)
		_fold(k,Vector3(-0.03,0.309,0.205),Vector3(-0.261,0.235,0.105),Vector3(-0.03,0.017,0.019),0.039,3.7)
		_fold(k,Vector3(-0.07,0.305,0.165),Vector3(-0.154,0.193,0.152),Vector3(-0.047,-0.005,0.01),0.043,1.6)
		_fold(k,Vector3(0.044,0.31,-0.122),Vector3(0.201,0.381,-0.185),Vector3(0.052,-0.025,-0.027),0.046,1.9)
	else:
		_fold(k,Vector3(-0.035,-0.035,0.141),Vector3(-0.262,0.184,0.072),Vector3(-0.068,0.002,0.025),0.079,2.1)
		_fold(k,Vector3(0.012,-0.01,0.133),Vector3(0.155,0.185,0.102),Vector3(0.018,0.022,0.044),0.036,1.4)
		_fold(k,Vector3(0.042,-0.031,0.144),Vector3(0.337,0.11,-0.066),Vector3(0.063,0.008,0.012),0.043,3.4)
		_fold(k,Vector3(-0.013,-0.02,-0.123),Vector3(-0.33,0.022,-0.198),Vector3(-0.075,0.046,-0.056),0.05,1.9)
		_fold(k,Vector3(0,-0.04,0.106),Vector3(0.033,-0.166,-0.01),Vector3(-0.01,-0.017,0.028),0.05,1.4)
	var st:=SurfaceTool.new()
	st.create_from(k.commit(),0)
	st.index()
	return st.commit()

const SKY_SHADER:="""
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always;
uniform float elapsed;
uniform float strength;
uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear;
varying vec3 flow;
varying float free_edge;
void vertex(){
	float t = elapsed;
	vec3 p = VERTEX;
	float w = COLOR.a;
	float q = 8.1*p.x + 5.2*p.y - 4.5*p.z;
	vec3 billow = vec3(sin(2.2*t+q), cos(2.8*t+2.1*q), sin(t*2.2-1.8*q));
	vec3 ripple = vec3(sin(31.0*p.y+3.2*t), cos(23.0*p.x-4.7*t), cos(19.0*p.y-3.0*t));
	VERTEX += (0.032*billow+0.015*ripple)*(0.16+0.84*w)*(1.0+0.95*strength);
	VERTEX.xz *= 1.0 + w*(0.05*sin(2.4*t-q) + 0.46*strength);
	flow = VERTEX;
	free_edge = w;
}
void fragment(){
	float t = elapsed;
	vec2 q = vec2(flow.x+flow.z*0.43,flow.y+flow.z*0.26);
	t += 1.7*smoothstep(0.1,0.22, flow.y);
	float wave = sin(17.0*q.x-3.1*t+sin(q.y*14.0+2.4*t)+1.3*cos(q.x*7.0+1.4*t));
	float cloud = 0.5+0.5*sin(q.y*31.0+wave*1.8+q.x*10.0+t*2.2);
	float line = smoothstep(0.81,1.0,cloud)*smoothstep(-0.44,0.77,wave);
	float rim = smoothstep(0.5,1.0,free_edge+wave*0.07);
	vec3 sky = mix(vec3(0.49,0.89,0.987),vec3(0.731,0.983,1.0),0.34+cloud*0.32+0.17*wave);
	sky += vec3(0.083,0.036,0.011)*(line+0.52*rim+0.46*strength);
	vec2 uv = SCREEN_UV+vec2(wave,cloud-0.5)*(0.0045+0.023*rim+0.011*strength);
	vec3 refracted = textureLod(scene_color,clamp(uv,vec2(0.002),vec2(0.998)),0.0).rgb;
	sky = mix(sky,refracted,0.32*rim);
	ALBEDO = sky;
	ALPHA = 1.0-0.32*rim;
}
"""

func mount(r, lite: bool) -> void:
	if _geometry.is_empty():
		_geometry=[_make(true),_make(false)]
	set_quality(lite)
	for i in 2:
		var m:=MeshInstance3D.new()
		m.mesh=_geometry[i]
		m.name="sky_upper" if i==0 else "sky_lower"
		m.material_override=material
		m.extra_cull_margin=0.45
		m.set_meta("uro_sky",true)
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.joints["spine" if i==0 else "hips"].add_child(m)
		panels.append(m)

func set_quality(lite: bool) -> void:
	simple=lite
	if not _shaders.has(lite):
		var shader:=Shader.new()
		var code:=SKY_SHADER
		if lite:
			# Avoid a framebuffer copy on the low graphics setting.
			code=code.replace("uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear;","")
			code=code.left(code.find("vec2 uv ="))+"ALBEDO = sky;\n}"
		shader.code=code
		_shaders[lite]=shader
	material.shader=_shaders[lite]
	_sync()

func _sync() -> void:
	material.set_shader_parameter("elapsed",elapsed)
	material.set_shader_parameter("strength",strength)

func cast(slot: String) -> void:
	if not enabled:
		return
	burst=1.0 if slot=="purple" else (0.84 if slot=="red" else 0.69)

func advance(dt: float, pose: String, run: float) -> void:
	if not enabled:
		return
	var drive:=0.28 if pose in ["cross_block","palm","dual_orbit"] else 0.0
	strength=lerpf(strength,maxf(drive+0.15*run,burst),1.0-exp(-14.0*dt))
	burst=maxf(0.0,burst-1.55*dt)
	elapsed+=dt*(1.0+1.9*strength)
	_sync()
