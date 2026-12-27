class_name JapaneseArchitecture
extends RefCounted
## Shop joinery follows the existing doorway and keeper coordinates.
static func store_sidewalls(world: WorldBuilder, building: Node3D) -> void:
	# S01 ray measurements: ground-floor plaster sides x=+/-3.40, roof starts above 3 m.
	for side: float in [-1.0, 1.0]:
		var panel := world.spawn("P_store_sidepanel", Vector3(side * 3.445, 0.0, -0.08), side * 90.0, 0, building)
		if panel:
			panel.name = "SideJoinery_%s" % ("right" if side > 0.0 else "left")
			HouseBuilder.toonify(panel)


static func shop_frames(room: InteriorBuilder) -> void:
	var half_w: float = room.spec.size.x / 2.0
	var half_d: float = room.spec.size.y / 2.0
	for x: float in [-4.5, -2.7, 1.7, 3.5]:
		var frame := room.wb.spawn("P_shop_wall_frame", Vector3(x, 0.0, -half_d + 0.035), 0.0, 0, room)
		if frame:
			HouseBuilder.toonify(frame)
	for side: float in [-1.0, 1.0]:
		for z: float in [-2.7, -0.9, 0.9, 2.7]:
			if PublicPlaceArt.overlaps_window(room.kind,side,z,.9):continue
			var frame := room.wb.spawn("P_shop_wall_frame", Vector3(side * (half_w - 0.035), 0.0, z), -side * 90.0, 0, room)
			if frame:
				HouseBuilder.toonify(frame)


static func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	return m
