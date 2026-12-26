extends RefCounted
## Optional evidence for the actual title and timed slideshow. Requires an
## isolated save folder and the built-in stop-at-end prologue playback mode.

static func active() -> bool:
	return OS.get_cmdline_user_args().has("--prologue-only") and OS.get_cmdline_user_args().has("--arrival-review") and not OS.get_environment("HARUMACHI_SAVE_DIR").is_empty() and DisplayServer.get_name() != "headless"

static func capture(node: Node, frame: String, seconds: float) -> void:
	await node.get_tree().create_timer(seconds).timeout
	await RenderingServer.frame_post_draw
	var folder := OS.get_environment("HARUMACHI_SAVE_DIR").path_join("arrival")
	DirAccess.make_dir_recursive_absolute(folder)
	var code := node.get_viewport().get_texture().get_image().save_png(folder.path_join(frame+".png"))
	print("ARRIVAL_FRAME ", frame, " ", error_string(code))
