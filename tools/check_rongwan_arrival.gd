extends SceneTree
## Exercise the source project's real title, empty-slot and prologue path.
## Use --script with a fresh HARUMACHI_SAVE_DIR. See docs/game-design/YUNNAN.md.

var folder: String
var captures: Dictionary = {}


func _initialize() -> void:
	folder = OS.get_environment("HARUMACHI_SAVE_DIR")
	if folder.is_empty() or folder == OS.get_user_data_dir() or not folder.is_absolute_path() \
			or not folder.get_file().begins_with("ordinary-") or DisplayServer.get_name() == "headless":
		push_error("Use a fresh absolute ordinary-* directory and a real rendering device.")
		quit(15)
		return
	for arg in OS.get_cmdline_user_args():
		if arg != "--ordinary-report=" + folder.path_join("input.jsonl"):
			push_error("Unexpected arguments for the normal entry test.")
			quit(16)
			return
	call_deferred("_run")


func _capture(id: String) -> bool:
	await process_frame
	await RenderingServer.frame_post_draw
	var rc := root.get_texture().get_image().save_png(folder.path_join(id + ".png"))
	print("CAPTURE ", id, " ", error_string(rc), " frame ", Engine.get_frames_drawn())
	if rc != OK:
		return false
	captures[id] = Engine.get_frames_drawn()
	return true


func _run() -> void:
	if not root.has_node("SaveDB"):
		push_error("Game autoloads are required.")
		quit(31)
		return
	if current_scene == null:
		if change_scene_to_file("res://scenes/title.tscn") != OK:
			quit(32)
			return
		await scene_changed
	await create_timer(1.0).timeout
	var title := current_scene
	var new_game: Button = title.menu.get_child(0)
	if new_game.text != "新的一天" or new_game.disabled or not await _capture("menu"):
		quit(30)
		return
	new_game.pressed.emit()
	await create_timer(.55).timeout
	var slots := title.find_child("SaveSlotsPanel", true, false)
	if not slots or slots.mode != "new" or slots.rows.size() != 6:
		quit(29)
		return
	for row in slots.rows:
		if not row.empty:
			push_error("Refusing to test on an occupied slot.")
			quit(28)
			return
	var begin: Button = slots.buttons[0]
	if begin.text != "开始" or begin.disabled or not await _capture("slots"):
		quit(27)
		return
	begin.pressed.emit()
	await scene_changed
	if not current_scene.scene_file_path.ends_with("/prologue.tscn"):
		quit(25)
		return
	var panels: Array = current_scene.shown
	await scene_changed
	print("PANELS ", panels)
	if panels != ["P1_bus", "P2_street", "P6_mailbox", "P7_stay"] \
			or not current_scene.scene_file_path.ends_with("/main.tscn"):
		quit(24)
		return
	var main := current_scene
	var g := root.get_node("GameState")
	while not main.loading_ready:
		await process_frame
	# Let the game do all travel, checkpoints and day changes. Only advance dialogue.
	main.ui.auto = true
	var deadline := Time.get_ticks_msec() + 85000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		var flow: Dictionary = g.flags.get("arrival_home", {})
		if main.in_room and main.ui.dlg.visible and main.ui.dlg_text.visible_ratio >= .999:
			var key := "first-night" if int(g.day) == 1 else "second-morning"
			if not captures.has(key) and main.ui.dlg_text.text.length() > 4:
				if not await _capture(key):
					quit(26)
					return
		if flow.get("phase") == "done" and not g.input_locked() and not main.player.frozen and not g.clock_paused:
			main.ui.auto = false
			var started: float = g.minute
			await create_timer(2).timeout
			var passed := await _capture("free-play")
			print("NORMAL MORNING ", g.day, " ", g.minute, " ", g.qstate("Q00"), " ", flow)
			passed = passed and captures.size() == 5 and main.in_room and g.day == 2 and g.minute > started \
					and g.qstate("Q00") == "done" and flow.get("entry_route") == "prologue_to_home" \
					and g.count("house_key") == 1 and g.count("welcome_note") == 1
			quit(0 if passed else 22)
			return
	push_error("Timed out awaiting free control.")
	quit(23)
