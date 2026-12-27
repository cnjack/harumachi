extends CanvasLayer
## The spring album and the summer evening use the same clearing. Their
## progress lives in ordinary save flags. Leaving mid-round costs nothing.
signal finished

const Clearing := preload("res://scripts/world/festival_clearing.gd")
const STEPS := ["beat","beat","circle","beat","circle","circle"]
const NAMES := ["玉香","豆豆","阿松"]
const INVITES := ["玉香招了招手，等你先泼。","豆豆已经挽好了袖子。","阿松笑着说，尽管泼吧！"]
const CREAM := Color("fff5cf")
const JADE := Color("114f49")
const RUBY := Color("913b26")
var clearing: Clearing
var story: Story
var view: SubViewport
var root: Control
var hud: Control
var stamp: Label
var message: Label
var caption: Label
var bar: Control
var buttons := {}
var selected := 0
var met: Array[int] = []
var points := 0
var perfect := 0
var misses := 0
var slow := false
var fire := false
var state := ""
var age := 0.
var rhythm := 0.
var pulse := 1.56
var gentle := false
var released := false
var reply := false
var last_tick := -1
var saved_pause := false
var frozen := false
var active := false
var accent := JADE
var result := ""

func begin(owner_story: Story, night: bool) -> void:
	story = owner_story
	name = "VillageAlbum"
	layer = 38
	fire = night
	accent = RUBY if fire else JADE
	saved_pause = GameState.clock_paused
	GameState.clock_paused = true
	GameState.lock_input("village_album")
	story.ui.dlg.hide()
	active = true
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.make()
	add_child(root)
	var scene := SubViewportContainer.new()
	scene.stretch = true
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view = SubViewport.new()
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_2X
	scene.add_child(view)
	clearing = Clearing.new()
	view.add_child(clearing)
	clearing.setup(story.world,night)
	_interface()
	restart()

func _panel(parent: Control, bg: Color, pad: int) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel",UITheme.box(bg,Color("ffe7a656"),2,21,pad))
	parent.add_child(card)
	return card

func _interface() -> void:
	hud = Control.new()
	root.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tag := _panel(hud,accent,7)
	tag.position = Vector2(54,44)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",24)
	tag.add_child(row)
	var title := UITheme.label("   榕湾篝火节" if fire else "   泼水节",39,CREAM)
	row.add_child(title)
	var live := fire and GameState.day==GameState.VILLAGE_FIRE_DAY and GameState.minute>=1140.
	caption = UITheme.label(("七月十九 · 今晚   " if live else "七月十九 · 榕树下   ") if fire else "四月 · 节日相册   ",24,CREAM)
	row.add_child(caption)
	var close := _button("返回   Esc",KEY_ESCAPE)
	hud.add_child(close)
	close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close.offset_left = -244
	close.offset_top = 44
	close.offset_right = -54
	close.offset_bottom = 104
	var dock := CenterContainer.new()
	hud.add_child(dock)
	dock.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dock.offset_left = -560
	dock.offset_right = 560
	dock.offset_top = -224
	dock.offset_bottom = -30
	var card := _panel(dock,Color("261f26ec" if fire else "113638eb"),22)
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_theme_constant_override("separation",14)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation",35)
	col.add_child(head)
	stamp = UITheme.label("",27,Color("ffd76f"))
	stamp.custom_minimum_size.x = 188
	head.add_child(stamp)
	message = UITheme.label("",27,CREAM)
	message.custom_minimum_size.x = 730
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(message)
	bar = Control.new()
	bar.custom_minimum_size.y = 29
	bar.draw.connect(_paint_rhythm)
	bar.visible = fire
	col.add_child(bar)
	var controls := HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation",12)
	col.add_child(controls)
	for key: int in [KEY_A,KEY_E,KEY_SPACE,KEY_D,KEY_R]:
		var button := _button("",key)
		buttons[key] = button
		controls.add_child(button)

func _button(label: String,key: int) -> Button:
	var button := Button.new()
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size",24)
	button.custom_minimum_size = Vector2(172,53)
	for style: String in ["normal","hover","pressed","focus","disabled"]:
		var colour := accent if style=="normal" else accent.lightened(.16)
		if style=="pressed": colour = accent.darkened(.14)
		button.add_theme_stylebox_override(style,UITheme.box(colour,CREAM,0,13,10,false))
		button.add_theme_color_override("font_"+style+"_color",CREAM)
	button.add_theme_color_override("font_color",CREAM)
	button.pressed.connect(action.bind(key))
	return button

func _paint_rhythm() -> void:
	var mid := bar.size*.5
	var width := mid.x-16.
	var window := width*(.44 if slow else .28)
	bar.draw_line(Vector2(16,mid.y),Vector2(bar.size.x-16,mid.y),Color("9b7665"),4.,true)
	bar.draw_rect(Rect2(mid.x-window,mid.y-7.,window*2,14.),Color("ffb64089"))
	bar.draw_line(mid-Vector2(0,13),mid+Vector2(0,13),CREAM,3.,true)
	var pos := mid+Vector2((fmod(rhythm,pulse)/pulse*2.-1.)*width,0)
	bar.draw_circle(pos,13.,Color("ffdf71"),true,-1.,true)
	bar.draw_circle(pos,7.,Color.WHITE,true,-1.,true)

func _options(options: Dictionary) -> void:
	for code in buttons:
		var button: Button = buttons[code]
		button.visible = options.has(code)
		if button.visible: button.text = options[code]

func _next(next: String, hint: String) -> void:
	age = 0.
	state = next
	message.text = hint
	if fire:
		stamp.text = "合拍   %d / 6"%points
		bar.visible = state=="rhythm"
	else:
		stamp.text = "祝福   %d / 3"%points
	match next:
		"partner": _options({KEY_A:"A   上一位", KEY_E:"E   和%s一起捧水"%NAMES[selected],KEY_D:"D   下一位"})
		"ready": _options({KEY_E:"E   轻洒祝福",KEY_SPACE:"空格   一起泼水"})
		"rhythm": _options({KEY_A:"A   正常速度" if slow else "A   放慢节拍",KEY_E:"E   拍鼓",KEY_SPACE:"空格   围舞"})
		"done": _options({KEY_R:"R   再来一次", KEY_E:"E   回到竹街"})
		_: _options({})

func restart() -> void:
	points = 0
	misses = 0
	perfect = 0
	met.clear()
	result = ""
	rhythm = 0.
	selected = 0
	last_tick = -1
	clearing.detail = false
	if fire:
		clearing.play("sora","idle",true)
		_next("rhythm","光点进入金色区域时，按 E 拍鼓。")
	else:
		clearing.choose(0)
		clearing.play("sora","idle",true)
		_next("partner",INVITES[0])

func _input(event: InputEvent) -> void:
	if not active: return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.echo: return
		var key: int = event.keycode if event.keycode!=KEY_NONE else event.physical_keycode
		if key in [KEY_ENTER,KEY_KP_ENTER]: key=KEY_E
		if key==KEY_LEFT: key=KEY_A
		if key==KEY_RIGHT: key=KEY_D
		action(key)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
		get_viewport().set_input_as_handled()
		leave()

func action(key: int) -> void:
	if not active: return
	if key==KEY_ESCAPE:
		leave()
		return
	match state:
		"done":
			if key==KEY_R: restart()
			elif key==KEY_E: leave()
		"partner":
			if key in [KEY_A,KEY_D]:
				for i in 3:
					selected=posmod(selected+(1 if key==KEY_D else -1),3)
					if selected not in met: break
				clearing.choose(selected)
				_next("partner",INVITES[selected])
				Audio.ui("click")
			elif key==KEY_E:
				face_water()
				clearing.play("sora","scoop")
				clearing.play(Clearing.PARTNERS[selected],"scoop")
				_next("scoop","两只手合拢，捧一掬清水。")
				Audio.sfx("mg_water_in",-3.)
		"ready":
			if key not in [KEY_E,KEY_SPACE]: return
			gentle=key==KEY_E
			released=false
			reply=false
			clearing.face("sora",clearing.bodies[Clearing.PARTNERS[selected]].position)
			clearing.play("sora","sprinkle" if gentle else "splash")
			_next("cast","轻轻洒下一点，祝你平安。" if gentle else "水花落在衣襟上，送你一身清凉！")
		"rhythm": _strike(key)

func face_water() -> void:
	for who: String in ["sora",Clearing.PARTNERS[selected]]:
		clearing.face(who,clearing.dishes[who].bowl.position)

func _strike(key: int) -> void:
	if key==KEY_A:
		var u := rhythm/pulse
		slow=not slow
		pulse=2.26 if slow else 1.56
		rhythm=u*pulse
		_next("rhythm",_cue())
		return
	if key not in [KEY_E,KEY_SPACE]: return
	var tick := floori(rhythm/pulse)
	if last_tick==tick: return
	last_tick=tick
	var distance := absf(fmod(rhythm,pulse)/pulse-.5)
	var correct: bool = key==(KEY_E if STEPS[points]=="beat" else KEY_SPACE)
	if not correct or distance>(.22 if slow else .14):
		misses+=1
		Audio.sfx("mg_miss",-7.)
		_next("rhythm","下一拍再试。"+_cue())
		return
	if distance<.061: perfect+=1
	var clip: String = STEPS[points]
	clearing.play("sora",clip,false,0.,1. if clip=="beat" else 3.2/pulse)
	if clip=="beat": Audio.sfx("mg_don",-1.)
	else: Audio.sfx("mg_ka",-2.)
	clearing.busy_beat=1.
	points+=1
	if points==STEPS.size():
		_next("chorus","鼓声停了，大家还在跳。")
		for i in Clearing.IDS.size(): clearing.play(Clearing.IDS[i],"dance",true,i*.13)
		return
	_next("rhythm",("正中！  " if distance<.061 else "合拍！  ")+_cue())

func _cue() -> String:
	return "下一拍按 E 拍鼓" if STEPS[points]=="beat" else "下一拍按空格围舞"

func _process(delta: float) -> void:
	if active and not frozen: advance(minf(delta,.09))

func advance(delta: float) -> void:
	age+=delta
	clearing.advance(delta)
	var name_id: String = Clearing.PARTNERS[selected]
	match state:
		"scoop":
			if age>=1.36:
				clearing.face(name_id,clearing.bodies.sora.position)
				_next("ready","%s也捧好了水。选一种方式互送祝福。"%NAMES[selected])
		"cast":
			if not released and age>=(.86 if gentle else .69):
				released=true
				clearing.throw_water("sora",name_id,gentle)
			if age>=1.36 and not reply:
				reply=true
				clearing.play(name_id,"sprinkle" if gentle else "splash")
			if age>=2.19:
				clearing.throw_water(name_id,"sora",gentle)
				_next("return","%s也把祝福送给了你。"%NAMES[selected])
		"return":
			if age>=.54:
				clearing.play("sora","happy")
				clearing.play(name_id,"cheer")
				met.append(selected)
				points+=1
				_next("greeting",["玉香笑弯了眼睛。","豆豆把水珠从额前的碎发上抹下来。","阿松笑着说，明天请你吃刚出炉的面包。"][selected])
		"greeting":
			if age>=1.72:
				if points==3:
					_complete()
				else:
					while selected in met: selected=(selected+1)%3
					clearing.choose(selected)
					_next("partner",INVITES[selected])
		"rhythm":
			rhythm+=delta
			bar.queue_redraw()
		"chorus":
			if age>=3.: _complete()

func _complete() -> void:
	var key := "bonfire" if fire else "water"
	var book: Dictionary = GameState.flags.get("village_album",{}).duplicate(true)
	var page: Dictionary = book.get(key,{})
	page["visits"]=int(page.get("visits",0))+1
	page["last_day"]=GameState.day
	if fire: page["best"]=maxi(int(page.get("best",0)),perfect)
	else: page["greeted"]=Clearing.PARTNERS.duplicate()
	book[key]=page
	GameState.flags["village_album"]=book
	GameState.state_changed.emit()
	Audio.sfx("mg_result",-4.)
	result = ("六拍合奏完成，正中 %d 拍。最好成绩 %d 拍。"%[perfect,page.best] if fire else "玉香、豆豆和阿松都收到了你的祝福。")
	_next("done",result)

func leave() -> void:
	if not active: return
	active=false
	GameState.clock_paused=saved_pause
	GameState.unlock_input("village_album")
	visible=false
	finished.emit()
	queue_free()

func _exit_tree() -> void:
	if active:
		GameState.clock_paused=saved_pause
		GameState.unlock_input("village_album")
