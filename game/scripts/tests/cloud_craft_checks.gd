extends RefCounted
## Exercise the actual replacement geometry and collision world on the main route.
static func verify(t: Node) -> void:
	var world: WorldBuilder=t.main.world
	var hill: Mountain=world.mountain
	check_trail_contact(t,world,hill)
	var signs:=0
	var bad: Array=[]
	var temple: Dictionary={}
	var overlap: Array=[]
	var table_errors: Array=[]
	var supported:=0
	var feet: Array=[]
	var walls: Array[Node]=world.find_children("BoundaryWall_*","Node3D",false,false)
	walls.append_array(world.find_children("GardenWall_*","Node3D",false,false))
	for item: Node3D in hill.find_children("*","Node3D",true,false):
		var key:=str(item.get_meta("model_id",""))
		if key=="CC_sign":
			signs+=1
			var face:=item.find_child("RouteText",true,false) as Label3D
			var meshes:=WorldBuilder.find_meshes(item)
			if face==null or face.text.is_empty() or meshes.size()!=1 or not meshes[0].mesh is ArrayMesh or meshes[0].mesh.get_faces().size()<30000:
				bad.append(item.name)
				continue
			var bounds:=meshes[0].global_transform*meshes[0].mesh.get_aabb()
			for wall: Node3D in walls:
				var shape:=wall.find_child("WallCollision",true,false) as CollisionShape3D
				if shape==null:continue
				var size: Vector3=(shape.shape as BoxShape3D).size
				var wood:=shape.global_transform*AABB(-size*.5,size)
				if wood.grow(.08).intersects(bounds):overlap.append([face.text,wall.name])
		if key.begins_with("CC_"):temple[key]=int(temple.get(key,0))+1
		if key in ["CC_censer","CC_flowers","CC_offering"]:
			var table:=item.get_node_or_null(item.get_meta("support_surface",NodePath())) as Node3D
			if table and PropAudit.mount_supported(item,table):supported+=1
			else:table_errors.append(item.name)
		if key=="CC_mat" or key=="CC_pillar":
			var pos:=item.global_position
			var hit:=hill.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.14,pos-Vector3.UP*.14,WorldBuilder.L_GROUND))
			if hit.is_empty() or absf(hit.position.y-pos.y)>.021:feet.append(item.name)
	t.check("MOUNTAIN","thirteen readable carved route signs",signs==13 and bad.is_empty(),str([signs,bad]))
	t.check("MOUNTAIN","measured clearance between all route signs and courtyard walls",signs==13 and walls.size()==30 and overlap.is_empty(),str([walls.size(),overlap]))
	var modules:=0
	for wall: Node3D in walls:
		var tiled:=wall.get_node_or_null("TiledBays") as MultiMeshInstance3D
		if tiled and tiled.multimesh.mesh is ArrayMesh and tiled.multimesh.mesh.get_faces().size()>=18000:modules+=1
	t.check("MOUNTAIN","all thirty wall runs use tiled Rodin bays",modules==30,str(modules))
	var missing: Array=[]
	for key: String in ["roof","floor","panel","pillar","portal","stairs","buddha","censer","altar","flowers","mat","lamp","offering","vessel","bench","table","pail","plaque","crock","grill","skewer"]:
		if not temple.has("CC_"+key):missing.append(key)
	t.check("MOUNTAIN","hall modules, offerings and hand props in the playable level",missing.is_empty(),str(missing))
	t.check("MOUNTAIN","censer, offerings and flowers meet real tabletop triangles",supported==9 and table_errors.is_empty(),str([supported,table_errors]))
	t.check("MOUNTAIN","eight kneeling mats and all fourteen columns meet the landing",feet.is_empty() and temple.get("CC_mat")==8 and temple.get("CC_pillar")==14,str(feet))
	var batched:=0
	for rod: Node3D in hill.dance.rods:
		var pieces:=rod.get_node_or_null("BambooGrips") as MultiMeshInstance3D
		if pieces and pieces.multimesh.instance_count==5 and pieces.multimesh.mesh is ArrayMesh and rod.has_node("NearGrip") and rod.has_node("FarGrip"):
			batched+=1
	t.check("MOUNTAIN","all four moving bamboo poles have both wrist grips and rendered handles",batched==4,str(batched))
	var blocked: Array=[]
	for i in range(13):
		var z:=193.9+i*.37
		var at:=Vector3(15,27.87,z)
		var hit:=hill.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.6,at-Vector3.UP*.2,WorldBuilder.L_GROUND|WorldBuilder.L_SOLID|WorldBuilder.L_BLOCK))
		if hit.is_empty() or absf(hit.position.y-at.y)>.05:blocked.append(z)
	t.check("MOUNTAIN","continuous walkable temple floor through doorway",blocked.is_empty(),str(blocked))
	var foliage: Dictionary={}
	for group: MultiMeshInstance3D in hill.forest.find_children("*","MultiMeshInstance3D",true,false):
		var module:=str(group.get_meta("module",""))
		if module!="":foliage[module]=int(foliage.get(module,0))+group.multimesh.instance_count
	t.check("MOUNTAIN","modelled verges and rounded rails",int(foliage.get("grass",0))>100 and int(foliage.get("herbs",0))>20 and int(foliage.get("fern",0))>20 and int(foliage.get("rail",0))>8 and int(foliage.get("stake",0))>8 and int(foliage.get("fence",0))>4,str(foliage))

static func check_trail_contact(t: Node,world: WorldBuilder,hill: Mountain) -> void:
	# Verify rendered vertices at the join, not the height function used to make it.
	var ridge:=hill.find_child("WalkableRidge",true,false) as MeshInstance3D
	var join_y: float=-INF
	var join_z:=INF
	for slab: MeshInstance3D in world.find_children("*","MeshInstance3D",false,false):
		if not slab.mesh is PlaneMesh:continue
		var box:=slab.global_transform*slab.get_aabb()
		if box.position.x<19.7 and box.end.x>19.7 and box.position.z<83. and box.end.z>84. and box.end.y>join_y:
			join_y=box.end.y
			join_z=box.end.z
	var matched:=0
	var seam:=0.
	if ridge:
		var vertices: PackedVector3Array=ridge.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v in vertices:
			var point:=ridge.to_global(v)
			if absf(point.z-join_z)<.001 and absf(point.x-19.7)<2.49:
				matched+=1
				seam=maxf(seam,absf(point.y-join_y))
	t.check("MOUNTAIN","south paving meets the first rendered row of the trail within 1 mm",matched>=4 and seam<.001,str([join_z,join_y,matched,seam]))
	var space:=world.get_world_3d().direct_space_state
	var gaps: Array=[]
	var buckets: Array=[]
	var count:=0
	for item: Node3D in hill.find_children("*","Node3D",true,false):
		var key:=str(item.get_meta("model_id",""))
		if key not in ["CC_pail","CC_sign"]:continue
		var samples:=0
		var gap:=-INF
		var depth:=INF
		for mesh: MeshInstance3D in WorldBuilder.find_meshes(item):
			var vertices: PackedVector3Array=mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for v in vertices:
				var foot:=mesh.to_global(v)
				if foot.y>item.global_position.y+.005:continue
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(foot+Vector3.UP*.32,foot-Vector3.UP*.32,WorldBuilder.L_GROUND))
				if hit.is_empty():
					gap=INF
					break
				var delta: float=foot.y-hit.position.y
				gap=maxf(gap,delta)
				depth=minf(depth,delta)
				samples+=1
		if key=="CC_sign":
			count+=1
			if gap>.008 or depth<-.16 or samples<12:
				gaps.append([(item.get_node("RouteText") as Label3D).text,gap,depth,samples])
		else:
			buckets.append([gap,depth,samples])
	t.check("MOUNTAIN","all signpost feet meet the slope across the downhill edge",count==13 and gaps.is_empty(),str([count,gaps]))
	var level: bool=buckets.size()==1 and buckets[0][2]>=12 and buckets[0][0]<=.008 and buckets[0][1]>=-.012
	t.check("MOUNTAIN","collection pail rests level across its whole rim",level,str(buckets))
