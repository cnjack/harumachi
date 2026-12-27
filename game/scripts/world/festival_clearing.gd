extends Node3D
## An independent 3D scene for the two entries in the village album.
## It owns its clock, camera and light, never the overworld or its NPCs.
const IDS := ["sora","mio","ren","aoi","haru","tanaka","kazuko"]
const PARTNERS := ["mio","aoi","ren"]
const WATER_MARKS := [
	Vector3(-1.63,0,.36), Vector3(1.29,0,.61), Vector3(1.08,0,-1.52),
	Vector3(2.47,0,-.61), Vector3(-.36,0,-2.51), Vector3(-2.91,0,-1.33), Vector3(-1.54,0,-2.86)
]
const FIRE_MARKS := [
	Vector3(-2.02,0,.55), Vector3(1.94,0,.48), Vector3(-1.64,0,-1.30),
	Vector3(1.62,0,-1.24), Vector3(.50,0,-2.36),Vector3(-.75,0,-2.41),Vector3(2.80,0,-.94)
]
const BOWL_HEIGHT := {"sora":.88,"mio":.833,"aoi":.643,"ren":.99}
const HEIGHTS := {"sora":1.62,"mio":1.58,"aoi":1.30,"ren":1.76}
var fire := false
var bodies := {}
var players := {}
var poses := {}
var dishes := {}
var camera: Camera3D
var glow: OmniLight3D
var flames := ImmediateMesh.new()
var flame_paint := StandardMaterial3D.new()
var sparks: Array[MeshInstance3D] = []
var spray: Array[MeshInstance3D] = []
var arcs: Array[Dictionary] = []
var seconds := 0.
var source := Vector3.ZERO
var receiver := Vector3.ZERO
var selected := 0
var rng := RandomNumberGenerator.new()
var materials := {}
var busy_beat := 0.
var detail := false

func prop(id: String, at: Vector3, angle := 0., size := 1.) -> Node3D:
	var model := WorldBuilder.model_scene(id).instantiate() as Node3D
	model.position = at
	model.rotation.y = deg_to_rad(angle)
	model.scale = Vector3.ONE*size
	add_child(model)
	HouseBuilder.toonify(model)
	if WorldBuilder.SWAY.has(id):
		model.set_meta("wind_model_id",id)
		WorldBuilder.make_sway(model,WorldBuilder.SWAY[id][0],WorldBuilder.SWAY[id][1])
	return model

func paint(code: String, energy := 0.) -> StandardMaterial3D:
	var key := code+str(energy)
	if materials.has(key): return materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(code)
	mat.roughness = .94
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	if energy>0:
		mat.emission_enabled = true
		mat.emission = Color(code)
		mat.emission_energy_multiplier = energy
	materials[key] = mat
	return mat

func piece(mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.position = pos
	out.material_override = mat
	add_child(out)
	return out

func post(a: Vector3, b: Vector3, radius: float, colour: String, end := 1.) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = radius*end
	shape.bottom_radius = radius
	shape.height = a.distance_to(b)
	shape.radial_segments = 9
	shape.rings = 1
	var wood := piece(shape,(a+b)*.5,paint(colour))
	wood.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return wood

func disk(at: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.radial_segments = 56
	shape.rings = 1
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = .018
	return piece(shape,at,mat)

func bead() -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radial_segments = 8
	ball.rings = 4
	ball.radius = 1.
	ball.height = 2.
	return ball

func setup(world: WorldBuilder, night: bool) -> void:
	# The album advances on its own clock, including during a paused game.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	fire = night
	rng.seed = 5813
	camera = Camera3D.new()
	camera.fov = 34.
	add_child(camera)
	camera.make_current()
	var env := world.env.duplicate() as Environment
	var sky := Sky.new()
	var atmosphere := world.sky_mat.duplicate() as ShaderMaterial
	atmosphere.set_shader_parameter("night_w",.92 if fire else 0.)
	atmosphere.set_shader_parameter("dusk_w",.08 if fire else 0.)
	sky.sky_material = atmosphere
	env.sky = sky
	env.background_energy_multiplier = .78 if fire else 1.
	env.fog_enabled = true
	env.fog_density = .024 if fire else .014
	env.fog_light_color = Color("252044" if fire else "c9dfde")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a999ce" if fire else "fdf1e5")
	env.ambient_light_energy = .54 if fire else .70
	env.glow_enabled = true
	env.glow_intensity = .32 if fire else .14
	env.glow_bloom = .045
	env.tonemap_exposure = .99 if fire else 1.04
	camera.environment = env
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("aaa8ff" if fire else "ffedc5")
	sun.light_energy = .49 if fire else 1.66
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 26.
	sun.rotation_degrees = Vector3(-43, -32, 0)
	add_child(sun)
	# Layer tree crowns, roofs and overlapping mountain ridges behind
	# the court. All are lit in this viewport's own World3D.
	_horizon()
	var grass := StandardMaterial3D.new()
	grass.albedo_texture = preload("res://assets/textures/grass.jpg")
	grass.uv1_scale = Vector3(12,12,1)
	grass.albedo_color = Color("cedd9a")
	var meadow := PlaneMesh.new()
	meadow.size = Vector2(56,56)
	piece(meadow,Vector3(0,-.044,0),grass)
	var soil := StandardMaterial3D.new()
	soil.albedo_texture = preload("res://assets/textures/stone.jpg")
	soil.uv1_scale = Vector3(3,3,1)
	soil.albedo_color = Color("edc792" if fire else "dbc7a3")
	disk(Vector3(0,-.009,0),5.75,soil)
	disk(Vector3(0,-.024,0),5.91,paint("846449"))
	var fig := prop("Y01_banyan",Vector3(-2.3,0,-9.8),18.,.83)
	for mi in WorldBuilder.find_meshes(fig):
		if str(mi.name).begins_with("Foliage"): WorldBuilder.make_sway(mi,.009,.82)
	prop("Y03_stilt_home",Vector3(6.68,0,-9.33),-28.,.93)
	prop("RV_stilt",Vector3(-7.93,0,-6.24),44.,1.13)
	for i in 16:
		var angle := -1.8+.224*i
		var r := 6.5+rng.randf_range(-.4,1.19)
		if i not in [4,5,6,9,10]:
			var plant := prop("Y02_banana",Vector3(sin(angle)*r,-.05,-cos(angle)*r),i*97,.72+rng.randf()*.47)
			WorldBuilder.make_sway(plant,.019,1.3)
		if i%2 == 0:
			prop("M12d_flower_bush",Vector3(sin(angle)*5.88,0,-cos(angle)*5.88),i*33,.95)
	for i in [-1,1]:
		prop("RV_pennant",Vector3(i*4.36,0,-2.9),-22.*i,.97)
		prop("RV_finial",Vector3(i*3.74,.49,-2.65),-50.*i,1.28)
		post(Vector3(i*3.74,0,-2.65),Vector3(i*3.74,.5,-2.65),.24,"804a2c")
	_lights()
	var petal := bead()
	for i in 106:
		var angle := rng.randf()*TAU
		var r := rng.randf_range(2.,5.6)
		var mark := piece(petal,Vector3(cos(angle)*r,.007,sin(angle)*r),paint(["ffb84d","feede1","9eb75a","bc542e"][i%4]))
		mark.scale = Vector3(.026,.006,.054)
		mark.rotation.y = i*22.
	for i in IDS.size():
		var who: String = IDS[i]
		var body := prop("RV_"+who,FIRE_MARKS[i] if night else WATER_MARKS[i])
		CharAnim._filter_materials(body)
		bodies[who] = body
		players[who] = body.find_child("AnimationPlayer",true,false)
		players[who].callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		face(who,Vector3(0,0,1.52) if fire else Vector3(0,0,1.26))
		play(who,"circle" if fire else ("wave" if i==1 else "idle"),true,i*.39)
	if fire: _bonfire()
	else: _water()
	advance(0.)

func _lights() -> void:
	var last := Vector3(-4.36,3.74,-2.90)
	for i in range(1,23):
		var u := i/22.
		var at := Vector3(lerpf(-4.36,4.36,u),3.74-.56*sin(u*PI),-2.9)
		post(last,at,.014,"5c3520")
		if i%2==1:
			var lamp := prop("RV_shade",at-Vector3.UP*.604,0,.90)
			for part in WorldBuilder.find_meshes(lamp):
				var material := part.get_active_material(0).duplicate() as StandardMaterial3D
				if i%4==1: material.albedo_color = Color("ef6c39")
				if fire:
					material.emission_enabled = true
					material.emission = Color("ff5b26" if i%4==1 else "ffbd4a")
					material.emission_energy_multiplier = 1.65
				part.set_surface_override_material(0,material)
		last = at

func _water() -> void:
	for who: String in BOWL_HEIGHT:
		var body: Node3D = bodies[who]
		var point: Vector3 = body.position+Vector3.UP*(float(BOWL_HEIGHT[who])-.291)
		point += Vector3(.35,0,0) if who=="sora" else body.basis.z*.365
		var bowl := prop("RV_bowl",point,0.,1.)
		var stand := Vector3(point.x,0,point.z)
		for k in 3:
			var leg := Vector3(sin(k*TAU/3.),0,cos(k*TAU/3.))
			post(stand+leg*.24,point+leg*.171,.036,"915239")
		post(point-Vector3.UP*.071,point,.274,"ba7844")
		var surface := disk(point+Vector3.UP*.291,.263,paint("56c9df",.32))
		dishes[who] = {"bowl":bowl,"surface":surface}
	var sphere := bead()
	for i in 90:
		var drop := piece(sphere,Vector3.ZERO,paint(["71dbf7","319cdb","eeffff","83e1ed"][i%4],.33))
		drop.visible = false
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spray.append(drop)
	choose(0)

func face(who: String, at: Vector3) -> void:
	var actor: Node3D = bodies[who]
	var d := at-actor.position
	actor.rotation.y = atan2(d.x,d.z)

func choose(i: int) -> void:
	selected = i
	for name_id: String in PARTNERS:
		face(name_id,bodies.sora.position)
		play(name_id,"wave" if name_id==PARTNERS[i] else "idle",true)
	face("sora",bodies[PARTNERS[i]].position)

func play(who: String, clip: String, repeat := false, offset := 0., speed := 1.) -> void:
	var player: AnimationPlayer = players[who]
	var duration := player.get_animation(clip).length
	poses[who] = {"clip":clip, "age":fmod(offset,duration), "duration":duration, "repeat":repeat, "speed":speed}
	player.play(clip,.17 if player.is_playing() else 0.,speed)
	player.seek(poses[who].age,true)

func hand(who: String, left: bool) -> Vector3:
	var sk := bodies[who].find_child("Skeleton3D",true,false) as Skeleton3D
	var idx := LivingPose.bone(sk,"hand.L" if left else "hand.R")
	return sk.to_global(sk.get_bone_global_pose(idx).origin)

func throw_water(who: String, target: String, gentle: bool) -> void:
	arcs.clear()
	source = hand(who,true)
	if not gentle: source = (source+hand(who,false))*.5
	receiver = bodies[target].position+Vector3.UP*float(HEIGHTS[target])*(.51 if gentle else .64)
	var travel := source.distance_to(receiver)
	for i in (34 if gentle else spray.size()):
		var dst := receiver+Vector3(rng.randfn()*.24,rng.randfn()*.259,rng.randfn()*(.09 if gentle else .26))
		var from := source+Vector3(0,rng.randf_range(-.07,.07),rng.randfn()*.07)
		var flight := travel/6.4+rng.randf_range(.048,.245)
		var gravity := 9.81 if not gentle else 6.4
		var velocity := (dst-from)/flight+Vector3.UP*gravity*flight*.5
		arcs.append({"start":from, "velocity":velocity, "age":-rng.randf()*.36, "gravity":gravity,
			"radius":rng.randf_range(.008,.029)*(.68 if gentle else 1.), "life":flight})
	Audio.sfx("mg_splash",-4. if gentle else -1.,1.15 if gentle else .96)

func _drops(delta: float) -> void:
	for i in arcs.size():
		var a: Dictionary = arcs[i]
		a.age += delta
		var t: float = a.age
		var drop := spray[i]
		drop.visible = t>=0. and t<float(a.life)
		if not drop.visible: continue
		drop.position = a.start+a.velocity*t+Vector3.DOWN*.5*float(a.gravity)*t*t
		var motion: Vector3 = a.velocity+Vector3.DOWN*float(a.gravity)*t
		drop.quaternion = Quaternion(Vector3.UP,motion.normalized())
		drop.scale = Vector3(1.,1.+motion.length()*.28,1.)*float(a.radius)

func advance(delta: float) -> void:
	seconds+=delta
	for who: String in IDS:
		var task: Dictionary = poses[who]
		task.age+=delta*float(task.speed)
		if task.age>=task.duration:
			if bool(task.repeat):
				play(who,task.clip,true,fmod(task.age,task.duration),task.speed)
				continue
			else:
				play(who,"idle",true)
				continue
		players[who].advance(delta)
	if fire: _flicker(delta)
	else: _drops(delta)
	var radius := (5.54 if fire else 5.17) if detail else (7.68 if fire else 6.98)
	var view := Vector3(.49*sin(seconds*.21),2.46 if fire else 1.85,radius)
	camera.position = view
	camera.look_at(Vector3(-.02 if detail else .0,.95 if fire else .91,-.30))


func _bonfire() -> void:
	var drum_at: Vector3 = bodies.sora.position+bodies.sora.basis.z*.327
	var drum := prop("RV_drum",drum_at,30.,.94)
	drum.name = "ElephantFootDrum"
	play("sora","idle",true)
	disk(Vector3(0,.01,0),.77,paint("583b35"))
	var orb := bead()
	for i in 16:
		var angle := i*TAU/16.
		var stone := piece(orb,Vector3(cos(angle)*.699,.088,sin(angle)*.699),paint(["787075","8a7572","625659"][i%3]))
		stone.rotation.y = -angle
		stone.scale = Vector3(.121,.114+rng.randf()*.045,.15)
	for i in 9:
		var angle := i*TAU/9.
		var along := Vector3(cos(angle),0,sin(angle))
		var a := along*.552+Vector3.UP*.105
		var b := along.rotated(Vector3.UP,1.87)*.11+Vector3.UP*(.56+.075*sin(i*7))
		post(a,b,.088,"5d2919",.79)
		post(a.lerp(b,.57),b,.081,"ec6524",.86).material_override = paint("fc5b0e",1.15)
	flame_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	flame_paint.vertex_color_use_as_albedo = true
	var tongues := piece(flames,Vector3.ZERO,flame_paint)
	tongues.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tongues.custom_aabb = AABB(Vector3(-1.,0,-1.),Vector3(2,2,2))
	glow = OmniLight3D.new()
	glow.light_color = Color("ff9341")
	glow.position.y = 1.16
	glow.omni_range = 5.8
	glow.omni_attenuation = .94
	add_child(glow)
	for i in 63:
		var spark := piece(orb,Vector3.ZERO,paint("ffad47" if i%2==0 else "ffe394",2.9))
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sparks.append(spark)

func _flicker(delta: float) -> void:
	busy_beat = maxf(0.,busy_beat-delta*3.5)
	glow.light_energy = 1.46+.105*sin(seconds*12)+.065*sin(seconds*25)+busy_beat*.35
	flames.clear_surfaces()
	flames.surface_begin(Mesh.PRIMITIVE_TRIANGLES,flame_paint)
	for i in 10:
		var a := float(i)*TAU/9.
		var turn := 6.1*seconds+i*3.39
		var dir := Vector3(cos(a),0,sin(a))
		var distance := 0. if i==9 else .349
		var root := dir*distance+Vector3.UP*(.31 if i==9 else .23)
		var height := (.96 if i==9 else .49+.12*sin(3.7*i))+.16*sin(turn)+.17*busy_beat
		var prev_ring := PackedVector3Array()
		for j in 5:
			var u := j*.25
			var radius := float([.18,.222,.143,.078,.001][j])*(1.55 if i==9 else .735)
			var centre := root+Vector3.UP*height*u+dir*(sin(turn-u*4.)*.157*u-distance*u*.35)
			centre.x+=u*u*.135
			var ring := PackedVector3Array()
			for k in 8:
				var theta := k*PI*.25
				ring.append(centre+Vector3(cos(theta),0,sin(theta))*radius)
			if j!=0:
				for k in 8:
					var n := (k+1)%8
					var tint := clampf(float(j-1)+.55*sin(i*13.73+k*.86+turn*.34),0.,3.)
					var base: Color = [Color("fff39c"),Color("ffbd33"),Color("ff751b"),Color("f93b0f")][roundi(tint)]
					if i==9: base=base.lerp(Color("fff18c"),.31)
					flames.surface_set_color(base.srgb_to_linear())
					for pt: Vector3 in [prev_ring[k],ring[k],ring[n],prev_ring[k],ring[n],prev_ring[n]]:
						flames.surface_add_vertex(pt)
			prev_ring=ring
	flames.surface_end()
	for i in sparks.size():
		var u := fmod(i*.121+seconds*(.44+.084*sin(i*7.)),1.)
		var s := seconds*2.45+i*42.
		var r := .18+.47*u*u
		sparks[i].position = Vector3(cos(s)*r+u*.39,.54+u*(1.12+.92*absf(sin(i*2.))),sin(s)*r)
		sparks[i].scale = Vector3(.012,.027,.012)*(1.05-u)

func _horizon() -> void:
	var hill := SphereMesh.new()
	hill.radius=1.
	hill.height=2.
	hill.radial_segments=24
	hill.rings=12
	for band in 3:
		for i in range(-4,5):
			var x := i*7.3+band*2.
			var high := 3.7+2.8*band+1.53*sin(i*2.43+band*4.)
			var y := -2.19
			var ridge := piece(hill,Vector3(x,y,-21-10*band),paint(["668561","66968b","80a3a7"][band]))
			ridge.scale=Vector3(5.7+absf(cos(i*3.14))*2.4,high,4.6)
			ridge.rotation.z = .25*cos(i+band)
	for i in range(-5,6):
		var x := i*3.18
		var z := -16.2+2.33*cos(i*4.39)
		prop(["T06_camphor","T02_summer_tree","T09_bamboo_grove"][posmod(i,3)],Vector3(x,-.25,z),i*57,.48+.15*sin(i*1.6))
	prop("RV_granary",Vector3(1.19,0,-11.26),-12.,.79)
	for i in range(-5,6):
		prop("M12b_shrub",Vector3(i*1.54,0,-8.38+.8*sin(i*3.67)),87*i,1.29+.38*sin(i*2.38))
