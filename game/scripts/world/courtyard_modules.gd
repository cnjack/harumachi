extends RefCounted
## One measured Rodin bay between two piers. Terminal posts are shared at
## junctions, including the three-way turn at the end of the home garden.
static func mesh_for(world: WorldBuilder,key: String) -> Mesh:
	if world.craft_meshes.has(key):return world.craft_meshes[key]
	var model:=world.spawn("CC_"+key,Vector3.ZERO,0,0)
	var parts:=WorldBuilder.find_meshes(model)
	assert(parts.size()==1)
	var mesh:=parts[0].mesh.duplicate() as Mesh
	for i in mesh.get_surface_count():mesh.surface_set_material(i,parts[0].get_active_material(i))
	world.craft_meshes[key]=mesh
	model.free()
	return mesh


static func place(parent: Node3D,mesh: Mesh,poses: Array[Transform3D],key: String,limit:=84.) -> MultiMeshInstance3D:
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=mesh
	batch.instance_count=poses.size()
	# The dummy renderer cannot read MultiMesh back. Keep the exact submissions
	# there and inspect the renderer's transforms on a real device.
	if DisplayServer.get_name()=="headless":batch.set_meta("submitted_poses",poses.duplicate())
	for i in poses.size():batch.set_instance_transform(i,poses[i])
	var out:=MultiMeshInstance3D.new()
	out.name=key
	out.multimesh=batch
	out.visibility_range_end=limit
	out.visibility_range_end_margin=4.
	parent.add_child(out)
	return out


static func wall(world: WorldBuilder,a: Vector3,b: Vector3,height: float) -> Node3D:
	var span:=a.distance_to(b)
	var garden:=height<.8
	var rise:=height+(.24 if garden else .155)
	var end_width:=.319 if garden else .455
	var count:=maxi(1,roundi(span/(2.35 if garden else 3.54)))
	var pitch:=span/count
	var run:=Node3D.new()
	run.position=(a+b)*.5
	run.rotation.y=-atan2(b.z-a.z,b.x-a.x)
	run.set_meta("bay_rise",rise)
	run.set_meta("span",span)
	world.add_child(run)
	var bays: Array[Transform3D]=[]
	var piers: Array[Transform3D]=[]
	for i in count+1:
		var x: float=-span*.5+pitch*i
		if i<count:
			# Mortise both cut ends inside the side of the pier.
			var width:=pitch-end_width*.49
			var scale:=Vector3(width/3.35,rise/1.55,.79 if garden else 1.)
			var yaw:=PI if (i+roundi(a.x))%3==1 else 0.
			bays.append(Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(scale),Vector3(x+pitch*.5,-.018,0)))
		var cap:=rise+.15
		var thick:=end_width
		if i==0 or i==count:
			var endpoint:=a if i==0 else b
			if world.wall_junctions.has(endpoint):continue
			world.wall_junctions[endpoint]=true
			for def: Array in Layout.WALLS:
				if endpoint in [Vector3(def[0],0,def[1]),Vector3(def[2],0,def[3])]:
					cap=maxf(cap,float(def[4])+.31)
					if def[4]>=.8:thick=.455
		piers.append(Transform3D(Basis.from_scale(Vector3(thick/.455,cap/1.68,thick/.455)),Vector3(x,-.025,0)))
	place(run,mesh_for(world,"wall"),bays,"TiledBays",145.)
	if piers.size()>0:place(run,mesh_for(world,"pier"),piers,"LotusPiers",145.)
	var body:=StaticBody3D.new()
	body.collision_layer=WorldBuilder.L_SOLID
	run.add_child(body)
	var hit:=CollisionShape3D.new()
	hit.name="WallCollision"
	var box:=BoxShape3D.new()
	box.size=Vector3(span+end_width,maxf(1.2,rise),.32 if garden else .38)
	hit.shape=box
	hit.position.y=box.size.y*.5
	body.add_child(hit)
	return run


static func hedges(world: WorldBuilder,parent: Node3D) -> void:
	# Reuse field herbs against shaded stone courses. Keep gaps at doors.
	var patches: Array[Transform3D]=[]
	var seedling:=RandomNumberGenerator.new()
	seedling.seed=23314
	for wall: Node3D in world.find_children("BoundaryWall_*","Node3D",false,false):
		var size:=float(wall.get_meta("span"))
		for i in ceili(size/5.):
			var at:=seedling.randf_range(-size*.5+.32,size*.5-.32)
			for side in [-1.,1.]:
				if seedling.randf()<.35:continue
				var p:=wall.to_global(Vector3(at,-.016,.271*side))
				var s:=seedling.randf_range(.23,.57)
				patches.append(Transform3D(Basis(Vector3.UP,seedling.randf_range(-PI,PI)).scaled(Vector3(s*1.33,s*.73,s)),p))
	if patches.size()>0:place(parent,mesh_for(world,"herbs"),patches,"StoneWildflowers",42.)



static func lane_verges(world: WorldBuilder) -> void:
	# Let a few short seed heads reach over the last course of cobbles.
	var patches: Array[Transform3D]=[]
	var rosettes: Array[Transform3D]=[]
	var fern: Array[Transform3D]=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=982413
	for side: float in [-1.,1.]:
		for i in 59:
			var z:=rng.randf_range(33.2,84.35)
			if absf(z-51.25)<1.95 or absf(z-68.25)<1.95:continue
			if absf(fposmod(z-43.+8.5,17.)-8.5)<1.96:continue
			var gap:=rng.randf_range(.06,.88)
			var bank:=Vector3(19.7+side*(2.46+gap),0,z)
			for sprig in rng.randi_range(2,5):
				var s:=rng.randf_range(.29,.58)*(.73+gap*.58)
				var root:=bank+Vector3(rng.randf_range(-.14,.14),-.024*s,rng.randf_range(-.29,.29))
				var pose:=Transform3D(Basis(Vector3.UP,rng.randf_range(-PI,PI))*Basis.from_scale(Vector3(s,s*.73,s)),root)
				if gap>.63 and sprig==0:fern.append(pose)
				elif sprig==1 and i%3==0:rosettes.append(pose)
				else:patches.append(pose)
	place(world,mesh_for(world,"grass"),patches,"LaneGrass",54.)
	place(world,mesh_for(world,"herbs"),rosettes,"LaneFlowers",58.)
	place(world,mesh_for(world,"fern"),fern,"LaneFern",58.)
