class_name FieldAction
extends Control
## Temporary view over the same worker, crop and animals. Only the normal
## field rules commit inventory and time. Leaving never runs a second job.
signal finished
const EQUIPMENT:={"sow":"trowel","till":"trowel","pick":"trowel","fert":"trowel","water":"can",
	"drink":"can","feed":"scoop","bait":"scoop","collect":"basket"}
const TITLES:={"sow":"松土播种","till":"翻地除草","pick":"起菜","fert":"培土施肥","water":"浇菜",
	"drink":"给鸡群添水","feed":"撒粮","bait":"投喂鱼群","collect":"提走蛋篮"}
var book: FieldBook
var ui: GameUI
var yard: VillageOrchard
var player: Player
var bed: PlotView
var lens: Camera3D
var previous: Camera3D
var worker: FieldMotion
var picked: MeshInstance3D
var crop_id:=""
var greens: MeshInstance3D
var plant_base:=Transform3D.IDENTITY
var basket_home:=Transform3D.IDENTITY
var stem_offset:=Vector3.ZERO
var prior_idle: String
var heard:=false
var tool: MeshInstance3D
var stream: FieldStream
var task: String
var goal:=Vector3.ZERO
var path:=PackedVector3Array()
var elapsed:=0.
var duration:=2.25
var blocked:=0.
var last:=Vector3.ZERO
var facing:=Vector3.ZERO
var row_aim:=Vector3.ZERO
var original_dim:=true
var was_visible:=true
var prior_run:=false
var prior_frozen:=false
var approach_weight:=0.
var applied:=false
var done:=false
var waiting:=0.
var turn_time:=0.

static func play(host: FieldBook,kind: String,index: int=0) -> void:
	if not host.ui.instant and host.is_visible_in_tree() and host.ui.modal=="fields":
		var action:=FieldAction.new()
		action.book=host
		action.start(host.ui,kind,index)

func start(host: GameUI,kind: String,index:=0,plot: PlotView=null) -> void:
	ui=host
	player=ui.world_main.player
	yard=ui.world_main.world.harvest
	task=kind
	name="FieldAction"
	previous=ui.get_viewport().get_camera_3d()
	was_visible=ui.hud.visible
	original_dim=ui.dim.visible
	ui.hud.hide()
	ui.dim.hide()
	if book:book.pane.hide()
	ui.modal_layer.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back:=UIKitComponents.button(TITLES[kind]+"   ·   跳过  空格",finish,"secondary",true)
	add_child(back)
	back.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	back.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	back.offset_left=-260
	back.offset_top=27
	back.offset_right=-27
	back.offset_bottom=77
	back.add_theme_font_size_override("font_size",20)
	lens=Camera3D.new()
	add_child(lens)
	lens.near=.037
	lens.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	prior_idle=player.anim.idle_clip if player.anim else "idle"
	prior_run=player.auto_run
	prior_frozen=player.frozen
	# Quick tending starts inside the story lock. Input stays locked while
	# the capsule takes its last steps to the same rail as journal actions.
	player.frozen=false
	player.auto_run=false
	last=player.global_position
	match task:
		"water","sow","till","pick","fert":
			bed=plot if plot else yard.beds[index]
			goal=bed.global_position
			if bed.pid.begins_with("gh"):lens.set_cull_mask_value(FarmBuilder.FILM_LAYER,false)
			var dir:=(goal-last)*Vector3(1,0,1)
			if dir.is_zero_approx():dir=Vector3.FORWARD
			if absf(dir.x)>absf(dir.z):dir=Vector3(signf(dir.x),0,0)
			else:dir=Vector3(0,0,signf(dir.z))
			if not plot:path=FieldPath.garden(last,index)
			if path.is_empty():path.append(goal-dir*.917)
			if task=="pick":_choose_fruit()
			if picked:
				back.text=HarvestMotion.LABELS[crop_id]+"   ·   跳过  空格"
				back.offset_left=-347
			elif task=="pick" and bed.crops.get_child_count()>0 and bed.crops.get_child(0).get_meta("model_id","")=="HW_greens":
				row_aim=((goal-path[-1])*Vector3(1,0,1)).normalized()
				# Stand a palm-width off centre, on the open side of the row.
				path[-1]=goal-row_aim*.968-row_aim.cross(Vector3.UP)*.269
			bed.glow.hide()
		"bait":
			var pond: Vector2=PondNets.CENTRES[index]
			goal=Vector3(pond.x,VillageFood.WATER_Y,pond.y)
		_:
			var place:=yard.FEED
			if task=="drink":
				place=yard.WATER
				yard.water_fill.hide()
			elif task=="collect":
				place=yard.CRADLE
				# The journal commits the contents immediately. Keep the same
				# basket on the rail while the worker walks up and turns.
				yard.collecting=true
				tool=yard.eggs
				basket_home=tool.transform
				tool.show()
			else:yard.seed.hide()
			goal=CloudTrail.at(place.x,place.y,.165 if task=="drink" else .155)
			if task=="collect":goal=tool.to_global(FieldProps.BASKET_GRIP)
			path=FieldPath.yard(last,goal-Vector3.BACK*(.53 if task=="drink" else .0))
	if path.size()>1 or (path.size()==1 and path[0].distance_to(last)>.58):approach_weight=1.
	facing=(goal-last)*Vector3(1,0,1)
	facing=facing.normalized()
	_eye()
	lens.make_current()

func _choose_fruit() -> void:
	var aim:=((goal-path[-1])*Vector3(1,0,1)).normalized()
	var side:=aim.cross(Vector3.UP)
	var best:=INF
	var row:=bed.crops
	if bed.pid=="court" and not GameState.plots.court.open:row=bed.wb.tomatoes
	for fruit in row.get_children():
		if not fruit.has_meta("grip") or fruit.is_queued_for_deletion():continue
		var handler: Vector3=fruit.to_global(fruit.get_meta("grip"))
		var distance:=handler.distance_squared_to(path[-1]+side*.18)
		if fruit.has_meta("outward"):
			distance+=(1.+aim.dot(fruit.get_meta("outward")))*3.
		if distance<best:
			best=distance
			picked=fruit
	if not picked:return
	crop_id=picked.get_meta("crop")
	if picked.has_meta("outward"):
		aim=-picked.get_meta("outward")
		side=aim.cross(Vector3.UP)
	row_aim=aim
	var anchor:=picked.to_global(picked.get_meta("grip"))
	var off:=.067
	if crop_id in CropPlant.MELONS:off=0.
	elif crop_id in CropPlant.CUT or crop_id=="potato":off=-.107
	var reach:=lerpf(.531,.384,smoothstep(.16,.82,anchor.y-goal.y))
	if crop_id in CropPlant.CUT:reach=.587
	if crop_id=="corn":reach=.398
	var stance:=anchor-aim*reach-side*off
	if bed.pid=="court" and absf((last-goal).dot(side))>.61:
		# Take the outside corner of the stone planter, never cut across it.
		var lateral:=signf((last-goal).dot(side))
		path[-1]=goal+side*lateral*1.06-aim*.82
		path.append(stance)
	else:path[-1]=stance

func _physics_process(delta: float) -> void:
	if done or worker!=null:return
	var pos:=player.global_position
	waiting+=delta
	if waiting>9. or blocked>.48:
		finish()
		return
	while not path.is_empty():
		var step: Vector3=(path[0]-pos)*Vector3(1,0,1)
		var stop:=.021 if picked else (.047 if not row_aim.is_zero_approx() else .086)
		if step.length()>(stop if path.size()==1 else .135):
			player.auto_move=step.normalized()
			if picked and path.size()==1:player.auto_move*=clampf(step.length()*5.5,.25,1.)
			blocked=blocked+delta if last.distance_to(pos)<.001 else 0.
			last=pos
			return
		path.remove_at(0)
	player.auto_move=Vector3.ZERO
	var aim:=goal-Vector3.BACK*(.24 if task=="drink" else 0.)
	facing=row_aim if not row_aim.is_zero_approx() else ((aim-pos)*Vector3(1,0,1)).normalized()
	if facing.is_zero_approx():
		finish()
		return
	var turn:=atan2(facing.x,facing.z)
	turn_time+=delta
	player.set_facing(rotate_toward(player._face_yaw,turn,delta*10.))
	if turn_time<.112 or absf(angle_difference(player._face_yaw,turn))>.02:return
	_begin_work()

func _begin_work() -> void:
	var sk:=player.model.find_child("Skeleton3D",true,false) as Skeleton3D
	if not sk or (bed and (goal-player.global_position).length()>1.5):
		finish()
		return
	if picked:
		goal=picked.to_global(picked.get_meta("grip"))
		duration=3.18 if crop_id in ["corn","wheat","pumpkin","radish","watermelon"] else 2.83
		if crop_id in CropPlant.CUT:tool=FieldProps.item(self,"CL_sickle")
		elif crop_id=="potato":tool=FieldProps.item(self,"trowel")
		if tool:
			tool.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
			tool.hide()
	elif bed:
		var point:=player.global_position+facing*.606+facing.cross(Vector3.UP)*.16
		if task=="water":point=goal-facing*.26
		if task=="pick":
			var distance:=INF
			var left:=player.global_position+facing*.54-facing.cross(Vector3.UP)*.24
			for plant in bed.crops.get_children():
				if plant.get_meta("model_id","")!="HW_greens":continue
				var d: float=plant.global_position.distance_squared_to(left)
				if d<distance:
					distance=d
					greens=plant
			if greens:
				point-=facing.cross(Vector3.UP)*.076+facing*.019
				plant_base=greens.global_transform
				stem_offset=Vector3.UP*.046
				duration=2.67
		var height:=WorldBuilder.surface_height(bed.bed,Vector2(point.x,point.z)) if bed.bed else -INF
		point.y=height if is_finite(height) else goal.y+bed.top
		goal=point
	if task!="collect" and not picked:
		tool=FieldProps.item(self,EQUIPMENT[task])
		tool.hide()
	if task in ["water","drink","feed","bait"]:
		duration=2.6 if task!="bait" else 2.85
		stream=FieldStream.new()
		add_child(stream)
		stream.prepare(task,goal,duration)
		if task in ["drink","feed"]:yard.call_to_basin(task=="drink")
	var clip: String="sprinkle" if task in ["feed","bait"] else "scoop"
	player.anim.play_once(clip,player.anim.ap.get_animation(clip).length/duration)
	worker=HarvestMotion.new() if picked else FieldMotion.new()
	sk.add_child(worker)
	if picked:(worker as HarvestMotion).setup(picked,tool)
	else:worker.prepare(task,tool,goal)
	if greens:worker.stem=sk.to_local(plant_base.origin+stem_offset)
	worker.modification_processed.connect(_effects)

func _process(dt: float) -> void:
	if done:return
	if not is_instance_valid(player) or (book and ui.modal!="fields"):
		finish()
		return
	if worker:
		elapsed+=dt
		worker.phase=clampf(elapsed/duration,0.,1.)
		if elapsed>=duration:
			finish()
			return
	if path.is_empty():approach_weight=move_toward(approach_weight,0.,dt*3.36)
	_eye()

func _eye() -> void:
	var origin:=player.global_position
	var side:=facing.cross(Vector3.UP)
	var low:=worker.contact if worker and task in ["sow","till","pick","fert"] else 0.
	var focus:=origin+facing*.387+Vector3.UP*(.847-.311*low)
	var point:=origin+side*(2.135-.403*low)+facing*(1.21-.36*low)+Vector3.UP*(1.47-.33*low)
	var zoom:=44.
	if picked:
		var tall:=smoothstep(.17,.92,picked.to_global(picked.get_meta("grip")).y-origin.y)
		var at_work:=worker.contact if worker else 0.
		var mid:=lerpf(.817,.389+.572*tall,at_work)
		var on_vine:=crop_id in CropPlant.STEMS
		var along:=.153 if on_vine else .832
		var push:=smoothstep(.029,.334,worker.phase)*(1.-smoothstep(.684,.957,worker.phase)) if worker else 0.
		point=origin+side*(1.73-.677*push)+facing*along+Vector3.UP*(mid+.39-.217*push)
		focus=origin+facing*.481+Vector3.UP*(mid-.09*push)
		zoom=39.-3.*push
		if bed.pid.begins_with("gh"):
			# Keep the lens inside the plastic tunnel throughout the lift.
			point=origin+side*(1.003-.108*push)+facing*.424+Vector3.UP*(mid+.265-.058*push)
			zoom=53.-10.*push
	elif task=="pick" and not row_aim.is_zero_approx():
		# Separate the trowel and the stem in projection, including on the
		# rise when the end-of-row label used to line up with the blade.
		point=origin+side*(1.08-.31*low)+facing*1.852+Vector3.UP*(1.35-.48*low)
		focus=origin+facing*.366+Vector3.UP*(.847-.426*low)
		zoom=38.
	elif task in ["feed","drink","collect"]:
		if task=="drink":
			point=origin+Vector3(1.46,1.99,2.42)
			focus=origin+Vector3(.779,.785,.258)
		elif task=="collect":
			point=origin+Vector3(1.449,1.54,1.525)
			focus=origin+Vector3(.381,.975,0.)
		else:
			point=origin+Vector3(.946,2.11,-2.445)
			focus=origin+Vector3(.916,.74,0.)
		zoom=41.
	elif task=="bait":
		point=origin+side*3.-facing*1.4+Vector3.UP*2.34
		focus=origin.lerp(goal,.43)+Vector3.UP*.48
		zoom=54.
	if approach_weight>0.:
		var blend:=smoothstep(0.,1.,approach_weight)
		var behind:=-1. if task=="feed" else 1.
		var away:=Vector3(1.82,3.21,2.55*behind)
		if not row_aim.is_zero_approx():away=row_aim*2.55-row_aim.cross(Vector3.UP)*1.82+Vector3.UP*3.21
		point=point.lerp(origin+away,blend)
		focus=focus.lerp(origin+Vector3.UP*.69,blend)
		zoom=lerpf(zoom,51.,blend)
	lens.global_position=point
	lens.look_at(focus)
	lens.fov=zoom

func _effects() -> void:
	if done or not is_instance_valid(worker):return
	if stream:
		stream.emit_at(elapsed,worker.outlet)
		if not heard and stream.launched>0:
			Audio.fx_at("basket" if stream.grains else "water_pour",worker.outlet,-6.)
			heard=true
	if is_instance_valid(greens) and worker.phase>=.464:
		if not applied:
			greens.reparent(self)
			greens.global_transform=plant_base
		var lift:=smoothstep(.464,.565,worker.phase)
		var tip:=Basis(Vector3.UP.cross(facing),.39*smoothstep(.611,.817,worker.phase))
		greens.global_basis=tip*plant_base.basis
		greens.global_position=plant_base.origin.lerp(worker.palm_world.L-tip*stem_offset,lift)
		greens.transparency=smoothstep(.84,.96,worker.phase)
	if applied:
		if task=="drink":
			var level:=smoothstep(.45,.815,worker.phase)
			yard.water_fill.global_position.y=goal.y+lerpf(-.106,.002,level)
		return
	if stream and not stream.hit:return
	if picked and not (worker as HarvestMotion).carried:return
	if not stream and worker.phase<.464:return
	applied=true
	match task:
		"sow","till","fert":Audio.fx_at("hoe",goal)
		"pick":Audio.fx_at("harvest",goal)
		"collect":Audio.fx_at("basket",goal)
		"feed":Audio.fx_at("hen_2",goal)
		"bait":Audio.sfx("mg_water_in",-11.)
	if bed and not picked:_release_plot()
	if task=="drink":
		yard.water_fill.global_position.y=goal.y-.106
		yard.water_fill.show()
	elif task=="feed":
		yard.seed.show()

func _release_plot() -> void:
	if not is_instance_valid(bed):return
	bed.awaiting_contact=false
	bed.refresh()
	bed.glow.visible=GameState.plot_state(bed.pid)=="ripe"

func _input(event: InputEvent) -> void:
	if done:return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.keycode in [KEY_SPACE,KEY_ENTER,KEY_E,KEY_ESCAPE,KEY_G]:
			finish()
			if book and event.keycode in [KEY_G,KEY_ESCAPE]:ui.close_modal()

func finish() -> void:
	if done:return
	_restore()
	queue_free()
	finished.emit()

func _restore() -> void:
	if done:return
	done=true
	if is_instance_valid(worker):
		worker.active=false
		worker.queue_free()
		if is_instance_valid(player):player.anim.set_idle(prior_idle,true)
	if is_instance_valid(player):
		player.auto_move=Vector3.ZERO
		player.auto_run=prior_run
		player.frozen=prior_frozen
	_release_plot()
	if task=="collect" and is_instance_valid(yard) and is_instance_valid(tool):
		yard.collecting=false
		tool.hide()
		tool.transform=basket_home
		if tool.is_inside_tree():tool.reset_physics_interpolation()
	if is_instance_valid(yard) and yard.is_inside_tree():
		if not applied and task in ["drink","feed"]:yard.call_to_basin(task=="drink")
		yard.refresh()
	if is_instance_valid(previous) and previous.is_inside_tree() and is_instance_valid(lens) and lens.current:previous.make_current()
	if is_instance_valid(ui):
		ui.hud.visible=was_visible
		if ui.modal=="fields" and is_instance_valid(book) and is_instance_valid(book.pane):
			ui.dim.visible=original_dim
			book.pane.show()
			book.refresh()

func _exit_tree() -> void:
	_restore()
