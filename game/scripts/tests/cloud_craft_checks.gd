extends RefCounted
## Exercise the actual replacement geometry and collision world on the main route.
static func verify(t: Node) -> void:
	var world: WorldBuilder=t.main.world
	var hill: Mountain=world.mountain
	check_trail_contact(t,world,hill)
	check_wayfinding(t,world)
	var signs:=0
	var lane: Array=[]
	var loose: Array=[]
	var outside:=true
	for step in 17:
		var x:=17.6+step*.26
		var hit:=world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,.7,-6.5),Vector3(x,.7,-1.9),WorldBuilder.L_SOLID|WorldBuilder.L_BLOCK))
		if not hit.is_empty():outside=false
	for post: Node3D in hill.find_children("WayfinderFoot_*","StaticBody3D",true,false):
		if post.global_position.distance_to(Vector3(16.48,.57,-6.04))<1.5:outside=false
	var bad: Array=[]
	var temple: Dictionary={}
	var overlap: Array=[]
	var table_errors: Array=[]
	var supported:=0
	var stall_parts:=0
	var feet: Array=[]
	var walls: Array[Node]=world.find_children("BoundaryWall_*","Node3D",false,false)
	walls.append_array(world.find_children("GardenWall_*","Node3D",false,false))
	for item: Node3D in hill.find_children("*","Node3D",true,false):
		var key:=str(item.get_meta("model_id",""))
		if key in ["RS_cedar","RS_milestone","RS_menu"]:
			signs+=1
			var face:=item.find_child("RouteText",true,false) as Label3D
			var meshes:=WorldBuilder.find_meshes(item)
			if face==null or face.text.is_empty() or meshes.size()!=1 or not meshes[0].mesh is ArrayMesh or meshes[0].mesh.get_faces().size()<30000:
				bad.append(item.name)
				continue
			var bounds:=meshes[0].global_transform*meshes[0].mesh.get_aabb()
			var foot:=item.get_node_or_null(item.get_meta("foot",NodePath())) as StaticBody3D
			if not foot or foot.collision_layer!=WorldBuilder.L_BLOCK or not ink_supported(face,meshes[0]):
				loose.append(face.text)
			if bounds.size.x>1.52 or bounds.size.y>1.42:lane.append(face.text)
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
		if key in ["CC_grill","RS_peppers","CC_crock"] and hill.stall.is_ancestor_of(item):
			if PropAudit.mount_supported(item,hill.stall):stall_parts+=1
		if key=="CC_mat" or key=="CC_pillar":
			var pos:=item.global_position
			var hit:=hill.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.14,pos-Vector3.UP*.14,WorldBuilder.L_GROUND))
			if hit.is_empty() or absf(hit.position.y-pos.y)>.021:feet.append(item.name)
	t.check("MOUNTAIN","eight readable trail sign fronts",signs==8 and bad.is_empty(),str([signs,bad]))
	t.check("MOUNTAIN","measured clearance between all route signs and courtyard walls",signs==8 and walls.size()==35 and overlap.is_empty(),str([walls.size(),overlap]))
	t.check("MOUNTAIN","compact signs and a clear full-width south lane",signs==8 and outside and lane.is_empty(),str([outside,lane]))
	t.check("MOUNTAIN","all lettering follows its stone, blackboard or timber face within 5 mm",signs==8 and loose.is_empty(),str(loose))
	t.check("MOUNTAIN","grill, three bowls and condiments rest on the cart counter",stall_parts==5,str(stall_parts))
	var modules:=0
	for wall: Node3D in walls:
		var tiled:=wall.get_node_or_null("TiledBays") as MultiMeshInstance3D
		if tiled and tiled.multimesh.mesh is ArrayMesh and tiled.multimesh.mesh.get_faces().size()>=18000:modules+=1
	t.check("MOUNTAIN","all thirty-five wall runs use tiled Rodin bays",modules==35,str(modules))
	var missing: Array=[]
	for key: String in ["roof","floor","panel","pillar","portal","stairs","buddha","censer","altar","flowers","mat","lamp","offering","vessel","bench","table","pail","crock","grill","skewer"]:
		if not temple.has("CC_"+key):missing.append(key)
	var cart_name:=hill.stall.get_node_or_null("CartName") as Label3D
	var cart_mesh:=hill.stall.find_child("Hyper3D_booth",false,false) as MeshInstance3D
	if not cart_name or not cart_mesh or cart_name.text!="云岭烧烤" or not ink_supported(cart_name,cart_mesh):
		missing.append("integral cart plaque")
	t.check("MOUNTAIN","hall modules, offerings and hand props in the playable level",missing.is_empty(),str(missing))
	t.check("MOUNTAIN","censer, offerings and flowers meet real tabletop triangles",supported==9 and table_errors.is_empty(),str([supported,table_errors]))
	t.check("MOUNTAIN","42 kneeling mats and all 44 columns meet the landing",feet.is_empty() and temple.get("CC_mat")==42 and temple.get("CC_pillar")==44,str(feet))
	var batched:=0
	for rod: Node3D in hill.dance.rods:
		var pieces:=rod.get_node_or_null("BambooGrips") as MultiMeshInstance3D
		if pieces and pieces.multimesh.instance_count==5 and pieces.multimesh.mesh is ArrayMesh and rod.has_node("NearGrip") and rod.has_node("FarGrip"):
			batched+=1
	t.check("MOUNTAIN","all four moving bamboo poles have both wrist grips and rendered handles",batched==4,str(batched))
	var blocked: Array=[]
	for i in range(47):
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
		if key not in ["CC_pail","RS_cedar","RS_milestone","RS_menu"]:continue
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
		if key in ["RS_cedar","RS_milestone","RS_menu"]:
			count+=1
			if gap>.008 or depth<-.16 or samples<12:
				gaps.append([(item.get_node("RouteText") as Label3D).text,gap,depth,samples])
		else:
			buckets.append([gap,depth,samples])
	t.check("MOUNTAIN","all signpost feet meet the slope across the downhill edge",count==8 and gaps.is_empty(),str([count,gaps]))
	var level: bool=buckets.size()==1 and buckets[0][2]>=12 and buckets[0][0]<=.008 and buckets[0][1]>=-.012
	t.check("MOUNTAIN","collection pail rests level across its whole rim",level,str(buckets))


# Sample both ends and centre of the printed lettering against rendered
# triangles. A bounding box alone would miss tilted slate and inset stone.
static func ink_supported(label: Label3D, part: MeshInstance3D) -> bool:
	var faces:=part.mesh.get_faces()
	var extent: Vector2=label.get_meta("physical_ink_size",Vector2.ZERO)
	if extent.x<=.1:return false
	var to_print:=label.global_transform.affine_inverse()*part.global_transform
	for sample in [Vector2(-.44,-.27),Vector2.ZERO,Vector2(.44,.27)]:
		var from:=Vector3(extent.x*sample.x,extent.y*sample.y,.02)
		var closest:=-INF
		for i in range(0,faces.size(),3):
			var point: Variant=Geometry3D.ray_intersects_triangle(from,Vector3.FORWARD,to_print*faces[i],to_print*faces[i+1],to_print*faces[i+2])
			if point!=null:closest=maxf(closest,point.z)
		if closest< -.005 or closest> -.0005:return false
	return true


# Inspect every physical post, including boards below forest / orchard subtrees.
static func check_wayfinding(t: Node, world: WorldBuilder) -> void:
	var mouth:=world.get_node("R09") as Node3D
	var targets: Array=[]
	var places: Array[Vector3]=[]
	var counters: Array[String]=[]
	var crowded: Array=[]
	var loose: Array=[]
	var panels:=0
	var returns:=0
	var pass_sight:=false
	var floating: Array=[]
	for word: Label3D in world.find_children("*","Label3D",true,false):
		if word.billboard!=BaseMaterial3D.BILLBOARD_DISABLED and word.text in ["河边农园 →","← 回榕湾"]:
			floating.append(word.text)
		if word.name!=&"RouteText":continue
		var panel:=word.get_parent() as Node3D
		places.append(panel.global_position)
		if word.text in ["村队办事处","北坡新田","溪谷牧场"]:counters.append(word.text)
		var p:=panel.global_position
		if word.text=="云岭山道":
			# The back of the stone used to face the end of the wall.
			var rear_face:=panel.get_node_or_null("ReturnInk") as Label3D
			pass_sight=rear_face!=null and rear_face.text=="回榕湾寨"
			if pass_sight:
				for face: Label3D in [word,rear_face]:
					var eye:=Vector3(18.2,1.68,82.) if face==word else Vector3(17.65,2.13,88.)
					for edge: float in [-.23,.0,.23]:
						var end:=face.to_global(Vector3(edge,0,0))
						var query:=PhysicsRayQueryParameters3D.create(eye,end,WorldBuilder.L_SOLID|WorldBuilder.L_BLOCK)
						query.exclude=[(panel.get_node(panel.get_meta("foot")) as StaticBody3D).get_rid()]
						if not world.get_world_3d().direct_space_state.intersect_ray(query).is_empty():pass_sight=false
		if p.distance_to(Vector3(19.7,0,-6.35))<5.:crowded.append(word.text)
		if absf(p.z+31.)<5. and minf(absf(p.x+44.),absf(p.x-19.7))<4.:panels+=1
		if word.text in ["橡胶林  →","↑ 山口  ·  烧烤","茶坪  ·  寺院  ↑"]:crowded.append(word.text)
		for rear: Label3D in panel.find_children("ReturnInk*","Label3D",false,false):
			returns+=1
			var parts:=WorldBuilder.find_meshes(panel)
			if rear.global_basis.z.normalized().dot(word.global_basis.z.normalized())>-.999 or parts.size()!=1 or not ink_supported(rear,parts[0]):
				loose.append(rear.text)
	for a: Node3D in mouth.find_children("Arrow_*","Node3D",true,false):
		targets.append(a.get_meta("engraved_text",""))
	var pair:=mouth.find_child("Arrow_1",true,false) as MeshInstance3D
	var fourth:=mouth.find_child("Arrow_3",true,false) as MeshInstance3D
	for i in places.size():
		for j in i:
			if places[i].distance_to(places[j])<5.75:crowded.append([places[i],places[j]])
	t.check("MOUNTAIN","wall end never hides either side of the pass stone",pass_sight)
	t.check("MOUNTAIN","one post at south lane, four destinations including mountain",targets==["老街","住宅支巷","河边农园","云岭山路"],str(targets))
	t.check("MOUNTAIN","new arrow reuses the Rodin board and points into the lane",fourth!=null and pair!=null and fourth.mesh==pair.mesh and (fourth.global_basis.x.normalized().dot(Vector3.BACK)>.99) and fourth.get_active_material(0)!=pair.get_active_material(0))
	t.check("MOUNTAIN","no duplicate floating or neighbouring signs on the village and mountain paths",crowded.is_empty() and floating.is_empty() and places.size()==24 and counters.size()==3,str([crowded,floating,places.size(),counters]))
	t.check("MOUNTAIN","one two-sided post on each north road, one return on the pass stone, all faces flush",panels==2 and returns==5 and loose.is_empty(),str([panels,returns,loose]))
