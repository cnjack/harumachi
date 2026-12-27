class_name FieldChannel
extends Button
## Bamboo channels share the four-bit mask with the irrigation rules.
var mask:=0
var flowing:=false
var inlet:=false
var wet:=false
var tick:=0.

func setup(pipe: int, active: bool, source: bool, planted: bool) -> void:
	mask=pipe
	flowing=active
	inlet=source
	wet=planted
	focus_mode=Control.FOCUS_ALL
	custom_minimum_size=Vector2(156,118)
	flat=true
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	tooltip_text="转动竹管 90°"
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	set_process(active)

func _process(delta: float) -> void:
	tick=fmod(tick+delta*.56,1.)
	queue_redraw()

func _draw() -> void:
	var c:=size*.5
	var edge:=Color("246e64") if flowing else Color("ad9057")
	if has_focus() or is_hovered():edge=Color("d57c32")
	draw_style_box(UITheme.box(Color("e7f1de" if flowing else "f4ead3"),edge,3 if is_hovered() else 1,12,0,false),Rect2(Vector2.ZERO,size))
	for d in 4:
		if not (mask&TerraceGarden.PORTS[d]):continue
		var dir:=Vector2(TerraceGarden.DIRECTIONS[d])
		var tip:=c+dir*c
		draw_line(c,tip,Color("91632f"),31,true)
		draw_line(c,tip,Color("debe6b"),26,true)
		draw_line(c,tip,Color("49a5aa" if flowing else "b88240"),17,true)
		for f: float in [.36,.79]:
			var mid:=c.lerp(tip,f)
			draw_line(mid-dir.orthogonal()*15,mid-dir.orthogonal()*9,Color("805525"),4,true)
			draw_line(mid+dir.orthogonal()*15,mid+dir.orthogonal()*9,Color("805525"),4,true)
		if flowing:draw_circle(c.lerp(tip,tick),3.5,Color("c8ffff"))
	draw_circle(c,18,Color("9a732e"))
	draw_circle(c,15,Color("f9d995"))
	draw_circle(c,10,Color("389ba4" if flowing else "b8803f"))
	if inlet:draw_texture_rect(UITheme.icon_texture("fish"),Rect2(4,4,32,32),false)
	if wet:draw_texture_rect(UITheme.icon_texture("farm"),Rect2(size.x-39,size.y-30,34,21),false)
