class_name PaddyRoute
extends Control
## Continuous movement on a fixed grid. Nothing advances the day while
## the player is deciding how to go around a rock.
signal stepped(dir: int)
const PADDING:=Vector2(6,5)
var data: Dictionary
var ticking:=0.
var preview:=-1
var show_hint:=false
var old_tile:=-1
var tween_phase:=1.

func setup(row: Dictionary,hint: bool,old: int) -> void:
	data=row
	show_hint=hint
	old_tile=old
	if old_tile>=0 and old_tile!=int(data.at):tween_phase=0.
	name="DuckTrail"
	custom_minimum_size=Vector2(496,274)
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	focus_mode=Control.FOCUS_NONE
	mouse_exited.connect(func():preview=-1;queue_redraw())

func _process(dt: float) -> void:
	ticking+=dt
	tween_phase=minf(1.,tween_phase+dt*5.6)
	queue_redraw()

func unit() -> Vector2:
	return (size-PADDING*2.)/Vector2(4,3)

func middle(i: int) -> Vector2:
	return PADDING+unit()*(Vector2(i%4,i/4)+Vector2(.5,.5))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		var idx:=Vector2i(((event.position-PADDING)/unit()).floor())
		preview=idx.x+4*idx.y if idx.x>=0 and idx.x<4 and idx.y>=0 and idx.y<3 else -1
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			accept_event()
			if preview<0:return
			for dir in 4:
				if RicePaddy.next_tile(int(data.at),dir)==preview:
					stepped.emit(dir)
					return

func _draw() -> void:
	if data.is_empty():return
	var current:=int(data.at)
	var hint:=-1
	if show_hint:
		var path:=RicePaddy.solution(data)
		if not path.is_empty():hint=RicePaddy.next_tile(current,path[0])
	draw_style_box(UITheme.box(Color("bd955e"),Color("926137"),2,14,0,false),Rect2(Vector2.ZERO,size))
	for i in 12:
		var at:=middle(i)
		var area:=Rect2(at-unit()*.5+Vector2.ONE*2,unit()-Vector2.ONE*4)
		var dist:=absi(i%4-current%4)+absi(i/4-current/4)
		var free: bool=i not in data.rocks
		var ok: bool=dist==1 and free
		var tint:=Color("84cabe") if ok else Color("64afb2")
		var edge:=Color("ffef81") if i==hint or (i==preview and ok) else Color("539ca1")
		if not free:
			tint=Color("d2c086")
			edge=Color("b29154")
		draw_style_box(UITheme.box(tint,edge,4 if ok else 1,8,0,false),area)
		if free:
			for j in 3:
				var p:=at+Vector2(21*cos(j*2.+i)+sin(ticking+j)*5,-23+24*j)
				draw_line(p-Vector2(9,0),p+Vector2(12,0),Color("aadfc8"),2,true)
			if ok:draw_circle(at,5.+sin(ticking*3.)*.65,Color("fff6a4" if hint==i else "e2ffcd"))
		else:
			for j in 3:
				var p:=at+Vector2(j*21-20,5-12*(j%2))
				draw_circle(p,17.,Color("917256"))
				draw_circle(p-Vector2(0,4),16.,Color("b5a38b"))
				draw_circle(p-Vector2(3,9),9.,Color("d7cfad"))
		if i==RicePaddy.HOME:
			draw_circle(at,29.,Color("dd8d3e"))
			draw_circle(at,23.,Color("a86233"))
			for j in 12:
				var a:=j*TAU/12.
				var v:=Vector2.from_angle(a)
				draw_line(at+v*26.,at+v*22.+v.orthogonal()*12.,Color("f9d979"),3.,true)
			draw_string(get_theme_font("font"),at+Vector2(-16,9),"窝",HORIZONTAL_ALIGNMENT_CENTER,32,25,Color("fff5b6"))
		var bug:=int(data.bugs.find(i))
		if bug>=0 and not int(data.eaten)&(1<<bug):_moth(at,float(i))
		if i==hint:
			draw_arc(at,31.+sin(ticking*5.)*1.6,0,TAU,48,Color("fff599"),4,true)
	var to:=middle(current)
	var pos:=to
	if tween_phase<1.:pos=middle(old_tile).lerp(to,smoothstep(0.,1.,tween_phase))
	var duck:=UITheme.icon_texture("paddy_duck")
	draw_texture_rect(duck,Rect2(pos-Vector2(36,37)+Vector2.DOWN*1.8*sin(ticking*4.),Vector2.ONE*72),false)

func _moth(p: Vector2,phase: float) -> void:
	p.y+=2.*sin(ticking*3.9+phase)
	draw_circle(p,23.,Color("5f9669"))
	draw_circle(p,20.,Color("abcc64"))
	var radius:=7.+1.65*sin(ticking*7.+phase)
	for side: float in [-1.,1.]:
		draw_circle(p+Vector2(side*8.,-3),radius+1.3,Color("843e28"))
		draw_circle(p+Vector2(side*8.,-3),radius,Color("ff8d50"))
		draw_circle(p+Vector2(side*9.,-4),3.,Color("ffe3a0"))
	draw_line(p-Vector2(0,8),p+Vector2(0,7),Color("4c4028"),6.,true)
	draw_circle(p-Vector2(0,8),4.,Color("31251e"))
