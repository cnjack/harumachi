class_name FishingTrack
extends Control
var session: FishingSession
func _process(_delta: float) -> void:queue_redraw()
func _draw() -> void:
	if session==null:return
	var left:=24.0;var width:=size.x-48.0;var y:=size.y*.55
	draw_line(Vector2(left,y),Vector2(left+width,y),Color(.24,.45,.52,.4),6,true)
	if session.aiming:
		var point:=Vector2(left+width*session.aim_target,y)
		var marker:=Vector2(left+width*session.aim_position(),y)
		draw_style_box(UIKitStyles.progress("fill",UITheme.GOOD),Rect2(point-Vector2(session.focus_radius()*width,15.),Vector2(2.*session.focus_radius()*width,30.)))
		for radius: float in [8.,16.,24.]:draw_arc(point,radius,0.,TAU,40,Color("f9ffef"),1.6,true)
		draw_line(marker-Vector2.UP*25.,marker+Vector2.UP*25.,Color("b34625"),5.,true)
		draw_circle(marker,8.,Color("f79330"),true,-1.,true)
		draw_circle(marker,8.,Color("89351c"),false,2.,true)
		return
	var c:=Vector2(left+width*session.cursor,y)
	var band:=session.track_width*width
	draw_style_box(UIKitStyles.progress("fill",UITheme.GOOD if session.tracking() else UITheme.BAD),Rect2(c-Vector2(band*.5,19),Vector2(band,38)))
	var f:=Vector2(left+width*session.fish_position,y)
	draw_texture_rect(UITheme.icon_texture("fish"),Rect2(f-Vector2(18,18),Vector2(36,36)),false)
	for i in 5:draw_line(Vector2(left+width*i*.25,y+25),Vector2(left+width*i*.25,y+29),UITheme.INK_SOFT,1,true)
