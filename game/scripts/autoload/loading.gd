extends CanvasLayer
## Persistent loading feedback: scene resources, incremental construction and transitions.

var scene_busy := false
var active := false
var full_screen := true
var root := Control.new()
var background := ColorRect.new()
var box := VBoxContainer.new()
var caption: Label
var detail: Label
var bar := ProgressBar.new()
var _clock_was_paused := false


func _ready() -> void:
	layer = 200
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(root)
	root.theme = UITheme.make()
	root.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color(0.967, 0.943, 0.88, 1.0)
	root.add_child(box)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	var lantern_holder := CenterContainer.new()
	var lantern := LoadingLantern.new()
	lantern.custom_minimum_size = Vector2(120, 145)
	lantern.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lantern_holder.add_child(lantern)
	box.add_child(lantern_holder)
	caption = UITheme.label("", 34)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(caption)
	detail = UITheme.label("", 23, UITheme.INK_SOFT)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(detail)
	bar.custom_minimum_size = Vector2(0, 8)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", UIKitStyles.progress())
	bar.add_theme_stylebox_override("fill", UIKitStyles.progress("fill"))
	box.add_child(bar)
	root.resized.connect(_layout)
	get_viewport().size_changed.connect(_layout)
	root.hide()
	_layout()


func _layout() -> void:
	# The CanvasLayer root must cover the viewport immediately, even
	# before the first layout pass. Its background follows by anchors.
	root.size = get_viewport().get_visible_rect().size
	box.size = Vector2(clampf(root.size.x - 80.0, 1.0, 680.0), 270)
	box.position = (root.size - box.size) / 2.0 if full_screen else Vector2((root.size.x - box.size.x) / 2.0, root.size.y - 310.0)


func begin(text: String, entire_screen: bool = true) -> void:
	if not active:
		_clock_was_paused = GameState.clock_paused
	active = true
	full_screen = entire_screen
	GameState.clock_paused = true
	GameState.lock_input("loading")
	caption.text = text
	detail.text = "请稍候，榕湾正在准备中。" if entire_screen else ""
	bar.hide()
	background.visible = entire_screen
	root.show()
	_layout()


func progress(text: String, value: float) -> void:
	caption.text = text
	bar.visible = value >= 0.0
	bar.value = clampf(value, 0.0, 1.0) * 100.0
	detail.text = "%d%%" % int(bar.value) if bar.visible else ""


func finish() -> void:
	root.hide()
	if active:
		GameState.clock_paused = _clock_was_paused
		GameState.unlock_input("loading")
	active = false


func change_scene(path: String, text: String = "准备榕湾") -> void:
	if scene_busy:
		return
	scene_busy = true
	begin(text)
	await get_tree().process_frame
	await get_tree().process_frame
	if path == "res://scenes/main.tscn":
		await _prepare_models()
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		finish()
		scene_busy = false
		GameState.toast.emit("无法打开场景，请重试。")
		return
	await get_tree().scene_changed
	if path == "res://scenes/main.tscn":
		while not bool(get_tree().current_scene.get("loading_ready")):
			await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	finish()
	scene_busy = false


# A bounded queue keeps texture decode off the frame loop. Consume ready
# requests out of order so one large rig cannot block smaller props.
func _prepare_models() -> void:
	var pending: Dictionary={}
	var files:=ResourceLoader.list_directory("res://assets/models")
	var todo: Array[String]=[]
	for file: String in files:
		if file.ends_with(".glb") and not WorldBuilder._cache.has(file.get_basename()):todo.append(file)
	var total:=todo.size()
	while not todo.is_empty() or not pending.is_empty():
		while not todo.is_empty() and pending.size()<6:
			var file: String=todo.pop_back()
			var path: String="res://assets/models/"+file
			if OS.has_feature("web") or ResourceLoader.load_threaded_request(path,"PackedScene")!=OK:
				WorldBuilder.model_scene(file.get_basename())
				break
			pending[path]=file.get_basename()
		for path: String in pending.keys():
			var status:=ResourceLoader.load_threaded_get_status(path)
			if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
			var value:=ResourceLoader.load_threaded_get(path) as PackedScene
			if value!=null:WorldBuilder._cache[pending[path]]=value
			pending.erase(path)
		progress("准备榕湾的街景",.46*(1.-float(todo.size()+pending.size())/total))
		await get_tree().process_frame
