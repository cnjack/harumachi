class_name BeeGarden
extends Control
## Flight uses a fixed drawing space. The pointer and the keyboard steer the
## same bee, even on a letterboxed screen. Leaving the spread cancels a draft.
var trip: PollenTrip
var clock:=0.
var aim_left:=0.
var tail: Array[Vector2]=[]
var texts: Array[Texture2D]=[]
var keys: Dictionary={}
var readout: Label
var action: Button
var previous_msg:=""
var flash:=0.
var direction:=1.
var tile_paint: Dictionary={}

func _paint(fill: Color,edge: Color,border: int,corner: int) -> StyleBoxFlat:
	# Only the sides of a visited bed and its tag change during flight.
	var key:=[fill,edge,border,corner]
	if not tile_paint.has(key):tile_paint[key]=UITheme.box(fill,edge,border,corner,0,false)
	return tile_paint[key]
const HONEY:=Color("ec9a24")
const INDIGO:=Color("4087c9")
const INK:=Color("344d38")

func setup(data: PollenTrip, description: Label, confirm: Button) -> void:
	trip=data
	readout=description
	action=confirm
	name="BeeGarden"
	custom_minimum_size=PollenTrip.SIZE
	size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for id: String in TerraceGarden.BEDS:
		var crop: String=GameState.plots[id].crop
		texts.append(UITheme.icon_texture(GameState.item(crop).icon) if crop!="" else null)
	_refresh()

func _refresh() -> void:
	readout.text=trip.message
	if trip.complete():
		readout.text+="　%.1f 秒"%trip.elapsed
	previous_msg=trip.message
	var n:=trip.stamps.size()
	action.disabled=n<1
	action.text="确认授粉　%d 畦  ·  %d 分钟"%[n,n*2] if n else "访花后可确认"
	action.tooltip_text="可随时收工。没访过的畦还能再来。"

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		trip.target(event.position)
		aim_left=1.
		accept_event()
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT)!=0:
		trip.target(event.position)
		aim_left=.5
		accept_event()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not is_visible_in_tree() or is_queued_for_deletion():return
	var dir: int=[KEY_W,KEY_D,KEY_S,KEY_A,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_LEFT].find(event.keycode)
	if dir<0:return
	get_viewport().set_input_as_handled()
	if event.pressed:keys[event.keycode]=TerraceGarden.DIRECTIONS[dir%4]
	else:keys.erase(event.keycode)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:keys.clear()

func _process(delta: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(action):return
	clock+=delta
	var drive:=Vector2.ZERO
	for dir: Vector2i in keys.values():drive+=Vector2(dir)
	var before:=trip.bee
	var count:=trip.stamps.size()
	var old:=trip.load_kind
	trip.step(delta,drive)
	if old!=trip.load_kind or count!=trip.stamps.size():
		flash=.36
	if before.distance_to(trip.bee)>.15:
		if absf(before.x-trip.bee.x)>.01:direction=signf(trip.bee.x-before.x)
		if tail.is_empty() or tail.back().distance_to(trip.bee)>5.:
			tail.append(trip.bee)
			if tail.size()>11:tail.pop_front()
	elif not tail.is_empty():tail.pop_front()
	if previous_msg!=trip.message:_refresh()
	aim_left=maxf(0.,aim_left-delta)
	flash=maxf(0.,flash-delta)
	queue_redraw()

func _petals(pos: Vector2, shade: Color, spin: float) -> void:
	for i in 10:
		var a:=spin+i*TAU/10.
		var v:=Vector2.from_angle(a)
		draw_circle(pos+v*20.+Vector2(0,3),9.6,Color("4a402044"),true,-1,true)
		draw_circle(pos+v*20.,9.6,shade.lightened(.13*(i%2)),true,-1,true)
		draw_line(pos+v*14.,pos+v*21.,shade.darkened(.16),2,true)
	draw_circle(pos,15.,Color("fff0bb"),true,-1,true)
	draw_circle(pos,10.,shade.darkened(.4),true,-1,true)
	for j in 5:draw_circle(pos+Vector2.from_angle(j*TAU/5.)*5.,1.8,Color("ffda6e"))

func _visitor(p: Vector2) -> void:
	draw_circle(p+Vector2(0,10),13,Color("392f202e"),true,-1,true)
	for side in [-1,1]:
		var a: float=side*(1.0+.35*sin(clock*31.))
		draw_set_transform(p+Vector2(0,-4),a,Vector2(.68,1.))
		draw_circle(Vector2(0,-11),10,Color("3e573b"),true,-1,true)
		draw_circle(Vector2(0,-11),8.7,Color("fffdf2ed"),true,-1,true)
	draw_set_transform(p,0,Vector2(direction,.83))
	draw_circle(Vector2.ZERO,15.4,Color("493423"),true,-1,true)
	draw_circle(Vector2.ZERO,12.9,Color("ffd04d"),true,-1,true)
	for x in [-7,1]:draw_line(Vector2(x,-11),Vector2(x,11),Color("604128"),4,true)
	draw_circle(Vector2(10,-2),8,Color("493423"),true,-1,true)
	draw_circle(Vector2(13,-5),2.3,Color.WHITE,true,-1,true)
	draw_set_transform(Vector2.ZERO)
	if trip.load_kind!="":
		draw_circle(p+Vector2(-10.*direction,10),6.7,Color("fff4d0"))
		draw_circle(p+Vector2(-10.*direction,10),5.,_colour(trip.load_kind))

func _colour(kind: String) -> Color:
	return HONEY if kind=="gold" else INDIGO

func _draw() -> void:
	if not trip:return
	var font:=get_theme_default_font()
	draw_style_box(_paint(Color("b5d18a"),Color("75965a"),2,21),Rect2(Vector2.ZERO,size))
	# Small leaf clusters and a pale footpath follow the real 3 by 2 layout.
	for i in 92:
		var spot:=Vector2(13+(i*113)%476,12+(i*49)%284)
		draw_line(spot,spot+Vector2(2,-4),Color("79a1567f"),2,true)
		draw_line(spot,spot-Vector2(3,3),Color("f4f59c82"),2,true)
	draw_line(Vector2(41,155),Vector2(463,155),Color("eed697"),34,true)
	for i in 6:
		var p:=PollenTrip.centre(i)
		var id: String=TerraceGarden.BEDS[i]
		var active:=trip.candidates.has(id)
		var marked:=trip.stamps.has(id)
		var edge:=_colour(trip.stamps[id]) if marked else Color("936640" if active else "87985e")
		var earth:=Color("ac794c") if active else Color("9baa69")
		var area:=Rect2(p-Vector2(53,53),Vector2(106,106))
		draw_style_box(_paint(earth.darkened(.20),edge,0,17),area.grow_individual(0,0,0,5))
		draw_style_box(_paint(earth,edge,3,17),area)
		for j in range(-1,2):draw_line(p+Vector2(-43,25*j),p+Vector2(43,25*j),Color("553c232b"),6,true)
		if active:
			draw_circle(p,34.,Color("fff6ce47"))
			draw_arc(p,34.,0,TAU,56,edge.lightened(.8) if marked else Color("fff0b6"),2.6,true)
		if texts[i]:draw_texture_rect(texts[i],Rect2(p-Vector2(25,25),Vector2(50,50)),false,Color.WHITE if active else Color(1,1,1,.47))
		var kind: String=trip.stamps.get(id,TerraceGarden.get_info(id).get("pollen",""))
		var text: String=("增产" if kind=="gold" else "留种") if kind!="" else (str(i+1) if active else "休")
		var colour:=_colour(kind).darkened(.28) if kind!="" else INK if active else Color("617847")
		var centre:=p+Vector2(0,39)
		var w:=25 if kind!="" else 13
		draw_style_box(_paint(colour,colour,0,9),Rect2(centre-Vector2(w,12),Vector2(2*w,24)))
		draw_string(font,centre+Vector2(-w,6),text,HORIZONTAL_ALIGNMENT_CENTER,2*w,16,Color.WHITE)
	for at: Vector2 in [PollenTrip.GOLD,PollenTrip.BLUE]:
		_petals(at,HONEY if at==PollenTrip.GOLD else INDIGO,clock*.2)
		draw_string(font,at+Vector2(-36,55),"增产" if at==PollenTrip.GOLD else "留种",HORIZONTAL_ALIGNMENT_CENTER,72,19,INK)
	if aim_left>0. and trip.bee.distance_to(trip.aim)>5.:
		draw_dashed_line(trip.bee,trip.aim,Color("ffffffce"),2,5)
		draw_circle(trip.aim,8,Color.WHITE,false,2,true)
	var shade:=_colour(trip.load_kind) if trip.load_kind!="" else Color("fff7cc")
	for i in tail.size():draw_circle(tail[i],1.+.24*i,shade,true,-1,true)
	if flash>0.:draw_arc(trip.bee,19.+36.*(1.-flash/.36),0.,TAU,40,Color(1.,1.,.85,flash*2.7),3.,true)
	if trip.hover!="" and trip.stay<PollenTrip.HOLD:draw_arc(trip.bee,21.,-PI*.5,TAU*(trip.stay/PollenTrip.HOLD)-PI*.5,36,Color.WHITE,3,true)
	_visitor(trip.bee+Vector2(0.,2.*sin(6.*clock)))
