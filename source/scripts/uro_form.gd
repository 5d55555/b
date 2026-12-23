extends RefCounted
## Geometry attached to Uro's own skeleton. Positive Z points towards the viewer.
## Sky colour and flutter weights are baked separately from the cel-shaded body.
const PINK:= Color("fac3e7")
const LILAC:= Color("b972bf")
const AIR:= Color("a4eeff")
const LIGHT:= Color("d9fcff")
const BLUE:= Color("73d7f4")

# Ordered control points, in the frontal plane, with the local half width in Z.
# A continuous swept cross-section keeps the fine hooked ends connected.
static func _curl(k: MeshKit, points: Array, z: float, drift: float, tone: Color) -> void:
	var prev: Array[Vector3] = []
	var spans:= (points.size()-1)*6
	var last_side:= Vector3.RIGHT
	for step in spans+1:
		var i:= mini(step/6,points.size()-2)
		var t:= (step-i*6)/6.0
		var a: Vector3 = points[maxi(0,i-1)]
		var b: Vector3 = points[i]
		var c: Vector3 = points[i+1]
		var d: Vector3 = points[mini(i+2,points.size()-1)]
		var p:= b.cubic_interpolate(c,a,d,t)
		var tangent:= b.cubic_interpolate(c,a,d,t+0.001)-b.cubic_interpolate(c,a,d,t-0.001)
		var side:= Vector3(tangent.y,-tangent.x,0).normalized()
		var u:= float(step)/spans
		var center:= Vector3(p.x,p.y,z+drift*u-0.023*sin(u*PI))
		var ring: Array[Vector3] = []
		var radius:= maxf(0.0008,p.z)
		for j in 14:
			var angle:= TAU*j/14.0
			var along:= cos(angle)
			var rise:= sin(angle)*(0.71+0.09*cos(3*angle))
			ring.append(center+radius*(side*along+Vector3.BACK*rise))
		if step>0:
			for j in 14:
				var m:= (j+1)%14
				var a0:= TAU*(j+0.5)/14.0
				var out:= (side+last_side)*0.5*cos(a0)+Vector3.BACK*sin(a0)
				var edge:= smoothstep(0.72,1.0,absf(cos(a0)))
				var col:= tone.lerp(LILAC,edge*0.66+0.23*(1.0-u))
				if j in [2,9]:
					col = col.lightened(0.25*sin(u*PI))
				col.a = 0.34
				k._quad(prev[j],prev[m],ring[m],ring[j],out,col)
		last_side = side
		prev = ring

static func hair(k: MeshKit) -> void:
	# Five distinct sweeps: a bent left wisp, two rolled ends, the long
	# windward peak and a fine separate strand peeling off to the right.
	k.sphere(MeshKit.t(Vector3(0,0.212,-0.033)),0.112,22,14,LILAC,Vector3(1.01,0.81,1.08))
	# Back of the head narrows toward the nape and sweeps into the same plume.
	k.loft(Transform3D(),[[0.055,0.038,0.031,-0.058,LILAC],[0.097,0.078,0.042,-0.073,LILAC],
		[0.176,0.102,0.069,-0.082,LILAC],[0.283,0.106,0.064,-0.078,PINK],[0.361,0.082,0.043,-0.061,PINK]],24)
	for i in 5:
		var x:= (i-2)*0.032
		_curl(k,[Vector3(x*0.67,0.066+absf(x)*0.7,0.012),Vector3(x*1.22,0.188,0.034),
			Vector3(x*1.33,0.283,0.035),Vector3(x*1.48+0.027,0.412,0.014),Vector3(x*1.67+0.036,0.481,0.001)],-0.102,-0.035,PINK.lerp(LILAC,0.34))
	_curl(k,[Vector3(-0.028,0.225,0.065),Vector3(-0.108,0.359,0.071),Vector3(-0.123,0.488,0.049),
		Vector3(-0.073,0.636,0.034),Vector3(-0.098,0.711,0.014),Vector3(-0.13,0.726,0.009),Vector3(-0.151,0.706,0.001)],-0.026,-0.036,PINK)
	_curl(k,[Vector3(-0.077,0.198,0.036),Vector3(-0.14,0.298,0.043),Vector3(-0.25,0.361,0.025),
		Vector3(-0.282,0.439,0.009),Vector3(-0.264,0.501,0.007),Vector3(-0.234,0.517,0.001)],-0.045,-0.071,PINK)
	_curl(k,[Vector3(0.076,0.192,0.036),Vector3(0.13,0.297,0.039),Vector3(0.226,0.389,0.024),
		Vector3(0.302,0.478,0.015),Vector3(0.302,0.566,0.009),Vector3(0.286,0.578,0.006),Vector3(0.261,0.551,0.001)],-0.029,-0.122,PINK)
	_curl(k,[Vector3(-0.008,0.226,0.068),Vector3(-0.037,0.375,0.067),Vector3(-0.006,0.508,0.057),
		Vector3(0.076,0.636,0.035),Vector3(0.092,0.717,0.021),Vector3(0.059,0.76,0.014),
		Vector3(0.031,0.74,0.009),Vector3(0.031,0.698,0.007),Vector3(0.052,0.701,0.001)],0.009,-0.049,Color("ffd0ec"))
	_curl(k,[Vector3(0.039,0.233,0.068),Vector3(0.062,0.397,0.092),Vector3(0.106,0.532,0.072),
		Vector3(0.173,0.68,0.049),Vector3(0.247,0.761,0.034),Vector3(0.328,0.786,0.015),
		Vector3(0.309,0.741,0.013),Vector3(0.28,0.728,0.001)],-0.009,-0.088,PINK)
	_curl(k,[Vector3(0.025,0.231,0.039),Vector3(0.028,0.371,0.046),Vector3(0.077,0.515,0.031),
		Vector3(0.166,0.692,0.014),Vector3(0.252,0.77,0.001)],0.054,-0.07,Color("ffdbf0"))
	_curl(k,[Vector3(-0.054,0.222,0.041),Vector3(-0.083,0.352,0.044),Vector3(-0.098,0.483,0.031),
		Vector3(-0.059,0.602,0.019),Vector3(-0.077,0.712,0.001)],0.043,-0.056,PINK)

# Each band wraps 360 degrees. The middle stays registered to the skeleton.
# Only the torn outer margins and free wisps move in the vertex shader.
static func sky(upper: bool) -> MeshKit:
	var k:= MeshKit.new()
	var rings: Array = []
	var tones: Array = []
	var n:= 112
	for j in 9:
		var row: Array[Vector3] = []
		var colors: Array[Color] = []
		var v:= j/8.0
		var edge:= pow(absf(v*2-1),3)
		for i in n:
			var a:= TAU*i/n
			var x:= sin(a)
			var z:= cos(a)
			var noise:= 0.48*sin(7*a+v*2.3)+0.31*sin(17*a-v*3.4)+0.21*sin(31*a+v*5.4)
			var y:= 0.303+0.153*(v-0.5)+0.021*sin(a*2+0.9)+0.021*x
			if not upper:
				y = -0.058+0.134*(v-0.5)+0.061*x*x-0.012*x+0.008*sin(3*a+0.4)
			y += edge*noise*0.029
			var width:= (0.21 if upper else 0.213)+edge*(0.013+0.029*noise)
			var depth:= (0.146 if upper else 0.153)+0.009*sin(PI*v)+0.013*edge*noise
			row.append(Vector3(width*x,y,depth*z+0.012))
			var color:= AIR.lerp(LIGHT,0.27*v+0.19*noise).lerp(BLUE,0.14*(1-v))
			color.a = edge*0.38
			colors.append(color)
		rings.append(row)
		tones.append(colors)
	for v in 8:
		for i in n:
			var j:= (i+1)%n
			var radial:= Vector3(sin(TAU*i/n),0,cos(TAU*i/n))
			k._quad_c(rings[v][i],rings[v][j],rings[v+1][j],rings[v+1][i],radial,
				tones[v][i],tones[v][j],tones[v+1][j],tones[v+1][i])
	# Inner returns close the underside when the camera looks up during flight.
	for v in [0,8]:
		var mid:= Vector3(0,0.30 if upper else -0.048,0)
		for i in n:
			var j:= (i+1)%n
			k._tri_c(rings[v][i],rings[v][j],mid,Vector3.DOWN if v==0 else Vector3.UP,
				tones[v][i],tones[v][j],Color(AIR,0))
	if upper:
		_wisp(k,Vector3(-0.046,0.303,0.172),Vector3(-0.335,0.603,0.17),Vector3(0.052,0.075,0.041),0.066,2.1)
		_wisp(k,Vector3(-0.12,0.302,0.14),Vector3(-0.329,0.241,0.13),Vector3(0.014,-0.022,0.051),0.033,1.8)
		_wisp(k,Vector3(0.054,0.31,0.174),Vector3(0.28,0.322,0.131),Vector3(-0.019,0.033,0.036),0.054,0.4)
		_wisp(k,Vector3(0.049,0.339,0.164),Vector3(0.087,0.442,0.115),Vector3(-0.026,0.012,0.03),0.034,1.5)
		_wisp(k,Vector3(-0.008,0.291,0.174),Vector3(-0.187,0.185,0.141),Vector3(-0.041,0.003,0.033),0.032,3.1)
		_wisp(k,Vector3(0.118,0.31,-0.113),Vector3(0.234,0.435,-0.163),Vector3(0.036,0.018,-0.061),0.04,2.5)
	else:
		_wisp(k,Vector3(-0.018,-0.038,0.176),Vector3(-0.296,0.133,0.09),Vector3(-0.065,0.006,0.073),0.064,0.8)
		_wisp(k,Vector3(0.015,-0.053,0.172),Vector3(0.32,0.067,0.12),Vector3(0.033,-0.021,0.049),0.046,2.0)
		_wisp(k,Vector3(0.086,-0.03,0.154),Vector3(0.154,0.15,0.145),Vector3(0.02,0.011,0.041),0.023,0.5)
		_wisp(k,Vector3(-0.06,-0.019,-0.15),Vector3(-0.279,0.081,-0.117),Vector3(-0.018,0.043,-0.042),0.046,1.5)
	return k

static func _wisp(k: MeshKit, start: Vector3, tip: Vector3, bend: Vector3, radius: float, phase: float) -> void:
	var last: Array[Vector3] = []
	var prev:= Color(AIR,0)
	for i in 23:
		var t:= i/22.0
		var axis:= (tip-start+bend*PI*cos(t*PI)).normalized()
		var across:= axis.cross(Vector3.BACK).normalized()
		var center:= start.lerp(tip,t)+bend*sin(PI*t)+across*(sin(t*16+phase)*0.011)
		var row: Array[Vector3] = []
		var tone:= AIR.lerp(LIGHT,0.12+0.33*t+0.1*sin(phase+6*t))
		tone.a = t
		for j in 3:
			var wave:= 1+0.17*sin(t*13+phase+j)+0.18*sin(t*42+j*1.76)
			row.append(center+across*(j-1)*wave*radius*pow(1-t,0.59))
		if i>0:
			for j in 2:
				k._quad_c(last[j],last[j+1],row[j+1],row[j],Vector3.BACK,prev,prev,tone,tone)
		last = row
		prev = tone

static var _sky_shader: Shader
static func material() -> ShaderMaterial:
	if _sky_shader==null:
		_sky_shader = Shader.new()
		_sky_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 sky_tint;
varying float phase;
void vertex() {
	float t = TIME * 2.0;
	phase = VERTEX.x * 19.0 + VERTEX.y * 11.0 + VERTEX.z * 8.0;
	VERTEX.xy += vec2(sin(t + phase), cos(t*1.18 + phase*1.4)) * COLOR.a * 0.018;
	sky_tint = COLOR.rgb;
}
void fragment() {
	float glint = smoothstep(0.83, 1.0, sin(phase - TIME * 1.8));
	ALBEDO = sky_tint + vec3(0.135, 0.057, 0.018) * glint;
}
"""
	var m:= ShaderMaterial.new()
	m.shader = _sky_shader
	return m
