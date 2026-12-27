extends RefCounted
## Automated windows can quit immediately after a final footstep or stinger.
## Drain playback while the tree and audio server still exist. Fixed-fps
## captures advance simulated time independently of the audio mixing thread.
static func finish(tree: SceneTree, code: int = 0) -> void:
	Audio.game_on = false
	Audio.silence()
	tree.paused = true
	var end_ms := Time.get_ticks_msec() + 180
	for frame in 120:
		await tree.process_frame
		if frame >= 5 and Time.get_ticks_msec() >= end_ms:
			break
	Audio.silence()
	tree.quit(code)
