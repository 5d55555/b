extends RefCounted
# Battle-local arithmetic bytecode. No native script evaluation, object access or indirect calls.
const OP:= {"or":1,"and":2,"==":3,"!=":3,">":3,"<":3,">=":3,"<=":3,"+":4,"-":4,"*":5,"/":5,"neg":6}
const STATS:= ["power","speed","guard","regen","haste"]
const EVENTS:= ["pay","gain","buff","hit","hurt","flash","tick"]
const POOL:= ["hp","ce","dom","tech","burnout","enemy_burnout","cd_blue","cd_red","cd_heal","cd_blink","cd_sdomain"]
const SPECIAL:= ["life","lock_domain","lock_rct"]
const NAMES:= ["max_hp","max_ce","enemy_hp","enemy_max_hp","enemy_ce","inside","mine","hostile","distance","air","zone","chain","damage","elapsed","left","dt","hits","hurts","flashes","time"]
var lines:= []
var clock:= []
var mods:= {}
var elapsed:= 0.0
var hits:= 0
var hurts:= 0
var flashes:= 0
var active:= false
var reset_lock:= 0.0

func expr(source: String) -> Array:
	var lexer:= RegEx.new()
	lexer.compile(r"[a-z_][a-z_0-9]*|[0-9]+\.?[0-9]*|\.[0-9]+|>=|<=|!=|==|[+*/()<>-]")
	var parts:= lexer.search_all(source)
	if parts.is_empty() or parts.size()>64:
		return []
	var code:= []
	var stack:= []
	var prev:= 0
	var value:= true
	for m in parts:
		if not source.substr(prev,m.get_start()-prev).strip_edges().is_empty():
			return []
		prev = m.get_end()
		var q: String = m.get_string()
		if q=="(" and value:
			stack.push_back(q)
		elif q==")" and not value:
			while stack.size() and stack.back()!="(":
				code.append(stack.pop_back())
			if stack.is_empty():
				return []
			stack.pop_back()
		elif value and q=="-":
			stack.append("neg")
		elif value and (q.is_valid_float() or q in NAMES or q in POOL):
			code.append(float(q) if q.is_valid_float() else q)
			value = false
		elif not value and q in OP and q!="neg":
			while stack.size() and stack.back()!="(" and OP[stack.back()]>=OP[q]:
				code.append(stack.pop_back())
			stack.append(q)
			value = true
		else:
			return []
	if value or not source.substr(prev).strip_edges().is_empty() or "(" in stack:
		return []
	while stack.size():
		code.append(stack.pop_back())
	return code

func calc(code: Array,s: Dictionary) -> float:
	var stack:= []
	for t in code:
		if t is float:
			stack.append(t)
		elif s.has(t):
			stack.append(s[t])
		elif t=="neg":
			if stack.is_empty():
				return NAN
			stack.append(-float(stack.pop_back()))
		else:
			if stack.size()<2:
				return NAN
			var y:= float(stack.pop_back())
			var x:= float(stack.pop_back())
			var z:= 0.0
			match t:
				"+": z=x+y
				"-": z=x-y
				"*": z=x*y
				"/":
					if absf(y)<0.000001:
						return NAN
					z=x/y
				">": z=float(x>y)
				"<": z=float(x<y)
				">=": z=float(x>=y)
				"<=": z=float(x<=y)
				"==": z=float(is_equal_approx(x,y))
				"!=": z=float(not is_equal_approx(x,y))
				"and": z=float(x!=0 and y!=0)
				"or": z=float(x!=0 or y!=0)
				_: return NAN
			stack.append(z)
		if not is_finite(float(stack.back())) or absf(float(stack.back()))>1e10:
			return NAN
	return float(stack[0]) if stack.size()==1 else NAN

func compile_rule(src: String, timer: String) -> bool:
	if src.length()>1536 or timer.length()>160:
		return false
	var re:= RegEx.new()
	re.compile(r"^([a-z]+)\s+([a-z_]+)\s*([+*/-]?=)\s*(.+)$")
	clock = expr(timer if timer!="" else "1")
	if clock.is_empty():
		return false
	var last:= -1
	var reward:= false
	for raw in src.to_lower().replace("\n",";").replace("；",";").split(";",false):
		var line:= raw.strip_edges()
		if line.is_empty():
			continue
		var m:= re.search(line)
		if not m or lines.size()>=16:
			return false
		var ev:= m.get_string(1)
		var k:= m.get_string(2)
		var op:= m.get_string(3)
		var args:= m.get_string(4).split(" if ",true,1)
		var test:= expr(args[1]) if args.size()>1 else [1.0]
		var rhs:= expr(args[0])
		var stage:= mini(EVENTS.find(ev),2)
		if stage<0 or stage<last or rhs.is_empty() or test.is_empty():
			return false
		last = stage
		if ev=="buff":
			if k not in STATS:
				return false
		elif k not in POOL and not (ev=="pay" and k in SPECIAL):
			return false
		if ev=="pay" and (args.size()>1 or k=="enemy_burnout"):
			return false
		if ev!="pay":
			reward = true
		lines.append({"event":ev,"key":k,"op":op,"rhs":rhs,"test":test})
	return reward and lines[0].event=="pay"

func context(b,dt:=0.0,damage:=0.0) -> Dictionary:
	var g = b.gojo
	var e = b.sukuna
	var mine: bool = b.domain in ["void","kdomain","pshrine","court","clash"]
	var hostile: bool = b.domain=="clash" or (b.domain=="shrine" and b.in_shrine(g.position))
	var s:= {"hp":g.hp,"ce":g.ce,"dom":g.dom,"tech":g.tech,"burnout":g.burnout,"max_hp":g.max_hp,"max_ce":g.max_ce,"enemy_hp":e.hp,"enemy_max_hp":e.max_hp,"enemy_ce":e.ce,"enemy_burnout":e.burnout,"mine":float(mine),"hostile":float(hostile),"inside":float(mine or hostile),"air":float(g.position.y>0.001 and not g.supported),"distance":g.position.distance_to(e.position),"zone":g.zone,"chain":g.bf_chain,"damage":damage,"dt":dt,"elapsed":elapsed,"left":g.pact_time,"hits":hits,"hurts":hurts,"flashes":flashes,"time":b.stats.time}
	for k in POOL:
		if k.begins_with("cd_"):
			s[k] = g.cd.get(k.trim_prefix("cd_"),0.0)
	return s

func run(ev: String,s: Dictionary) -> bool:
	for row in lines:
		if row.event!=ev:
			continue
		var check:= calc(row.test,s)
		if not is_finite(check):
			return false
		if check==0:
			continue
		var v:= calc(row.rhs,s)
		var k: String = row.key
		var old:= float(s.get(k,0))
		match row.op:
			"+=": v=old+v
			"-=": v=old-v
			"*=": v=old*v
			"/=":
				if absf(v)<0.000001:
					return false
				v=old/v
		if not is_finite(v) or absf(v)>1e8:
			return false
		if ev=="pay":
			if k in SPECIAL:
				if v!=1:
					return false
			elif k=="burnout" or k.begins_with("cd_"):
				if v<=old or v>3600:
					return false
			elif k=="dom" and v==0:
				if old<1:
					reset_lock=5
			elif v>=old or v<0 or (k=="hp" and v<1):
				return false
		elif k in ["burnout","enemy_burnout"] or k.begins_with("cd_"):
			if v<0 or v>3600 or (k=="enemy_burnout" and v<old):
				return false
		if k=="hp":
			v=clampf(v,1,s.max_hp)
		elif k=="ce":
			v=clampf(v,0,s.max_ce)
		elif k in ["tech","dom"]:
			v=clampf(v,0,100)
		s[k]=v
	return true

func commit(b,s: Dictionary) -> void:
	var g = b.gojo
	if s.ce<g.ce:
		g.ce_delay=0.7
	g.hp=s.hp
	g.ce=s.ce
	g.dom=s.dom
	g.tech=s.tech
	for key in POOL:
		if key.begins_with("cd_"):
			var slot: String = key.trim_prefix("cd_")
			if g.cd.has(slot):
				g.cd[slot]=s[key]
	if s.burnout>g.burnout:
		b.force_burn(g,s.burnout)
	elif s.burnout<g.burnout:
		g.burnout=s.burnout
		if g.burnout<=0:
			b.on_burnout_end(true)
	if s.enemy_burnout>b.sukuna.burnout:
		b.force_burn(b.sukuna,s.enemy_burnout)

func install(b,a: Dictionary) -> bool:
	var g = b.gojo
	var req: Dictionary = b.vow_request
	if req.is_empty() or not g.alive or not b.sukuna.alive or g.kit!=req.kit or b.state!="fight" or g.kit=="mahoraga" or not g.pact.is_empty():
		return false
	if not a.get("code") is String or not a.get("clock","") is String or not (a.get("seconds",15) is float or a.get("seconds",15) is int):
		return false
	var sec:= float(a.get("seconds",15))
	if not is_finite(sec) or sec<0 or sec>3600 or not compile_rule(a.code,a.get("clock","")):
		return false
	var s:= context(b)
	s.left=sec
	var cost:= "script"
	var instant:= true
	var reset:= false
	for row in lines:
		var k: String = row.key
		if row.event not in ["pay","gain"]:
			instant=false
		if (k in ["dom","lock_domain"] and not g.has_slot("domain")) or (k=="lock_rct" and not g.has_slot("heal")) or (k.begins_with("cd_") and not g.cd.has(k.trim_prefix("cd_"))):
			return false
		if k=="dom" and row.event=="pay":
			reset=true
		if k in SPECIAL:
			if cost!="script":
				return false
			cost={"life":"life","lock_domain":"domain","lock_rct":"rct"}[k]
	if (cost=="life")!=bool(req.life) or (cost=="life" and (sec<=0 or a.get("clock","") not in ["","1"])):
		return false
	if not run("pay",s) or not run("gain",s) or not is_finite(calc(clock,s)):
		return false
	# Test the initial buff in scratch memory before charging.
	if not run("buff",s.duplicate()) or not run("tick",s.duplicate()):
		return false
	var label: String = req.terms.left(36)
	if reset and s.dom==0:
		label = "领域归零"+("·缓充5秒" if reset_lock>0 else "")
		for row in lines:
			if row.event=="buff" and row.key=="power":
				var bonus:= calc(row.rhs,s)
				if is_finite(bonus) and row.op in ["=","+="]:
					label+=(" · 域内" if "inside" in row.test or "inside" in clock else " · ")+"输出%+.1f%%"%bonus
		if s.hp>g.hp:
			label+=" · 回血+%d"%roundi(s.hp-g.hp)
	b.vow_delay=maxf(b.vow_delay,reset_lock)
	commit(b,s)
	if not instant or cost!="script":
		g.pact={"cost":cost,"gift":"script","kit":g.kit,"terms":label,"permanent":sec==0,"vm":self}
		g.pact_time=sec
	b.vow_source=a.code+("  ·  "+str(sec)+"s" if not instant and sec>0 else "")+("  ·  clock="+str(a.clock) if a.get("clock","1") not in ["","1"] else "")
	b.overheard=req.heard
	if b.overheard:
		b.remember("听到束缚成立",label)
		b.sukuna.think_t=0.0
	b.fx.ring(g.center(),Color("ffdc91"),0.18,2.5,0.6)
	b.pact_tick(0.0)
	b.verdict(req.id,"成立 · "+label)
	return true

func step(b,dt: float) -> float:
	var s:= context(b,dt)
	var test:= calc(clock,s)
	active=is_finite(test) and test!=0
	mods.clear()
	if not active:
		return 0.0
	var delta:= dt if b.gojo.pact.permanent else minf(dt,b.gojo.pact_time)
	s.dt=delta
	if delta>0 and run("tick",s):
		commit(b,s)
	elapsed+=delta
	if run("buff",s):
		for key in STATS:
			mods[key]=float(s.get(key,0))
	return delta

func event(b,kind: String,damage: float) -> void:
	if not active or not b.gojo.alive or b.gojo.hp<=0:
		return
	match kind:
		"hit": hits+=1
		"hurt": hurts+=1
		"flash": flashes+=1
	var s:= context(b,0.0,damage)
	if run(kind,s):
		commit(b,s)
