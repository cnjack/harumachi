class_name FishingSession
extends RefCounted
## The same state machine drives keyboard play, demonstrations and regressions.
enum State { READY, CAST, WAIT, BITE, REEL, LANDED, MISSED, CLOSED }
const BITE_WINDOW := 3.6
const TRACKING_GRACE := .35
const LINE_BREAK_DELAY := 1.6
var state := State.READY
var spot := ""
var timer := 0.0
var wait_seconds := 3.0
var reel_progress := 0.0
var tension := .28
var danger := 0.0
var difficulty := .3
var ticket := -1
var result: Dictionary = {}
var message := "按 E / 空格抛竿"
var _mistakes := 0.0
var cursor := .5
var fish_position := .5
var track_width := .26
var behaviour := "steady"
var control_quality := 0.0
var _tracked_time := 0.0
var _reel_time := 0.0
var _velocity := 0.0
var _off_track_time := 0.0
var lure: String="fishing_bait"
var method:=0
var derby: FishDerby
var scorecard: Dictionary={}
var splash:=Vector2.ZERO
var aiming:=false
var aim_time:=0.
var accuracy:=0.
var assigned:=false
var cast_error:=""
var aim_target:=.69
var safety_net:=false
var saved_line:=false
var saved_at:=-10.

func between_casts() -> bool:
	return state in [State.READY,State.LANDED,State.MISSED]

func bite_window() -> float:
	return BITE_WINDOW+(1. if FieldOrders.installed("float") else 0.)

func focus_radius() -> float:
	return .132 if FieldOrders.installed("float") else .08

func aim_position() -> float:
	return .5+.48*sin(aim_time*3.25-PI*.5)

func toggle_derby() -> void:
	if not between_casts():return
	cast_error=""
	if derby:
		derby=null
		return
	aiming=false
	if FishDerby.entries(spot).size()>=FishDerby.LIMIT:
		cast_error="这个钓点比过三竿了。明天再试，或现在普通垂钓。"
		return
	var visit:=FishDerby.new(spot,lure,method)
	if visit.schools.is_empty():
		cast_error="这一刻没有鱼影。看看田园手记的出没时段。"
		return
	derby=visit

func toggle_aim() -> void:
	if not between_casts():return
	derby=null
	cast_error=""
	aiming=not aiming
	aim_target=.27+.46*fmod(GameState.day*.33+int(GameState.fishing.casts)*.47,1.)
	aim_time=0.
	message="准星进圈就抛竿" if aiming else "按 E / 空格抛竿"

func select_bait(index: int) -> void:
	if not between_casts() or index<0 or index>=FieldTackle.BAITS.size():return
	derby=null
	lure=FieldTackle.BAITS[index]
	cast_error=""
	message="按 E / 空格抛竿"

func switch_method() -> void:
	if not between_casts():return
	derby=null
	method=(method+1)%3
	cast_error=""
	message="按 E / 空格抛竿"

func assign(net: bool) -> Dictionary:
	if state!=State.LANDED or assigned or aiming or derby!=null:return {"error":"这一竿已经处理过了。"}
	var answer:=GameState.assign_catch(ticket,net)
	if not answer.has("error"):
		assigned=true
		result["disposition"]=str(answer.message)
	return answer

func tracking() -> bool:
	return absf(cursor-fish_position)<track_width*.5

func suggested_hold() -> bool:
	return cursor+_velocity*.08<fish_position and tension<.84

func _init(spot_id: String = "fish_river") -> void:
	spot=spot_id
	lure=FieldTackle.bait()
	method=FieldTackle.method()

func tap(roll: float = -1.0, length_roll: float = -1.0) -> void:
	if state in [State.READY,State.LANDED,State.MISSED]:
		cast_error=""
		accuracy=clampf(1.-absf(aim_position()-aim_target)*.2/focus_radius(),0.,1.) if aiming else 0.
		aiming=false
		if derby:accuracy=derby.prediction().accuracy
		var start:=GameState.begin_fishing(spot,roll,length_roll,lure,method,accuracy,derby)
		if start.has("error"):
			cast_error=str(start.error)
			message=cast_error
			return
		scorecard={}
		splash=derby.cursor/FishDerby.SIZE-Vector2(.5,.5) if derby else Vector2.ZERO
		var contest:=derby!=null
		derby=null
		ticket=int(start.ticket);difficulty=float(start.difficulty);behaviour=str(start.get("behaviour","steady"));track_width=lerpf(.40,.28,difficulty)
		track_width+=FieldTackle.benefit(lure,method,accuracy)
		assigned=false
		safety_net=WaterStamps.count()==WaterStamps.TOUR.size()
		saved_line=false
		saved_at=-10.
		state=State.CAST;timer=0.0;reel_progress=0.0;tension=.28;danger=0.0;_mistakes=0.0;result={}
		cursor=.5;fish_position=.5;_velocity=0.0;_tracked_time=0.0;_reel_time=0.0;control_quality=0.0;_off_track_time=0.0
		wait_seconds=randf_range(2.2,4.8)*(.72 if method==1 else 1.)
		message="正中涟漪！更容易稳住鱼影。" if accuracy>=.8 else "抛下鱼饵……"
		if contest:message="落在鱼群里了！留意浮漂。" if accuracy>=.8 else "偏了一点，试试附近的鱼。"
	elif state==State.BITE:
		state=State.REEL;timer=0.0
		message="按住收线；张力偏高时松开，让鱼缓一缓"
	elif state in [State.CAST,State.WAIT]:
		message="再等一等，浮漂还没沉下去"

func step(delta: float, held: bool) -> void:
	if delta<=0.0:return
	var dt := minf(delta,.10)
	timer+=dt
	if aiming:aim_time+=dt
	if derby:derby.step(dt)
	match state:
		State.CAST:
			if timer>=FishDerby.FLIGHT:
				state=State.WAIT;timer=0.0;message="静静等鱼咬钩，留意浮漂"
		State.WAIT:
			if timer>=wait_seconds:
				state=State.BITE;timer=0.0;message="咬钩了！现在点 E / 空格！"
		State.BITE:
			if timer>bite_window():_miss("鱼游开了。下一次看到浮漂下沉时再收线")
		State.REEL:
			_reel_time+=dt
			var speed:=1.35+difficulty*1.7
			var wave:=sin(timer*speed)*.18+sin(timer*speed*.57+1.4)*.07
			if behaviour=="dart":wave+=sin(timer*speed*1.85)*.065
			elif behaviour=="dive":wave+=sin(timer*.85)*.10
			elif behaviour=="flick":wave-=.095*pow(maxf(0.,sin(timer*4.1)),4.)
			elif behaviour=="circle":wave=.236*sin(timer*1.72)+.058*sin(timer*3.44)
			elif behaviour=="burrow":wave=.152*sin(timer*2.3)-.151*pow(maxf(0.,sin(timer*3.6)),3.)
			elif behaviour=="swerve":wave=.205*sin(timer*2.8)*cos(timer*.45)+.079*sin(timer*6.1)
			fish_position=clampf(.5+wave,.12,.88)
			_velocity=move_toward(_velocity,.60 if held else -.60,dt*3.6)
			cursor=clampf(cursor+_velocity*dt,.04,.96)
			if cursor<=.04 or cursor>=.96:_velocity=0.0
			var on_fish:=tracking()
			var strain: float=(.12+difficulty*.08) if held else -.28
			tension=clampf(tension+dt*(strain+.03*sin(timer*speed)),0.0,1.0)
			if on_fish and tension<.88:
				_off_track_time=0.0
				_tracked_time+=dt
				reel_progress+=dt*lerpf(.23,.17,difficulty)
			else:
				_off_track_time+=dt
				# Keep a short slip recoverable; only actual tracking earns progress or quality.
				if _off_track_time>TRACKING_GRACE or tension>=.88:
					reel_progress=maxf(0.0,reel_progress-dt*(.025+difficulty*.02))
				_mistakes+=dt*.10
			control_quality=_tracked_time/maxf(.01,_reel_time)
			if tension>.92:
				danger+=dt;_mistakes+=dt;message="松开"
			else:
				danger=maxf(0.0,danger-dt*1.2)
				message="跟住鱼影" if not on_fish else "稳住！"
			if danger>LINE_BREAK_DELAY and safety_net and not saved_line:
				danger=0.
				tension=.36
				saved_line=true
				saved_at=timer
			elif danger>LINE_BREAK_DELAY:_miss("鱼线断了")
			elif reel_progress>=1.0:
				result=GameState.land_fish(ticket,control_quality)
				scorecard=result.get("derby",{})
				if result.has("error"):_miss(str(result.error))
				else:
					state=State.LANDED;timer=0.0;message="%s · %.1f cm" % [GameState.item_name(str(result.fish)),float(result.cm)]
			elif timer>38.0:_miss("鱼游回了深水")
			if timer-saved_at<1.55 and state==State.REEL:message="抄网接住了！松一松再收"

func _miss(reason: String) -> void:
	var receipt:=GameState.cancel_fishing(ticket)
	if not receipt.is_empty():scorecard=receipt
	state=State.MISSED;message=reason;timer=0.0

func close() -> void:
	derby=null
	GameState.cancel_fishing(ticket)
	aiming=false
	state=State.CLOSED
