extends RefCounted
## Session local. A new battle starts with clean switches and original gear.
const WEAPONS={"default":"原配武器","empty":"空 · 徒手","nanami":"七海 · 斑纹钝刀","mai":"真依 · 左轮","miwa":"三轮霞 · 日本刀","kashimo":"鹿紫云 · 电棍","toji":"游云 · 三节棍","yuta":"乙骨 · 刀","maki":"释魂刀","higuruma":"审判木槌","kurourushi":"烂生刀","mahoraga":"退魔之剑"}
const SUITS=["nanami","mai","utahime","naoya","gojo_school","yuji","miwa","miwa_grad","kashimo","ryu","choso","gojo","yuta","maki","higuruma","megumi","shoko","inumaki","angel","sukuna_yuji","sukuna_megumi","sukuna_true","yutajo","todo","toji"]
const CHANNELS={"blue":"苍 · 最大输出","fuga":"灶 · 开","sky":"乌鹭 · 动态天空","other":"其他战斗特效"}
var b:Battle
var piloting:=false
var _saved:={}
const OBSERVER_SPEED:=6.5
const OBSERVER_MIN_DISTANCE:=0.54
var unlimited:=false
var instant:=false
var forced:=false
var outfit:="default"
var weapon:="default"
var muted:={}
var attached:Array[Node3D]=[]
var native_parts:Dictionary
var native_dangles:=[]
var base_meshes:={}
var plain_arms:={}
# Rebind only after the new four-armed rig and viewmodel have both been built.
func rebind() -> void:
	var clothing:=outfit
	var tool:=weapon
	native_dangles.clear()
	base_meshes.clear()
	plain_arms.clear()
	attached.clear()
	weapon="default"
	outfit="default"
	b.gojo.debug_weapon="default"
	bind(b)
	change_suit(clothing)
	change_weapon(tool)
	refresh()

var original_arms:Dictionary
var original_grip:bool
var controls:={}
var captions:={}

func bind(owner:Battle) -> void:
	b=owner
	original_arms=b.vm._meshes
	original_grip=b.gojo.rig.grip_r
	native_parts=b.gojo.rig.garment.duplicate()
	for d:Dictionary in b.gojo.rig.dangles:
		if is_cloth(d.name): native_dangles.append(d)
	b.hud.prompt("训练调试   ·   暂停后可换装、切换特效与技能限制",4.0)

func is_cloth(key:String) -> bool:
	return not (key.begins_with("hair") or key.begins_with("wing") or key in ["tail","wheel"])

func tick() -> void:
	var g:=b.gojo
	if unlimited and g.max_ce>0: g.ce=g.max_ce
	if instant:
		for key in g.cd: g.cd[key]=0.0
		g.tech=100.0
		if not g.K.domain.is_empty(): g.dom=100.0
	if forced and g.burnout<1.0: g.burnout=10.0

func option(key:String,on:bool) -> void:
	match key:
		"burn":
			forced=on
			b.gojo.lab_burn=1 if on else -1
			b.gojo.repair_t=-1.0
			b.gojo.burnout=10.0 if on else 0.0
			if on:
				b.gojo._buf.clear()
				if b.gojo.kit in Kits.MIWA: b.roster.end_miwa()
		"ce":
			unlimited=on
			b.gojo.free_ce=on
		"cd": instant=on
		"sky":
			if b.gojo.rig.sky_effect: b.gojo.rig.sky_effect.show_effect(on)
			muted[key]=not on
		_:
			muted[key]=not on
			b.fx.filter_effects(muted)
	tick()
	refresh()

func change_suit(key:String) -> void:
	if outfit==key: return
	if key!="default" and key!="empty" and key not in SUITS: return
	var r:=b.gojo.rig
	# Only remove socketed shells and cloth pendulums. Face, fingers, hair,
	# anatomical extra arms and the weapon keep their original transforms.
	for extra in attached:
		extra.free()
	attached.clear()
	for i in range(r.dangles.size()-1,-1,-1):
		if r.dangles[i].get("borrowed",false): r.dangles.remove_at(i)
	var restore:=key=="default" or key==b.gojo.kit or (key=="empty" and b.gojo.kit in ["uro","kurourushi","mahoraga"])
	for part in native_parts.values(): part.visible=restore
	for d in native_dangles: d.n.visible=restore
	outfit=key
	if restore:
		b.vm.dress(original_arms)
	elif key=="empty":
		if base_meshes.is_empty():
			base_meshes=base_parts()
			plain_arms=b.vm.bare_arms()
		for joint:String in native_parts:
			if base_meshes.has(joint):mount_mesh(r,joint,base_meshes[joint])
		b.vm.dress(plain_arms)
	else:
		var donor:=Rig.build_player(key,true)
		for joint:String in donor.garment:
			mount_mesh(r,joint,donor.garment[joint].mesh)
		for d:Dictionary in donor.dangles:
			if not is_cloth(d.name): continue
			var joint:String=donor.joints.find_key(d.n.get_parent())
			if joint=="":continue
			var pivot:Node3D=d.n
			pivot.get_parent().remove_child(pivot)
			r.joints[joint].add_child(pivot)
			attached.append(pivot)
			var cloth:=d.duplicate()
			cloth.borrowed=true
			r.dangles.append(cloth)
			for mi in pivot.get_children():
				if mi is MeshInstance3D: mi.material_override=r.mat
		donor.free()
		b.vm.dress(MeshKit.group("arms_"+key))
	refresh()

func mount_mesh(r:Rig,joint:String,mesh:Mesh) -> void:
	var item:=r._mesh_node(mesh)
	item.name="Outfit_"+joint
	r.joints[joint].add_child(item)
	attached.append(item)

func base_parts() -> Dictionary:
	# A plain unit mesh for adults. School-age fighters keep an opaque
	# practice base layer, including when both optional slots are empty.
	var key:=b.gojo.kit
	if key=="nanami":return Rig.Nanami.shirt(b.gojo.rig)
	if key in Kits.MIWA:
		var shirt:={}
		Rig.Miwa.tailoring(shirt,key=="miwa_grad",true)
		for bone:String in ["hip_l","hip_r","kn_l","kn_r"]:
			shirt[bone]=b.gojo.rig.garment[bone].mesh
		return shirt
	var c:Color=Viewmodel.ARMS[key][2]
	var plain:=key in ["kashimo","ryu","toji","gojo","higuruma","sukuna_true","choso"]
	var top:=c if plain else Color("354054")
	var bottom:=c if plain else Color("242d42")
	var w:=0.86 if key in ["mai","utahime","miwa","miwa_grad","angel","maki","shoko"] else 1.0
	var parts:={}
	Rig._arms(parts,top,c,c,c,w)
	Rig._legs(parts,bottom,c,c,w,1.0,c,true)
	var torso:=MeshKit.character()
	torso.loft(Transform3D(),[[-0.06,0.15*w,0.106,0,top],[0.08,0.139*w,0.097,0,top],[0.2,0.152*w,0.108,0,top],[0.34,0.194*w,0.123,0.006,top],[0.445,0.213*w,0.106,0,top],[0.49,0.184*w,0.093,0,top],[0.53,0.068*w,0.066,0,top],[0.531,0.06*w,0.06,0,c],[0.61,0.056*w,0.057,0,c]],32,true)
	parts.spine=torso
	parts.hips=MeshKit.character().sphere(MeshKit.t(Vector3(0,-0.015,0)),0.165,32,20,bottom,Vector3(1.02*w,0.79,0.71))
	var result:={}
	for j:String in parts:
		if j in Rig.JOINTS: result[j]=parts[j].commit()
	return result

func change_weapon(key:String) -> void:
	if not WEAPONS.has(key) or key==weapon:return
	var g:=b.gojo
	var r:=g.rig
	var donor:=Kits.model_of(g.kit) if key=="default" else key
	var armed:=donor in WEAPONS and donor not in ["empty","default"]
	var parts:=MeshKit.group("body_"+donor) if armed else {}
	if armed and not parts.has("weapon"):
		b.hud.prompt("武器资源缺失",2.0)
		return
	r.equip_blade(parts)
	r.grip_r=original_grip if key=="default" else armed and donor!="mahoraga"
	r._set_hand("r","fist" if r.grip_r else "open")
	g.debug_weapon=key
	b.vm.equip(donor,armed,g.attack_style())
	weapon=key
	refresh()

func reset() -> void:
	if piloting:pilot(false)
	for k in ["burn","ce","cd"]:option(k,false)
	b.gojo.lab_burn=0
	for k in CHANNELS:option(k,true)
	for k in ["slot_blue","slot_red","slot_purple","slot_sdomain"]:option(k,true)
	change_suit("default")
	change_weapon("default")

func refresh() -> void:
	b.gojo.fists_only=weapon=="empty" and outfit=="empty"
	if b.gojo.kit in Kits.MIWA and weapon=="empty":b.roster.end_miwa()
	for key:String in controls:
		var active:bool={"ce":unlimited,"cd":instant,"burn":forced or b.gojo.burnout>0}.get(key,not muted.get(key,false))
		var btn:Button=controls[key]
		btn.text=captions[key]+"   "+("开" if active else "关")
		btn.add_theme_color_override("font_color",Color("86f5dc" if active else "bfc8dd"))

func switches(m:Node,parent:Control,labels:Dictionary) -> void:
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	parent.add_child(row)
	for key:String in labels:
		var btn:Button=m._button("",func():
			var state:bool={"ce":unlimited,"cd":instant,"burn":forced or b.gojo.burnout>0}.get(key,not muted.get(key,false))
			option(key,not state))
		btn.custom_minimum_size=Vector2(203,57)
		btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size",19)
		captions[key]=labels[key]
		controls[key]=btn
		row.add_child(btn)

func picker(m:Node,row:Control,items:Dictionary,dress:bool) -> void:
	var pick:=OptionButton.new()
	pick.name="Outfit" if dress else "Weapon"
	pick.custom_minimum_size=Vector2(360,58)
	pick.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pick.add_theme_font_size_override("font_size",21)
	pick.get_popup().add_theme_font_size_override("font_size",21)
	pick.get_popup().add_theme_constant_override("v_separation",16)
	pick.get_popup().max_size=Vector2i(600,420)
	var keys:=items.keys()
	for k:String in keys:pick.add_item(("服装    " if dress else "武器    ")+items[k])
	pick.select(keys.find(outfit if dress else weapon))
	pick.item_selected.connect(func(i):
		if dress: change_suit(keys[i])
		else: change_weapon(keys[i]))
	row.add_child(pick)

func open(m:Node) -> void:
	if not b.training:return
	var p:PanelContainer=m.panels.lab
	var body:VBoxContainer=p.get_node("VBoxContainer/Body")
	for child in body.get_children():child.free()
	controls.clear()
	var text:=Label.new()
	text.text=Kits.name_of(b.gojo.kit)+"    /    无冷却补满大招与领域槽    ·    卸下外装与武器时仅可徒手格斗"
	text.add_theme_font_size_override("font_size",19)
	body.add_child(text)
	switches(m,body,{"burn":"术式熔断","ce":"无限咒力","cd":"无冷却"})
	var fx_title:=Label.new()
	fx_title.text="特效显示    ·    伤害与命中判定保持原样"
	fx_title.add_theme_font_size_override("font_size",19)
	body.add_child(fx_title)
	switches(m,body,CHANNELS)
	var skills:={}
	for slot:String in (["blue","sdomain"] if b.gojo.kit=="gojo_school" else ["blue","red","purple"]):
		if not b.gojo.has_slot(slot): continue
		if b.gojo.is_gojo() and slot=="blue":continue
		if b.gojo.kit in ["sukuna_yuji","sukuna_true"] and slot=="purple":continue
		skills["slot_"+slot]=str(Kits.BTN[b.gojo.kit][slot][0])
	if not skills.is_empty():switches(m,body,skills)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	body.add_child(row)
	var base_name:="卸外套 · 便装衬衫" if b.gojo.kit in ["miwa_grad","nanami"] else ("卸外套 · 校服衬衫" if b.gojo.kit=="miwa" else "空 · 基础模型")
	var skins:={"default":"原配服装","empty":base_name}
	for k:String in SUITS:skins[k]=Kits.name_of(k)
	picker(m,row,skins,true)
	picker(m,row,WEAPONS,false)
	var footer:=HBoxContainer.new()
	footer.alignment=BoxContainer.ALIGNMENT_CENTER
	body.add_child(footer)
	var reset_btn:Button=m._button("还原全部",func():
		reset()
		row.get_child(0).select(0)
		row.get_child(1).select(0))
	footer.add_child(reset_btn)
	var takeover:Button=m._button("交还操控" if piloting else "接管宿傩",func():
		pilot(not piloting)
		m._resume())
	reset_btn.pressed.connect(func():takeover.text="接管宿傩")
	footer.add_child(takeover)
	footer.add_child(m._button("继续训练",m._resume))
	for item:Button in footer.get_children():item.custom_minimum_size.x=224
	refresh()
	m._show_panel("lab")


# Store the spectator's state separately. The fighter being inspected is never
# reposed or teleported, even in the middle of a combo or an airborne cast.
func pilot(on:bool)->void:
	if on==piloting or not b.training or (on and b.state!="fight"):return
	b.hud.reset_input()
	piloting=on
	var sk:=b.sukuna
	if on:
		_saved={"view":b.view_mode,"locked":b.view_locked[Battle.View.SECOND],
			"yaw":b.observer_yaw,"pitch":b.observer_pitch,"sk":sk.transform,
			"heading":sk.yaw,"cam":b.cam.global_transform,"fov":b.cam.fov,
			"visible":sk.rig.visible,"vm":b.vm.visible,"body":b.gojo.rig.visible}
		if sk.shadow:
			_saved.shadow=sk.shadow.visible
			sk.shadow.visible=false
		b.view_mode=Battle.View.SECOND
		b.view_locked[Battle.View.SECOND]=false
		sk.rig.visible=false
		b.vm.visible=false
		b.gojo.rig.visible=true
		b._face_observer()
		b.hud.prompt("摇杆移动，滑动转向，点「交还操控」返回",3.5)
		pilot_step(0.0,{})
	else:
		sk.transform=_saved.sk
		sk.yaw=_saved.heading
		if sk.shadow and _saved.has("shadow"):sk.shadow.visible=_saved.shadow
		b.view_mode=_saved.view
		b.view_locked[Battle.View.SECOND]=_saved.locked
		b.observer_yaw=_saved.yaw
		b.observer_pitch=_saved.pitch
		b.cam.global_transform=_saved.cam
		b.cam.fov=_saved.fov
		b.vm.visible=_saved.vm
		b.gojo.rig.visible=_saved.body
		sk.rig.visible=_saved.visible
		_saved.clear()
		b.hud.apply_kit(b.gojo.kit)
		b.hud.prompt("已交还操控",1.1)
		b.hud.update_battle(b,0.0)

func pilot_step(dt:float,inp:Dictionary)->void:
	if not piloting:return
	var sk:=b.sukuna
	var locked:bool=b.view_locked[Battle.View.SECOND]
	if not locked:
		var look:Vector2=inp.get("look",Vector2.ZERO)
		b.observer_yaw-=look.x
		b.observer_pitch=clampf(b.observer_pitch-look.y,-1.52,1.52)
	var mv:Vector2=inp.get("move",Vector2.ZERO)
	var f:=Vector3(sin(b.observer_yaw),0,cos(b.observer_yaw))
	var delta:Vector3=f.cross(Vector3.UP)*mv.x-f*mv.y
	var up:bool=inp.get("jump",false) or inp.get("jump_held",false)
	var down:bool=inp.get("atk",false) or inp.get("atk_held",false)
	delta.y=float(int(up)-int(down))
	var distance:=sk.position.distance_to(b.gojo.position)
	var pace:=lerpf(1.35,OBSERVER_SPEED,smoothstep(1.3,5.5,distance))
	var dest:=sk.position+delta.limit_length(1.0)*pace*dt
	var flat:=Vector3(dest.x-b.gojo.position.x,0,dest.z-b.gojo.position.z)
	if absf(dest.y-b.gojo.position.y)<1.75 and flat.length()<OBSERVER_MIN_DISTANCE:
		var sep:=-f if flat.is_zero_approx() else flat.normalized()
		dest+=sep*OBSERVER_MIN_DISTANCE-flat
	dest.y=clampf(dest.y,0.0,Gojo.FLY_MAX)
	sk.position=b.arena.push_out(dest,sk.radius,delta.y)
	if locked:b._face_observer()
	sk.yaw=b.observer_yaw
	sk.rotation.y=sk.yaw
	var h:=cos(b.observer_pitch)
	var dir:=Vector3(sin(sk.yaw)*h,sin(b.observer_pitch),cos(sk.yaw)*h)
	b.cam.fov=Settings.view_fov[Battle.View.SECOND]
	b.cam.global_transform=Transform3D(Basis.looking_at(dir,Vector3.UP),b._observer_eye())
	b.hud.update_battle(b,dt)
