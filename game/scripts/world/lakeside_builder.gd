class_name LakesideBuilder
extends Node3D
## Continuous extension of the allotment: one terrain and one connected water body.
var wb: WorldBuilder
var water_mat: ShaderMaterial
var ground_mesh: MeshInstance3D
var shore_bodies: Array[StaticBody3D] = []
var _serial := 0
var _fish_report_key := ""
const MAX_REFLECTION_LAMPS := 8

const STAGES: Array[StringName]=[&"_terrain",&"_water",&"_creek_stones",&"_shoals",&"_paths_and_shores",
	&"_barriers",&"_deck",&"_greenery",&"_rest_places",&"_meadow",&"_fish"]

func prepare(world: WorldBuilder) -> void:
	wb = world
	name = "Lakeside"

func _fish() -> void:
	var fish: Node3D=load("res://scripts/world/river_fish.gd").new()
	add_child(fish);fish.call("build",wb)
	_seat_pier_marker.call_deferred()

func _seat_pier_marker() -> void:
	await get_tree().physics_frame
	var marker:=get_node_or_null("Fishing_marker_fish_pier") as MeshInstance3D
	if marker==null:return
	var p:Vector2=LakesideLayout.SPOTS["fish_pier"].stand
	var start:=global_position+Vector3(p.x,4,p.y)
	var query:=PhysicsRayQueryParameters3D.create(start,start-Vector3(0,8,0),WorldBuilder.L_GROUND)
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():marker.global_position.y=(hit.position as Vector3).y+.03

func _terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 1.5
	var samples: Dictionary[Vector2,Vector4]={}
	for ix in 166:
		for iz in 126:
			var x := -66.0 + float(ix) * step
			var z := -69.0 + float(iz) * step
			# Keep one resolution across the submerged floor. A fine/coarse
			# T-junction here would show up as a dark crack through clear water.
			var near_water: bool=LakesideLayout.water_distance(Vector2(x+step*.5,z+step*.5))<5.0
			var divisions: int=3 if near_water else 1
			for cell_x: int in range(divisions):
				for cell_z: int in range(divisions):
					_terrain_cell(st,samples,x+float(cell_x)*step/float(divisions),z+float(cell_z)*step/float(divisions),step/float(divisions))
	st.index()
	ground_mesh = MeshInstance3D.new()
	ground_mesh.name = "Continuous_walkable_terrain"
	ground_mesh.mesh = st.commit()
	var material := WorldBuilder.ground_material("grass")
	material.set_shader_parameter("feather",0.0)
	material.set_shader_parameter("lawn_mix",.64)
	material.set_shader_parameter("landscape_contours",true)
	material.set_shader_parameter("shore_sand",LakesideMaterials.SAND)
	material.set_shader_parameter("terrain_origin",FarmBuilder.ORIGIN)
	ground_mesh.material_override = material
	ground_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground_mesh)
	var distance_ground:=MeshInstance3D.new()
	distance_ground.name="Distant_grass_land"
	var distance_plane:=PlaneMesh.new();distance_plane.size=Vector2(1000,1000)
	distance_ground.mesh=distance_plane;distance_ground.material_override=material
	distance_ground.position=Vector3(55,-4.0,20) # Always below the deepest part of the lake.
	distance_ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(distance_ground)
	var body := StaticBody3D.new()
	body.name = "Terrain_collision"
	body.collision_layer = WorldBuilder.L_GROUND
	body.collision_mask = 0
	var collision := CollisionShape3D.new()
	collision.shape = ground_mesh.mesh.create_trimesh_shape()
	body.add_child(collision)
	add_child(body)

func _terrain_cell(st: SurfaceTool,samples: Dictionary[Vector2,Vector4],x: float,z: float,step: float) -> void:
	var points: Array[Vector2]=[Vector2(x,z),Vector2(x,z+step),Vector2(x+step,z+step),Vector2(x+step,z)]
	for corner: int in [0,2,1,0,3,2]:
		var point: Vector2=points[corner]
		st.set_uv(point/5.0)
		# Neighbouring triangles use the same half-metre lattice. Compute
		# each surface normal and height once, keeping the exact grid and UVs.
		if not samples.has(point):
			var dx:=LakesideLayout.height_at(point-Vector2(.1,0))-LakesideLayout.height_at(point+Vector2(.1,0))
			var dz:=LakesideLayout.height_at(point-Vector2(0,.1))-LakesideLayout.height_at(point+Vector2(0,.1))
			var n:=Vector3(dx,.2,dz).normalized()
			samples[point]=Vector4(n.x,n.y,n.z,LakesideLayout.height_at(point))
		var sample:=samples[point]
		st.set_normal(Vector3(sample.x,sample.y,sample.z))
		st.add_vertex(Vector3(point.x,sample.w,point.y))

func _water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The old two-triangle plane only moved at its remote corners. Subdivide
	# the actual wet footprint so metre-scale waves also move the shoreline.
	var step: float=.70
	# Let the rising bed, not an arbitrary contour, stop the waves. Compute
	# both sides of each shared edge from the same integer grid before indexing.
	var start:=Vector2(-330,-69)
	for ix: int in ceili(513.0/step):
		for iz: int in ceili(189.0/step):
			var cell:=Vector2(ix,iz)
			if LakesideLayout.water_distance(start+(cell+Vector2(.5,.5))*step)>1.48:continue
			var corners: Array[Vector2]=[start+cell*step,start+(cell+Vector2.DOWN)*step,
				start+(cell+Vector2.ONE)*step,start+(cell+Vector2.RIGHT)*step]
			for corner: int in [0,2,1,0,3,2]:
				st.set_normal(Vector3.UP);st.set_uv(corners[corner]);st.add_vertex(Vector3(corners[corner].x,0,corners[corner].y))
	st.index()
	var water := MeshInstance3D.new()
	water.name = "Connected_lake_and_river"
	water.mesh = st.commit()
	water_mat = LakesideMaterials.water(preload("res://shaders/lakeside_water.gdshader"))
	water.material_override = water_mat
	water.position.y = LakesideLayout.WATER_Y
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	_bind_water_lamps.call_deferred()

func sync_fish_reports(minute: float, weather: String, force: bool) -> void:
	var late := minute + 12.0 > GameState.DAY_END - 30.0
	var key := "%d/%s/%s" % [floori(minute/60.),weather,late]
	if not force and key == _fish_report_key: return
	_fish_report_key = key
	water_mat.set_shader_parameter("fish_sites",_surface_activity(LakesideLayout.SPOTS,minute,weather,late))
	if wb.harvest and wb.harvest.pond_water:
		wb.harvest.pond_water.set_shader_parameter("fish_sites",_surface_activity(VillageFood.all_spots(),minute,weather,late))

func _surface_activity(spots: Dictionary,minute: float,weather: String,late: bool) -> PackedVector4Array:
	var sites := PackedVector4Array()
	for id: String in spots:
		var cast: Vector2 = spots[id]["float"]
		var pool := GameState.spot_fish_pool(id,minute/60.,weather)
		var activity := 0.0 if late or pool.is_empty() else 1.0
		for fish: Dictionary in pool:
			if not late and float(fish.weight) > float(GameState.fish_db[fish.id].weight): activity = 1.5
		sites.append(Vector4(cast.x,cast.y,activity,sites.size()*2.03))
	sites.resize(4) # The unused fourth pond slot has zero activity.
	return sites


func _bind_water_lamps() -> void:
	# FarmBuilder creates its real lamps after this landscape. Bind them once;
	# a night reflection must never invent an extra light over the empty lake.
	await get_tree().physics_frame
	var positions := PackedVector3Array()
	var weights := PackedFloat32Array()
	if wb.farm:
		for lamp: OmniLight3D in wb.farm.lamp_lights:
			var local_lamp: Vector3=to_local(lamp.global_position)
			if absf(LakesideLayout.water_distance(Vector2(local_lamp.x,local_lamp.z)))>8.0:continue
			positions.append(lamp.global_position)
			weights.append(float(lamp.get_meta("outdoor_energy_scale",1.0)))
			if positions.size()==MAX_REFLECTION_LAMPS:break
	water_mat.set_shader_parameter("reflection_lamp_count",positions.size())
	positions.resize(MAX_REFLECTION_LAMPS)
	weights.resize(MAX_REFLECTION_LAMPS)
	water_mat.set_shader_parameter("reflection_lamps",positions)
	water_mat.set_shader_parameter("reflection_lamp_weights",weights)

func _ribbon(points: PackedVector2Array, width: float, material: Material, walkable: bool = false) -> void:
	if points.size() < 2: return
	# Each centre has one shared cross-section. Independent segment normals
	# left thin triangular holes on every outer bend of the old ribbon.
	var centres := PackedVector2Array()
	for segment: int in points.size() - 1:
		var distance: float = points[segment].distance_to(points[segment + 1])
		var count: int = maxi(1, ceili(distance / .20))
		for subdivision: int in count:
			var centre: Vector2 = points[segment].lerp(points[segment + 1], float(subdivision) / float(count))
			if centres.is_empty() or centres[-1].distance_to(centre) > .0001: centres.append(centre)
	centres.append(points[-1])
	var closed: bool = centres[0].distance_to(centres[-1]) < .0001
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	for section: int in centres.size():
		var at: Vector2 = centres[section]
		var previous: Vector2 = centres[section - 1] if section > 0 else (centres[-2] if closed else at)
		var next: Vector2 = centres[section + 1] if section < centres.size() - 1 else (centres[1] if closed else at)
		var incoming: Vector2 = (at - previous).normalized()
		var outgoing: Vector2 = (next - at).normalized()
		if incoming.is_zero_approx(): incoming = outgoing
		if outgoing.is_zero_approx(): outgoing = incoming
		var before_normal := Vector2(-incoming.y, incoming.x)
		var after_normal := Vector2(-outgoing.y, outgoing.x)
		var miter: Vector2 = (before_normal + after_normal).normalized()
		if miter.is_zero_approx(): miter = after_normal
		var half_width: float = width * (.93 + .055 * sin(at.x * .47 + at.y * .21) + .035 * cos(at.y * .79 - at.x * .13)) * .5
		var reach: float = minf(half_width / maxf(.001, miter.dot(after_normal)), half_width * 1.8)
		var side: Vector2 = miter * reach
		var left_point: Vector2 = at - side
		var right_point: Vector2 = at + side
		left.append(Vector3(left_point.x, _drawn_terrain_height(left_point) + .024, left_point.y))
		right.append(Vector3(right_point.x, _drawn_terrain_height(right_point) + .024, right_point.y))
	# A wide strip with only two edge heights cuts through a curved bank and
	# exposes a second thin sand line. Follow the actual terrain triangles at
	# close cross-section intervals; do not deform or replace that terrain.
	var cross_span: float = 0.0
	for span_index: int in centres.size():
		cross_span = maxf(cross_span, Vector2(right[span_index].x - left[span_index].x, right[span_index].z - left[span_index].z).length())
	var divisions: int = maxi(1, ceili(cross_span / .20))
	var sections: Array[PackedVector3Array] = []
	for row_index: int in centres.size():
		var row := PackedVector3Array()
		for column: int in divisions + 1:
			var point: Vector3 = left[row_index].lerp(right[row_index], float(column) / float(divisions))
			point.y = _drawn_terrain_height(Vector2(point.x, point.z)) + .024
			row.append(point)
		sections.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := 0.0
	for i: int in centres.size() - 1:
		var next_length: float = length + centres[i].distance_to(centres[i + 1])
		for strip: int in divisions:
			var corners: Array[Vector3] = [sections[i][strip], sections[i][strip + 1], sections[i + 1][strip + 1], sections[i + 1][strip]]
			var u0: float = float(strip) / float(divisions)
			var u1: float = float(strip + 1) / float(divisions)
			var uv: Array[Vector2] = [Vector2(u0, length), Vector2(u1, length), Vector2(u1, next_length), Vector2(u0, next_length)]
			for corner: int in [0, 2, 1, 0, 3, 2]:
				st.set_normal(Vector3.UP)
				st.set_uv(uv[corner])
				st.add_vertex(corners[corner])
		length = next_length
	var mesh := MeshInstance3D.new()
	mesh.name = "Shore_or_path_%d" % _serial
	_serial+=1
	mesh.mesh = st.commit()
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.set_meta("walkable_ribbon", walkable)
	add_child(mesh)
	if not walkable:
		return
	# The painted road follows its own corner heights. On a curved bank that
	# surface can sit above the terrain's differently tessellated triangles.
	# Build the matching floor once so feet and floor snapping use what is drawn.
	var body := StaticBody3D.new()
	body.name = "Path_surface_collision"
	body.collision_layer = WorldBuilder.L_GROUND
	body.collision_mask = 0
	body.set_meta("model_part", "lakeside_path")
	body.set_meta("walkable_ribbon", true)
	var collision := CollisionShape3D.new()
	collision.name = "Rendered_surface"
	collision.shape = mesh.mesh.create_trimesh_shape()
	body.add_child(collision)
	mesh.add_child(body)


func _drawn_terrain_height(point: Vector2) -> float:
	# Exact barycentric height of _terrain_cell's existing adaptive triangles.
	# This is evaluated once while building, with no per-frame triangle scan.
	var coarse := Vector2(-66.0, -69.0) + ((point - Vector2(-66.0, -69.0)) / 1.5).floor() * 1.5
	var step: float = .5 if LakesideLayout.water_distance(coarse + Vector2(.75, .75)) < 5.0 else 1.5
	var base: Vector2 = coarse + ((point - coarse) / step).floor() * step
	var uv: Vector2 = (point - base) / step
	var h00: float = LakesideLayout.height_at(base)
	var h11: float = LakesideLayout.height_at(base + Vector2.ONE * step)
	if uv.x <= uv.y:
		var h01: float = LakesideLayout.height_at(base + Vector2(0, step))
		return h00 * (1.0 - uv.y) + h01 * (uv.y - uv.x) + h11 * uv.x
	var h10: float = LakesideLayout.height_at(base + Vector2(step, 0))
	return h00 * (1.0 - uv.x) + h11 * uv.y + h10 * (uv.x - uv.y)

func _paths_and_shores() -> void:
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/lakeside_path.gdshader")
	material.set_shader_parameter("albedo_tex",load("res://assets/textures/lakeside_polish/path.png"))
	material.set_shader_parameter("wear_strength",.30)
	material.set_shader_parameter("path_tint",Color("b6a28b"))
	for route: PackedVector2Array in LakesideLayout.walk_paths():
		_ribbon(route,2.6,material,true)
	var beach := material.duplicate() as ShaderMaterial
	beach.set_shader_parameter("shore", true)
	beach.set_shader_parameter("shore_sand",LakesideMaterials.SAND)
	beach.set_shader_parameter("terrain_origin", Vector2(FarmBuilder.ORIGIN.x, FarmBuilder.ORIGIN.z))
	var shore := LakesideLayout.lake_outline(120,.7)
	shore.append(shore[0])
	_ribbon(shore,1.7,beach)
	for side in [-1.0,1.0]:
		var bank := PackedVector2Array()
		for i in 73:
			var x := -66.0 + i*2.0
			bank.append(Vector2(x,LakesideLayout.river_z(x)+side*(LakesideLayout.river_half(x)+.7)))
		_ribbon(bank,.82,beach)

func _barrier(a: Vector2,b: Vector2) -> void:
	var body := StaticBody3D.new()
	body.name = "Water_edge_%d" % _serial
	_serial+=1
	body.collision_layer = WorldBuilder.L_BLOCK
	body.collision_mask = 0
	body.set_meta("shore_barrier",true)
	var mid := (a+b)*.5
	body.position = Vector3(mid.x,1.1,mid.y)
	body.rotation.y = atan2(-(b-a).y,(b-a).x)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(a.distance_to(b)+.06,3.0,.20)
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	shore_bodies.append(body)

func _barriers() -> void:
	var outline := LakesideLayout.lake_outline(120,1.1)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		var mid := (a+b)*.5
		# Water continues into the river; the only shore opening is the pier.
		if mid.x<76.0 and absf(mid.y-LakesideLayout.river_z(mid.x))<LakesideLayout.river_half(mid.x)+1.2:
			continue
		if absf(mid.x-94.0)<1.7 and mid.y>35.0:
			continue
		_barrier(a,b)
	for side in [-1.0,1.0]:
		for i in 52:
			var x := -30.0+i*2.0
			var a := Vector2(x,LakesideLayout.river_z(x)+side*(LakesideLayout.river_half(x)+1.0))
			var b := Vector2(x+2.0,LakesideLayout.river_z(x+2.0)+side*(LakesideLayout.river_half(x+2.0)+1.0))
			if x<1.3 and x+2.0> -1.3:
				# Split around the existing bank-to-bank bridge, not a four-metre gap.
				if x< -1.3:_barrier(a,Vector2(-1.3,a.y))
				if x+2.0>1.3:_barrier(Vector2(1.3,b.y),b)
				continue
			var q := ((a+b)*.5-LakesideLayout.LAKE_CENTER)/LakesideLayout.LAKE_RADII
			if q.length()<1.04:continue
			_barrier(a,b)

func _deck() -> void:
	var pier := wb.spawn("P_fishing_pier",Vector3(94,0,41),0,0,self)
	if pier:
		# The walking surface follows the plank tops but spans the narrow joints.
		var deck := pier.get_node("Deck_collision") as MeshInstance3D
		deck.visible = false
		var body := StaticBody3D.new()
		body.collision_layer = WorldBuilder.L_GROUND
		body.collision_mask = 0
		body.set_meta("model_part","P_fishing_pier")
		var shape := CollisionShape3D.new()
		shape.shape = deck.mesh.create_trimesh_shape()
		body.add_child(shape)
		deck.add_child(body)
		for part: String in ["planks_Cedar","Piles","Stringers"]:
			var timber := pier.get_node(part) as MeshInstance3D
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://shaders/pier_cedar.gdshader")
			mat.set_shader_parameter("cedar", (timber.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture)
			mat.set_shader_parameter("waterline",LakesideLayout.WATER_Y)
			timber.material_override = mat
	_barrier(Vector2(93.0,35.9),Vector2(95.0,35.9))
	_barrier(Vector2(93.0,35.9),Vector2(93.0,46.0))
	_barrier(Vector2(95.0,35.9),Vector2(95.0,46.0))

func _greenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=1003
	var trees := [Vector2(43,19),Vector2(54,17),Vector2(33,-18),Vector2(50,-25),Vector2(69,-26),Vector2(85,-25),Vector2(109,-29),Vector2(129,-23),Vector2(141,-13),Vector2(146,5),Vector2(147,32),Vector2(138,49),Vector2(122,58),Vector2(103,60),Vector2(83,57),Vector2(64,49),Vector2(47,44),Vector2(32,37),Vector2(39,9),Vector2(60,-1),Vector2(79,-6),Vector2(114,-3)]
	var species := ["T02_summer_tree","T04_slender_cedar","T01_courtyard_tree","T07_summer_maple","T06_camphor"]
	for index: int in trees.size():
		var p: Vector2 = trees[index]
		if LakesideLayout.water_distance(p)<2.5 or LakesideLayout.path_distance(p)<2.4:continue
		var id: String = "T10_weeping_willow" if index < 2 else species[index%species.size()]
		var tree := wb.spawn(id,Vector3(p.x,LakesideLayout.height_at(p),p.y),rng.randf_range(-180,180),0,self,rng.randf_range(.76,1.20))
		if tree:
			WorldBuilder.rest_on_terrain(tree,LakesideLayout.height_at(p))
			wb._trunk_collider(tree,.35)
	# Broken groups rooted directly on the sloping bank. Keep each cast unobstructed.
	var inshore := LakesideLayout.lake_outline(96,.38)
	for idx: int in [4, 6, 11, 12, 17, 24, 25, 27, 37, 38, 44, 53, 54, 58, 61, 65, 70, 74, 79, 85, 89, 93]:
		var edge: Vector2 = inshore[idx]
		var tangent := (inshore[idx+1]-inshore[idx-1]).normalized()
		for offset: float in [-.47,.17,.94]:
			var root := edge+tangent*offset+tangent.orthogonal()*rng.randf_range(-.3,.5)
			if absf(root.x-94.)<2.4 or LakesideLayout.path_distance(root)<1.7: continue
			if root.distance_to(LakesideLayout.SPOTS.fish_reeds.stand)<3.0: continue
			if absf(LakesideLayout.water_distance(root))>1.4: continue
			wb.spawn("D11_reeds",Vector3(root.x,_drawn_terrain_height(root)-.02,root.y),rng.randf_range(0,360),0,self,rng.randf_range(.62,1.23))
	var outline := LakesideLayout.lake_outline(64,1.8)
	for i in outline.size():
		var p := outline[i]
		if not ((i>=2 and i<=9) or (i>=23 and i<=30) or (i>=46 and i<=53) or (i>=60 and i<=62)) or absf(p.x-94.0)<3.0 or LakesideLayout.path_distance(p)<1.8:continue
		p += Vector2(rng.randf_range(-.35,.35),rng.randf_range(-.35,.35))
		wb.spawn("D11_reeds",Vector3(p.x,LakesideLayout.height_at(p),p.y),rng.randf_range(0,360),0,self,rng.randf_range(.5,.8))
	for p: Vector2 in [Vector2(67,14),Vector2(124,42),Vector2(129,4),Vector2(78,36),Vector2(40,31)]:
		wb.spawn("D10_rocks",Vector3(p.x,LakesideLayout.height_at(p),p.y),rng.randf_range(0,360),0,self,.65)

func _rest_places() -> void:
	for p: Vector2 in [Vector2(78,-11),Vector2(114,47),Vector2(130,38)]:
		var toward := LakesideLayout.LAKE_CENTER-p
		var bench:=wb.spawn("A12_bench",Vector3(p.x,LakesideLayout.height_at(p),p.y),rad_to_deg(atan2(toward.x,toward.y)),1,self)
		if bench:WorldBuilder.rest_on_terrain(bench,LakesideLayout.height_at(p),0.0)
	var direction: Node3D=wb.spawn("P_signpost",Vector3(24,0,2.8),0,2,self,.85)
	if direction:
		LakesideMaterials.decorate_bridge(direction)
		ClearSignage.signpost_text(direction,["镜波湖","沿河步道","钓鱼 · 木桥"])
	_label("榕湾  ←",Vector3(72,2.2,-15.3),0)
	for id: String in LakesideLayout.SPOTS:
		var p: Vector2=LakesideLayout.SPOTS[id].stand
		var marker := MeshInstance3D.new()
		marker.name="Fishing_marker_"+id
		var ring := TorusMesh.new()
		ring.inner_radius=.40;ring.outer_radius=.46;ring.rings=20;ring.ring_segments=6
		marker.mesh=ring
		marker.visibility_range_end = 10.0
		marker.visibility_range_end_margin = 2.0
		marker.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		var material := StandardMaterial3D.new()
		material.albedo_color=Color(.80,.74,.43,.8)
		material.roughness=1.0
		marker.material_override=material
		marker.position=Vector3(p.x,.035 if id=="fish_pier" else LakesideLayout.height_at(p)+.035,p.y)
		add_child(marker)

func _creek_stones() -> void:
	var rng: RandomNumberGenerator=RandomNumberGenerator.new()
	rng.seed=1007
	var count: int=0
	var group: int=0
	for station: float in [-23.0,-17.0,-11.0,-6.5,7.5,12.5,18.5,24.0,35.0,42.0,59.0,67.0]:
		for bank: float in [-1.0,1.0]:
			var x: float=station+rng.randf_range(-.32,.32)
			var edge:=Vector2(x,LakesideLayout.river_z(x)+bank*LakesideLayout.river_half(x))
			count=_stone_group(edge,group,count,rng)
			group+=1
	var lake_edge: PackedVector2Array=LakesideLayout.lake_outline(64,0.0)
	for shore_index: int in [2,7,12,18,24,30,37,43,50,57]:
		count=_stone_group(lake_edge[shore_index],group,count,rng)
		group+=1
	set_meta("creek_stone_count",count)
	_seat_creek_stones.call_deferred()

func _stone_group(edge: Vector2,group: int,count: int,rng: RandomNumberGenerator) -> int:
	# Follow the real bank normal, so the meander and the lake get the same three levels.
	var outward:=Vector2(LakesideLayout.water_distance(edge+Vector2(.08,0))-LakesideLayout.water_distance(edge-Vector2(.08,0)),LakesideLayout.water_distance(edge+Vector2(0,.08))-LakesideLayout.water_distance(edge-Vector2(0,.08))).normalized()
	var along:=Vector2(-outward.y,outward.x)
	var result: int=count
	result=_add_creek_stone(edge-outward*rng.randf_range(.12,.25),rng.randf_range(.74,1.05),rng.randf_range(.65,.83),group,"half_wet",result,rng)
	result=_add_creek_stone(edge-outward*rng.randf_range(.82,1.18)+along*rng.randf_range(.42,.62),rng.randf_range(.30,.49),rng.randf_range(.40,.52),group,"submerged",result,rng)
	if group%2==0:
		result=_add_creek_stone(edge+outward*rng.randf_range(.84,1.02)-along*rng.randf_range(.43,.60),rng.randf_range(.42,.66),rng.randf_range(.58,.76),group,"bank",result,rng)
	return result

func _stone_clear(point: Vector2,radius: float) -> bool:
	if LakesideLayout.path_distance(point)<1.70+radius:return false
	for spot_id: String in LakesideLayout.SPOTS:
		var spot: Dictionary=LakesideLayout.SPOTS[spot_id]
		if point.distance_to(spot.stand)<1.0+radius or point.distance_to(spot["float"])<1.35+radius:return false
		var cast: Vector2=spot["float"]-spot.stand
		var fraction: float=clampf((point-spot.stand).dot(cast)/cast.length_squared(),0.0,1.0)
		if point.distance_to(spot.stand+cast*fraction)<.44+radius:return false
	if absf(point.x)<1.85+radius and absf(point.y-LakesideLayout.river_z(point.x))<LakesideLayout.river_half(point.x)+1.2:return false
	if absf(point.x-94.0)<1.9+radius and point.y>35.0-radius and point.y<48.0+radius:return false
	return true

func _add_creek_stone(point: Vector2,size: float,flat: float,group: int,role: String,index: int,rng: RandomNumberGenerator) -> int:
	# D10's measured horizontal extent is <.60m at unit scale, including yaw.
	# Conservatively reserve that whole footprint before spawning, not just its pivot.
	var radius: float=.62*size+.025
	if not _stone_clear(point,radius):return index
	var bottom: float=_drawn_terrain_height(point)
	var rock: Node3D=wb.spawn("D10_rocks",Vector3(point.x,bottom,point.y),rng.randf_range(0,360),0,self,size)
	if rock==null:return index
	rock.scale.y*=flat
	rock.name="CreekStone_%02d"%index
	rock.set_meta("creek_stone",true)
	rock.set_meta("creek_stone_group",group)
	rock.set_meta("creek_stone_role",role)
	rock.set_meta("bed_point",point)
	LakesideMaterials.stone(rock,index)
	WorldBuilder.rest_on(rock,global_position.y+bottom,0.0)
	return index+1

func _seat_creek_stones() -> void:
	await get_tree().physics_frame
	for child: Node in get_children():
		if not child.has_meta("creek_stone"):continue
		var rock: Node3D=child as Node3D
		var point: Vector2=rock.get_meta("bed_point")
		var ray: PhysicsRayQueryParameters3D=PhysicsRayQueryParameters3D.create(global_position+Vector3(point.x,2,point.y),global_position+Vector3(point.x,-6,point.y),WorldBuilder.L_GROUND)
		var hit: Dictionary=get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():WorldBuilder.rest_on(rock,(hit.position as Vector3).y,0.0)

func _label(text: String,p: Vector3,yaw: float) -> void:
	var label := Label3D.new()
	label.text=text;label.font=load("res://assets/fonts/LXGWWenKai-Medium.ttf")
	label.font_size=44;label.pixel_size=.004
	label.modulate=Color(.98,.94,.79);label.outline_modulate=Color(.19,.29,.23);label.outline_size=7
	label.position=p;label.rotation.y=yaw;label.double_sided=true
	add_child(label)

func _meadow() -> void:
	var grass := GrassField.new()
	grass.name="Lakeside_meadow"
	add_child(grass)
	var height_fn := func(p:Vector2)->float:return LakesideLayout.height_at(p)
	var keep_fn := func(p:Vector2)->bool:return LakesideLayout.water_distance(p)>1.23 and LakesideLayout.path_distance(p)>1.45 and not (absf(p.x-94.0)<2.0 and p.y>35.0 and p.y<49.0)
	grass.lawn([[28,-34,142,62]],[[79.7,53.7,81.9,55.35]],"meadow",1.5,1003,0.0,height_fn,keep_fn)

# Anchor small stands to the same lake floor the renderer and collision use.
# Leave long clear reaches between the groups, notably around both fishing lanes.
func _shoals() -> void:
	var rim:=LakesideLayout.lake_outline(96)
	var rng:=RandomNumberGenerator.new()
	rng.seed=27104
	var stone:=WorldBuilder.YARD.mesh_for(wb,"stone")
	var grass:=WorldBuilder.YARD.mesh_for(wb,"grass")
	var level:=global_position.y+LakesideLayout.WATER_Y
	var stone_finish:=LakesideMaterials.shoal_material(stone,level,false)
	var grass_finish:=LakesideMaterials.shoal_material(grass,level,true)
	for station: int in [3,6,11,17,21,24,31,38,43,54,56,64,73,81,85,91]:
		var edge:=rim[station]
		var along: Vector2=(rim[station+1]-rim[station-1]).normalized()
		var inward:=Vector2(-along.y,along.x)
		var outcrop:=station in [3,11,21,31,43,56,73,85]
		var bar:=edge+inward*rng.randf_range(1.2,2.7)
		var stones: Array[Transform3D]=[]
		var tufts: Array[Transform3D]=[]
		for i in (15 if outcrop else 8):
			var point:=bar+along*rng.randf_range(-2.5,2.6)+inward*rng.randf_range(-1.6,2.9)
			var size:=rng.randf_range(.16,.58)
			if i==0:
				point=bar
				size=rng.randf_range(1.71,2.48) if outcrop else .92
			elif i<3:
				point=bar+along*(1.14 if i==1 else -1.06)+inward*rng.randf_range(-.82,.73)
				size=rng.randf_range(.66,1.25)
			if not _stone_clear(point,size*.71) or LakesideLayout.water_distance(point)>.08:continue
			var scale_xyz:=Vector3(size,size*rng.randf_range(.61,1.04),size*rng.randf_range(.67,.97))
			stones.append(_bed_pose(stone,point,scale_xyz,rng.randf()*TAU,.12*size))
		for group in (6 if outcrop else 3):
			var root:=bar+along*rng.randf_range(-3.1,3.1)+inward*rng.randf_range(-1.5,2.2)
			for i in rng.randi_range(3,6):
				var point:=root+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.13,.89)
				if not _stone_clear(point,.5) or LakesideLayout.water_distance(point)>.14:continue
				var size:=rng.randf_range(.43,1.12)
				tufts.append(_bed_pose(grass,point,Vector3(size,size*.86,size),rng.randf()*TAU,.038))
		if not stones.is_empty():
			var rocks:=WorldBuilder.YARD.place(self,stone,stones,"ShoalRock%d"%station,81.)
			rocks.material_override=stone_finish
		if not tufts.is_empty():
			var plants:=WorldBuilder.YARD.place(self,grass,tufts,"ShoalGrass%d"%station,60.)
			plants.material_override=grass_finish

func _bed_pose(mesh: Mesh, at: Vector2, dimensions: Vector3, yaw: float, burial: float) -> Transform3D:
	var y:=_drawn_terrain_height(at)-mesh.get_aabb().position.y*dimensions.y-burial
	return Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(dimensions),Vector3(at.x,y,at.y))
