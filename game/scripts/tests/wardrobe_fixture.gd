extends RefCounted
## The first generation has a second clothing UV, corrective morphs and
## spring chains. Keep their regression suite runnable with the original
## imported resources, separately from the village cast's gameplay tests.
var saved: Array[Dictionary] = []

func mount(main: Node, ids: Array) -> void:
	print("WARDROBE_FIXTURE first generation ",ids)
	for id: String in ids:
		var actor: NPC = main.npcs[id]
		var previous := actor.model
		saved.append({"actor":actor, "model":previous, "anim":actor.anim,
			"visible":actor.visible, "process":actor.is_processing(), "physics":actor.is_physics_processing(),
			"pose":actor.global_transform, "home":actor.home})
		actor.remove_child(previous)
		actor.model = WorldBuilder.model_scene("CH_"+id).instantiate()
		actor.model.transform = previous.transform
		actor.add_child(actor.model)
		actor.anim = CharAnim.new(actor.model)

func restore() -> void:
	for record in saved:
		var actor: NPC = record.actor
		actor.model.free()
		actor.model = record.model
		actor.add_child(actor.model)
		actor.anim = record.anim
		actor.set_home(record.home)
		actor.global_transform = record.pose
		actor.set_process(record.process)
		actor.set_physics_process(record.physics)
		actor.visible = record.visible
		actor.reset_physics_interpolation()
	saved.clear()

func exercise(runner: Node, script: Script) -> void:
	mount(runner.main,["mio","ren","kazuko"])
	await script.new(runner).run()
	restore()
