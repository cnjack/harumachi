extends RefCounted
## Geometry and runtime contracts; native water pixels remain a separate acceptance gate.
var t: Object
var main: Node
func _init(runner: Object) -> void:
	t=runner;main=runner.main
func check(label: String,ok: bool,detail: String="") -> void:
	t.check("WATER_LANDSCAPE",label,ok,detail)
func run() -> void:
	var lake: Node3D=main.world.farm.lakeside
	var surface: MeshInstance3D=lake.get_node("Connected_lake_and_river")
	var arrays: Array=surface.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
	var longest: float=0.0
	var open_edges: Dictionary={}
	var triangles: int=(indices.size() if not indices.is_empty() else vertices.size())/3
	for triangle: int in triangles:
		for edge: int in 3:
			var first: int=indices[triangle*3+edge] if not indices.is_empty() else triangle*3+edge
			var second: int=indices[triangle*3+(edge+1)%3] if not indices.is_empty() else triangle*3+(edge+1)%3
			var key:=Vector2i(mini(first,second),maxi(first,second))
			if not open_edges.erase(key):open_edges[key]=true
			longest=maxf(longest,vertices[first].distance_to(vertices[second]))
	check("actual wet surface is subdivided enough for metre-scale moving waves",triangles>=5000 and longest<=1.05,"triangles=%d longest_edge=%.3fm"%[triangles,longest])
	# Test the actual unpaired edges of the indexed mesh, including gaps on bends.
	var leaks:=0
	for edge: Vector2i in open_edges:
		var mid: Vector3=(vertices[edge.x]+vertices[edge.y])*.5
		if mid.x>LakesideLayout.BOUNDS.position.x and LakesideLayout.water_distance(Vector2(mid.x,mid.z))<.70:leaks+=1
	check("the terrain cuts the waterline before any open wave mesh edge",not open_edges.is_empty() and leaks==0,"exposed=%d"%leaks)
	_check_shallows(lake)
	var material: ShaderMaterial=main.world.farm.water_mat
	var uniforms: Dictionary={}
	for parameter: Dictionary in material.shader.get_shader_uniform_list():uniforms[str(parameter.name)]=true
	check("selected production water declares wave bands and broad directional reflection",uniforms.has("ripple_contrast") and uniforms.has("sun_path_width") and float(material.get_shader_parameter("ripple_contrast"))>=.055 and float(material.get_shader_parameter("sun_path_width"))<=32.0)
	var animation_override: Variant=material.get_shader_parameter("animation_time")
	check("production wave animation follows real render time",animation_override==null or float(animation_override)<0.0)
	var physical: Array=lake.find_children("*","CollisionShape3D",true,false)
	var water_collision: bool=false
	for collision: CollisionShape3D in physical:
		if surface.is_ancestor_of(collision):water_collision=true
	check("wave geometry adds no walking collider",not water_collision)
	for farm: bool in [false,true]:
		var parent: Node3D=main.world.farm if farm else main.world
		var mountains: Node3D=parent.get_node_or_null("LandscapeCoverage/DistantMountains")
		var good: bool=mountains!=null
		var total: int=0
		if mountains:
			for ridge: Node3D in mountains.get_children():
				var bounds: AABB=ridge.global_transform*WorldBuilder.local_aabb(ridge)
				good=good and ridge.get_meta("model_id","")=="V19_distant_cliff" and bounds.size.y>=26.0 and ridge.position.length()>350.0 and ridge.find_children("*","CollisionShape3D",true,false).is_empty()
				for mesh: MeshInstance3D in WorldBuilder.find_meshes(ridge):
					var finish: ShaderMaterial=mesh.material_override as ShaderMaterial
					good=good and finish!=null and finish.shader.resource_path=="res://shaders/distant_mountain.gdshader"
					total+=1
		check(("farm" if farm else "town")+" has modelled distant ridges beyond the tree horizon without colliders",good and total>=12,"ridge_meshes=%d"%total)
	var fish: Node3D=lake.get_node_or_null("RiverFish")
	check("river fish reuse the accepted tank geometry as separate submerged animals",fish!=null and int(fish.get_meta("reused_source_triangles",0))>80 and int(fish.get_meta("fish_count",0))==4)
	if fish and fish.has_method("sample_position"):
		var routes_ok: bool=true
		var deepest_gap: float=INF
		var maximum_step: float=0.0
		for index: int in 4:
			var prior:=Vector3.INF
			for sample: int in 1201:
				var at: Vector3=fish.call("sample_position",index,float(sample)*.1)
				var bed: float=LakesideLayout.height_at(Vector2(at.x,at.z))
				deepest_gap=minf(deepest_gap,at.y-bed)
				routes_ok=routes_ok and at.y<LakesideLayout.WATER_Y-.08 and at.y>bed+.06 and LakesideLayout.water_distance(Vector2(at.x,at.z))<-.45
				if prior.is_finite():maximum_step=maxf(maximum_step,prior.distance_to(at))
				prior=at
		check("all fish routes stay below water above the real bed and move continuously",routes_ok and maximum_step<.045,"min_bed_gap=%.3f maximum_100ms_step=%.4f"%[deepest_gap,maximum_step])
	else:check("all fish routes stay below water above the real bed and move continuously",false)
	# Census the physical sources, not just each member of the stored array:
	# a full four-slot array previously hid the missing original bank lamp.
	var lamp_count: int=int(material.get_shader_parameter("reflection_lamp_count"))
	var bound: Variant=material.get_shader_parameter("reflection_lamps")
	var weights: Variant=material.get_shader_parameter("reflection_lamp_weights")
	var expected: int=0
	var missing: Array[String]=[]
	var wrong_weights: Array[String]=[]
	for lamp: OmniLight3D in main.world.farm.lamp_lights:
		var local_lamp: Vector3=lake.to_local(lamp.global_position)
		if absf(LakesideLayout.water_distance(Vector2(local_lamp.x,local_lamp.z)))>8.0:continue
		expected+=1
		var matched: int=-1
		for index: int in lamp_count:
			if bound!=null and (bound[index] as Vector3).distance_to(lamp.global_position)<.001:matched=index
		if matched<0:missing.append(str(lamp.global_position));continue
		var wanted: float=float(lamp.get_meta("outdoor_energy_scale",1.0))
		if weights==null or matched>=weights.size() or absf(float(weights[matched])-wanted)>.0001:wrong_weights.append("%s expected %.2f"%[str(lamp.global_position),wanted])
	check("every nearby physical lamp is bound once with its actual outdoor energy scale",expected>=5 and lamp_count==expected and lamp_count<=8 and uniforms.has("reflection_lamp_weights") and missing.is_empty() and wrong_weights.is_empty(),"expected=%d bound=%d missing=%s wrong_weights=%s"%[expected,lamp_count,str(missing),str(wrong_weights)])

func _check_shallows(lake: Node3D) -> void:
	var yard: VillageOrchard=main.world.harvest
	var bank:=yard.get_node("PondBank") as MeshInstance3D
	var pond:=yard.get_node("LotusPond") as MeshInstance3D
	var bed:=bank.material_override as ShaderMaterial
	var water:=pond.material_override as ShaderMaterial
	var land: ShaderMaterial=lake.get_node("Continuous_walkable_terrain").material_override
	var sand: Variant=land.get_shader_parameter("shore_sand")
	var beaches:=0
	for strip: MeshInstance3D in lake.find_children("Shore_or_path_*","MeshInstance3D",false,false):
		var mat:=strip.material_override as ShaderMaterial
		if mat.get_shader_parameter("shore")==true and mat.get_shader_parameter("shore_sand")==sand:beaches+=1
	check("all three shores, the lake floor and the pond share the painted sand",sand is Texture2D and bed.get_shader_parameter("shore_sand")==sand and beaches==3)
	var bottom:=bank.mesh.get_aabb()
	var centre:=Vector3(VillageFood.POND.x,bottom.get_center().y,VillageFood.POND.y)
	var distance:=INF
	for vertex: Vector3 in bank.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		distance=minf(distance,Vector2(vertex.x-centre.x,vertex.z-centre.z).length())
	check("a continuous submerged pond bed covers the centre without occluding the fry",distance<.01 and bottom.position.y>.001 and bottom.end.y<VillageFood.WATER_Y-.055 and bank.find_children("*","CollisionShape3D").is_empty(),str(bottom))
	check("pond has a sky and keeps both shallow nursery windows",water.get_shader_parameter("sky_day") is Texture2D and water.get_shader_parameter("pens")==Vector4(PondNets.CENTRES[0].x,PondNets.CENTRES[0].y,PondNets.CENTRES[1].x,PondNets.CENTRES[1].y))
	var field: ShaderMaterial=(yard.paddy.surface as MeshInstance3D).material_override
	check("rice retains its separate flooded field treatment",field.shader!=water.shader and field.get_shader_parameter("sky_day")==null)
	var faces: PackedVector3Array=lake.ground_mesh.mesh.get_faces()
	var coarse:=0
	for i in range(0,faces.size(),3):
		if maxf(faces[i].y,maxf(faces[i+1].y,faces[i+2].y))>=LakesideLayout.WATER_Y:continue
		var extent: Vector3=(faces[i+1]-faces[i]).abs().max((faces[i+2]-faces[i]).abs())
		if maxf(extent.x,extent.z)>.51:coarse+=1
	check("submerged floor keeps the same grid through the old depth seam",coarse==0,str(coarse))
	_check_shoal_props(lake)

func _check_shoal_props(lake: Node3D) -> void:
	var stones:=0
	var grass:=0
	var clear:=true
	var grounded:=true
	for batch: MultiMeshInstance3D in lake.find_children("Shoal*","MultiMeshInstance3D",false,false):
		var group:=batch.multimesh
		var mat:=batch.material_override as ShaderMaterial
		var box:=group.mesh.get_aabb()
		var poses: Array=group.get_meta("submitted_poses",[])
		var level:=lake.global_position.y+LakesideLayout.WATER_Y
		grounded=grounded and mat.get_shader_parameter("painted_tex") is Texture2D and is_equal_approx(float(mat.get_shader_parameter("water_level")),level)
		for index in group.instance_count:
			var pose: Transform3D=group.get_instance_transform(index) if poses.is_empty() else poses[index]
			var bounds:=pose*box
			var root:=Vector2(pose.origin.x,pose.origin.z)
			var radius:=Vector2(box.size.x*pose.basis.x.length(),box.size.z*pose.basis.z.length()).length()*.5
			var bottom: float=lake._drawn_terrain_height(root)
			grounded=grounded and bounds.position.y<=bottom and bounds.end.y>bottom
			for spot: Dictionary in LakesideLayout.SPOTS.values():
				var line:=Geometry2D.get_closest_point_to_segment(root,spot.stand,spot["float"])
				if root.distance_to(line)<.44+radius or root.distance_to(spot["float"])<1.35+radius:clear=false
			if mat.get_shader_parameter("grass"):grass+=1
			else:stones+=1
	var detail:="rocks=%d grass=%d"%[stones,grass]
	check("original painted boulders and water grass are rooted in the lake floor",stones>50 and grass>60 and grounded,detail)
	check("shore groups preserve every fishing line and float",stones>0 and grass>0 and clear,detail)
