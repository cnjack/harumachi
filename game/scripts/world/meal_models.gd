class_name MealModels
extends RefCounted
## Table portions use solid meshes. The asset is spawned through the world's common registry.
const MODELS := {"croissant":"B02_croissant","baguette":"B03_baguette","shokupan":"B04_shokupan","anpan":"B05_anpan","onigiri": "B02_onigiri", "dish_edamame_onigiri": "B02_onigiri", "melon_pan": "B01_melon_pan", "bread_sandwich": "B07_veg_sandwich", "bread_focaccia": "B08_focaccia", "bread_curry_pan": "B06_curry_pan", "donut": "B07_iced_donut", "cream_bun": "B11_cream_bun", "shortcake": "B12_strawberry_slice", "chocolate_cake":"B13_chocolate_slice", "basque_cheesecake":"B14_basque_slice", "fruit_tart":"B15_fruit_tart", "sushi_box": "B09_sushi_tray", "bento": "B10_bento_box"}
static func model_id(item_id: String) -> String:
	var icon: String = str(GameState.item(item_id).get("icon",item_id))
	return str(MODELS.get(item_id,MODELS.get(icon,"")))
static func can_display(item_id: String) -> bool:
	var id: String = model_id(item_id)
	if id!="" and ResourceLoader.exists("res://assets/models/%s.glb"%id): return true
	var temporary: Node3D = solid_dish(item_id)
	if temporary==null:return false
	temporary.free()
	return true
static func spawn(world: WorldBuilder, parent: Node3D, item_id: String, width: float=.105) -> Node3D:
	var id: String = model_id(item_id)
	var model: Node3D
	if id != "" and ResourceLoader.exists("res://assets/models/%s.glb"%id):
		model = world.spawn(id,Vector3.ZERO,0,0,parent)
	else:
		model = solid_dish(item_id)
		if model != null: parent.add_child(model)
	if model == null: return null
	var box: AABB = WorldBuilder.local_aabb(model)
	if WorldBuilder.find_meshes(model).is_empty() or maxf(box.size.x,box.size.z)<=.0001:
		parent.remove_child(model);model.free();return null
	model.scale *= width/maxf(box.size.x,box.size.z)
	box = Transform3D(model.basis,Vector3.ZERO) * WorldBuilder.local_aabb(model)
	model.position -= Vector3(box.get_center().x,box.position.y,box.get_center().z)
	model.set_meta("audit_item",item_id)
	model.set_meta("audit_category","food_model")
	HouseBuilder.toonify(model)
	# Detach only this instance's render base while its material references are
	# still alive. Never mutate the shared mesh or free renderer RIDs directly.
	for mesh_node: MeshInstance3D in WorldBuilder.find_meshes(model):
		mesh_node.tree_exiting.connect(func():
			if OS.get_cmdline_user_args().has("--material-debug"):
				print("FOOD_BASE_DETACH ",JSON.stringify({"item":item_id,"node":str(mesh_node.name),"instance":str(mesh_node.get_instance()),"base":str(mesh_node.mesh.get_rid()) if mesh_node.mesh!=null else "none","parent":str(model.name)}))
			mesh_node.mesh=null)
	return model

## Small cooked ingredients stay solid too; recipe icons are only used by the inventory UI.
static func solid_dish(item_id: String) -> Node3D:
	var icon: String = str(GameState.item(item_id).get("icon",item_id))
	var root := Node3D.new()
	root.name = "CookedPortion"
	root.set_meta("model_part",true)
	var cream := Color(.95,.87,.61)
	var green := Color(.43,.70,.26)
	var red := Color(.85,.25,.16)
	var gold := Color(.87,.61,.28)
	var brown := Color(.48,.27,.12)
	if (icon in FishArt.FIELDS or icon in FishArt.PADDY) and GameState.item(item_id).has("dish"):
		_field_plate(root,icon)
	elif icon in FishArt.VILLAGE and GameState.item(item_id).has("dish"):
		_village_plate(root,icon)
	elif icon == "dish_pickles":
		for index: int in 3:
			var at := Vector3((index-1)*.037,.012,index*.006)
			part(root,"Peel_%d"%index,"disk",Vector3(.07,.012,.07),at,green)
			part(root,"Flesh_%d"%index,"disk",Vector3(.056,.002,.056),at+Vector3.UP*.007,Color(.78,.88,.53))
	elif icon in ["dish_miso_soup","dish_crucian_soup","dish_corn_soup","dish_strawberry_jam"]:
		var liquid: Color = gold if icon=="dish_corn_soup" else (red if icon=="dish_strawberry_jam" else brown)
		part(root,"Soup","disk",Vector3(.12,.026,.12),Vector3(0,.013,0),liquid)
		for index: int in 3: part(root,"Garnish_%d"%index,"box",Vector3(.021,.012,.025),Vector3((index-1)*.025,.029,.013*(index%2)),green if icon!="dish_strawberry_jam" else red)
	elif icon=="dish_salad":
		for index: int in 4:
			part(root,"Cucumber_%d"%index,"disk",Vector3(.042,.01,.042),Vector3((index%2-.5)*.058,.008,(index/2-.5)*.047),green)
			part(root,"Tomato_%d"%index,"round",Vector3(.04,.028,.035),Vector3((index%2-.5)*.04,.024,(index/2-.5)*.04),red)
	elif icon in ["fest_dango","fest_candy_apple"]:
		if icon=="fest_dango":
			for index: int in 3: part(root,"Dango_%d"%index,"round",Vector3(.04,.04,.04),Vector3((index-1)*.043,.02,0),cream)
		else: part(root,"Apple","round",Vector3(.085,.085,.085),Vector3(0,.0425,0),red)
	elif icon=="dish_watermelon_slice":
		part(root,"Rind","box",Vector3(.13,.014,.065),Vector3(0,.007,0),green)
		part(root,"Melon","box",Vector3(.12,.04,.055),Vector3(0,.034,0),red)
	elif icon in ["cake_carrot","cake_shortcake"]:
		part(root,"Cake","box",Vector3(.11,.055,.085),Vector3(0,.0275,0),gold)
		part(root,"Icing","box",Vector3(.11,.012,.085),Vector3(0,.061,0),cream)
		part(root,"Topping","round",Vector3(.035,.025,.035),Vector3(0,.079,0),red if icon=="cake_shortcake" else gold)
	elif icon in ["bread_sunflower","bread_corn","bread_pumpkin"]:
		part(root,"Bread","round",Vector3(.12,.07,.09),Vector3(0,.035,0),gold)
		for index: int in 3: part(root,"Topping_%d"%index,"round",Vector3(.009,.006,.017),Vector3((index-1)*.025,.069,0),brown if icon=="bread_sunflower" else cream)
	elif icon in ["dish_trout_rice","dish_eel_rice"]:
		var trout := icon=="dish_trout_rice"
		part(root,"Rice","round",Vector3(.125,.038,.105),Vector3(0,.019,0),Color("ffedc3"))
		for piece: int in 3:
			var x := (piece-1)*.025
			var height := .038-.004*absf(x/.025)
			var slice := part(root,"Fillet_%d"%piece,"round",Vector3(.031,.015,.063-.006*piece),Vector3(x,height,0),Color("e7834e") if trout else Color("a94e21"))
			slice.rotation.y = .23
			var sear := part(root,"Sear_%d"%piece,"round",Vector3(.003,.002,.037),slice.position+Vector3(0,.007,0),Color("a13f22") if trout else Color("70331d"))
			sear.rotation.y = .23
		for tip: int in 3:
			var leaf := part(root,"Shiso_%d"%tip,"round",Vector3(.01,.006,.023),Vector3(-.01+.009*tip,.046,-.008),green)
			leaf.rotation.y = (tip-1)*.85
	elif icon=="dish_curry":
		part(root,"Rice","round",Vector3(.12,.032,.10),Vector3(0,.016,0),cream)
		part(root,"Topping","box",Vector3(.085,.022,.055),Vector3(.016,.04,0),gold)
	elif icon in ["dish_grilled_ayu","dish_carp_kanroni","dish_butter_bass"]:
		part(root,"Fish","round",Vector3(.12,.034,.045),Vector3(0,.017,0),gold if icon=="dish_butter_bass" else brown)
		var tail: MeshInstance3D = part(root,"Tail","box",Vector3(.035,.014,.035),Vector3(-.059,.016,0),brown)
		tail.rotation.y=PI/4
	elif icon in ["dish_kinpira","dish_radish_nimono","dish_korokke","dish_nasu_dengaku","dish_tempura","dish_pumpkin_nimono"]:
		var color: Color = cream if icon=="dish_radish_nimono" else (Color(.45,.28,.53) if icon=="dish_nasu_dengaku" else gold)
		for index: int in 3:
			var size: Vector3 = Vector3(.075,.012,.016) if icon=="dish_kinpira" else Vector3(.042,.034,.045)
			part(root,"Bite_%d"%index,"round",size,Vector3((index-1)*.035,size.y/2,index*.007),color)
	else:
		root.free()
		return null
	return root

static func part(root: Node3D, label: String, shape: String, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var piece := MeshInstance3D.new(); piece.name=label
	if shape=="disk":
		var mesh := CylinderMesh.new(); mesh.top_radius=size.x/2; mesh.bottom_radius=size.x/2; mesh.height=size.y; mesh.radial_segments=16; piece.mesh=mesh
	elif shape=="round":
		var mesh := SphereMesh.new(); mesh.radius=.5; mesh.height=1; mesh.radial_segments=16; mesh.rings=8; piece.mesh=mesh; piece.scale=size
	else:
		var mesh := BoxMesh.new(); mesh.size=size; piece.mesh=mesh
	piece.position=at; piece.material_override=LivingAction.matte(color); root.add_child(piece)
	return piece

static func _village_plate(node: Node3D, id: String) -> void:
	var leaf:=Color("6b9936")
	var cream:=Color("fff1cb")
	var gold:=Color("e29b46")
	var tomato:=Color("c84b29")
	var sear:=Color("9d4a23")
	var bed:=0.
	if id=="bamboo_rice":
		for side: int in [-1,1]:
			var base:=Vector3(side*.032,.033,0)
			part(node,"Cane%d"%side,"disk",Vector3(.061,.066,.061),base,leaf)
			part(node,"Ring%d"%side,"disk",Vector3(.064,.009,.064),base+Vector3.UP*.017,gold)
			part(node,"Rice%d"%side,"round",Vector3(.054,.016,.054),base+Vector3.UP*.033,cream)
		return
	if id in ["leaf_prawn","leaf_feast"]:
		part(node,"Leaf","round",Vector3(.16,.009,.108),Vector3.UP*.0045,leaf)
		part(node,"Vein","round",Vector3(.144,.003,.003),Vector3.UP*.009,leaf.lightened(.38))
		bed=.009
	if id=="mint_egg":
		part(node,"Omelette","round",Vector3(.132,.023,.114),Vector3.UP*.0115,Color("f8b729"))
		bed=.021
	elif id=="grass_fish":
		var crust:=Color("844429")
		part(node,"Skin","round",Vector3(.127,.031,.065),Vector3.UP*.0155,Color("bb6731"))
		part(node,"Head","round",Vector3(.039,.025,.042),Vector3(.047,.015,.001),Color("8e512e"))
		part(node,"Belly","round",Vector3(.085,.014,.021),Vector3(.001,.013,.024),Color("eda34e"))
		part(node,"Eye","round",Vector3(.012,.005,.012),Vector3(.051,.027,-.004),cream)
		part(node,"Pupil","round",Vector3(.007,.003,.007),Vector3(.052,.029,-.004),Color("2f211c"))
		part(node,"Mouth","round",Vector3(.009,.002,.018),Vector3(.064,.015,.003),crust)
		for side in [-1,1]:
			for n in 5:
				var ray:=part(node,"Tail%d_%d"%[side,n],"round",Vector3(.046,.004,.007),Vector3(-.068,.015,side*(.003+n*.002)),gold.darkened(.08*n))
				ray.rotation.y=side*(.13+n*.132)
			part(node,"Fin%d"%side,"round",Vector3(.037,.006,.013),Vector3(-.021,.014,side*.032),crust).rotation.y=side*.26
		for i in 3:
			var x:=(i-1)*.017
			var y:=.031-.001*i
			part(node,"Sear%d"%i,"round",Vector3(.006,.003,.03),Vector3(x,y-.002,.002),crust).rotation.y=.45
			part(node,"Score%d"%i,"round",Vector3(.003,.003,.024),Vector3(x+.001,y-.001,.002),gold).rotation.y=.45
		for i in 2:
			var x:=.027 if i else -.033
			part(node,"Tie%d"%i,"round",Vector3(.006,.031,.062),Vector3(x,.015,0),leaf.lightened(.18)).rotation.y=-.12
			part(node,"Knot%d"%i,"round",Vector3(.009,.006,.013),Vector3(x,.031,-.005),leaf).rotation.y=1.12
		return
	elif id in ["lime_prawn","leaf_prawn"]:
		for j in 3:
			for k in 6:
				var angle:=k*.69
				part(node,"Shrimp%d_%d"%[j,k],"round",Vector3(.02-k*.0016,.015,.022),Vector3((j-1)*.038+.016*sin(angle),bed+.008,.029*cos(angle)),Color("f1793e").lightened(.18*(k%2)))
			part(node,"Eye%d"%j,"round",Vector3(.004,.004,.004),Vector3((j-1)*.038,.014+bed,.032),Color("382819"))
			for side in [-1.,1.]:
				part(node,"Fan%d_%d"%[j,side],"round",Vector3(.009,.005,.021),Vector3((j-1)*.038-.008+side*.004,bed+.007,-.036),tomato).rotation.y=.48+side*.53
		if id=="lime_prawn":
			part(node,"Lime","disk",Vector3(.035,.008,.035),Vector3(.023,.018,-.018),leaf)
			part(node,"Juice","disk",Vector3(.03,.004,.03),Vector3(.023,.023,-.018),Color("d0dc55"))
			for i in 3:part(node,"Pith%d"%i,"box",Vector3(.001,.001,.029),Vector3(.023,.025,-.018),cream).rotation.y=i*PI/3.
		bed+=.016
	elif id=="grass_chicken":
		for j in 2:
			var z:=(j-.5)*.043
			part(node,"Stick%d"%j,"box",Vector3(.16,.004,.004),Vector3(0,.015,z),gold)
			for k in 4:part(node,"Chicken%d_%d"%[j,k],"round",Vector3(.033,.032,.035),Vector3((k-1.5)*.03,.016,z),gold if k%2 else sear)
		bed=.03
	else:
		if id=="leaf_feast":
			part(node,"Rice","round",Vector3(.071,.041,.076),Vector3(-.026,.028,0),cream)
		for j in 10:
			var x:=(.024 if id=="leaf_feast" else -.019)+.011*(j%5)
			part(node,"Chicken%d"%j,"round",Vector3(.013,.018,.052),Vector3(x,bed+.01+.011*(j/5),sin(j)*.014),gold.lightened(.16*(j%3))).rotation.y=sin(j)*.75
		bed+=.026
	for j in 7:
		var sprig:=part(node,"Herb%d"%j,"round",Vector3(.008,.005,.015),Vector3(.009*(j-3),bed+.002,.014*sin(j)),tomato if j%3==0 else leaf)
		sprig.rotation.y=j*1.38

static func _field_plate(node: Node3D,id: String) -> void:
	var green:=Color("71983a")
	var yellow:=Color("f7bd41")
	var brown:=Color("a65128")
	var cream:=Color("fff2cc")
	if id in ["tilapia_fire","lotus_lime"]:
		part(node,"Leaf","round",Vector3(.196,.009,.098),Vector3.UP*.004,green)
		var fish:=Node3D.new()
		node.add_child(fish)
		fish.position.y=.009
		_village_plate(fish,"grass_fish")
		if id=="lotus_lime":
			for i in 2:
				var p:=Vector3(-.024+i*.021,.047,-.008+i*.018)
				part(node,"Lime%d"%i,"disk",Vector3(.04,.007,.04),p,green)
				part(node,"Slice%d"%i,"disk",Vector3(.036,.002,.036),p+Vector3.UP*.004,Color("d6df58"))
				for k in 3:part(node,"Flesh%d_%d"%[i,k],"box",Vector3(.0017,.001,.034),p+Vector3.UP*.006,cream).rotation.y=k*PI/3.
		else:
			for i in 5:
				var a:=i*TAU/5.
				part(node,"Mint%d"%i,"round",Vector3(.015,.006,.038),Vector3(.035+.014*sin(a),.042,.016+.014*cos(a)),green.lightened(.055*i)).rotation.y=a
	elif id=="roast_egg":
		part(node,"Leaf","round",Vector3(.174,.012,.117),Vector3.UP*.006,green)
		for i in 2:
			var p:=Vector3((i-.5)*.058,.018,(i-.5)*.032)
			part(node,"Toast%d"%i,"round",Vector3(.062,.034,.082),p,brown).rotation.y=-.23
			part(node,"White%d"%i,"round",Vector3(.061,.012,.08),p+Vector3.UP*.016,cream).rotation.y=-.23
			part(node,"Yolk%d"%i,"round",Vector3(.035,.014,.042),p+Vector3.UP*.02,Color("f6931e"))
			for j in 3:part(node,"Chive%d_%d"%[i,j],"box",Vector3(.012,.003,.005),p+Vector3(sin(j)*.012,.025,-.026),green).rotation.y=j
	elif id=="corn_cakes":
		for i in 3:
			var p:=Vector3((i%2-.5)*.062 if i<2 else 0.,.009+(i/2)*.019,0.)
			part(node,"Toast%d"%i,"disk",Vector3(.061,.018,.061),p,brown)
			part(node,"Cake%d"%i,"round",Vector3(.065,.016,.065),p+Vector3.UP*.005,yellow)
			for j in 7:
				var a:=j*2.4
				part(node,"Corn%d_%d"%[i,j],"round",Vector3(.009,.006,.008),p+Vector3(.007*sqrt(j)*cos(a),.013,.007*sqrt(j)*sin(a)),cream)
	else:
		part(node,"Bowl","disk",Vector3(.124,.034,.124),Vector3.UP*.017,Color("76ae98"))
		if id=="loach_pot":
			part(node,"Stock","disk",Vector3(.113,.004,.113),Vector3.UP*.034,Color("ed872e"))
			for j in 2:
				for i in 8:
					part(node,"Loach%d_%d"%[j,i],"round",Vector3(.015,.011,.015),Vector3((i-3.5)*.01,.037,.014*sin(.77*i)+.027*(j-.5)),brown)
			for i in 7:
				var a:=i*TAU/7.
				part(node,"Herb%d"%i,"round",Vector3(.012,.007,.02),Vector3(.042*sin(a),.039,.042*cos(a)),green if i%2 else Color("cf482b")).rotation.y=a
		else:
			part(node,"Rice","round",Vector3(.112,.046,.112),Vector3.UP*.033,yellow)
			if id=="paddy_rice":
				part(node,"EggWhite","round",Vector3(.084,.013,.062),Vector3.UP*.059,cream)
				part(node,"Yolk","round",Vector3(.043,.022,.043),Vector3.UP*.067,Color("f49026"))
				for j in 3:
					var a:=j*TAU/3.
					part(node,"Mint%d"%j,"round",Vector3(.014,.005,.027),Vector3(sin(a)*.04,.064,cos(a)*.035),green).rotation.y=a
			for i in 34:
				var a:=i*2.4
				var p:=Vector3(.008*sqrt(i)*cos(a),.055-.00031*i,.008*sqrt(i)*sin(a))
				part(node,"Grain%d"%i,"round",Vector3(.009,.009,.016),p,green if i%4==0 else cream).rotation.y=a
