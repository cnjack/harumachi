class_name FieldSeal
extends Button
## A stamp is also a button for seeing the entry, the best route and bait.
var index:=0
var signed_in:=false
var selected:=false
var title:=""
var picture: Texture2D

func start(i: int,selected_spot: String) -> void:
	index=i
	var spot: String=WaterStamps.TOUR[i]
	var row:=WaterStamps.record_at(spot)
	signed_in=not row.is_empty()
	selected=spot==selected_spot
	picture=UITheme.icon_texture(row.get("fish",WaterStamps.EMBLEMS[i]))
	title=LakesideLayout.spot(spot).name
	name="Mark_"+spot
	flat=true
	focus_mode=Control.FOCUS_ALL
	custom_minimum_size=Vector2(121,131)
	tooltip_text=title+"  ·  "+("已盖 %d 次"%int(row.times) if signed_in else "还没集到")
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func _draw() -> void:
	var c:=Vector2(size.x*.5,52)
	var ink:=Color("1c7665") if signed_in else Color("8a7956")
	var edge:=Color("b65c2f") if selected or has_focus() or is_hovered() else ink
	var paper:=Color("ffedc6") if selected else Color("fff9e8")
	draw_circle(c,48,paper)
	draw_arc(c,47,0,TAU,64,edge,3.,true)
	draw_arc(c,41,0,TAU,64,ink,1.4,true)
	for j in 20:draw_circle(c+Vector2.from_angle(TAU*j/20.)*44.,1.05,edge)
	for j in 2:
		var points:=PackedVector2Array()
		for u in range(-24,25):
			points.append(c+Vector2(u,19+j*5+sin(u*.24)*1.9))
		draw_polyline(points,ink,1.65,true)
	var area:=picture.get_size()
	area*=minf(70./area.x,57./area.y)
	draw_texture_rect(picture,Rect2(c-area*.5-Vector2(0,6),area),false,Color.WHITE if signed_in else Color(.49,.44,.31,.34))
	if WaterStamps.index()==index:
		draw_circle(c+Vector2(33,-33),12,Color("c35529"))
		draw_string(get_theme_font("font"),c+Vector2(24,-27),"今",HORIZONTAL_ALIGNMENT_CENTER,18,17,Color("fff9de"))
	draw_string(get_theme_font("font"),Vector2(0,124),title,HORIZONTAL_ALIGNMENT_CENTER,size.x,19,edge)
