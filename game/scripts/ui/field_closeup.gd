class_name FieldCloseup
extends Control
## Keep the existing field modal and its input lock while looking into the
## real yard or pond. The camera belongs to this overlay, never the save.
var book: FieldBook
var ui: GameUI
var yard: VillageOrchard
var lens: Camera3D
var previous: Camera3D
var banner: Label
var tip: Label
var instruction: Label
var bottom: HBoxContainer
var leaving:=false
var was_visible:=true
var original_dim:=true
var restored:=false

func open(host: FieldBook,title: String,eye: Vector3,look: Vector3,fov: float) -> void:
	book=host
	ui=host.ui
	yard=book.ui.world_main.world.harvest
	original_dim=book.ui.dim.visible
	was_visible=book.ui.hud.visible
	book.pane.hide()
	book.ui.dim.hide()
	book.ui.hud.hide()
	book.ui.modal_layer.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	previous=get_viewport().get_camera_3d()
	lens=Camera3D.new()
	add_child(lens)
	lens.global_position=eye
	lens.look_at(look)
	lens.fov=fov
	lens.make_current()
	var top:=_card(false)
	var row:=book.row(top,24)
	row.add_child(UITheme.label(title,26,FieldBook.INK))
	banner=UITheme.label("",22,FieldBook.GOLD)
	banner.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(banner)
	var close:=book.button(row,"BackJournal","回手记  Esc",leave)
	close.size_flags_horizontal=Control.SIZE_SHRINK_END
	var strip:=_card(true)
	bottom=book.row(strip,16)
	tip=UITheme.label("",24,FieldBook.INK)
	tip.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	bottom.add_child(tip)
	instruction=UITheme.label("",20,UITheme.INK_SOFT)
	instruction.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	strip.add_child(instruction)

func _card(low: bool) -> VBoxContainer:
	var panel:=PanelContainer.new()
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM if low else Control.PRESET_CENTER_TOP)
	panel.grow_vertical=Control.GROW_DIRECTION_BEGIN if low else Control.GROW_DIRECTION_END
	panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
	panel.offset_left=-496
	panel.offset_right=496
	panel.offset_top=-28 if low else 28
	panel.offset_bottom=panel.offset_top
	panel.add_theme_stylebox_override("panel",UITheme.paper("modal",16))
	var lines:=VBoxContainer.new()
	lines.add_theme_constant_override("separation",8)
	panel.add_child(lines)
	return lines

func _input(event: InputEvent) -> void:
	if leaving or not is_instance_valid(book) or book.ui.modal!="fields":return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if not event.pressed:
			key_released(event.keycode)
			return
		if event.echo:return
		if event.keycode in [KEY_ESCAPE,KEY_G]:
			leave()
			if event.keycode==KEY_G:ui.close_modal()
			return
		keyboard(event.keycode)

func keyboard(_key: Key) -> void:
	pass

func key_released(_key: Key) -> void:
	pass

func restore() -> void:
	if restored:return
	restored=true
	if is_instance_valid(previous) and previous.is_inside_tree() and lens and lens.current:previous.make_current()
	if is_instance_valid(ui):
		ui.hud.visible=was_visible
		if ui.modal=="fields" and is_instance_valid(book) and is_instance_valid(book.pane):
			ui.dim.visible=original_dim
			book.pane.show()

func leave(msg: String="") -> void:
	if leaving:return
	leaving=true
	restore()
	if book and not book.is_queued_for_deletion() and book.ui.modal=="fields":book.message(msg)
	queue_free()

func _exit_tree() -> void:
	restore()
