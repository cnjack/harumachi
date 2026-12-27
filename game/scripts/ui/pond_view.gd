class_name PondView
extends FieldCloseup
## Map the pointer ray onto the actual net, independent of display scale.
## The leading fish and its trail use the same position in PondNursery.
var game: PondGuide
var nursery: PondNursery
var surface:=Plane(Vector3.UP,VillageFood.WATER_Y)
var centre:=Vector3.ZERO
var finish: Button
var count:=-1
var tick:=-1
const INK:=Color("164b52")
const GOLD:=Color("ffd564")

func start(host: FieldBook,i: int) -> void:
	name="PondView"
	game=PondGuide.new(i)
	var p: Vector2=PondNets.CENTRES[i]
	centre=Vector3(p.x,VillageFood.WATER_Y,p.y)
	open(host,"%s巡游　·　%s"%[PondNets.NAMES[i],GameState.item_name(game.net.fish)],centre+Vector3(0,3.55,1.24),centre,48.)
	nursery=yard.get_node("Nursery") as PondNursery
	nursery.guide=game
	finish=book.button(bottom,"EndSwim","完成巡游  E",_finish,true)
	finish.size_flags_horizontal=Control.SIZE_SHRINK_END
	var old:=PondGuide.best(game.net.fish)
	banner.text="第 %d 代　·　%s　·　最快 %s"%[PondNets.generation(game.net),PondNets.lineage(game.net),"%.2f 秒"%(old*.01) if old>0 else "—"]
	instruction.text="点亮圈或按方向键、WASD 移动白色引导标。等领头的鱼虾进圈，游完四处，无需赶时间。"
	_process(0.)

func _finish() -> void:
	if game.complete():leave(game.finish(book.location()))

func keyboard(k: Key) -> void:
	if k in [KEY_E,KEY_SPACE,KEY_ENTER]:_finish()
	else:game.steer(k,true)

func key_released(k: Key) -> void:
	game.steer(k,false)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and game:game.keys.clear()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		_pick(event.position)
		accept_event()
	elif event is InputEventMouseMotion and (event.button_mask&MOUSE_BUTTON_MASK_LEFT)!=0:
		_pick(event.position)
		accept_event()

func _pick(pixel: Vector2) -> void:
	var location: Variant=surface.intersects_ray(lens.project_ray_origin(pixel),lens.project_ray_normal(pixel))
	if location is Vector3:
		var local: Vector3=location-centre
		if absf(local.x)<1.4 and absf(local.z)<1.12:game.lead(Vector2(local.x,local.z))

func screen(p: Vector2) -> Vector2:
	return lens.unproject_position(centre+Vector3(p.x,0,p.y))

func _process(dt: float) -> void:
	if leaving or not is_instance_valid(lens):return
	game.step(dt)
	if game.stops!=count:
		if count>=0:Audio.sfx("mg_water_in",-9.)
		count=game.stops
		finish.disabled=not game.complete()
		finish.text="记下  ·  4 分钟  E" if game.complete() else "已到 %d / 4 处"%count
		if game.complete():instruction.text="今天的巡游完成了。记下以后，次数会保留到这一网起网。"
	if tick!=int(game.clock*100.) or game.complete():
		tick=int(game.clock*100.)
		var text:="一起游回来了！" if game.complete() else "带它们游到第 %d 处"%(count+1)
		tip.text="%s　　%.2f 秒"%[text,game.clock]
	queue_redraw()

func _draw() -> void:
	if not game or not lens:return
	var font:=get_theme_default_font()
	for i in game.trail.size():
		var goal:=game.trail[i]
		var p:=screen(goal)
		var active:=game.stops==i
		var passed:=game.stops>i
		var r:=maxf(28.,p.distance_to(screen(goal+Vector2(PondGuide.STOP,0))))
		if active:
			draw_circle(p,r,Color("ffe36935"),true,-1,true)
			draw_arc(p,r+4.,0,TAU,54,INK,8.,true)
			draw_arc(p,r+4.,0,TAU,54,GOLD,4.,true)
			if game.stay>0.:draw_arc(p,r+5.,-PI*.5,TAU*game.stay/PondGuide.HOLD-PI*.5,54,Color.WHITE,7.,true)
		var number:=p+Vector2(0,-r-22.) if active else p
		draw_circle(number,19.,INK,true,-1,true)
		draw_circle(number,16.,GOLD if active else Color("89e3b0" if passed else "eff9df"),true,-1,true)
		draw_string(font,number+Vector2(-18,8),str(i+1),HORIZONTAL_ALIGNMENT_CENTER,36,22,INK)
	var at:=screen(game.pos)
	if game.complete():return
	var target:=screen(game.aim)
	var lead:=screen(game.trail[game.stops])
	var delta:=lead-at
	if delta.length()>106.:
		var v:=delta.normalized()
		for side in [-1,1]:
			draw_line(at+v*67.,at+v*47.+v.orthogonal()*12.*side,INK,8.,true)
			draw_line(at+v*67.,at+v*47.+v.orthogonal()*12.*side,GOLD,4.,true)
	draw_arc(at,32.,0,TAU,48,Color("ffffff8a"),2.8,true)
	draw_arc(target,14.,0,TAU,40,INK,7.,true)
	draw_arc(target,14.,0,TAU,40,Color.WHITE,4.,true)
	draw_circle(target,3.5,Color.WHITE)

func restore() -> void:
	if is_instance_valid(nursery) and nursery.guide==game:nursery.guide=null
	super.restore()
