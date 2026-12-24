extends RefCounted
var passed:=0
var failed:=0
func check(label:String,ok:bool) -> void:
	if ok:passed+=1
	else:failed+=1
	print("LAB ", "PASS " if ok else "FAIL ",label)

func run(m:Node) -> void:
	Settings.ai_on=false
	Settings.voice_on=false
	Settings.start_view=0
	m._open_select()
	m._select_kit("miwa")
	await m.get_tree().process_frame
	check("28 kits + preview",Kits.ORDER.size()==28 and m._uro_button.visible and m.panels.select.size.y<=720)
	m._inspect_uro()
	await m.get_tree().process_frame
	var preview:Rig=m._uro_view.model
	var tri:int=m._visible_triangles(preview)
	check("miwa visible triangles %d"%tri,tri>=1600000 and tri<=1610000)
	check("hair and cloth pendulums",preview.dangles.size()==14)
	preview.joints.head.rotation.x=0.47
	preview.joints.spine.rotation.x=0.38
	preview._secondary(0.05)
	check("independent gravity",preview.dangles[0].rot.length()>0 and preview.dangles[-1].rot.length()>0)
	m._close_uro()
	var sample:="三轮霞调试服装武器徒手无限咒力无冷却动态天空原配电棍迎击简易领域拔刀居合还原全部"
	var missing:=""
	for i in sample.length():
		if not ThemeDB.fallback_font.has_char(sample.unicode_at(i)):missing+=sample[i]
	check("glyphs "+missing,missing=="")
	for key:String in ["miwa","sukuna_yuji","sukuna_true","ryu","kashimo","uro","gojo","mahoraga"]:
		await m.start_battle(451,true,key,true)
		var b:Battle=m.battle
		b.set_process(false)
		b.bot=null
		var g:=b.gojo
		var r:=g.rig
		var lab:=b.lab
		m._v12_run({"move":Vector2.ZERO},2)
		m.toggle_pause()
		var button:Button=m.panels.pause.get_node("VBoxContainer").get_child(3)
		check(key+" debug entry",button.visible and button.text=="训练调试")
		button.pressed.emit()
		await m.get_tree().process_frame
		await m.get_tree().process_frame
		var dims:Vector2=m.panels.lab.size
		check("panel "+str(dims),m.panels.lab.visible and dims.x<=1280 and dims.y<=720 and lab.controls.size()>=9)
		lab.controls.burn.pressed.emit()
		check(key+" forced",g.burnout>0 and not g.ready_for("blue"))
		lab.controls.ce.pressed.emit()
		lab.controls.cd.pressed.emit()
		g.spend(20)
		g.cd.red=9
		g.tech=0
		lab.tick()
		check("independent switches",g.burnout>0 and g.ce==g.max_ce and g.cd.red==0 and g.tech==100)
		lab.controls.burn.pressed.emit()
		check("burnout clear",g.burnout==0 and (g.ready_for("blue") or key=="mahoraga"))
		var old:Mesh=r.garment.el_r.mesh
		match key:
			"sukuna_yuji":
				lab.change_suit("miwa")
				lab.change_weapon("toji")
				check("true form transition",b.restart_body(true))
				r=g.rig
				old=r.garment.el_r.mesh
				check("outfit and weapon after reform",lab.outfit=="miwa" and g.debug_weapon=="toji" and r.gear_nodes.size()==1 and not r.garment.spine.visible and b.vm.weapon!=null)
			"mahoraga":
				lab.change_weapon("empty")
				check("remove arm blade",r.gear_nodes.is_empty() and b.vm.weapon==null)
			"sukuna_true":
				var picker:=m.panels.lab.find_child("Outfit",true,false) as OptionButton
				picker.item_selected.emit(2+lab.SUITS.find("yuji"))
				check("true form + Yuji outfit",lab.outfit=="yuji" and lab.attached.size()>=10 and not r.garment.spine.visible and b.vm.lower_r.mesh==b.vm._meshes["R:relax"])
				for costume:String in lab.SUITS:
					lab.change_suit(costume)
					check("suit "+costume,lab.outfit==costume and (lab.attached.size()>=10 or costume==key))
				lab.change_suit("yuji")
			"ryu":
				for tool:String in ["kashimo","toji","miwa","higuruma","maki","kurourushi","yuta","mahoraga"]:
					lab.change_weapon(tool)
					check("Ryu + "+tool,not r.gear_nodes.is_empty() and b.vm.weapon!=null and b.vm.weapon.mesh!=null and g.attack_style()==("blade" if tool=="mahoraga" else Kits.STYLE[tool]) and g.melee_hit(0).range==Kits.hit(tool,0).range)
				lab.change_weapon("empty")
				check("unequip",r.gear_nodes.is_empty() and not b.vm.weapon and g.attack_style()=="fist")
			"kashimo":
				lab.change_suit("empty")
				check("Kashimo staff retained",r.gear_nodes.size()==1)
				lab.change_weapon("empty")
				check("bare + fists",r.gear_nodes.is_empty() and b.vm.weapon==null and not g.ready_for("blue") and g.fists_only)
			"miwa":
				lab.change_suit("empty")
				check("hair remains",r.joints.head.get_node("Crown").visible and r.dangles[0].n.visible and not r.dangles[-1].n.visible)
				lab.change_suit("yuji")
				lab.change_suit("default")
				check("Miwa suit restored",r.dangles.size()==14 and r.dangles[-1].n.visible)
			"uro":
				lab.option("sky",false)
				b.roster.sendai_cast("blue")
				check("hidden sky still deflects",b.roster.sky_left>0 and not r.sky_effect.panels[0].visible and r.sky_effect.enabled)
				lab.option("burn",true)
				lab.option("sky",true)
				check("burnout wins",not r.sky_effect.panels[0].visible and b.roster.sky_left==0)
				lab.option("burn",false)
				check("sky returns",r.sky_effect.panels[0].visible)
			"gojo":
				lab.option("blue",false)
				b.spawn_blue(g)
				check("blue core hidden",not b.zones[0].core.mi.visible)
				lab.option("blue",true)
				check("active core restored",b.zones[0].core.mi.visible)
				lab.option("blue",false)
		m._resume()
		m._v12_face(2.05)
		var hp:=b.sukuna.hp
		if key=="miwa":
			m._v12_run({"red":true},1)
			m._v12_run({},35)
			check("Miwa enter %s"%[b.stats.get("miwa_counter",0)],g.sd>0 and b.stats.get("miwa_counter",0)==1 and b.sukuna.hp<hp)
			g.position.x+=0.65
			m._v12_run({},3)
			check("leave cancels",g.sd==0 and b.roster.miwa_time==0)
			hp=b.sukuna.hp
			m._v12_face(3)
			m._v12_run({"blue":true},1)
			m._v12_run({},33)
			check("draw",b.sukuna.hp<hp and b.stats.get("miwa_blue",0)==1)
			hp=b.sukuna.hp
			m._v12_face(7)
			m._v12_run({"purple":true},1)
			m._v12_run({},55)
			check("dash",b.sukuna.hp<hp and b.stats.get("miwa_purple",0)==1)
		if key=="sukuna_true":
			lab.option("fuga",false)
			b.roster.player_fuga(g)
			var shot:Dictionary=b.roster.shots.back()
			check("arrow hidden",not shot.vis.mi.visible)
			lab.option("fuga",true)
			check("arrow restored",shot.vis.mi.visible)
			lab.option("fuga",false)
			m._v12_run({},50)
			check("hidden arrow still hits",b.sukuna.hp<hp and not b.roster.fires.is_empty() and not b.roster.fires[0].vis.mi.visible)
		if key=="kashimo":
			m._v12_run({"atk":true},1)
			m._v12_run({},28)
			check("punch damages",b.sukuna.hp<hp)
		if key=="gojo":
			b.spawn_blue(g)
			m._v12_run({},35)
			check("hidden blue damage",b.sukuna.hp<hp)
		lab.reset()
		check(key+" reset",r.garment.el_r.visible and r.garment.el_r.mesh==old and lab.attached.is_empty() and g.debug_weapon=="default" and g.lab_burn==0 and not g.free_ce and not lab.instant)
		g.spend(10)
		g.start_burnout()
		check("auto mode and cost",(g.ce<g.max_ce or not g.K.ce) and is_equal_approx(g.burnout,Gojo.BURNOUT if g.is_gojo() else float(g.K.burnout)))
	await m.start_battle(452,true,"gojo",false)
	m.battle.set_process(false)
	m.toggle_pause()
	check("real battle isolated",not m.battle.lab and not m.panels.pause.get_node("VBoxContainer").get_child(3).visible and m.battle.fx.muted.is_empty())
	m._resume()
	m.hud.unbind()
	m.battle.queue_free()
	m.battle=null
	await m.get_tree().process_frame
	Sfx.shutdown()
	await m.get_tree().create_timer(0.2).timeout
	print("LAB DONE ",[passed,failed])
	m.get_tree().quit(0 if failed==0 else 1)
