extends Control
## Inspect the same rig, render passes and quality setting as the battle.
## The viewport is only alive while the inspector is open.
signal closed
var kit:="uro"
var model: Rig
var lens: Camera3D
var zoom:=0.0
var target:=0.0
var turn:=0.0
var profile: Button
enum Inspect { BODY, HAND, LEGS, FEET, EAR }
var inspect_mode:=Inspect.BODY
var hand_key: Button
var detail: Button
var closed_hand:=false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var display:=SubViewportContainer.new()
	display.mouse_filter=Control.MOUSE_FILTER_IGNORE
	display.stretch=true
	add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vp:=SubViewport.new()
	vp.own_world_3d=true
	vp.handle_input_locally=false
	var lite:=Settings.effective_quality()==0
	vp.msaa_3d=Viewport.MSAA_DISABLED if lite else Viewport.MSAA_2X
	display.add_child(vp)
	lens=Camera3D.new()
	lens.position=Vector3(0,1.15,4.45)
	lens.near=0.1
	lens.far=15
	lens.environment=Environment.new()
	lens.environment.background_mode=Environment.BG_SKY
	var gradient:=ProceduralSkyMaterial.new()
	gradient.sky_top_color=Color("5489b8")
	gradient.sky_horizon_color=Color("9bcde8")
	gradient.sky_curve=0.35
	gradient.ground_horizon_color=gradient.sky_horizon_color
	gradient.ground_bottom_color=Color("e2f4ff")
	gradient.ground_curve=0.32
	lens.environment.sky=Sky.new()
	lens.environment.sky.sky_material=gradient
	vp.add_child(lens)
	lens.current=true
	model=Rig.build_player(kit,lite)
	vp.add_child(model)
	_frame()
	var title:=Label.new()
	title.text=Kits.name_of(kit)
	title.position=Vector2(42,30)
	title.add_theme_font_size_override("font_size",34)
	title.add_theme_color_override("font_color",Color("182542"))
	title.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(title)
	var hint:=Label.new()
	hint.text="左右拖动旋转"
	hint.position=Vector2(44,88)
	hint.add_theme_font_size_override("font_size",19)
	hint.add_theme_color_override("font_color",Color("213457"))
	hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(hint)
	var buttons:=VBoxContainer.new()
	buttons.add_theme_constant_override("separation",14)
	add_child(buttons)
	buttons.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT,Control.PRESET_MODE_MINSIZE,40)
	buttons.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	buttons.grow_vertical=Control.GROW_DIRECTION_BOTH
	detail=_add_button(buttons,"近景")
	detail.pressed.connect(func():
		target=1.0-target
		_inspect(Inspect.BODY))
	profile=_add_button(buttons,"侧面")
	profile.pressed.connect(func():
		turn = 0.0 if absf(wrapf(turn+PI*0.5,-PI,PI))<0.05 else -PI*0.5
		_update_profile())
	if kit in Kits.MIWA:
		_add_button(buttons,"耳部").pressed.connect(func():
			turn=1.23 if inspect_mode==Inspect.EAR and turn<0.0 else -1.23
			_inspect(Inspect.EAR)
			_update_profile())
	if kit=="uro":
		hand_key=_add_button(buttons,"手部")
		hand_key.pressed.connect(func(): _inspect(Inspect.HAND))
		_add_button(buttons,"腿部").pressed.connect(func(): _inspect(Inspect.LEGS))
		_add_button(buttons,"足部").pressed.connect(func(): _inspect(Inspect.FEET))
		var cast_key:=_add_button(buttons,"扭空")
		cast_key.pressed.connect(func(): model.sky_effect.cast("blue"))
		var burn_key:=_add_button(buttons,"熔断")
		burn_key.pressed.connect(func():
			var on: bool = not model.sky_effect.enabled
			model.sky_effect.set_enabled(on)
			cast_key.disabled = not on
			burn_key.text = "熔断" if on else "恢复")
	_add_button(buttons,"返回").pressed.connect(func(): closed.emit())

func _add_button(parent: Control,label: String) -> Button:
	var btn:=Button.new()
	btn.text=label
	btn.name=label
	btn.focus_mode=Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size",23)
	btn.custom_minimum_size=Vector2(134,60)
	parent.add_child(btn)
	return btn

func _update_profile() -> void:
	profile.text = "正面" if absf(wrapf(turn+PI*0.5,-PI,PI))<0.05 else "侧面"

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		turn+=event.relative.x*TAU/maxf(640.0,size.x)
		_update_profile()
		accept_event()
	elif event is InputEventMouseMotion and not ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse",false):
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			turn+=event.relative.x*TAU/maxf(640.0,size.x)
			_update_profile()
			accept_event()

func _inspect(mode: int) -> void:
	if mode!=Inspect.BODY:
		target=1.0
	if hand_key:
		if mode==Inspect.HAND and inspect_mode!=Inspect.HAND:
			turn=0
			_update_profile()
		closed_hand=mode==Inspect.HAND and inspect_mode==mode and not closed_hand
		hand_key.text=("张手" if closed_hand else "握拳") if mode==Inspect.HAND else "手部"
		model._set_hand("r","fist" if closed_hand else "open")
	inspect_mode=mode
	detail.text="全身" if target>0 else "近景"

func _frame() -> void:
	model.rotation.y=turn
	var focus:=Vector3(0,0.91 if kit=="uro" else 1.005,0)
	var height:=2.05 if kit=="uro" else 2.27
	var close:=Vector3(0,1.35 if kit=="uro" else 1.614,0)
	var span:=1.05
	var tilt:=0.0
	if kit=="nanami":
		height=2.13
		focus.y=0.93
		close.y=1.695
		span=0.506
	elif kit in ["miwa","miwa_grad","shoko"]:
		height=1.9 if kit in Kits.MIWA else 2.0
		focus.y=0.81 if kit in Kits.MIWA else 0.855
		close.y=1.46 if kit in Kits.MIWA else 1.545
		span=0.44
	match inspect_mode:
		Inspect.EAR:
			var side:=1.0 if sin(turn)<=0 else -1.0
			close=model.joints.head.to_global(Vector3(side*0.088,0.098,0.009))
			span=0.151
		Inspect.HAND:
			# Track the moving wrist during the breathing animation.
			close=model.hand_r.to_global(Vector3(0,-0.035 if closed_hand else -0.065,-0.02))
			span=0.31
		Inspect.LEGS:
			close=Vector3(0,0.73,0)
			span=0.88
		Inspect.FEET:
			var offset:=Vector3(0,-0.555,0.035)
			close=(model.joints.kn_l.to_global(offset)+model.joints.kn_r.to_global(offset))*0.5
			span=maxf(0.34,0.67*size.y/maxf(size.x,1.0))
			tilt=0.47
	lens.rotation.x=-tilt*zoom
	lens.position=focus.lerp(close,zoom)+lens.basis.z*4.45
	lens.fov=rad_to_deg(2.0*atan(lerpf(height,span,zoom)/8.9))

func _process(dt: float) -> void:
	zoom=lerpf(zoom,target,1.0-exp(-12.0*dt))
	model.animate(minf(0.08,dt))
	_frame()

func show_count(count:int) -> void:
	var total:=Label.new()
	total.name="MeshCount"
	total.position=Vector2(44,124)
	total.text="三角面   %d"%count
	total.add_theme_font_size_override("font_size",19)
	total.add_theme_color_override("font_color",Color("213457"))
	total.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(total)
