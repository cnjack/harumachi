class_name FishingPanel
extends Control
signal closed
var session: FishingSession
var scene_view: FishingView
var state_label: Label
var status_label: Label
var detail_label: Label
var tension_bar: ProgressBar
var progress_bar: ProgressBar
var action_button: Button
var _held := false
var _closed := false
var _last_state := -1
var _result_icon: TextureRect
var card: PanelContainer
var track: FishingTrack
var bars: VBoxContainer
var row: HBoxContainer

func setup(spot_id: String,view: FishingView) -> void:
	session=FishingSession.new(spot_id);scene_view=view
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter=Control.MOUSE_FILTER_IGNORE
	card = PanelContainer.new()
	card.custom_minimum_size.x = 660
	card.minimum_size_changed.connect(card.reset_size,CONNECT_DEFERRED)
	card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	card.grow_vertical=Control.GROW_DIRECTION_BEGIN
	card.grow_horizontal=Control.GROW_DIRECTION_BOTH
	card.offset_left=-330;card.offset_right=330;card.offset_top=-30;card.offset_bottom=-30
	card.add_theme_stylebox_override("panel",UITheme.paper("modal",18))
	add_child(card)
	var body := VBoxContainer.new();body.add_theme_constant_override("separation",8);card.add_child(body)
	var header := HBoxContainer.new();body.add_child(header)
	state_label=UITheme.label(str(LakesideLayout.SPOTS[spot_id].name),25);state_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(state_label)
	var leave := Button.new();leave.text="收竿  Esc";leave.pressed.connect(finish);header.add_child(leave)

	track=FishingTrack.new();track.session=session;track.custom_minimum_size=Vector2(580,70);body.add_child(track)
	row = HBoxContainer.new();row.add_theme_constant_override("separation",12);body.add_child(row)
	_result_icon=UITheme.icon("fish_ayu",64);_result_icon.visible=false;row.add_child(_result_icon)
	status_label=UITheme.label("",25,UITheme.ACCENT)
	status_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	status_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	row.add_child(status_label)
	bars = VBoxContainer.new();bars.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body.add_child(bars)
	progress_bar=_bar(UITheme.GOOD);bars.add_child(progress_bar)
	tension_bar=_bar(Color(.82,.58,.28));bars.add_child(tension_bar)
	detail_label=UITheme.label("按住 →  ·  松开 ←  ·  让鱼影留在绿色区间",21,UITheme.INK_SOFT)
	detail_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;body.add_child(detail_label)
	action_button=Button.new();action_button.text="抛竿  E / 空格";action_button.custom_minimum_size.y=42
	action_button.button_down.connect(func():_held=true;session.tap())
	action_button.button_up.connect(func():_held=false)
	body.add_child(action_button)
	_process(0.)

func _bar(colour: Color) -> ProgressBar:
	var bar := ProgressBar.new();bar.custom_minimum_size=Vector2(400,10);bar.show_percentage=false;bar.max_value=1.0
	bar.add_theme_stylebox_override("background",UIKitStyles.progress())
	bar.add_theme_stylebox_override("fill",UIKitStyles.progress("fill",colour));return bar

func _process(delta: float) -> void:
	if session==null or _closed:return
	session.step(delta,_held)
	scene_view.update_view(session,delta)
	status_label.text=session.message
	progress_bar.value=session.reel_progress;tension_bar.value=session.tension
	tension_bar.modulate=Color(1,.45,.40) if session.tension>.84 else Color.WHITE
	if _last_state!=session.state:
		_last_state=session.state
		track.visible=session.state==FishingSession.State.REEL
		bars.visible=track.visible
		status_label.visible=session.state!=FishingSession.State.READY
		row.visible=status_label.visible
		if session.state==FishingSession.State.BITE:Audio.ui("click")
		if session.state==FishingSession.State.LANDED:
			Audio.sting("sparkle")
			if scene_view.player.anim:scene_view.player.anim.play_once("cheer")
			_result_icon.texture=UITheme.icon_texture(str(session.result.fish))
			_result_icon.visible=true
			var price := GameState.unit_price(str(session.result.fish),1.0)
			detail_label.text="已入包%s  ·  可售 %d 生活币  ·  也可带回家做菜" % ["  ·  新纪录" if session.result.new_record else "",price]
		else:
			_result_icon.visible=false
			if session.state==FishingSession.State.READY:
				detail_label.text=GameState.spot_fish_hint(session.spot)
			elif session.state==FishingSession.State.BITE:
				detail_label.text="浮漂沉下后，%.1f 秒内点 E / 空格或左键提竿"%FishingSession.BITE_WINDOW
			elif session.state==FishingSession.State.REEL:
				detail_label.text="按住 →  ·  松开 ←  ·  短暂出界可以追回，红线时先松开"
			else:
				detail_label.text="看水面，等浮漂下沉再提竿"
		action_button.text="再抛一竿  E / 空格"
		match session.state:
			FishingSession.State.READY:action_button.text="抛竿  E / 空格"
			FishingSession.State.CAST,FishingSession.State.WAIT:action_button.text="等浮漂下沉"
			FishingSession.State.BITE:action_button.text="提竿  E / 空格"
			FishingSession.State.REEL:action_button.text="按住 →   /   松开 ←"
		card.reset_size.call_deferred()
	if session.state==FishingSession.State.READY and session.message!="按 E / 空格抛竿":
		detail_label.text=session.message
	state_label.text="%s  ·  鱼饵 %d" % [LakesideLayout.SPOTS[session.spot].name,GameState.count("fishing_bait")]

func _input(event: InputEvent) -> void:
	if session==null or _closed:return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled();finish();return
	if event is InputEventKey and (event.keycode==KEY_E or event.keycode==KEY_SPACE):
		if event.echo:return
		_held=event.pressed
		if event.pressed:session.tap()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		# Clicks on buttons are handled by their own signals; empty scene clicks reel.
		if get_viewport().gui_get_hovered_control() is Button:return
		_held=event.pressed
		if event.pressed:session.tap()
		get_viewport().set_input_as_handled()

func finish() -> void:
	if _closed:return
	_closed=true;_held=false;session.close()
	if is_instance_valid(scene_view):scene_view.queue_free()
	closed.emit()

func _exit_tree() -> void:
	if session!=null:finish()
