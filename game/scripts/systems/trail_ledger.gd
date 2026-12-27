class_name TrailLedger
extends RefCounted
## Saved with the normal inventory and flags, including partially filled cups.
const FILL_SECONDS:=12.
const PRICE:=36
const REWARD:=32


static func book() -> Dictionary:
	if not GameState.flags.has("cloud_trail"):
		GameState.flags.cloud_trail={"cups":{}, "seen":{}}
	return GameState.flags.cloud_trail


static func cup(index: int) -> Dictionary:
	var state: Dictionary=GameState.flags.get("cloud_trail",{})
	return state.get("cups",{}).get(str(index),{})


static func fill(index: int) -> float:
	var data:=cup(index)
	if data.is_empty() or data.has("collected"):return 0.
	return clampf((GameState.play_time-float(data.started))/FILL_SECONDS,0.,1.)


static func stage(index: int) -> String:
	var data:=cup(index)
	if data.is_empty():return "empty"
	if data.has("collected"):return "spent" if int(data.collected)==GameState.day else "empty"
	return "ready" if fill(index)>=1 else "filling"


static func tap(index: int) -> String:
	if index<0 or index>=CloudTrail.TAPS.size():return "invalid"
	match stage(index):
		"empty":
			book().cups[str(index)]={"started":GameState.play_time}
			GameState.state_changed.emit()
			return "started"
		"ready":
			if not GameState.can_add("raw_latex"):return "full"
			var data:=cup(index)
			data.collected=GameState.day
			if not GameState.add_item("raw_latex",1,true):
				data.erase("collected")
				return "full"
			return "taken"
	return stage(index)


static func deliver() -> int:
	var amount:=GameState.count("raw_latex")
	if amount<=0 or not GameState.remove_item("raw_latex",amount):return 0
	var state:=book()
	state.delivered=int(state.get("delivered",0))+amount
	GameState.earn(amount*PRICE,"交售乳胶")
	return amount*PRICE


static func record(key: String, score: int) -> int:
	var state:=book()
	state[key+"_best"]=maxi(score,int(state.get(key+"_best",0)))
	state[key+"_plays"]=int(state.get(key+"_plays",0))+1
	var earned:=0
	if key=="fire" and score>=3 and int(state.get("grill_day",-1))!=GameState.day:
		state.grill_day=GameState.day
		earned=REWARD
		GameState.earn(earned,"烧烤摊帮工")
	GameState.state_changed.emit()
	return earned


static func prompt(id: String) -> String:
	if id.begins_with("trail_tap_"):
		var i:=int(id.right(1))
		match stage(i):
			"ready":return "收一碗乳胶"
			"filling":return "乳胶滴入碗中 · 还要 %d 秒"%ceili((1.-fill(i))*FILL_SECONDS)
			"spent":return "已收胶 · 明天再来"
		return "橡胶树 · 接一碗乳胶"
	return {"trail_fire":"炭火烧烤 · 帮工或自带食材","trail_garden":"翻阅引种园手册",
		"trail_depot":"林边收胶点 · 每碗 %d 生活币"%PRICE, "trail_watch":"隔栏观察林间动物",
		"trail_dance":"跟阿妍学哈尼族竹竿舞","trail_temple":"山寺石阶 · 看山听风",
		"trail_tower":"绕塔赏花 · 看金色塔刹","trail_vista":"望山台 · 回望塔院",
		"trail_hall":"云岭山寺 · 细看殿内陈设"}.get(id,"")
