extends SceneTree
## Export the actual scene placements for the offline parts viewer.
## D points at the review directory. Use a separate HARUMACHI_SAVE_DIR.
func _initialize()->void:
	if OS.get_environment("D").is_empty() or OS.get_environment("HARUMACHI_SAVE_DIR").is_empty() or DisplayServer.get_name()!="headless":
		push_error("Set D and HARUMACHI_SAVE_DIR and run headless")
		quit(2)
		return
	call_deferred("run")

func row(id:String,xf:Transform3D)->Array:
	var values: Array=[id]
	for axis: Vector3 in [xf.basis.x,xf.basis.y,xf.basis.z,xf.origin]:
		values.append_array([axis.x,axis.y,axis.z])
	return values

func run()->void:
	var state=root.get_node("GameState")
	state.new_game()
	state.clock_paused=true
	state.minute=612.
	var main=load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 14:await process_frame
	var w=main.world
	var hall: Array=[]
	var fire: Array=[]
	var wall: Array=[]
	var hill=w.mountain
	for n:Node3D in hill.find_children("*","Node3D",true,false):
		var id:String=n.get_meta("model_id","")
		if n.global_position.z>=190. and (id.begins_with("CC_") or id=="MT_orchid"):
			hall.append(row(id,n.global_transform))
		if (n==hill.stall or hill.stall.is_ancestor_of(n)) and not id.is_empty():
			fire.append(row(id,hill.stall.global_transform.affine_inverse()*n.global_transform))
	for run_node:Node3D in w.find_children("BoundaryWall_*","Node3D",false,false):
		for part:MultiMeshInstance3D in run_node.find_children("*","MultiMeshInstance3D",false,false):
			if part.name not in ["TiledBays","LotusPiers"]:continue
			for xf: Transform3D in part.multimesh.get_meta("submitted_poses"):
				var absolute:=part.global_transform*xf
				if absolute.origin.distance_to(Vector3(17.2,0.,24.2))<7.8:
					wall.append(row("CC_wall" if part.name=="TiledBays" else "CC_pier",absolute))
	var out:=FileAccess.open(OS.get_environment("D")+"/arrangement.json",FileAccess.WRITE)
	if not out:
		push_error("Cannot write arrangement in D")
		quit(2)
		return
	out.store_string(JSON.stringify({"hall":hall,"stall":fire,"corner":wall},"  "))
	out.close()
	print("LAYOUT ",hall.size()," ",fire.size()," ",wall.size())
	main.queue_free()
	for i in 7:await process_frame
	quit()
