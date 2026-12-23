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
	var detail:=_add_button(buttons,"近景")
	detail.pressed.connect(func():
		target=1.0-target
		detail.text="全身" if target>0 else "近景")
	profile=_add_button(buttons,"侧面")
	profile.pressed.connect(func():
		turn = 0.0 if absf(wrapf(turn+PI*0.5,-PI,PI))<0.05 else -PI*0.5
		_update_profile())
	if kit=="uro":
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

func _frame() -> void:
	var focus:=0.91 if kit=="uro" else 1.005
	var height:=2.05 if kit=="uro" else 2.27
	lens.position.y=lerpf(focus,1.35 if kit=="uro" else 1.614,zoom)
	lens.fov=rad_to_deg(2.0*atan(lerpf(height,1.05 if kit=="uro" else 1.05,zoom)/8.9))
	model.rotation.y=turn

func _process(dt: float) -> void:
	zoom=lerpf(zoom,target,1.0-exp(-12.0*dt))
	_frame()
	model.animate(minf(0.08,dt))
