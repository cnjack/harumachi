class_name FlockView
extends FieldCloseup
## Numbered calls follow the actual birds. Accept input on either the
## name or the body. The sequence is both visual and audible.
var game: FlockCall
var action: Button
var birds: Array[Node3D]=[]
var labels: Array[Button]=[]
var positions: Array[Vector2]=[]
var last_lit:=-1
var last_phase:=-1
var last_count:=-1
var speed:=1.
var tempo: Button

func start(host: FieldBook,route: int) -> void:
	name="FlockView"
	game=FlockCall.new(route)
	var ground:=CloudTrail.at(32.02,101.62)
	open(host,"听声归队　·　"+FlockCall.PATHS[route],ground+Vector3(-2.45,4.18,4.58),ground+Vector3(0,.46,0),43.)
	yard.whistle=game
	birds.assign(yard.hens)
	if game.count==4:birds.append(yard.pullet)
	for i in game.count:
		var tag:=book.button(self,"Hen%d"%i,"%d  %s"%[i+1,FlockCall.name_of(i)],_answer.bind(i))
		tag.custom_minimum_size=Vector2(132,49)
		tag.focus_mode=Control.FOCUS_NONE
		tag.reset_size()
		labels.append(tag)
		positions.append(Vector2.ZERO)
	tempo=book.button(bottom,"Slow","慢一点",_speed)
	tempo.size_flags_horizontal=Control.SIZE_SHRINK_END
	action=book.button(bottom,"Listen","开始",_action,true)
	action.size_flags_horizontal=Control.SIZE_SHRINK_END
	action.custom_minimum_size.x=208
	_process(0.)

func _speed() -> void:
	speed=.68 if speed==1. else 1.
	tempo.text="慢一点" if speed==1. else "正常速度"

func _action() -> void:
	if game.phase==FlockCall.Phase.HOME:
		leave(game.finish(book.location()))
	elif game.phase!=FlockCall.Phase.LISTEN:
		game.listen()
		_update()

func _answer(i: int) -> void:
	game.answer(i)
	_update()

func keyboard(key: Key) -> void:
	if key in [KEY_E,KEY_SPACE,KEY_ENTER]:_action()
	elif key>=KEY_1 and key<=KEY_4:_answer(key-KEY_1)
	elif key==KEY_R:_speed()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		for i in positions.size():
			if positions[i].distance_to(event.position)<68.:
				_answer(i)
				accept_event()
				return

func _process(dt: float) -> void:
	if leaving or not is_instance_valid(lens):return
	for i in birds.size():
		if not is_instance_valid(birds[i]) or not birds[i].visible:
			leave("鸡群有了变化，回到鸡舍再看看。")
			return
		var next:=lens.unproject_position(birds[i].global_position+Vector3.UP*.36)
		if next.distance_to(positions[i])>.1:queue_redraw()
		positions[i]=next
		var p:=positions[i]-Vector2(labels[i].size.x*.5,129.)
		labels[i].position=p.round()
	game.step(dt*speed)
	_update()

func _update() -> void:
	if last_lit==game.lit and last_phase==game.phase and last_count==game.answered:return
	if game.lit>=0 and game.lit!=last_lit:Audio.sfx("fx_hen_%d"%game.lit,-4.)
	for i in labels.size():
		var tag:=labels[i]
		var lit:=game.lit==i
		tag.modulate=Color("ffd865") if lit else Color.WHITE
		tag.text=("%d  "%(i+1))+FlockCall.name_of(i)+("！" if lit else "")
	last_lit=game.lit
	last_phase=game.phase
	last_count=game.answered
	var n:=game.sequence.size()
	banner.text="%d 只鸡　·　记 %d 声　·　%s"%[game.count,n,FieldJournal.contents(FlockCall.find(game.route))]
	action.disabled=game.phase==FlockCall.Phase.LISTEN
	tempo.visible=game.phase!=FlockCall.Phase.HOME
	tip.add_theme_color_override("font_color",FieldBook.INK)
	match game.phase:
		FlockCall.Phase.READY:
			tip.text="留意哪只鸡抬头，记住叫声的顺序"
			action.text="开始听  E"
			instruction.text="鸡群叫完后，按数字键或直接点鸡回应。按 R 放慢速度，随时可以重听。"
		FlockCall.Phase.LISTEN:
			tip.text="仔细听……" if game.lit<0 else "%d　%s在叫！"%[game.lit+1,FlockCall.name_of(game.lit)]
			action.text="先听完这一串"
			instruction.text="抬头的鸡会亮起一圈金光。等它们安静下来，再按顺序叫回来。"
		FlockCall.Phase.ANSWER:
			tip.text="轮到你了　·　已回应 %d / %d 声"%[game.answered,n]
			action.text="再听一次  E"
			instruction.text="按 %s 或直接点鸡，依次回应。没有倒计时。"%("1 至 4" if game.count==4 else "1 至 3")
		FlockCall.Phase.AGAIN:
			tip.text="第 %d 声没对上，一起再听一遍"%[game.answered+1]
			tip.add_theme_color_override("font_color",FieldBook.GOLD)
			action.text="再听一次  E"
			instruction.text="同一组顺序，慢慢来。重听和离开都不消耗游戏时间。"
		FlockCall.Phase.HOME:
			tip.text="都回来了！　%s"%FieldJournal.contents(FlockCall.find(game.route))
			action.text="带回去  ·  6 分钟  E"
			instruction.text="今天能放养一次。确认才会把找到的东西装进背包。"
	queue_redraw()

func _draw() -> void:
	if not game:return
	for i in positions.size():
		var at:=positions[i]
		var focus:=game.lit==i
		if focus:
			var tint:=Color("ffec84") if game.phase!=FlockCall.Phase.AGAIN else Color("ff9075")
			draw_circle(at,66.,Color(tint,.18),true,-1,true)
			draw_arc(at,69.,0,TAU,68,tint,4.,true)
			draw_arc(at,77.,0,TAU,68,Color(tint,.55),2.,true)
		var end:=at-Vector2(0,64)
		draw_line(end,at-Vector2(0,87),Color("fffbdd"),3,true)
		draw_circle(end,5.,Color("fffbdd"))

func restore() -> void:
	if is_instance_valid(yard) and yard.whistle==game:yard.whistle=null
	super.restore()
