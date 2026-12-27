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
var gear: HBoxContainer
var angling: HBoxContainer
var landed: HBoxContainer
var release: Button
var stock: Button
var style: Button
var aim: Button
var options: Array[Button]=[]
var hint: Label
var challenge: Label
var derby: Button
var chart: SchoolChart

func setup(spot_id: String,view: FishingView) -> void:
	session=FishingSession.new(spot_id);scene_view=view
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter=Control.MOUSE_FILTER_IGNORE
	card = PanelContainer.new()
	card.custom_minimum_size.x = 732
	card.minimum_size_changed.connect(card.reset_size,CONNECT_DEFERRED)
	card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	card.grow_vertical=Control.GROW_DIRECTION_BEGIN
	card.grow_horizontal=Control.GROW_DIRECTION_BOTH
	card.offset_left=-366;card.offset_right=366;card.offset_top=-30;card.offset_bottom=-30
	card.add_theme_stylebox_override("panel",UITheme.paper("modal",18))
	add_child(card)
	var body := VBoxContainer.new();body.add_theme_constant_override("separation",8);card.add_child(body)
	var header := HBoxContainer.new();body.add_child(header)
	state_label=UITheme.label(str(LakesideLayout.spot(spot_id).name),25);state_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(state_label)
	header.add_theme_constant_override("separation",10)
	derby=_button(header,"Derby","三竿赛  V",_derby)
	derby.size_flags_horizontal=Control.SIZE_SHRINK_END
	derby.custom_minimum_size.x=179
	derby.tooltip_text="每天每处三竿，按落点、跟线和鱼的大小计分。当天首次达到 150 分，得一张饵券。"
	var leave:=UIKitComponents.button("收竿   Esc",finish,"secondary",true)
	leave.custom_minimum_size.x=154
	leave.focus_mode=Control.FOCUS_NONE
	header.add_child(leave)

	chart=SchoolChart.new()
	body.add_child(chart)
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
	gear=HBoxContainer.new()
	gear.add_theme_constant_override("separation",8)
	body.add_child(gear)
	for i in 3:
		var option:=_button(gear,"Bait%d"%i,"",_bait.bind(i))
		var id: String=FieldTackle.BAITS[i]
		for kind in ["normal","hover","pressed","disabled"]:
			var trim:=option.get_theme_stylebox(kind)
			trim.content_margin_left=17
			trim.content_margin_right=16
		option.add_theme_stylebox_override("pressed",UIKitStyles.button("primary","normal",true))
		option.get_theme_stylebox("pressed").content_margin_left=17
		option.icon=UITheme.icon_texture(GameState.item(id).icon)
		option.expand_icon=true
		option.add_theme_constant_override("icon_max_width",27)
		option.tooltip_text=GameState.item(id).desc
		option.toggle_mode=true
		options.append(option)
	landed=HBoxContainer.new()
	body.add_child(landed)
	release=_button(landed,"Release","放流  F",_assign.bind(false))
	stock=_button(landed,"Stock","送去网箱  T",_assign.bind(true))
	hint=UITheme.label("",20,UITheme.INK_SOFT)
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_child(hint)
	challenge=UITheme.label("",20,Color("8d4c20"))
	challenge.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_child(challenge)
	detail_label=UITheme.label("按住 →  ·  松开 ←  ·  让鱼影留在绿色区间",21,UITheme.INK_SOFT)
	detail_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;body.add_child(detail_label)
	angling=HBoxContainer.new()
	angling.add_theme_constant_override("separation",8)
	body.add_child(angling)
	style=_button(angling,"Method","换钓法  C",_method)
	aim=_button(angling,"Aim","瞄准  R",_aim)
	action_button=UIKitComponents.button("抛竿  E / 空格",Callable(),"primary",true)
	action_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	action_button.add_theme_font_size_override("font_size",22)
	action_button.button_down.connect(func():_held=true;_tap())
	action_button.button_up.connect(func():_held=false)
	angling.add_child(action_button)
	_process(0.)

func _bar(colour: Color) -> ProgressBar:
	var bar := ProgressBar.new();bar.custom_minimum_size=Vector2(400,10);bar.show_percentage=false;bar.max_value=1.0
	bar.add_theme_stylebox_override("background",UIKitStyles.progress())
	bar.add_theme_stylebox_override("fill",UIKitStyles.progress("fill",colour));return bar

func _button(parent: Control,id: String,text: String,call: Callable) -> Button:
	var b:=UIKitComponents.button(text,call,"secondary",true)
	b.name=id
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",20)
	b.focus_mode=Control.FOCUS_NONE
	parent.add_child(b)
	return b

func _tap() -> void:
	session.tap()
	if session.between_casts():_options()

func _bait(i: int) -> void:
	session.select_bait(i)
	_options()

func _method() -> void:
	session.switch_method()
	_options()

func _aim() -> void:
	session.toggle_aim()
	_options()

func _derby() -> void:
	session.toggle_derby()
	_options()

func _assign(net: bool) -> void:
	var receipt:=session.assign(net)
	_options()
	if receipt.has("error"):detail_label.text=receipt.error
	else:Audio.ui("click")

func _options() -> void:
	var idle:=session.between_casts()
	var contest:=session.derby!=null
	var aiming:=session.aiming or contest
	var tries:=FishDerby.entries(session.spot).size()
	derby.visible=idle and not session.aiming
	derby.disabled=tries>=FishDerby.LIMIT
	derby.text="取消参赛  V" if contest else ("今日 %d 分"%FishDerby.total(session.spot) if derby.disabled else "三竿赛 %d/3  V"%tries)
	chart.show_day(session.derby)
	var caught:=session.state==FishingSession.State.LANDED
	track.visible=session.state==FishingSession.State.REEL or session.aiming
	bars.visible=session.state==FishingSession.State.REEL
	gear.visible=idle and not aiming
	style.visible=gear.visible
	aim.visible=idle and not contest
	hint.visible=gear.visible
	landed.visible=caught and not session.assigned and not aiming
	_result_icon.visible=caught and not aiming
	row.visible=not aiming and session.state!=FishingSession.State.READY
	status_label.visible=row.visible
	challenge.visible=gear.visible and (WaterStamps.site()==session.spot or not session.scorecard.is_empty())
	if contest:
		challenge.visible=true
		challenge.text="第 %d / 3 竿  ·  已得 %d 分  ·  %s %d 分钟  ·  抛出才计次"%[tries+1,FishDerby.total(session.spot),FieldTackle.METHODS[session.method],FieldTackle.COST[session.method]]
		detail_label.text="金圈是鱼群 0.65 秒后的位置。点击金圈抛竿，或用方向键 / WASD 移动准星再按 E。偏了仍有鱼咬钩。"
		action_button.text="抛向准星   E / 空格"
		if session.cast_error!="":detail_label.text=session.cast_error
	elif idle:
		var method:=session.method
		if not session.scorecard.is_empty():
			challenge.text=FishDerby.announcement(session.scorecard)
			if session.result.get("stamp",false):challenge.text+="  ·  巡水已盖章"
		elif challenge.visible:
			if WaterStamps.done():
				challenge.text="今日巡水已盖章　·　饵券 %d 张　·　收竿后按 G 在鱼讯页兑换"%WaterStamps.coupons()
			else:
				challenge.text="巡水印　·　用%s钓上一尾，瞄准进圈或跟线达 65%%"%FieldTackle.METHODS[WaterStamps.method()]
		for i in 3:
			var key: String=FieldTackle.BAITS[i]
			options[i].set_pressed_no_signal(key==session.lure)
			var count:=GameState.unreserved_count(key)
			options[i].text="%d  %s ×%d"%[i+1,GameState.item_name(key),count]
		style.text=FieldTackle.METHODS[method]+" · %d 分钟  C"%FieldTackle.COST[method]
		style.tooltip_text=FieldTackle.TIPS[method]
		hint.text="下一竿　"+FieldTackle.forecast(session.spot,session.lure,method)
		aim.text="取消瞄准  R" if aiming else "瞄准涟漪  R"
		action_button.text="抛竿  E / 空格" if session.state==FishingSession.State.READY or aiming else "再抛一竿  E / 空格"
		if aiming:
			detail_label.text="红线进绿圈时抛竿，鱼会更大，收线也更容易。"
		elif caught:
			var result:=session.result
			_result_icon.texture=UITheme.icon_texture(str(result.fish))
			stock.visible=FieldTackle.can_queue(session.spot,result.fish)
			if stock.visible:stock.text="送去%s · 4 分钟  T"%PondNets.NAMES[FieldTackle.empty_net()]
			var price:=GameState.unit_price(str(result.fish),1.)
			detail_label.text=str(result.get("disposition","已入包%s  ·  可售 %d 生活币  ·  也可带回家做菜"%["  ·  新纪录" if result.new_record else "",price]))
		else:
			detail_label.text=FieldTackle.TIPS[method]+" 按 C 换钓法。"
		if session.cast_error!="":detail_label.text=session.cast_error
	else:
		match session.state:
			FishingSession.State.CAST,FishingSession.State.WAIT:
				action_button.text="等浮漂下沉"
				detail_label.text="看水面，等浮漂下沉再提竿。"
			FishingSession.State.BITE:
				action_button.text="提竿  E / 空格"
				detail_label.text="浮漂沉下后，%.1f 秒内点 E / 空格或左键提竿"%session.bite_window()
			FishingSession.State.REEL:
				action_button.text="按住 →   /   松开 ←"
				detail_label.text="按住 →  ·  松开 ←  ·  红线时先松开"+("　·　抄网能救一次断线" if session.safety_net else "　·　短暂出界能追回")
	card.reset_size.call_deferred()

func _process(delta: float) -> void:
	if session==null or _closed:return
	session.step(delta,_held)
	if session.derby:chart.queue_redraw()
	scene_view.update_view(session,delta,_held)
	status_label.text=session.message
	if session.state==FishingSession.State.REEL and session.saved_line:
		detail_label.text="抄网已用过了　·　按住 →　松开 ←　·　别让红线绷太久"
	if session.state==FishingSession.State.LANDED:
		status_label.text="%s　%.1f 厘米　·　跟线 %d%%"%[GameState.item_name(session.result.fish),session.result.cm,roundi(session.control_quality*100)]
	progress_bar.value=session.reel_progress
	tension_bar.value=session.tension
	tension_bar.modulate=Color(1,.45,.40) if session.tension>.84 else Color.WHITE
	if _last_state!=session.state:
		_last_state=session.state
		if session.state==FishingSession.State.WAIT and Audio.game_on:Audio.sfx("mg_water_in",-9.)
		if session.state==FishingSession.State.BITE:
			Audio.ui("click")
			if Audio.game_on:Audio.sfx("mg_splash",-12.)
		if session.state==FishingSession.State.LANDED:
			Audio.sting("sparkle")
			if scene_view.player.anim and not FieldAnimal.LENGTHS.has(session.result.fish):scene_view.player.anim.play_once("cheer")
		_options()
	state_label.text="%s  ·  %s %d"%[LakesideLayout.spot(session.spot).name,GameState.item_name(session.lure),GameState.unreserved_count(session.lure)]

func _input(event: InputEvent) -> void:
	if session==null or _closed:return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		finish()
		return
	if session.derby:
		if event is InputEventKey and session.derby.aim_key(event.keycode,event.pressed):
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseMotion and chart.get_global_rect().has_point(event.position):
			session.derby.move_to(event.position-chart.global_position)
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			if not event.pressed:_held=false
			if chart.get_global_rect().has_point(event.position):
				if event.pressed:
					session.derby.move_to(event.position-chart.global_position)
					_tap()
				get_viewport().set_input_as_handled()
			return
	if event is InputEventKey:
		if event.echo:return
		if event.keycode==KEY_E or event.keycode==KEY_SPACE:
			_held=event.pressed
			if event.pressed:_tap()
			get_viewport().set_input_as_handled()
			return
		if not event.pressed or not session.between_casts():return
		match event.keycode:
			KEY_1,KEY_2,KEY_3:
				if gear.visible:_bait(event.keycode-KEY_1)
			KEY_C:
				if style.visible:_method()
			KEY_R:
				if aim.visible:_aim()
			KEY_V:_derby()
			KEY_F:
				if landed.visible:_assign(false)
			KEY_T:
				if landed.visible and stock.visible:_assign(true)
			_:return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if not event.pressed:_held=false
		if get_viewport().gui_get_hovered_control() is Button:return
		_held=event.pressed
		if event.pressed:_tap()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_held=false
		if session and session.derby:session.derby.keys.clear()

func finish() -> void:
	if _closed:return
	_closed=true
	_held=false
	session.close()
	if is_instance_valid(scene_view):scene_view.queue_free()
	closed.emit()

func _exit_tree() -> void:
	if session!=null:finish()
