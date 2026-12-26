extends RefCounted
## Workplaces are NPC schedule state, not a side effect of entering a room.
const ROOMS := {"ren": "bakery", "kazuko": "store"}

static func room_for(who: String) -> String:
	return str(ROOMS.get(who, ""))

static func working_room(who: String) -> String:
	var kind: String = room_for(who)
	if kind.is_empty() or GameState.shop_closed_reason(kind) != "": return ""
	# A dry-day errand is still an errand during opening hours. Only the
	# workplace entry in the outdoor schedule maps to the actual counter.
	return _at_counter(who,GameState.weekday(),GameState.weather,GameState.hour())

static func _at_counter(who: String, weekday: int, weather: String, at_hour: float) -> String:
	var routine: Array = Layout.daily_schedule(who,weekday,weather)
	var entry: Array = []
	for candidate: Array in routine:
		if at_hour >= float(candidate[0]): entry = candidate
	if entry.size() < 3 or str(entry[1]) != "town": return ""
	var goal: Vector3 = entry[2]
	return room_for(who) if goal.distance_to(Layout.NPC[who].prep) < .1 else ""

static func bakery_hint() -> String:
	if working_room("ren") == "bakery":
		return "阿松在店里。从面包店正门进去，看看柜台旁的小纸牌。"
	var shop := GameState.shop("bakery")
	for ahead: int in 8:
		var weekday := GameState.weekday(GameState.day+ahead)
		if weekday == int(shop.closed_weekday): continue
		var weather := GameState.weather if ahead == 0 else "sunny"
		for entry: Array in Layout.daily_schedule("ren",weekday,weather):
			var start := maxf(float(entry[0]),float(shop.open))
			if start >= float(shop.close) or (ahead == 0 and start <= GameState.hour()): continue
			if _at_counter("ren",weekday,weather,start) == "bakery":
				var day := "今天" if ahead == 0 else ("明天" if ahead == 1 else GameState.weekday_name(GameState.day+ahead))
				return "阿松这会儿不在柜台。%s %02d:%02d 后可以进面包店找他，也可以改天来。" % [day,int(start),roundi(fmod(start,1.)*60)]
	return "等阿松回到面包店，再去柜台看看小纸牌。"

static func present(main: Node, kind: String) -> bool:
	var who: String = "ren" if kind == "bakery" else "kazuko" if kind == "store" else ""
	if who.is_empty() or not main.npcs.has(who): return false
	var actor: NPC = main.npcs[who]
	return not actor.home and InteriorBuilder.at(actor.global_position) == kind

static func show_in_room(actor: NPC, visible_here: bool) -> void:
	# NPCs are children of Main, not of the room that WorldBuilder hides.
	# Hide their label and interaction body with that room as well.
	actor.visible = visible_here
	actor.talk.radius = 2.3 if visible_here else 0.0
	actor.body.collision_layer = WorldBuilder.L_ACTORS if visible_here else 0
