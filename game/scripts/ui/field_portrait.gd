class_name FieldPortrait
extends FieldCloseup
## One orbiting camera on the existing world. The shutter waits for a clean
## viewport frame. Reviewing and cancelling a shot perform no file writes.
var subject: Node3D
var photographer: Node3D
var prior_visibility:=true
var highlights: Array[Sprite3D]=[]
var index:=0
var yaw:=0.
var slope:=0.
var span:=0.
var focus:=0.
var keys: Dictionary={}
var saving:=false
var still: Image
var preview: TextureRect
var capture: Button
var reset: Button

func start(host: FieldBook,i: int,target: Node3D) -> void:
	name="FieldPortrait"
	subject=target
	index=i
	_home()
	var at:=target.global_position+Vector3.UP*focus
	open(host,"田野相册　·　"+FieldAlbum.title(i),at+Vector3(0,1,1),at,42.)
	photographer=ui.world_main.player
	prior_visibility=photographer.visible
	photographer.hide()
	if index==0:
		for bed: PlotView in yard.beds:
			if bed.glow.visible:
				highlights.append(bed.glow)
				bed.glow.hide()
	lens.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	lens.near=.035
	process_priority=40
	preview=TextureRect.new()
	preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(preview)
	move_child(preview,0)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.hide()
	reset=book.button(bottom,"Reframe","复位  R",_reset)
	capture=book.button(bottom,"Shutter","拍照  E",_shutter,true,"camera")
	for b: Button in [capture,reset]:b.size_flags_horizontal=Control.SIZE_SHRINK_END
	_reset()
	_process(0.)

func _home() -> void:
	var scale_factor:=subject.scale.x
	yaw=0. if index==0 or index>=6 else subject.global_rotation.y+.91
	if index==5:yaw=-.55
	if index>0 and index<5:
		var centre:=Vector3(31.87,0,101.35)-subject.global_position
		yaw=atan2(centre.x,centre.z)
	slope=1.25 if index>=6 else (.58 if index==0 else .38)
	span=3.84 if index==0 else (1.23 if index>=6 else 1.54*scale_factor)
	focus=.32 if index==0 else (0. if index>=6 else (.164 if index==5 else .307*scale_factor))

func _reset() -> void:
	if saving:return
	still=null
	preview.texture=null
	preview.hide()
	keys.clear()
	reset.text="复位  R"
	capture.text="拍照  E"
	banner.text="第 %d 天　·　%s"%[GameState.day,GameState.clock_text()]
	instruction.text="拖动或按方向键转动镜头，滚轮或 W / S 变焦。先看照片，再决定是否留在相册里。"
	_home()
	lens.fov=42.

func _shutter() -> void:
	if saving or leaving or not _present():return
	if still!=null:
		var why:=FieldAlbum.keep(index,still)
		if why!="":
			tip.text=why
			return
		Audio.ui("click")
		leave("相册里有了「%s」　·　已收集 %d / 12 幅。"%[FieldAlbum.title(index),FieldAlbum.total()])
		return
	if DisplayServer.get_name()=="headless":return
	saving=true
	keys.clear()
	hide()
	await RenderingServer.frame_post_draw
	if not is_inside_tree() or leaving:return
	still=get_viewport().get_texture().get_image()
	show()
	saving=false
	if still==null or still.is_empty():
		still=null
		tip.text="没有拍到，换个角度再来。"
		return
	Audio.ui("click")
	preview.texture=ImageTexture.create_from_image(still)
	preview.show()
	tip.text="要把这一刻收进相册吗？"
	instruction.text="相册只展示最新的一张，原片会留在存档旁的 field_photos 文件夹。"
	banner.text="预览"
	capture.text="收好  E"
	reset.text="重拍  R"

func _present() -> bool:
	return is_instance_valid(subject) and subject.is_visible_in_tree() and subject==FieldAlbum.find(book,index)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:keys.clear()

func keyboard(k: Key) -> void:
	if k==KEY_R:_reset()
	elif k in [KEY_ENTER,KEY_E,KEY_SPACE]:_shutter()
	elif still==null and not saving:keys[k]=true

func key_released(k: Key) -> void:
	keys.erase(k)

func _gui_input(event: InputEvent) -> void:
	if saving or still!=null:return
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		yaw-=event.relative.x*.006
		slope+=event.relative.y*.005
		accept_event()
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		lens.fov=clampf(lens.fov+(3 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -3),25.,64.)
		accept_event()

func _process(dt: float) -> void:
	if leaving or saving or not is_instance_valid(lens):return
	if not _present():
		leave("它离开镜头了，换个角度吧。")
		return
	if still!=null:return
	yaw+=dt*1.83*(int(keys.has(KEY_LEFT) or keys.has(KEY_A))-int(keys.has(KEY_RIGHT) or keys.has(KEY_D)))
	slope+=dt*(int(keys.has(KEY_UP))-int(keys.has(KEY_DOWN)))
	slope=clampf(slope,.93 if index>=6 else .14,1.53)
	lens.fov=clampf(lens.fov+dt*32.*(int(keys.has(KEY_S))-int(keys.has(KEY_W))),25.,64.)
	var at:=subject.get_global_transform_interpolated().origin+Vector3.UP*focus
	var reach:=span*cos(slope)
	if index>0 and index<5:
		reach=_inside_yard(Vector2(at.x,at.z),yaw,reach)
	elif index==5:
		var local:=at-PaddyView.ORIGIN
		reach=_inside_paddy(Vector2(local.x,local.z),yaw,reach)
	var rise:=sqrt(maxf(0.,span*span-reach*reach))
	lens.global_position=at+Vector3(sin(yaw)*reach,rise,cos(yaw)*reach)
	lens.look_at(at)
	tip.text="跟拍中　·　%.1f 倍"%[42./lens.fov]

## The orbit lifts over a wall rather than pulling back through it.
## Bounds are inset from the rails. Leave the same clearance at the shed.
static func _inside_yard(at: Vector2,angle: float,reach: float) -> float:
	var dir:=Vector2(sin(angle),cos(angle))
	var lo:=Vector2(29.8,98.93)
	var hi:=Vector2(34.8,103.55)
	for axis in 2:
		if absf(dir[axis])<.0001:continue
		var edge:=hi[axis] if dir[axis]>0. else lo[axis]
		reach=minf(reach,(edge-at[axis])/dir[axis])
	var shed:=Vector2(33.54,100.43)-at
	var along:=dir.dot(shed)
	var inside:=1.67*1.67-shed.length_squared()+along*along
	if inside>0. and along>0.:reach=minf(reach,along-sqrt(inside))
	return maxf(reach,.025)

static func _inside_paddy(at: Vector2,angle: float,reach: float) -> float:
	# The duck rests in front of the low roof. Keep the camera inside
	# the nearest clear side, even immediately after completing a patrol.
	var dir:=Vector2(sin(angle),cos(angle))
	if at.x<.97 and dir.x>.0001:reach=minf(reach,(.97-at.x)/dir.x)
	elif at.y>-1.11 and dir.y<-.0001:reach=minf(reach,(-1.11-at.y)/dir.y)
	return maxf(.025,reach)

func restore() -> void:
	if not restored:
		if is_instance_valid(photographer):photographer.visible=prior_visibility
		for hint: Sprite3D in highlights:
			if is_instance_valid(hint):hint.show()
	super.restore()
