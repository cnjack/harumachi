class_name PlotView
extends Node3D
## One planting plot: a walkable soil bed (or the Q03 planter), weeds while it is wild, crop models
## for the current growth stage, darker soil when watered today and a sparkle when it is ripe.
## refresh() is cheap and only rebuilds when the visible state actually changes.

## How many plants sit in one bed, by crop (tall plants get fewer, larger slots).
const SLOTS := {
	"radish": [Vector2(-0.26, -0.26), Vector2(0.26, -0.26), Vector2(-0.26, 0.26), Vector2(0.26, 0.26)],
	"komatsuna": [Vector2(-0.27, -0.27), Vector2(0.27, -0.27), Vector2(-0.27, 0.27), Vector2(0.27, 0.27)],
	"strawberry": [Vector2(-0.26, -0.24), Vector2(0.26, -0.24), Vector2(-0.26, 0.26), Vector2(0.26, 0.26)],
	"edamame": [Vector2(-0.24, -0.1), Vector2(0.24, 0.12)],
	"tomato": [Vector2(-0.26, 0.0), Vector2(0.26, 0.05)],
	"cucumber": [Vector2(0.0, 0.0)],
	"sunflower": [Vector2(-0.22, -0.12), Vector2(0.24, 0.16)],
}

var pid := ""
var wb: WorldBuilder
var bed: Node3D
var soil_material: ShaderMaterial
var margin: MeshInstance3D
var top := 0.26          # soil surface height (local)
var inner := 1.0         # scale of the planting area (the greenhouse beds are smaller)
var spread := Vector2.ONE  # extra x / z spread of the plant slots (the long courtyard planter)
var crops: Node3D
var weeds: Node3D
var glow: Sprite3D
var _key := ""
static var visitor:=Vector3(0,-100,0)
var _stems: Array[Dictionary]=[]
var _bent:=false
var _wind_time:=0.
var awaiting_contact:=false:
	set(value):
		if value:_straighten()
		awaiting_contact=value
var _t := 0.0


func setup(world: WorldBuilder, plot_id: String, with_bed: bool = true, bed_scale: float = 0.95,
		soil_top: float = -1.0, slot_spread: Vector2 = Vector2.ONE) -> void:
	wb = world
	pid = plot_id
	name = "Plot_" + plot_id
	inner = bed_scale / 0.95
	spread = slot_spread
	if soil_top >= 0.0:
		top = soil_top
	if with_bed:
		bed = CropPlant.soil(self, Vector3.ZERO, bed_scale)
		if bed:
			top = .059
			soil_material=(bed as MeshInstance3D).material_override as ShaderMaterial
			var allotment:=plot_id.begins_with("farm") or plot_id.begins_with("gh")
			if allotment:soil_material.set_shader_parameter("soil_tint",Color(.83,.77,.70))
			var loam:=WorldBuilder.verge(WorldBuilder.ground_material("gravel"),.53,.52)
			var extent:=bed_scale*1.13
			margin=WorldBuilder.ground_patch(self,[-extent,-extent,extent,extent],loam,.011)
			margin.name="FurrowMargin"
	crops = Node3D.new()
	crops.position.y = top
	add_child(crops)
	weeds = Node3D.new()
	weeds.position.y = top - 0.02
	add_child(weeds)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(plot_id)
	for i in 4:
		var w := wb.spawn("CC_grass", Vector3(rng.randf_range(-0.38, 0.38) * inner * spread.x, 0, rng.randf_range(-0.38, 0.38) * inner * spread.y), rng.randf() * 360.0, 0, weeds, rng.randf_range(.4,.68))
		if w:
			for mi in WorldBuilder.find_meshes(w):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow = Sprite3D.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.98, 0.8, 1.0))
	g.set_color(1, Color(1.0, 0.85, 0.35, 0.0))
	gt.gradient = g
	gt.width = 64
	gt.height = 64
	glow.texture = gt
	glow.pixel_size = 0.0075
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.shaded = false
	glow.no_depth_test = false
	glow.modulate = Color(1, 1, 1, 0.8)
	glow.visible = false
	add_child(glow)
	refresh(true)


func refresh(force: bool = false) -> void:
	if awaiting_contact and not force:return
	var G := GameState
	var p: Dictionary = G.plots.get(pid, {})
	var st := G.plot_state(pid)
	var key := "%s|%s|%s|%s" % [st, p.get("crop", ""), p.get("water", false),p.get("regrown",false)]
	if key == _key and not force:
		return
	_key = key
	weeds.visible = st == "wild"
	if bed:bed.visible=st!="locked"
	var wet: bool = p.get("water", false) and not (st in ["locked", "wild"])
	if soil_material:
		soil_material.set_shader_parameter("watered",wet)
		margin.visible=st!="locked" or pid in TerraceGarden.BEDS
		(margin.material_override as ShaderMaterial).set_shader_parameter("tint",Color("b3b490") if st=="locked" else Color("987b67"))
	_stems.clear()
	_bent=false
	for c in crops.get_children():
		c.hide()
		c.queue_free()
	glow.visible = st == "ripe"
	var cid: String = p.get("crop", "")
	if cid == "" or st in ["locked", "wild", "tilled"]:
		return
	var model: String = G.crop_def(cid).get("model", "")
	var slots: Array = SLOTS.get(cid, [Vector2.ZERO])
	if cid in CropPlant.PARTS:
		slots=[Vector2.ZERO]
		if st in ["ripe","growing"] and cid in ["carrot","onion","radish","wheat","sunflower"]:
			slots=[Vector2(-.29,-.29),Vector2(.29,-.29),Vector2(-.29,.29),Vector2(.29,.29)]
	if cid=="komatsuna":
		# Plant nearer the furrow edges so a crouched worker can reach the stems.
		slots=[Vector2(-.302,-.302),Vector2(.302,-.302),Vector2(-.302,.302),Vector2(.302,.302)]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(pid + cid)
	for s in slots:
		var at := Vector3(s.x * inner * spread.x, 0, s.y * inner * spread.y)
		if bed != null:
			# The old estimate used the top of the wooden frame. Probe the
			# actual ridged soil at this plant, once when its stage rebuilds.
			var world_at: Vector3 = crops.global_transform * at
			var soil_y: float = WorldBuilder.surface_height(bed, Vector2(world_at.x, world_at.z),
				global_position.y + 1.0)
			if is_finite(soil_y):
				at.y = soil_y - crops.global_position.y
		var yaw := rng.randf_range(-40.0, 40.0)
		if cid in CropPlant.PARTS and st in ["growing","ripe"]:
			var first:=crops.get_child_count()
			CropPlant.grow(crops,cid,at,st=="ripe",p.get("regrown",false))
			if cid in CropPlant.STEMS or cid in CropPlant.CUT:
				_stem(first,at)
			continue
		if cid=="komatsuna" and st in ["growing","sprout","ripe"]:
			var large:=st=="ripe"
			var crop:=FieldProps.item(crops,"greens" if large else "seedling",at)
			var bounds:=crop.get_aabb()
			var height:=rng.randf_range(.361,.392) if large else rng.randf_range(.132,.164)
			crop.scale=Vector3.ONE*(height/bounds.size.y)
			crop.position.y-=bounds.position.y*crop.scale.y+(.032 if large else .012)
			crop.rotation.y=deg_to_rad(yaw if large else 32.+yaw*.5)
			_stem(crops.get_child_count()-1,at)
			continue
		match st:
			"seeded":
				_mound(at)
			"sprout":
				wb.spawn("C01_seedling", at, yaw * 3.0, 0, crops, rng.randf_range(0.8, 1.05))
			"growing":
				var growing_scale: float = rng.randf_range(0.5, 0.6) * inner
				wb.spawn(model, at + Vector3.DOWN * ModelDiversity.soil_sink_m(model) * growing_scale,
					yaw, 0, crops, growing_scale)
			"ripe":
				var ripe_scale: float = rng.randf_range(0.92, 1.05) * inner
				wb.spawn(model, at + Vector3.DOWN * ModelDiversity.soil_sink_m(model) * ripe_scale,
					yaw, 0, crops, ripe_scale)
	if st == "ripe":
		var h := WorldBuilder.local_aabb(crops).end.y if crops.get_child_count() > 0 else 0.4
		glow.position.y = top + h + 0.25


func _mound(at: Vector3) -> void:
	var mound:=FieldProps.item(crops,"earth",at,.139,22.)
	# Embed the irregular lower edge by six millimetres in the sampled furrow.
	mound.position.y-=mound.get_aabb().position.y*mound.scale.y+.006
	mound.rotation.y=at.x*11.+at.z*3.


# Keep each fruit and its support on one axis. Reconstruct from the rest
# transform each time so a picked fruit never drifts away from its socket.
func _stem(first: int,root: Vector3) -> void:
	var parts: Dictionary={}
	for i in range(first,crops.get_child_count()):
		var part:=crops.get_child(i) as Node3D
		parts[part]=part.transform
	_stems.append({"root":root,"parts":parts})

func _straighten() -> void:
	if not _bent:return
	for stem in _stems:
		for part: Node3D in stem.parts:part.transform=stem.parts[part]
	_bent=false

func _sway(delta: float) -> void:
	if awaiting_contact or _stems.is_empty():return
	if not GameState.time_running() or visitor.distance_squared_to(global_position)>22.*22.:
		_straighten()
		return
	_wind_time+=delta
	var here:=crops.to_local(visitor)
	for stem in _stems:
		var pivot: Vector3=stem.root
		var away:=Vector2(pivot.x-here.x,pivot.z-here.z)
		var gust:=.022*sin(_wind_time*2.26+global_position.x*.8+pivot.x*4.+global_position.z*1.2)
		var bend:=away/maxf(.16,away.length())*.32*(1.-smoothstep(.13,.78,away.length()))+Vector2(gust,.4*gust)
		var turn:=Basis.from_euler(Vector3(bend.y,0.,-bend.x))
		var around:=Transform3D(turn,pivot-turn*pivot)
		for part: Node3D in stem.parts:part.transform=around*stem.parts[part]
	_bent=true

func _process(delta: float) -> void:
	_sway(delta)
	if glow.visible:
		_t += delta
		var s := 0.85 + 0.2 * sin(_t * 3.2)
		glow.scale = Vector3.ONE * s
		glow.modulate.a = 0.4 + 0.25 * sin(_t * 3.2 + 1.0)
