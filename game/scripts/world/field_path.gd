class_name FieldPath
extends RefCounted
## Walk along the actual gaps between planter boxes. Only the destinations are
## proposed here. The player's capsule and ordinary movement own every step.
static func garden(origin: Vector3,index: int) -> PackedVector3Array:
	var routing:=AStar3D.new()
	origin.y=0.
	routing.add_point(0,origin)
	var targets:=PackedInt32Array()
	var blocks: Array[AABB]=[]
	for i in TerraceGarden.BEDS.size():
		var centre:=TerraceGarden.position(i)
		centre.y=0.
		blocks.append(AABB(centre-Vector3(1.051,.5,1.051),Vector3(2.102,1.,2.102)))
		for side: Vector3 in [Vector3.BACK,Vector3.LEFT,Vector3.FORWARD,Vector3.RIGHT]:
			var id:=routing.get_available_point_id()
			routing.add_point(id,centre+side*1.15)
			if i==index:targets.append(id)
	for x: float in [6.61,10.18,13.36,16.29]:
		for z: float in [-49.06,-45.89,-42.61]:
			routing.add_point(routing.get_available_point_id(),Vector3(x,0,z))
	blocks.append(AABB(Vector3(6.33,-.5,-49.56),Vector3(1.44,1.,1.42)))
	var ids:=routing.get_point_ids()
	for a in ids:
		var start:=routing.get_point_position(a)
		for b in ids:
			if b<=a:continue
			var end:=routing.get_point_position(b)
			var clear:=true
			for block in blocks:
				if a==0 and block.has_point(start):continue
				if block.intersects_segment(start,end)!=null:
					clear=false
					break
			if clear:routing.connect_points(a,b)
	var best:=PackedVector3Array()
	var length:=INF
	for id in targets:
		var path:=routing.get_point_path(0,id)
		if path.size()<2:continue
		var metres:=0.
		for j in range(1,path.size()):metres+=path[j-1].distance_to(path[j])
		if metres<length:
			length=metres
			best=path.slice(1)
	return best

static func yard(origin: Vector3,destination: Vector3) -> PackedVector3Array:
	var path:=PackedVector3Array()
	if origin.x>29.5:return path
	# Go around the name board before approaching the low rail.
	if origin.z<100.79 and origin.x<28.99:path.append(CloudTrail.at(28.04,101.52))
	path.append(CloudTrail.at(29.109,destination.z))
	return path
