extends RefCounted

var passed:= 0
var failed:= 0

func check(label: String, ok: bool) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("SENDAI ", "PASS " if ok else "FAIL ",label)

func run(m: Node) -> void:
	Settings.ai_on = false
	Settings.sfx_volume = 0
	var a: Arena = m.arena
	m._open_select()
	var btn: Button = m.panels.select.find_child("sendai",true,false)
	btn.button_pressed = true
	btn.pressed.emit()
	check("select Sendai",Settings.map_id=="sendai")
	var cf:= ConfigFile.new()
	check("map persisted",cf.load(Settings.PATH)==OK and cf.get_value("game","map")=="sendai")
	check("shared street props",a.car_mesh.get_aabb().size.z>4.3 and a._lamp_mm.mesh.get_aabb().size.y>7.1)
	var font:= ThemeDB.fallback_font
	var sample:= "仙台駅西口定禅寺通胀相穿血百敛赤鳞跃动超新星乌鹭亨子折面扭空宇守罗弹石流龙花岗岩爆射轰拳黑沐死蜚蠊群烂生刀孵化土中蠕定单性生殖"
	sample+="侧面正面预览近景扭空返回全身左右拖动旋转训练场第一二三人称锁定视角滑动天幕折界花岗岩炮阵必中隔空抓取"
	sample+="镜头设置上方选择下局的开局视角视野越小画面越近第三人称跟随距离米°恢复默认保存并返回"
	sample+="手部腿部足部握拳张手"
	var missing:= ""
	for i in sample.length():
		if not font.has_char(sample.unicode_at(i)):
			missing += sample[i]
	check("glyphs "+missing,missing.is_empty())
	for kit: String in Kits.SENDAI:
		m._sel_btns[kit].pressed.emit()
		await m.get_tree().process_frame
		await m.get_tree().process_frame
		var sz: Vector2 = m.panels.select.size
		check("%s selection %s"%[kit,sz],m._sel_kit==kit and sz.x<=1280 and sz.y<=720)
		if kit=="choso":
			m._uro_button.pressed.emit()
			await m.get_tree().process_frame
			var viewer=m._uro_view
			check("Choso has his own preview",viewer.kit=="choso" and not viewer.model.sky_effect and viewer.find_child("熔断",true,false)==null)
			viewer.find_child("侧面",true,false).pressed.emit()
			viewer._process(0.08)
			check("Choso profile",is_equal_approx(viewer.model.rotation.y,-PI*0.5))
			m._on_back()
			await m.get_tree().process_frame
		if kit=="uro":
			m._uro_button.pressed.emit()
			await m.get_tree().process_frame
			var view=m._uro_view
			check("Uro portrait live",is_instance_valid(view) and view.model.sky_effect.panels.size()==2 and not m.panels.select.visible)
			await m.get_tree().process_frame
			var vp: SubViewport=view.model.get_viewport()
			var box: Rect2=view.find_child("返回",true,false).get_global_rect()
			check("Uro preview viewport %s controls %s"%[vp.size,box],vp.size.x>=1024 and vp.size.y>=576 and view.get_global_rect().encloses(box) and box.position.x>view.size.x*0.6 and vp.get_camera_3d()==view.lens)
			var drag:=InputEventScreenDrag.new()
			drag.relative=Vector2(144,0)
			view._gui_input(drag)
			view.find_child("近景",true,false).pressed.emit()
			view.find_child("扭空",true,false).pressed.emit()
			view._process(0.1)
			check("Uro portrait rotation zoom and cast",view.model.rotation.y>0 and view.lens.fov<29 and view.model.sky_effect.strength>0)
			view.find_child("熔断",true,false).pressed.emit()
			check("burnout preview",not view.model.sky_effect.enabled and view.find_child("扭空",true,false).disabled)
			view.find_child("熔断",true,false).pressed.emit()
			check("preview restore",view.model.sky_effect.enabled and not view.find_child("扭空",true,false).disabled)
			var hand:Button=view.find_child("手部",true,false)
			hand.pressed.emit()
			for tick in 10:
				view._process(0.075)
			check("detail wrist in frame",hand.text=="握拳" and view.lens.fov<5 and view.lens.is_position_in_frustum(view.model.hand_r.global_position))
			hand.pressed.emit()
			view._process(0.04)
			check("fist detail",hand.text=="张手" and view.model._hands.r.fist.visible and not view.model._hands.r.open.visible)
			hand.pressed.emit()
			check("open hand",view.model._hands.r.open.visible and not view.model._hands.r.fist.visible)
			view.find_child("腿部",true,false).pressed.emit()
			view._process(0.04)
			check("thigh detail",view.lens.is_position_in_frustum(view.model.joints.kn_l.global_position) and view.lens.fov<12)
			view.find_child("足部",true,false).pressed.emit()
			view._process(0.04)
			var feet:=true
			for side in ["l","r"]:
				var toe:Vector3=view.model.joints["kn_"+side].to_global(Vector3(0,-0.57,0.15))
				feet=feet and view.lens.is_position_in_frustum(toe)
			check("feet detail",feet and view.lens.rotation.x < -0.4)
			view.find_child("近景",true,false).pressed.emit()
			for tick in 10:
				view._process(0.075)
			check("detail exit",view.lens.fov>24 and absf(view.lens.rotation.x)<0.001 and hand.text=="手部")
			m._on_back()
			await m.get_tree().process_frame
			check("Uro portrait closes",not is_instance_valid(view) and m.panels.select.visible and m._sel_kit=="uro")
		await m._v12_fresh(kit)
		var b: Battle = m.battle
		var g:= b.gojo
		var s:= b.sukuna
		var r:= b.roster
		check(kit+" spawn",b.initial_kit==kit and b.vm.kit==kit and b.rec.map_id=="sendai" and a.sendai.slots.size()==4 and a.building_at(g.position,0.5)<0 and a.building_at(s.position,0.5)<0)
		m._v12_face(4.0)
		var initial:= s.hp
		var energy:= g.ce
		m._v15_tap("blue",36)
		check(kit+" cast cost + cooldown",g.ce<energy and not g.ready_for("blue") and b.stats.get(kit+"_blue",0)==1)
		match kit:
			"choso":
				check("blood hit + orb",s.hp<initial and r.blood_orbs==1 and g.hp==g.max_hp)
				for i in 4:
					r._shot_hit({"kind":"blood","dmg":1.0},s,g.forward())
				check("orbs capped",r.blood_orbs==3)
			"uro":
				var h:= {"kind":"dismantle","dmg":90.0,"knock":3.0,"stun":0.1}
				g.yaw += PI
				check("blind side",not r.bend_sky(s,h) and r.sky_left>0)
				g.yaw -= PI
				check("raw stays lethal",not r.bend_sky(s,{"kind":"dismantle","raw":true,"dmg":500.0}))
				b._hit_player(s,h,g.forward())
				check("reflect only once",g.hp==g.max_hp and s.hp<initial and r.sky_left==0 and r.sky_bonus>0)
				b._hit_player(s,h,g.forward())
				check("second attack connects",g.hp<g.max_hp)
			"ryu": check("granite hit",r.output==35 and s.hp<initial)
			"kurourushi": check("infested",s.hp<initial and r.infest.has(s) and b.vm.weapon!=null)
		m._v12_face(3.0)
		initial = s.hp
		m._v15_tap("red",34)
		if kit=="choso":
			check("flowing red scale",r.scale_left>4 and r.out_mult("melee")>=1.25)
		else:
			check(kit+" red hit",s.hp<initial)
		if kit=="ryu":
			check("charged output",r.output==65)
			for i in 4:
				r._shot_hit({"kind":"granite","dmg":1.0},s,g.forward())
			check("output capped",r.output==100)
		if kit=="uro":
			check("sky counter spent",r.sky_bonus==0)
			m._v12_run({"jump_held":true},8)
			check("flight",g.position.y>0.2)
		if kit=="kurourushi":
			initial = s.hp
			check("eggs laid",r.eggs.has(s))
			m._v12_run({},36)
			check("hatch",s.hp<initial and r.eggs.is_empty())
		m._v12_face(4.0)
		g.vel = Vector3.ZERO
		s.vel = Vector3.ZERO
		initial = s.hp
		m._v15_tap("purple",59)
		check(kit+" finisher",g.tech<100 and initial>s.hp and r.output==0 and r.blood_orbs==0 and r.infest.is_empty() and b.stats.get(kit+"_purple",0)==1)
		if kit=="kurourushi":
			g.apply_damage(9999,Vector3.ZERO,0)
			check("offspring",g.alive and is_equal_approx(g.hp,g.max_hp*0.22) and not r.offspring)
			g.apply_damage(9999,Vector3.ZERO,0)
			check("second KO",not g.alive)
		if kit=="choso":
			b.rec.stop()
			m.start_replay()
			await m.get_tree().process_frame
			m.replay.seek(m.replay.t_end*0.6)
			check("replay seek",a.map_id=="sendai" and a.sendai.slots.size()==4)
			m.replay.close()
			await m.get_tree().process_frame
	await _lens(m)
	await _practice(m)
	a.set_mode("normal")
	a.reset_destruction()
	var landing:= a.push_out(Vector3(15,4.9,-36),0.4,-5)
	check("skywalk landing",a.landed and is_equal_approx(landing.y,5.2))
	check("rising through deck",is_equal_approx(a.push_out(Vector3(15,4.9,-36),0.4,8).y,4.9))
	check("walk under",a.push_out(Vector3(15,0,-36),0.4).y==0)
	check("stairs",is_equal_approx(a.push_out(Vector3(-15,2.4,-25.8),0.4,-1).y,2.6))
	var slot:= a.building_at(Vector3(12,2,-52),0.4)
	check("station facade collision",slot>=0)
	check("four rows and plaza",a.sendai.trees.multimesh.instance_count==100)
	if slot>=0:
		a.collapse(slot,Vector3.RIGHT)
		a.tick_destruction(0.2)
		check("one wing down",a.sendai.floor_at(Vector3(15,0,-36))<0 and a.sendai.floor_at(Vector3(-15,0,-36))>0)
	a.update_stream(Vector3(900,0,900),999)
	check("unload landmarks",a.sendai.slots.is_empty())
	a.update_stream(Vector3.ZERO,999)
	check("reload ruins",a.sendai.decks.size()==1)
	a.reset_destruction()
	check("restore landmarks",a.sendai.decks.size()==2)
	a.set_mode("void")
	check("void hides scenery",not a.sendai.visible and a.push_out(Vector3(15,5,-36),0.4,-1).y==5)
	a.set_mode("normal")
	a.apply_quality(0)
	check("mobile LOD",a.sendai.visible and a.sendai.trees.multimesh.mesh==a.sendai.sparse)
	a.select_map("shinjuku")
	a.reset_destruction()
	check("back to Shinjuku",a.sendai==null and a.map_id=="shinjuku" and a.loaded_count==25)
	m.hud.unbind()
	m.battle.queue_free()
	m.battle = null
	await m.get_tree().process_frame
	Sfx.shutdown()
	await m.get_tree().create_timer(0.2).timeout
	print("SENDAI DONE ",[passed,failed])
	m.get_tree().quit(0 if failed==0 else 1)

func _tap_view(m: Node, key: Label) -> void:
	var e:= InputEventScreenTouch.new()
	e.pressed = true
	e.position = key.get_global_rect().get_center()
	m.hud._input(e)
	e.pressed = false
	m.hud._input(e)
	m._v12_run({"move":Vector2.ZERO},1)

func _top_keys(m: Node) -> void:
	for vs in [Vector2(1280,720),Vector2(1536,709),Vector2(1600,720),Vector2(1280,960),Vector2(1280,1280),Vector2(2560,1440)]:
		var slots:=Hud.top_controls(vs)
		var ok:=true
		for a in slots:
			ok=ok and Rect2(Vector2.ZERO,vs).encloses(slots[a])
			for b in slots:
				if a!=b and slots[a].grow(2).intersects(slots[b]):
					ok=false
		check("top hit targets %s"%vs,ok)
	m._say_frame()
	var keys: Array[Rect2]=[m.say_entry.get_global_rect(),m.agito_entry.get_global_rect(),m.hud.top_slots.pause,
		m.hud.view_button.get_global_rect(),m.hud.lock_button.get_global_rect()]
	var safe:bool=m.say_entry.visible and m.agito_entry.visible and m.hud.lock_button.visible
	for i in keys.size():
		for j in i:
			safe=safe and not keys[i].intersects(keys[j])
	check("live speech, summon, pause, view, lock %s"%str(keys),safe)
	for key in [m.say_entry,m.agito_entry]:
		var e:=InputEventScreenTouch.new()
		e.index=6
		e.pressed=true
		e.position=key.get_global_rect().get_center()
		m.hud._input(e)
		check(key.text+" no camera action",m.battle.view_mode==Battle.View.THIRD and m.battle.view_locked[1] and not m.hud._look.has(6))
		e.pressed=false
		m.hud._input(e)

func _lens(m: Node) -> void:
	m._open_settings("title")
	await m.get_tree().process_frame
	await m.get_tree().process_frame
	check("settings fit %s"%m.panels.settings.size,m.panels.settings.size.y<=720)
	var body:=m.panels.settings.get_node("VBoxContainer/Body") as VBoxContainer
	for btn in body.get_child(0).get_children():
		if btn.text.begins_with("镜头设置"):
			btn.pressed.emit()
	await m.get_tree().process_frame
	await m.get_tree().process_frame
	var panel: PanelContainer=m.panels.lens
	check("lens fits %s"%panel.size,panel.visible and panel.size.x<=1280 and panel.size.y<=720)
	var option: Button=panel.get_node("VBoxContainer/Body").get_child(0).get_child(1)
	option.pressed.emit()
	for i in 3:
		panel.find_child("Fov%d"%i,true,false).value=[71,56,82][i]
	panel.find_child("Distance",true,false).value=2.65
	m._on_back()
	Settings.start_view=0
	Settings.follow_distance=7
	Settings.view_fov=Settings.FOV_DEFAULT.duplicate()
	Settings._load()
	check("lens persistence",Settings.start_view==1 and is_equal_approx(Settings.follow_distance,2.65) and Settings.view_fov==[71.0,56.0,82.0])
	for mode in [Battle.View.THIRD,Battle.View.SECOND,Battle.View.FIRST]:
		Settings.start_view=mode
		await m.start_battle(807,true,"uro",true)
		var b:Battle=m.battle
		b.set_process(false)
		b.bot=null
		m._v12_run({},3)
		check("start view %d FOV %.2f"%[mode,b.cam.fov],b.view_mode==mode and is_equal_approx(b.cam.fov,Settings.view_fov[mode]) and b.vm.visible==(mode==0) and b.sukuna.rig.visible!=(mode==2))
		if mode==Battle.View.THIRD:
			var head:=b.gojo.position+Vector3.UP*1.83
			var near:=b.cam.unproject_position(b.gojo.position).y-b.cam.unproject_position(head).y
			Settings.follow_distance=4.1
			Settings.view_fov[1]=72
			b._camera(0)
			var far:=b.cam.unproject_position(b.gojo.position).y-b.cam.unproject_position(head).y
			Settings.follow_distance=Settings.FOLLOW_DEFAULT
			Settings.view_fov[1]=Settings.FOV_DEFAULT[1]
			b._camera(0)
			var feet:=b.cam.unproject_position(b.gojo.position)
			var top:=b.cam.unproject_position(head)
			var screen:=b.cam.get_viewport().get_visible_rect()
			var ratio:=(feet.y-top.y)/screen.size.y
			check("third person near %.1f far %.1f default %.1f%%"%[near,far,100*ratio],near>far*1.5 and ratio>0.42 and screen.has_point(feet) and screen.has_point(top))
	m.toggle_pause()
	m._open_settings("pause")
	m._open_lens()
	m.panels.lens.find_child("Fov0",true,false).value=68
	m._close_lens()
	m._show_panel("pause")
	m._resume()
	m._v12_run({},2)
	check("resume uses new lens",is_equal_approx(m.cam.fov,68.0) and m.battle.view_mode==Battle.View.FIRST)
	Settings.view_fov=Settings.FOV_DEFAULT.duplicate()
	Settings.save()

func _practice(m: Node) -> void:
	for kit: String in Kits.ORDER:
		await m.start_battle(803,true,kit,true)
		var b: Battle = m.battle
		b.set_process(false)
		b.bot = null
		var g:= b.gojo
		var s:= b.sukuna
		var r:= b.roster
		var stop:= s.global_transform
		var health:= g.hp
		m._v12_run({"move":Vector2.ZERO},2)
		_tap_view(m,m.hud.view_button)
		if kit=="sukuna_megumi":
			_top_keys(m)
		var third:= b.view_mode==Battle.View.THIRD and not b.vm.visible and g.rig.visible and s.rig.visible
		_tap_view(m,m.hud.lock_button)
		var yaw:= g.look_yaw
		m._v12_run({"look":Vector2(0.33,0)},1)
		third = third and absf(g.look_yaw-yaw)>0.3
		_tap_view(m,m.hud.view_button)
		var second: bool = b.view_mode==Battle.View.SECOND and g.rig.visible and not s.rig.visible and b.view_locked[b.view_mode]
		_tap_view(m,m.hud.lock_button)
		yaw = b.observer_yaw
		m._v12_run({"look":Vector2(-0.43,0.2)},1)
		second = second and absf(b.observer_yaw-yaw)>0.4 and absf(g.look_yaw-PI)<0.001
		_tap_view(m,m.hud.view_button)
		check(kit+" camera cycle",third and second and b.view_mode==0 and not g.rig.visible and s.rig.visible and b.vm.visible)
		s.bf_taken = 4
		b._deal(s,3*s.max_hp,"melee",Vector3.ONE*50,1.6)
		m._v12_run({"move":Vector2.ZERO},8)
		check(kit+" stationary dummy",b.state=="fight" and stop.is_equal_approx(s.global_transform) and s.hp==s.max_hp and s.alive and g.hp==health and s.action=="" and not b.taunt_spoke)
		if kit not in ["uro","ryu"]:
			continue
		check(kit+" domain key",g.has_slot("domain") and not m.hud._hidden.has("domain") and g.ready_for("domain"))
		g.position = Vector3(0,0,48)
		g.look_yaw = 0
		m._v15_tap("domain",43)
		check(kit+" expanded",b.domain=="kdomain" and b.arena.mode==r.domain_mode() and g.dom<10)
		var prev:= s.hp
		m._v12_run({"move":Vector2.ZERO},25)
		check(kit+" automatic sure hit",s.hp<prev)
		for slot: String in ["blue","red","purple"]:
			var hp:= s.hp
			s.invuln = 4.0
			r.sendai_cast(slot)
			check(kit+" distant rear "+slot,s.hp<hp and s.invuln==0)
		check(kit+" static through domain",s.global_transform==stop and g.hp==health)
		m._v12_run({"move":Vector2.ZERO},370)
		check(kit+" domain burnout",b.domain=="" and g.burnout>0 and not g.ready_for("domain") and b.arena.mode=="normal")
		if kit=="uro":
			var sky=g.rig.sky_effect
			check("both panels off after domain",not sky.enabled and not sky.panels[0].visible and not sky.panels[1].visible)
			m._v12_run({"move":Vector2.ZERO},610)
			check("sky restored after cooldown",sky.enabled and sky.panels[0].visible and sky.panels[1].visible)
			b.rec.snap(b,true)
			var idle_at:= b.rec.clock
			m._v12_run({"move":Vector2.ZERO},10)
			r.sendai_cast("blue")
			r.sky_bonus = 5
			check("burnout for power",b.bind_pact(true,"burnout","power",0,25,4))
			m._v12_run({"jump_held":true},15)
			check("vow stops flight, counters and draw",not sky.enabled and sky.strength==0 and r.sky_left==0 and r.sky_bonus==0 and not g.thrusting and not g.ready_for("red") and not r.bend_sky(s,{"kind":"melee"}))
			b.rec.snap(b,true)
			var frame:= Recorder.decode(b.rec.frames.back())
			check("record burnout",frame.f[0].sky.x==0)
			var saved_at:= b.rec.clock
			m._v12_run({"move":Vector2.ZERO},245)
			check("sky and guard restored separately",sky.enabled and r.sky_left==0 and r.sky_bonus==0 and g.ready_for("red"))
			b.rec.stop()
			m.start_replay()
			await m.get_tree().process_frame
			m.replay.seek(saved_at+1.0)
			m.replay._apply_frame()
			check("seek into burnout",not m.replay._rig(0).sky_effect.enabled)
			m.replay.seek(idle_at+0.02)
			m.replay._apply_frame()
			check("rewind restores sky",m.replay._rig(0).sky_effect.enabled)
			m.replay.close()
			await m.get_tree().process_frame
