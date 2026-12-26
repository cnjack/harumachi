class_name DailyLifeView
extends Node
## Existing trays/ceramics and actual rendered furniture support the new life props.
var s: Story
var meal_root: Node3D
var meal_food: Node3D
var meal_wrap: Node3D
var tea_root: Node3D
var tea_label: Label3D
var paper_root: Node3D
var paper: Node3D
var paper_label: Label3D
var paper_inside: Node3D
var paper_inside_label: Label3D
var _tick := 0.0
var _sign_animating := false
var _eating := false
var _scene_camera: Camera3D
var _scene_previous: Camera3D
var _cart_surface_cache: Dictionary = {}
var _paper_support_y: float = 0.0
var _inside_paper_support_y: float = 0.0


func setup(story: Story) -> void:
	s = story
	var pantry_note: Node3D = _card("米与盐\n——兰姨", .28, .20)
	pantry_note.name = "LifePantryNote"
	s.world.house.add_child(pantry_note)
	pantry_note.position = Vector3(-2.95, 1.18, 1.65)
	meal_root = Node3D.new()
	meal_root.name = "LifeMeal"
	s.world.house.add_child(meal_root)
	var dining: Node3D = s.world.house.get_node("J03_dining_set")
	var at: Vector3 = HouseBuilder.ORIGIN + Vector3(-2.3, 0, 3.0)
	meal_root.global_position = Vector3(at.x, support_height(dining, at, .95), at.z)
	var meal_tray: Node3D = s.world.spawn("W12_cedar_tray", Vector3(-.16,0,0), 0, 0, meal_root, 1.0)
	WorldBuilder.rest_on(meal_tray, meal_root.global_position.y)
	meal_tray.set_meta("support_surface", dining.get_path())
	var meal_cups: Node3D = s.world.spawn("W11_ceramic_set", Vector3(.28, .014, -.05), 0, 0, meal_root, .85)
	rest_carried(meal_cups, dining, .95)
	meal_food = Node3D.new()
	meal_food.name = "PreparedRice"
	meal_root.add_child(meal_food)
	var ready_at: Vector3 = meal_root.global_position + Vector3(-.16,0,0)
	var tray_top: float = (meal_tray.global_transform*WorldBuilder.local_aabb(meal_tray)).end.y+.01
	ready_at.y = WorldBuilder.surface_height(meal_tray,Vector2(ready_at.x,ready_at.z),tray_top)
	meal_food.global_position = ready_at
	meal_food.global_basis = Basis(Quaternion(Vector3.UP,_meal_normal()))
	for food_index in 2:
		var food: Node3D = MealModels.spawn(s.world,meal_food,"onigiri",.105)
		if food != null:
			food.name = "RicePortion_%d" % food_index
			food.position += Vector3(-.08 + food_index * .16,.003,0)
	meal_wrap = _card("已收好", .25, .17)
	meal_wrap.name = "FoldedWrapping"
	meal_wrap.rotation.x = -PI / 2.0
	meal_wrap.position = Vector3(-.1, .025, .05)
	meal_root.add_child(meal_wrap)
	tea_root = Node3D.new()
	tea_root.name = "LifeTea"
	s.world.add_child(tea_root)
	var bench: Node3D = s.world.get_node("P08")
	var tea_at := Vector3(15.8, 0, 15.15)
	tea_root.position = Vector3(tea_at.x, support_height(bench, tea_at, 1.4), tea_at.z)
	# The full ceramic set must fit the tray's basin; the former half-size tray
	# left cups overhanging its sides. Both levels rest on their actual meshes.
	var tea_tray: Node3D = s.world.spawn("W12_cedar_tray", Vector3.ZERO, 0, 0, tea_root, 1.0)
	rest_carried(tea_tray, bench, 1.4)
	var tea_cups: Node3D = s.world.spawn("W11_ceramic_set", Vector3(0, .015, 0), 0, 0, tea_root, .90)
	rest_carried(tea_cups, tea_tray, (tea_tray.global_transform * WorldBuilder.local_aabb(tea_tray)).end.y + .01)
	tea_label = _label("麦茶 · 春婆婆", .0017)
	tea_label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	tea_label.position = Vector3(0, .23, 0)
	tea_root.add_child(tea_label)
	paper_root = Node3D.new()
	paper_root.name = "LifeBakeryPaper"
	s.world.add_child(paper_root)
	var paper_site: Dictionary = _cart_site(true)
	_paper_support_y = paper_site.point.y
	paper_root.global_position = paper_site.point + paper_site.normal * .13
	paper_root.global_basis = Basis(Quaternion(Vector3.UP, paper_site.normal)) * s.world.get_node("G11_bread_cart").global_basis.orthonormalized()
	paper = _card("小份试吃", .38, .26, true)
	paper_label = paper.get_node("Text") as Label3D
	paper_root.add_child(paper)
	paper_inside = _card("小份试吃", .38, .26, true)
	paper_inside.name = "LifeBakeryPaperInside"
	paper_inside_label = paper_inside.get_node("Text") as Label3D
	s.world.interiors.bakery.add_child(paper_inside)
	var counter: Node3D = s.world.interiors.bakery.get_node("I04_shop_counter")
	var inside_at: Vector3 = counter.global_position + counter.global_basis * Vector3(-.32, 0, 0)
	_inside_paper_support_y = support_height(counter, inside_at, 1.35)
	paper_inside.global_position = Vector3(inside_at.x, _inside_paper_support_y + .13, inside_at.z)
	GameState.state_changed.connect(sync_state)
	sync_state()


func _process(delta: float) -> void:
	if _sign_animating: _rest_signs()
	_tick += delta
	if _tick > .5 and is_instance_valid(s):
		_tick = 0.0
		sync_state()


func sync_state() -> void:
	if not is_instance_valid(meal_root):
		return
	var meal: Dictionary = DailyLife.event("meal")
	meal_root.visible = meal.get("parcel_claimed", false) or DailyLife.done("meal")
	meal_root.set_meta("meal_choice", int(meal.get("choice", -1)))
	meal_root.set_meta("meal_cooked", bool(meal.get("cooked", false)))
	meal_food.visible = meal.get("cooked", false) and not DailyLife.done("meal") and not _eating
	meal_wrap.visible = DailyLife.done("meal") and int(meal.get("choice", -1)) == 1
	if is_instance_valid(tea_root):
		var presentation: String = load("res://scripts/world/scene_lifecycle.gd").tea_state()
		tea_root.visible = presentation != "stored" and s.world.region == "town" and not tea_root.get_meta("morning_blocked",false)
		tea_root.set_meta("lifecycle_state",presentation)
	var tea: Dictionary = DailyLife.event("tea")
	if is_instance_valid(tea_label):
		tea_label.text = "苗台托盘 · 春婆婆" if tea_root.get_meta("lifecycle_state", "") == "preparing" else ("常温麦茶 · 杯子已还" if tea.get("temperature", -1) == 1 else ("麦茶 · 春婆婆" if not DailyLife.done("tea") else "冰麦茶 · 杯子已还"))
	var card: Dictionary = DailyLife.event("card")
	paper_root.visible = GameState.day >= int(DailyLife.state().introduced_day) + 2 and s.world.region == "town"
	paper_inside.visible = GameState.day >= int(DailyLife.state().introduced_day) + 2
	if not _sign_animating:
		paper.rotation.z = 0.0 if card.get("helped_sign", false) else deg_to_rad(-7)
		paper_inside.rotation.z = paper.rotation.z
	paper_label.font_size = 44 if card.get("helped_sign", false) else 38
	paper_inside_label.font_size = paper_label.font_size
	var note := "小份试吃\n慢慢尝" if card.get("helped_sign", false) else ("小份试吃\n切小一点" if card.get("tasted", false) else "小份试吃")
	paper_label.text = note
	paper_inside_label.text = note
	_rest_signs()


func _rest_signs() -> void:
	# A leaning folded card keeps its lowest edge on the counter while it is
	# straightened. Only two tiny card AABBs are read, never the imported mesh.
	if is_instance_valid(paper): WorldBuilder.rest_on(paper, _paper_support_y + .001)
	if is_instance_valid(paper_inside): WorldBuilder.rest_on(paper_inside, _inside_paper_support_y + .001)


func straighten() -> void:
	_sign_animating = true
	var tween := create_tween().set_parallel()
	tween.tween_property(paper, "rotation:z", 0.0, .75)
	tween.tween_property(paper_inside, "rotation:z", 0.0, .75)
	if not s.ui.instant:
		await tween.finished
	_sign_animating = false


func play_action(kind: String, item_id: String = "onigiri") -> String:
	if kind=="eat" and not MealModels.can_display(item_id): return "这份先收好，餐点还没有摆上桌。"
	var action := LivingAction.new()
	s.main.add_child(action)
	action.duration = .08 if s.ui.instant else (1.8 if kind == "eat" else 2.4)
	if kind == "sip":
		action.surface_at = tea_root.global_position
		action.show_table_cup = false # Keep the existing cup set on its supported tray.
		action.allow_cancel = true
	if kind == "eat":
		action.surface_at = _food_surface()
		if s.main.in_room and s.main.room_kind == "house": action.surface_normal = _meal_normal()
		elif not s.main.in_room: action.surface_normal = _cart_site(false).normal
		_eating = true
		meal_food.hide()
	action.setup(s.player, kind, item_id)
	if kind=="eat" and action.meal_food==null:
		action.queue_free();_eating=false;sync_state()
		return "这份先收好，餐点还没有摆上桌。"
	var previous_camera: Camera3D = get_viewport().get_camera_3d()
	var camera: Camera3D = null
	var dialogue_visible: bool = s.ui.dlg.visible
	if not s.ui.instant:
		s.ui.dlg.hide()
		camera = Camera3D.new()
		s.main.add_child(camera)
		if kind in ["eat", "sip"] and action.surface_at.is_finite():
			camera.global_position = action.surface_at + Vector3(.55, .8, 1.1)
			camera.fov = 40.0
			camera.look_at(action.surface_at + Vector3.UP * .025)
		else:
			var forward: Vector3 = s.player.model_root.global_basis.z.normalized()
			var side: Vector3 = s.player.model_root.global_basis.x.normalized()
			camera.global_position = s.player.global_position + forward * 2.15 + side * .65 + Vector3.UP * 1.5
			camera.fov = 44.0
			camera.look_at(s.player.global_position + Vector3.UP * 1.1)
		camera.make_current()
	if kind not in ["sip","eat"]:Audio.fx_at("paper",s.player.global_position,-9)
	while not action.finished:
		await get_tree().process_frame
	var cancelled: bool = action.cancelled
	action.queue_free()
	_eating = false
	if is_instance_valid(camera):
		if is_instance_valid(previous_camera):
			previous_camera.make_current()
		camera.queue_free()
		s.ui.dlg.visible = dialogue_visible
	return "先把杯子留在托盘上，等有空再来。" if cancelled else ""


func _meal_normal() -> Vector3:
	var at: Vector3 = meal_root.global_position + Vector3(-.16,0,0)
	if not meal_root.is_visible_in_tree(): return carrier_normal(s.world.house.get_node("J03_dining_set"), at, .95)
	var tray: Node3D = meal_root.get_node("W12_cedar_tray")
	var ceiling: float = (tray.global_transform*WorldBuilder.local_aabb(tray)).end.y+.01
	return carrier_normal(tray, at, ceiling)

func _food_surface() -> Vector3:
	if s.main.in_room and s.main.room_kind == "house":
		var at: Vector3 = meal_root.global_position + Vector3(-.16,0,0)
		# A player may bring a meal home before claiming the arrival parcel. Its
		# invisible tray is not a support: use the visible dining table instead.
		if not meal_root.is_visible_in_tree():
			return Vector3(at.x, support_height(s.world.house.get_node("J03_dining_set"), at, .95), at.z)
		var tray: Node3D = meal_root.get_node("W12_cedar_tray")
		var box: AABB = tray.global_transform * WorldBuilder.local_aabb(tray)
		return Vector3(at.x, WorldBuilder.surface_height(tray, Vector2(at.x,at.z),box.end.y+.01), at.z)
	if s.main.in_room and s.main.room_kind == "bakery":
		var counter: Node3D = s.world.interiors.bakery.get_node("I04_shop_counter")
		var at: Vector3 = counter.global_position + counter.global_basis * Vector3(.32, 0, .22)
		return Vector3(at.x, support_height(counter, at, 1.35), at.z)
	return _cart_site(false).point


func _cart_site(sign: bool) -> Dictionary:
	var cart: Node3D = s.world.get_node("G11_bread_cart")
	var counter: MeshInstance3D = cart.get_node_or_null("LifeBakeryServingCounter") as MeshInstance3D
	if counter == null:
		# G11 is a closed sloping display case, not an open tabletop. Its small
		# bracketed serving extension is visible, solid and in the original cart's
		# style; a plate must never sit on the canopy or a hidden interior face.
		counter = PublicPlaceArt.box(cart, "LifeBakeryServingCounter", Vector3(.96, .035, .28), Vector3(0, .7225, .46), PublicPlaceArt.wood(Color(.61, .43, .26)), true)
		for side: float in [-1.0, 1.0]:
			var bracket: MeshInstance3D = PublicPlaceArt.box(cart, "LifeBakeryBracket_%d" % int(side), Vector3(.035, .28, .035), Vector3(side * .32, .60, .40), PublicPlaceArt.wood(Color(.43, .29, .18)))
			bracket.rotation.x = PI * .25
	var key: String = "paper" if sign else "food"
	var signature: String = str(cart.get_instance_id()) + str(cart.global_transform)
	var saved: Dictionary = _cart_surface_cache.get(key, {})
	if str(saved.get("signature", "")) == signature: return saved
	# Separate paper and plate footprints on the actual flat serving board.
	var local: Vector3 = Vector3(-.24, 0, .40) if sign else Vector3(.20, 0, .47)
	var point: Vector3 = cart.global_transform * local
	point.y = support_height(counter, point)
	var normal: Vector3 = carrier_normal(counter, point, point.y + .01)
	var site: Dictionary = {"point": point, "normal": normal, "signature": signature}
	_cart_surface_cache[key] = site
	return site


static func carrier_normal(model: Node3D, at: Vector3, ceiling: float) -> Vector3:
	var left: float = WorldBuilder.surface_height(model, Vector2(at.x - .04, at.z), ceiling)
	var right: float = WorldBuilder.surface_height(model, Vector2(at.x + .04, at.z), ceiling)
	var front: float = WorldBuilder.surface_height(model, Vector2(at.x, at.z - .04), ceiling)
	var back: float = WorldBuilder.surface_height(model, Vector2(at.x, at.z + .04), ceiling)
	if not is_finite(left) or not is_finite(right) or not is_finite(front) or not is_finite(back): return Vector3.UP
	return Vector3(-(right-left)/.08, 1, -(back-front)/.08).normalized()


static func rest_carried(prop: Node3D, support: Node3D, ceiling: float) -> void:
	var height: float = support_height(support, prop.global_position, ceiling)
	if not is_finite(height):
		push_error("Living prop has no rendered carrier at " + str(prop.global_position))
		return
	WorldBuilder.rest_on(prop, height + .001)
	prop.set_meta("support_surface", support.get_path())
	prop.set_meta("support_ceiling", ceiling)


func begin_scene(id: String) -> void:
	if s.ui.instant or id not in ["life_tea", "life_bakery_card"]: return
	_scene_previous = get_viewport().get_camera_3d()
	_scene_camera = Camera3D.new()
	s.main.add_child(_scene_camera)
	_scene_camera.fov = 50.0
	_scene_camera.global_position = Vector3(11.8, 2.7, 19.8) if id == "life_tea" else Vector3(-19.0, 2.5, -10.8)
	_scene_camera.look_at(Vector3(14.4, 1.0, 16.1) if id == "life_tea" else Vector3(-21.5, 1.0, -14.2))
	_scene_camera.make_current()


func end_scene() -> void:
	if is_instance_valid(_scene_camera):
		if is_instance_valid(_scene_previous): _scene_previous.make_current()
		_scene_camera.queue_free()


func _label(text: String, pixel: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = load("res://assets/fonts/LXGWWenKai-Medium.ttf")
	label.font_size = 38
	label.pixel_size = pixel
	label.modulate = Color(.20, .27, .23)
	label.outline_size = 0
	label.no_depth_test = false
	return label


func _card(text: String, width: float, height: float, standing: bool = false) -> Node3D:
	var root := Node3D.new()
	var surface := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	surface.mesh = quad
	surface.material_override = LivingAction.matte(Color(.96, .90, .74))
	root.add_child(surface)
	if standing:
		var foot := MeshInstance3D.new()
		var fold := BoxMesh.new()
		fold.size = Vector3(width, .006, .08)
		foot.mesh = fold
		foot.material_override = LivingAction.matte(Color(.96, .90, .74))
		foot.position = Vector3(0, -height * .5 + .003, -.03)
		root.add_child(foot)
	var label: Label3D = _label(text, .0018)
	label.name = "Text"
	label.position.z = .002
	root.add_child(label)
	return root


static func support_height(model: Node3D, at: Vector3, ceiling: float = INF) -> float:
	return WorldBuilder.rendered_support_height(model, at, ceiling, true)
