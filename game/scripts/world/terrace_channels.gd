class_name TerraceChannels
extends TrailArt
## Low bamboo runnels tucked around the north and west edges of the beds.
## The six sockets, supply port and stored water all follow the player's save.
var taps: Array[MeshInstance3D]=[]
var heads: Array[Vector3]=[]
var valves: Array[Node3D]=[]
var labels: Array[Label3D]=[]
var flasks: Array[Node3D]=[]
var splashes: Array[Node3D]=[]
var tank: Node3D
var tank_water: Node3D
var waterline: TrailArt
var last_key:=""
var flowing: Array=[]
var pulse:=0.

func build(world: WorldBuilder) -> void:
	name="BambooRunnels"
	builder=world
	for i in TerraceGarden.BEDS.size():
		var bed:=TerraceGarden.position(i)
		var hub:=bed+Vector3(-.98,.109,-1.11)
		heads.append(hub)
		# The base of the Rodin tube is 0.198 behind its mesh centre.
		# Aim the hollow branch inwards from each channel junction.
		var direction:=Vector3(.327,0,.391).normalized()
		var tube:=FieldProps.item(self,"spout",hub+direction*.034+Vector3.UP*.027,.196)
		taps.append(tube)
		tube.rotation.y=atan2(direction.x,direction.z)
		valves.append(cylinder(hub+Vector3.UP*.19,.042,.008,paint("57c1c6",.18)))
		var spout:=hub+direction*.144+Vector3.UP*.092
		var jet:=cylinder(spout-Vector3.UP*.086,.017,.17,paint("b0f4eb",.3))
		splashes.append(jet)
		# Plant markers sit inside the raised frame, away from walking lanes.
		var post:=bed+Vector3(-.642,0,.655)
		var marker:=builder.spawn("RS_cedar",post-Vector3.UP*.004,9.,0,self,.439)
		marker.name="GardenMarker%d"%i
		var tag:=letters(marker,"",Vector3(0,.914,.066),.0056,"fff0ca")
		tag.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tag.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		tag.visibility_range_end=17.
		labels.append(tag)
		var cover:=Node3D.new()
		add_child(cover)
		cover.position=bed+Vector3(.611,.27,-.563)
		cover.rotation.z=-.16
		cylinder(Vector3.UP*.074,.087,.549,paint("649035"),cover)
		for y: float in [.007,.32]:cylinder(Vector3.UP*y,.097,.032,paint("d3be60"),cover)
		cylinder(Vector3.UP*.35,.071,.009,paint("7bd5de",.14),cover)
		flasks.append(cover)
	_tower()
	flush()
	for node: MeshInstance3D in WorldBuilder.find_meshes(self):
		node.visibility_range_end=32.
		node.visibility_range_end_margin=4.
	GameState.plots_changed.connect(refresh)
	GameState.state_changed.connect(refresh)
	refresh()

func _tower() -> void:
	tank=Node3D.new()
	add_child(tank)
	tank.position=Vector3(7.05,0,-48.86)
	for side: float in [-.346,.346]:
		for back: float in [-.323,.323]:
			cylinder(Vector3(side,.627,back),.055,1.24,paint("95633a"),tank)
	box(Vector3.UP*1.18,Vector3(.89,.082,.85),"b28145",tank)
	cylinder(Vector3.UP*1.483,.347,.537,paint("ba7938"),tank,1.08)
	for y: float in [1.274,1.66]:
		cylinder(Vector3.UP*y,.381,.049,paint("586747"),tank)
	cylinder(Vector3.UP*1.753,.343,.01,paint("553a29"),tank)
	tank_water=cylinder(Vector3.UP*1.76,.338,.01,paint("4cc8ce",.29),tank)
	cylinder(Vector3(.421,.747,0),.05,1.19,paint("778934"),tank)
	cylinder(Vector3(.42,1.32,0),.051,.24,paint("a2b556"),tank).rotation.z=PI*.5

func refresh() -> void:
	var g:=GameState
	var sluice: bool=g.daily.get("opened_pond",false)
	var key:=str([g.day,g.daily.get("pipes",[]),sluice,g.plots.bed5.open])
	if last_key!=key:
		last_key=key
		_layout(TerraceGarden.channels(),sluice)
	for i in TerraceGarden.BEDS.size():
		var id: String=TerraceGarden.BEDS[i]
		var crop:=str(g.plots.get(id,{}).get("crop",""))
		var state:=g.plot_state(id)
		var wet: bool=g.plots.get(id,{}).get("water",false)
		taps[i].visible=g.plots[id].open
		labels[i].text="%d %s"%[i+1,"待领" if state=="locked" else "空" if crop=="" else ("收" if state=="ripe" else ("润" if wet else "干"))]
		labels[i].modulate=Color("ffdf72" if state=="ripe" else ("a5ffef" if wet else "fff0ca"))
		flasks[i].visible=int(TerraceGarden.get_info(id).get("stored",0))>g.day
		splashes[i].visible=i in flowing and wet and crop!="" and state!="ripe"
	tank.visible=FieldOrders.installed("reservoir")
	tank_water.visible=int(g.flags.get("irrigate_on",0))>g.day

func _layout(tiles: Array, opened: bool) -> void:
	if is_instance_valid(waterline):
		waterline.hide()
		waterline.queue_free()
	waterline=TrailArt.new()
	waterline.name="SplitBamboo"
	add_child(waterline)
	flowing=TerraceGarden.connected(tiles) if opened else []
	for i in heads.size():
		valves[i].visible=i in flowing and GameState.plots[TerraceGarden.BEDS[i]].open
		if not GameState.plots[TerraceGarden.BEDS[i]].open:continue
		for d in 4:
			if not int(tiles[i])&TerraceGarden.PORTS[d]:continue
			var j:=TerraceGarden.neighbor(i,d)
			if j>=0 and not GameState.plots[TerraceGarden.BEDS[j]].open:continue
			var dir:=Vector3(TerraceGarden.DIRECTIONS[d].x,0,TerraceGarden.DIRECTIONS[d].y)
			var length:=.37 if j<0 else heads[i].distance_to(heads[j])*.5
			var p:=heads[i]+dir*.103
			var q:=heads[i]+dir*length
			var axis:=dir.cross(Vector3.UP)*.092
			for side: Vector3 in [axis,-axis]:
				waterline.stick(p+side,q+side,.047,"a58a3d")
				for fraction: float in [.27,.71]:
					var center:=p.lerp(q,fraction)+side
					waterline.stick(center-dir*.022,center+dir*.022,.054,"ebca7e")
			waterline.stick(p-Vector3.UP*.037,q-Vector3.UP*.037,.077,"885529")
			if i in flowing:
				waterline.stick(p-Vector3.UP*.004,q-Vector3.UP*.004,.069,"5bcdd6")
	waterline.flush()
	for line: MultiMeshInstance3D in waterline.get_children():
		line.visibility_range_end=36.

func _process(delta: float) -> void:
	if flowing.is_empty() or not is_visible_in_tree():return
	var camera:=get_viewport().get_camera_3d()
	if not camera or camera.global_position.distance_squared_to(heads[1])>25.*25.:return
	pulse+=delta*7.
	for i: int in flowing:
		splashes[i].scale.x=.92+sin(pulse+i)*.25
		valves[i].position.y=heads[i].y+.19+sin(pulse*.7+i)*.004
