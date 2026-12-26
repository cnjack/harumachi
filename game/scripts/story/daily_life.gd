class_name DailyLife
extends RefCounted
## Persisted life-event facts. The player starts an event; mornings never play one.
const IDS := ["meal", "tea", "card"]
const DAYS := {"meal": 0, "tea": 1, "card": 2}
const TITLES := {"meal": "第一顿自己的饭", "tea": "春婆婆的麦茶", "card": "阿松的小纸牌"}


static func initialize(fresh: bool = false) -> void:
	var G := GameState
	if G.flags.get("daily_life", {}) is Dictionary and G.flags.get("daily_life", {}).get("version", 0) == 1:
		var data: Dictionary = G.flags.daily_life
		for key: String in ["version", "introduced_day", "last_major_day", "last_meal_day"]:
			if data.has(key): data[key] = int(data[key])
		for life_event: Dictionary in data.events.values():
			for key: String in ["deferred_day", "started_day", "completed_day", "choice", "temperature", "portions"]:
				if life_event.has(key): life_event[key] = int(life_event[key])
		if data.has("eaten"):
			for iid: String in data.eaten: data.eaten[iid] = int(data.eaten[iid])
		return
	var events: Dictionary = {}
	for id: String in IDS:
		events[id] = {"state": "pending", "deferred_day": -1, "started_day": -1, "completed_day": -1}
	G.flags["daily_life"] = {"version": 1, "introduced_day": G.day, "old_save": not fresh,
		"last_major_day": -1, "last_major_source": "", "events": events, "tracked": "", "followups": {}}


static func state() -> Dictionary:
	initialize()
	return GameState.flags.daily_life


static func event(id: String) -> Dictionary:
	return state().events.get(id, {})


static func done(id: String) -> bool:
	return str(event(id).get("state", "")) == "done"


static func quota_used() -> bool:
	return int(state().last_major_day) == GameState.day


static func available(id: String) -> bool:
	var G := GameState
	var e: Dictionary = event(id)
	if e.is_empty() or done(id) or G.qstate("Q00") != "done" or int(e.deferred_day) == G.day:
		return false
	if G.day < int(state().introduced_day) + int(DAYS.get(id, 0)):
		return false
	# Cooking follow-ups can continue; a resumed tea/chat still occupies today's scene.
	if str(e.state) == "in_progress":
		return id == "meal" or not quota_used() or str(state().last_major_source) == "life:" + id
	return not quota_used()


static func begin(id: String) -> bool:
	if not available(id):
		return false
	var e: Dictionary = event(id)
	if str(e.state) == "pending":
		e.state = "in_progress"
		e.started_day = GameState.day
		mark_major("life:" + id)
	elif id != "meal":
		mark_major("life:" + id)
	return true


static func defer(id: String) -> void:
	if not done(id):
		event(id).deferred_day = GameState.day
		if str(state().tracked) == id:
			state().tracked = ""
		GameState.state_changed.emit()


static func resume(id: String) -> bool:
	event(id).deferred_day = -1
	return available(id)


static func mark_major(source: String) -> void:
	state().last_major_day = GameState.day
	state().last_major_source = source
	GameState.state_changed.emit()


static func track(id: String) -> void:
	ResidentVisits.clear_tracking()
	SummerProjects.clear_tracking()
	state().tracked = id
	GameState.flags.erase("request_tracked")
	GameState.state_changed.emit()


static func clear_tracking() -> void:
	if GameState.flags.has("daily_life"):
		state().tracked = ""


static func title(id: String) -> String:
	return "今天给自己做饭" if id == "meal" and state().old_save else str(TITLES.get(id, "生活小事"))


static func hint(id: String, house_room: String = "") -> String:
	if id == "meal":
		if house_room == "bedroom":
			return "从卧室门到客厅，沿走廊去厨房；也可以先出门。"
		if house_room == "living":
			return "从客厅的门到走廊，左转进厨房。"
		if house_room in ["hall", "genkan"]:
			return "沿走廊向左，穿过织花门帘就是厨房。"
		if event(id).get("cooked", false):
			return "去厨房饭桌，吃一份或把饭团收好。"
		if event(id).get("parcel_claimed", false):
			return "在厨房灶台做「自家的饭团」，然后回饭桌。"
		return "看看厨房碗柜上的食材便笺；也可以先安顿。"
	if id == "tea":
		return "春婆婆在菜圃时，去育苗台旁的麦茶托盘看看。"
	return preload("res://scripts/world/shopkeeper_presence.gd").bakery_hint()


# Only the participant who finished a real portion gets a recollection.
# Use ordinary food IDs. Event batches, raw fish and held portions never qualify.
const FISH_DISHES := {
	"trout_rice": "那碗虹鳟炊饭，米粒里也有鱼的鲜味。我把锅底那一口留到最后才吃。",
	"grilled_ayu": "你带来的盐烤香鱼，鱼皮烤得脆脆的，和麦茶真搭。",
	"crucian_soup": "还记得那碗鲫鱼豆酱汤吗？喝完身上暖和了，我才去给花浇水。",
	"carp_kanroni": "那条鲤鱼炖得真入味。下回我也试着放一点糖。",
	"butter_bass": "你煎的湖鲈真香，连小桌边都留着黄油味。",
	"eel_rice": "上回那碗鳗鱼饭，酱汁渗到饭底了。那几口最香。"
}


static func can_share(iid: String) -> bool:
	var last: Dictionary = state().get("shared_fish", {})
	return done("tea") and (last.is_empty() or last.get("recalled",false)) and FISH_DISHES.has(iid) and GameState.unreserved_count(iid)>0


static func share_catch(iid: String, table: StoryNeighbourMeals) -> String:
	if not table.at_table() or not can_share(iid):
		return "这份先收好，等和春婆婆在小桌旁坐定再分。"
	if not GameState.remove_item(iid,1):
		return "手边已经没有这道菜了。"
	state()["shared_fish"] = {"who":"haru","item":iid,"day":GameState.day,"recalled":false}
	GameState.state_changed.emit()
	GameState.save_game()
	return ""


static func recollection(who: String) -> String:
	var last: Dictionary = state().get("shared_fish",{})
	if last.get("who","") != who or last.get("recalled",true) or int(last.day) >= GameState.day: return ""
	return str(FISH_DISHES.get(last.item,""))


static func memory(id: String) -> String:
	var e := event(id)
	if not done(id): return ""
	match id:
		"meal":
			var line := "回家做了两个饭团，趁热吃了一个，另一个包起来了。" if e.get("ate",false) else "回家做了两个饭团，把两份都包好了。"
			if state().has("last_fish_dish"): line += "\n后来吃了自己做的" + GameState.item_name(state().last_fish_dish) + "。"
			var sale: Dictionary = GameState.fishing.get("last_sale",{})
			if not sale.is_empty(): line += "\n上次卖了 %d 条%s，收到 %d 生活币。" % [int(sale.amount),GameState.item_name(sale.id),int(sale.coins)]
			return line
		"tea":
			var line := "在育苗台旁喝了杯%s麦茶，%s" % ["冰" if e.get("temperature",0)==0 else "常温","问春婆婆怎么帮忙种菜。" if e.get("help_intent",false) else "和春婆婆一起歇了一会儿。"]
			var meal: Dictionary = state().get("shared_fish",{})
			if not meal.is_empty():
				line += "\n第 %d 天，和春分了一份%s。" % [int(meal.day),GameState.item_name(meal.item)]
				if meal.recalled: line += "后来再见面，她还记得那一口。"
			return line
		"card":
			if e.get("main_market",false): return "和街坊们一起，在庭院办了小集市。"
			if e.get("helped_sign",false): return "帮阿松扶正了试吃的小纸牌。他把字写大了。"
			if e.get("tasted",false): return "尝了阿松切的小份菠萝包，外面脆脆的。"
			return "看了阿松的小纸牌，站着聊了一会儿。"
	return ""


static func claim_meal() -> String:
	var G := GameState
	var e: Dictionary = event("meal")
	if e.get("parcel_claimed", false):
		return "食材已经领过了，灶台和饭桌都还在。"
	if not begin("meal"):
		return "今天先忙别的也行，食材便笺会留着。"
	e.parcel_claimed = true
	G.add_item("home_meal_parcel", 1, true)
	G.recipes_known["first_home_onigiri"] = true
	track("meal")
	G.save_game()
	return ""


static func record_craft(rid: String) -> void:
	if rid != "first_home_onigiri":
		return
	var e: Dictionary = event("meal")
	e.cooked = true
	e.portions = 2
	GameState.state_changed.emit()
	GameState.save_game()


static func held(iid: String) -> int:
	return 2 if iid == "onigiri" and event("meal").get("cooked", false) and not done("meal") else 0


static func finish_meal(choice: int) -> String:
	var G := GameState
	var e: Dictionary = event("meal")
	if done("meal"):
		return "饭桌已经收好了。以后想吃，再做一点就行。"
	if not e.get("cooked", false) or G.count("onigiri") < 2:
		return "先在灶台做两份饭团；放进收纳箱的饭团也可以取回来。"
	if choice not in [0, 1]:
		return "先放着，改天再决定。"
	if choice == 0:
		G.remove_item("onigiri", 1)
		_note_food("onigiri")
	e.choice = choice
	e.ate = choice == 0
	e.packed = choice == 1
	G.recipes_known["plain_onigiri"] = true
	FoodPurpose.register_meal()
	G.recipes_known.erase("first_home_onigiri")
	_complete("meal")
	return ""


static func finish_tea(temperature: int, help_intent: bool) -> String:
	if done("tea"):
		return ""
	if str(event("tea").state) != "in_progress" or temperature not in [0, 1]:
		return "春婆婆有空的时候，再一起喝一杯。"
	event("tea").temperature = temperature
	event("tea").drank = true
	event("tea").help_intent = help_intent
	_complete("tea")
	return ""


static func is_weekend_stall() -> bool:
	var G := GameState
	return G.weekday() == G.SATURDAY and G.minute >= G.MARKET_OPEN and G.minute < G.MARKET_CLOSE


static func claim_tasting() -> String:
	var G := GameState
	var e: Dictionary = event("card")
	if str(e.state) != "in_progress":
		return "先和阿松聊聊这张纸牌。"
	if not e.get("sample_claimed", false):
		e.sample_claimed = true
		G.add_item("life_bread_sample", 1, true)
		G.save_game()
	return ""


static func finish_card(choice: int) -> String:
	var G := GameState
	var e: Dictionary = event("card")
	if done("card"):
		return ""
	if str(e.state) != "in_progress" or choice not in [0, 1, 2]:
		return "下次路过，纸牌还在这儿。"
	if choice == 1:
		if not G.has("life_bread_sample"):
			return "试吃的那一小份，阿松还没拿出来。"
		G.remove_item("life_bread_sample", 1)
		e.tasted = true
	else:
		# A reserved sample never becomes an unrelated reward after choosing a different action.
		if G.has("life_bread_sample"):
			G.remove_item("life_bread_sample", 1)
	e.helped_sign = choice == 0
	e.choice = choice
	e.weekend_stall = is_weekend_stall()
	_complete("card")
	return ""


static func record_market() -> void:
	var G := GameState
	if G.qstate("Q05") != "done" or not G.flags.get("ended", false):
		return
	mark_major("Q05")
	if not done("card") and G.day >= int(state().introduced_day) + 2:
		if G.has("life_bread_sample"):
			G.remove_item("life_bread_sample", 1)
		event("card").main_market = true
		event("card").choice = 3
		_complete("card", false)


static func edible(iid: String) -> bool:
	return GameState.item(iid).has("dish") or iid in ["onigiri", "melon_pan", "candy_apple"]


static func eat_food(iid: String,together: bool=false) -> String:
	var G := GameState
	if not edible(iid) or G.unreserved_count(iid) < 1:
		return "这份已经预留，或者还没做好。先留着它。"
	G.remove_item(iid, 1)
	if FISH_DISHES.has(iid): state()["last_fish_dish"] = iid
	SummerProjects.record_eaten(iid)
	SummerGathering.record_eaten(iid)
	FoodPurpose.record_eaten(iid,together)
	NeighbourMeals.record_eaten(iid,together)
	_note_food(iid)
	G.state_changed.emit()
	G.save_game()
	return ""


static func _note_food(iid: String) -> void:
	var eaten: Dictionary = state().get("eaten", {})
	eaten[iid] = int(eaten.get(iid, 0)) + 1
	state().eaten = eaten
	state().last_meal_day = GameState.day
	GameState.daily["meals"] = int(GameState.daily.get("meals", 0)) + 1


static func _complete(id: String, save_now: bool = true) -> void:
	event(id).state = "done"
	event(id).completed_day = GameState.day
	if str(state().tracked) == id:
		state().tracked = ""
	GameState.state_changed.emit()
	if save_now:
		GameState.save_game()
