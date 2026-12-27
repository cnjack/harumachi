class_name SchoolChart
extends Control
## A fishing chart on the ordinary tackle card. The pale arc leads the
## player toward the school. It does not stop moving while the rod swings.
var derby: FishDerby
var icons: Array[Texture2D]=[]
var water:=UITheme.box(Color("226467"),Color("174950"),3,19,0,false)
var tag:=UITheme.box(Color("113739e3"),Color.TRANSPARENT,0,10,0,false)
const LIGHT:=Color("f9ffe7")
const FOAM:=Color("a9e6cd")
const HONEY:=Color("ffcd5c")

func _init() -> void:
	name="SchoolChart"
	custom_minimum_size=FishDerby.SIZE
	size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	mouse_default_cursor_shape=Control.CURSOR_CROSS
	mouse_filter=Control.MOUSE_FILTER_STOP
	clip_contents=true

func show_day(active: FishDerby) -> void:
	derby=active
	visible=derby!=null
	icons.clear()
	if not visible:return
	for id: String in derby.schools:icons.append(UITheme.icon_texture(id))
	queue_redraw()

func _draw() -> void:
	if not derby:return
	var clock:=derby.clock
	draw_style_box(water,Rect2(Vector2.ZERO,size))
	for i in 78:
		var x:=16.+fposmod(107.*i+clock*(3.+i%5),size.x-54.)
		var y:=12.+fposmod(63.*i,size.y-24.)+2.*sin(i+clock*1.05)
		var p:=Vector2(x,y)
		var colour:=Color("a6f4da38") if i%3!=0 else Color("154b544d")
		draw_line(p,p+Vector2(7+i%9,-1.),colour,1.8,true)
		if i%4==0:draw_line(p+Vector2(-6,4),p+Vector2(5,4),colour,1.5,true)
	for i in derby.schools.size():_school(i)
	var p:=derby.cursor
	draw_circle(p,6.5,Color("702d23"),true,-1,true)
	draw_circle(p,4.8,Color("ff7a52"),true,-1,true)
	for i in 4:
		var dir:=Vector2.from_angle(i*PI*.5)
		draw_line(p+dir*8.,p+dir*24.,Color("15323c"),4.,true)
		draw_line(p+dir*8.,p+dir*24.,LIGHT,2.6,true)
	draw_arc(p,16.,0,TAU,44,LIGHT,1.9,true)

func _school(i: int) -> void:
	var at:=derby.centre(i)
	var radius:=derby.radius(i)
	var font:=get_theme_default_font()
	var ahead:=Vector2.ZERO
	# Short wake behind the moving fish. The broken gold circle represents
	# the future splash, the white cross the player's actual chosen point.
	for j in 5:
		var wake:=derby.centre(i,-.12*(j+1))
		draw_circle(wake,radius*(.5-.07*j),Color("a4f2ce21"),true,-1,true)
	for j in 5:
		ahead=derby.centre(i,FishDerby.FLIGHT*(j+1)*.2)
		draw_circle(ahead,2.5,Color("ffd36ba6"),true,-1,true)
	var aligned:=ahead.distance_to(derby.cursor)<=radius
	var beacon:=HONEY if not aligned else Color("ffeb96")
	draw_circle(ahead,radius,Color("ffbd4036" if aligned else "ffcc4518"),true,-1,true)
	for j in 12:
		var angle:=j*TAU/12.+derby.clock*.3
		draw_arc(ahead,radius,angle,angle+PI*.109,8,beacon,3.6 if aligned else 2.,true)
	draw_circle(at,radius,Color("78e4cb38"),true,-1,true)
	draw_arc(at,radius,0,TAU,48,FOAM,2.1,true)
	for j in 2:
		var fx:=fposmod(derby.clock*.72+i*.13+j*.5,1.)
		var c:=Color(FOAM,1.-fx)
		draw_arc(at,lerpf(radius-8.,radius+14.,fx),0,TAU,48,c,1.4,true)
	if icons[i]:
		draw_texture_rect(icons[i],Rect2(at-Vector2(26,26),Vector2(52,52)),false)
	var shift:=-42. if at.y>size.y*.55 else 42.
	var label:=at+Vector2(0,shift)
	if absf(label.y-ahead.y)<23. and absf(label.x-ahead.x)<53.:label.y=at.y-shift
	label.y=clampf(label.y,17.,size.y-17.)
	var title:=GameState.item_name(derby.schools[i])
	var w:=maxf(76.,font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+20.)
	label.x=clampf(label.x,w*.5+5.,size.x-w*.5-5.)
	draw_style_box(tag,Rect2(label-Vector2(w*.5,14),Vector2(w,28)))
	draw_string(font,label+Vector2(-w*.5,6),title,HORIZONTAL_ALIGNMENT_CENTER,w,17,LIGHT)
