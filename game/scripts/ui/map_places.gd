class_name MapPlaces
extends RefCounted
## Symbolic landmarks; positions are the same metres as the world interactions.
const TOWN := [
	{"id":"mountain_exit","name":"云岭山口","icon":"tree","at":Vector2(19.7,84),"info":"穿过寨南民居上山，沿途有烧烤摊、橡胶林和竹竿舞"},
	{"id":"residential","name":"寨南民居","icon":"home","at":Vector2(19.7,57),"info":"岩伯家须先接受邀请；其他未具名民居没有来访约定，门前有明确门牌"},
	{"id":"bus","name":"榕湾公交站","icon":"exit","at":Vector2(-43,-6.2),"info":"榕湾的乡间公交"},
	{"id":"home","name":"奶奶的家","icon":"home","at":Vector2(21.8,5.9),"info":"门前有香茅和薄荷。厨房有八道榕湾风味和七道田园小菜"},
	{"id":"store","name":"榕湾小卖部","icon":"store","at":Vector2(-36,-14.9),"info":"购买种子、出售作物和鲜鱼"},
	{"id":"bakery","name":"阿松的面包店","icon":"bakery","at":Vector2(-23.12,-14.9),"info":"面包、烘焙与街坊三明治"},
	{"id":"florist","name":"缅桂花坊","icon":"florist","at":Vector2(-12,-14.9),"info":"花束与盆栽"},
	{"id":"zakka","name":"竹街杂货","icon":"book","at":Vector2(0,-14.9),"info":"旧书与生活杂货"},
	{"id":"post","name":"榕湾邮局","icon":"post","at":Vector2(12.5,-16.5),"info":"沿石板主街往东"},
	{"id":"hall","name":"村活动室","icon":"hall","at":Vector2(-23.2,-6),"info":"委托与夜市准备"},
	{"id":"courtyard","name":"榕树庭院","icon":"tree","at":Vector2(-3.0,1.0),"info":"街坊休息与周末集市"},
	{"id":"farm_exit","name":"河边农园","icon":"exit","at":Vector2(44.3,-11),"info":"东侧小路，通向榕湾河与镜波湖"},
]
static func region_for(main: Node) -> String:
	if main.world.region=="town" and not main.in_room and CloudTrail.on_hill(main.player.global_position):
		return "mountain"
	return str(main.world.region)


static func places(region: String) -> Array[Dictionary]:
	var out: Array[Dictionary]=[]
	if region=="mountain":
		for stop: Dictionary in CloudTrail.STOPS:out.append(stop.duplicate())
	elif region=="town":
		for place: Dictionary in TOWN:out.append(place.duplicate())
		for key: String in VillageTeam.POINTS:
			var point: Array=VillageTeam.POINTS[key]
			out.append({"id":key,"name":point[1],"icon":"store" if key=="team_desk" else ("hen" if key=="team_pen" else "farm"),"at":point[0],"info":point[2]})
		var garden:=TerraceGarden.position(4)
		out.append({"id":"plot_bed4","name":"荷塘菜园","icon":"farm","at":Vector2(garden.x,garden.z),"info":"靠近按 E，领种子盒。按 G 查六畦菜、接竹渠和晒种子。"})
		out.append({"id":"paddy_board","name":"稻花田","icon":"paddy_duck","at":RicePaddy.BOARD,"info":"一份米换秧，田沟放鱼。引水后可以带小鸭巡田。"})
		out.append({"id":"field_crate","name":"收菜亭","icon":"store","at":FieldOrders.STALL,"info":"一天送一篮蔬菜、鱼虾、鸡蛋或热菜。凑齐材料可以做农具。"})
		out.append({"id":"net_board","name":"荷塘网箱","icon":"fish","at":PondNets.BANK,"info":"放入刚钓到的鱼虾，每天喂食清网，养大后收二至三份。"})
		for id: String in VillageFood.TITLE:
			var patch: Array=VillageFood.PATCHES[id]
			out.append({"id":id,"name":VillageFood.TITLE[id],"icon":"farm","at":patch[1],"info":VillageFood.prompt(id)})
		for id: String in VillageFood.all_spots():
			var spot:=LakesideLayout.spot(id)
			out.append({"id":id,"name":spot.name,"icon":"fish","at":spot.stand,"info":GameState.spot_fish_hint(id)+" · 首次免费借竿"})
		for id: String in ["home_haru","home_mio","home_tanaka","library"]:
			var spec: Dictionary=ResidentPlaces.SPECS[id]
			var doorway: Vector3=spec.exit
			out.append({"id":id,"name":spec.name,"icon":"book" if id=="library" else "home","at":Vector2(doorway.x,doorway.z),"info":"阅览、旧地图与邻里记录" if id=="library" else "先接受主人的邀请；门边标明拜访时间"})
	else:
		out.append({"id":"plots","name":"河边菜园","icon":"farm","at":Vector2(0,-4),"info":"种植、浇水与收获"})
		out.append({"id":"supplies","name":"水岸补给","icon":"store","at":LakesideLayout.SUPPLIES,"info":"买鱼饵、卖鲜鱼"})
		out.append({"id":"town_exit","name":"返回榕湾","icon":"exit","at":Vector2(-27.6,.3),"info":"西侧上坡小路"})
		out.append({"id":"toolshed","name":"岩伯的工具屋","icon":"hall","at":Vector2(-8.7,-6.2),"info":"侧门进工作屋；原种子铺仍在正门"})
		for spot_id: String in LakesideLayout.SPOTS:
			var spec: Dictionary=LakesideLayout.SPOTS[spot_id]
			out.append({"id":spot_id,"name":spec.name,"icon":"fish","at":spec.stand,"info":GameState.spot_fish_hint(spot_id)})
	for place: Dictionary in out:
		place["region"]=region
		if region!="farm":
			var here: Vector2=place.at
			var why:=VillageTeam.locked(Vector3(here.x,0,here.y))
			if why!="":
				place.locked=true
				place.info=why
	return out

static func world_position(place: Dictionary) -> Vector3:
	var at: Vector2=place.at
	if place.region=="mountain":return CloudTrail.at(at.x,at.y)
	return Vector3(at.x,0,at.y)+(FarmBuilder.ORIGIN if place.region=="farm" else Vector3.ZERO)

static func navigation_target(main: Node) -> Dictionary:
	var selected: Dictionary=main.ui.map_destination
	if not selected.is_empty():return selected.duplicate()
	var quest: Variant=main.story.marker_target()
	if quest is Vector3:
		var world_at: Vector3=main.story.outdoor_marker(quest)
		var farm: bool=world_at.x>600 and world_at.x<1000
		var local_at: Vector3=world_at-FarmBuilder.ORIGIN if farm else world_at
		return {"id":"objective","name":"当前委托","icon":"quest","region":"farm" if farm else "town","at":Vector2(local_at.x,local_at.z)}
	return {}

static func next_target(main: Node) -> Dictionary:
	var target: Dictionary=navigation_target(main)
	var region:=region_for(main)
	if not target.is_empty() and target.region!=region:
		var exit_id: String="town_exit" if region=="farm" else "farm_exit"
		if region=="mountain":exit_id="trail_back"
		elif region=="town" and target.region=="mountain":exit_id="mountain_exit"
		for place: Dictionary in places(region):
			if place.id==exit_id:
				place["info"]="先去这里，再前往"+str(target.name)
				return place
	return target
