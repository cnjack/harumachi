extends RefCounted
## Building-local coordinates in metres. The flight is a single continuous floor:
## the character's round foot would snag against each individual riser.
const SOLID := WorldBuilder.L_SOLID
const RAIL := WorldBuilder.L_BLOCK
const FLOOR := WorldBuilder.L_GROUND

static func install(n: Node3D,id: String) -> bool:
	match id:
		"Y03_stilt_home":
			_box(n,Vector3(-3.14,0,-3.31),Vector3(3.14,5.5,2.24))
			_floor(n,-2.71,2.68,2.24,3.39,2.415)
			_floor(n,1.41,2.65,3.29,4.19,2.415)
			_flight(n,Vector3(-2.42,0,3.757),Vector3(1.39,2.415,3.757),.89)
			_box(n,Vector3(-2.72,2.32,3.33),Vector3(1.08,3.42,3.42),RAIL)
			_box(n,Vector3(1.34,2.26,4.13),Vector3(2.68,3.44,4.21),RAIL)
			_box(n,Vector3(2.56,0,2.23),Vector3(2.71,3.52,4.17),RAIL)
			_box(n,Vector3(-2.77,0,2.23),Vector3(-2.62,3.52,3.38),RAIL)
			_roof(n,3.61,4.52,4.42)
		"RV_rental":
			_box(n,Vector3(-5.67,0,-3.24),Vector3(5.67,2.87,1.64))
			_box(n,Vector3(-5.67,2.87,-3.24),Vector3(5.67,6.,.84))
			_floor(n,-5.67,5.67,.84,1.72,2.96)
			_floor(n,4.58,5.46,1.64,2.49,2.96)
			_flight(n,Vector3(1.53,0,2.08),Vector3(4.57,2.96,2.08),.84)
			_box(n,Vector3(-5.58,2.88,1.56),Vector3(4.68,3.94,1.64),RAIL)
			_box(n,Vector3(5.43,2.88,1.56),Vector3(5.67,3.94,1.64),RAIL)
			_box(n,Vector3(5.46,2.76,1.56),Vector3(5.55,3.94,2.52),RAIL)
			for s in [-1.,1.]:
				_box(n,Vector3(5.56*s-.05,2.85,.83),Vector3(5.56*s+.05,3.98,1.68),RAIL)
			_box(n,Vector3(4.52,2.81,2.45),Vector3(5.49,3.95,2.54),RAIL)
			_roof(n,5.94,5.36,2.8)
		"RV_stilt":
			_box(n,Vector3(-1.89,0,-3.23),Vector3(1.89,4.14,-.90))
			_floor(n,-1.88,1.88,-.92,-.05,1.86)
			_flight(n,Vector3(-1.22,0,1.92),Vector3(-1.22,1.86,-.04),.86)
			_box(n,Vector3(-.79,0,-.91),Vector3(1.87,1.73,.04),RAIL)
			_box(n,Vector3(-.79,1.74,.065),Vector3(1.87,2.88,.14),RAIL)
			_box(n,Vector3(-1.93,0,-.92),Vector3(-1.76,2.88,.11),RAIL)
			_roof(n,2.21,4.04,.62)
		"RV_granary":
			_box(n,Vector3(-1.14,0,-1.53),Vector3(.98,3.94,1.08))
			_floor(n,.98,1.82,-1.39,-.50,1.48)
			_flight(n,Vector3(1.39,0,1.12),Vector3(1.39,1.48,-.49),.81)
			_box(n,Vector3(.79,0,-1.51),Vector3(1.84,2.52,-1.38),RAIL)
			_box(n,Vector3(1.81,0,-1.4),Vector3(1.89,2.52,-.42),RAIL)
			_roof(n,2.04,3.56,1.47)
		"RV_hall":
			_box(n,Vector3(-6.05,0,-8.17),Vector3(6.05,5.,2.66))
			_floor(n,-2.44,2.44,2.64,4.69,.38,"stone")
			_flight(n,Vector3(0,0,5.34),Vector3(0,.38,4.69),4.85,"stone")
			for s in [-1.,1.]:
				_box(n,Vector3(2.36*s-.14,0,3.86),Vector3(2.36*s+.14,4.2,5.22))
			_roof(n,6.05,4.27,5.14)
		_:return false
	n.add_to_group("walkable_houses")
	return true

static func _roof(n: Node3D,half: float,y: float,z: float) -> void:
	n.set_meta("eaves",y)
	# The camera boom must retract before crossing the eaves.
	_box(n,Vector3(-half,y,-.95),Vector3(half,y+.87,z),SOLID)

static func _floor(n: Node3D,x0: float,x1: float,z0: float,z1: float,y: float,surface:="wood") -> void:
	var deck:=_box(n,Vector3(x0,y-.13,z0),Vector3(x1,y,z1),FLOOR)
	deck.set_meta("surface",surface)

static func _flight(n: Node3D,start: Vector3,end: Vector3,width: float,surface:="wood") -> void:
	var dir:=(end-start).normalized()
	var across:=Vector3.UP.cross(dir).normalized()
	var up:=dir.cross(across)
	var axes:=Basis(across,up,dir)
	# Carry the low end below paving / the orchard's raised foundations.
	var low:=start-dir*.27
	var centre:=(low+end)*.5
	var length:=low.distance_to(end)
	var ramp:=_shape(n,Transform3D(axes,centre-up*.08),Vector3(width,.16,length),FLOOR)
	ramp.set_meta("surface",surface)
	# Centre of the first tread, horizontal run, rise and number of steps.
	# Coordinates increase along local X or negative local Z.
	var profile: Vector4={
		"Y03_stilt_home":Vector4(-2.22,.301,2.41/13.,13.),
		"RV_rental":Vector4(1.629,.1975,2.96/16.,16.),
		"RV_stilt":Vector4(-1.75,.179,.186,10.),
		"RV_granary":Vector4(-.97,.205,.164,9.),
		"RV_hall":Vector4(-5.11,.27,.127,3.)
	}[n.get_meta("model_id")]
	ramp.set_meta("treads",profile)
	ramp.set_meta("uphill",Vector3(dir.x,0.,dir.z).normalized())
	if surface=="wood":
		for side in [-1.,1.]:
			var rail: Vector3=centre-dir*.25+across*(side*(width*.5+.022))+Vector3.UP*.44
			_shape(n,Transform3D(axes,rail),Vector3(.068,1.,length-.18),RAIL)

static func _box(n: Node3D,lo: Vector3,hi: Vector3,layer:=SOLID) -> StaticBody3D:
	return _shape(n,Transform3D(Basis.IDENTITY,(lo+hi)*.5),hi-lo,layer)

static func _shape(n: Node3D,at: Transform3D,size: Vector3,layer: int) -> StaticBody3D:
	var body:=StaticBody3D.new()
	body.set_meta("model_part",n.get_meta("model_id"))
	body.collision_mask=0
	body.collision_layer=layer
	var cs:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=size
	cs.shape=box
	cs.transform=at
	body.add_child(cs)
	n.add_child(body)
	return body
