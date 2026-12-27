class_name TrailVisit
extends CanvasLayer
## Move the camera to the actual object under the player's hand. No separate copy
## of the mountain, the wildlife, the cooking state or the partially filled cups.
signal finished
const IVORY:=Color("fff3d4")
const GREEN:=Color("18574c")
const INK:=Color("123a36f2")
const FIRE:=Color("8b3b25")
const GOLD:=Color("ffcb61")
const STEPS:=[-1,1,-1,-1,1,-1,1,1]
const GUIDE:=[
	["猴面包树","树干那么粗，枝头却像一把撑开的小伞。这是引种园里的外来客。",Vector3(16.8,6.6,105.2),Vector3(9,6.55,97.6),59.],
	["鸡蛋花","花瓣外白内黄。落下来的花，正好铺在多肉花床旁边。",Vector3(20.3,4.53,100.21),Vector3(15.7,4.35,96.4),46.],
	["石莲花与条纹十二卷","一边的叶片抱成莲座，一边的尖叶上有一圈圈白纹。",Vector3(14.5,3.62,100.75),Vector3(14.28,2.45,99.13),38.],
	["虹之玉与玉树","红尖的圆叶挨在一起，旁边那株小树长着厚厚的椭圆叶。",Vector3(12.7,3.69,100.85),Vector3(12.44,2.56,99.08),35.],
	["仙人球与仙人掌","引种园的两种刺客，一种开红花，一种开黄花。",Vector3(11.15,3.34,101.4),Vector3(10.28,2.79,99.09),38.],
	["兰花","园子边留下了一小片树荫，兰花从树下探出头来。",Vector3(13.2,3.21,101.45),Vector3(12.85,2.69,102.59),43.],
	["椰树与棕榈","山口两边，一株的叶子像羽毛，一株的叶子像扇子。",Vector3(19.6,6.5,102),Vector3(19.8,5.80,90),56.],
	["望天树与铁力木","抬头看山路。一边是拔得很高的望天树，近处是冠幅宽大的铁力木。",Vector3(15.,8.6,98.2),Vector3(28.8,16.6,115),61.],
	["橡胶树","一排排胶树下面挂着陶碗，收好的乳胶可以送到林边的收胶点。",Vector3(19,11.78,119.5),Vector3(12.3,12.19,125),56.],
	["竹子和茶树","一垄垄是修剪过的茶树。竹丛后面传来合竿声，茶坪就在前面。",Vector3(14,18.42,150.5),Vector3(13,17.7,158),49.],
]
const NOTES:=[
	["亚洲象","长鼻在草叶间来回探寻。远远看着就好，别走进它的路。"],
	["猕猴","它在地上找吃的。把手里的烤串收起来，让它自己觅食。"],
	["赤麂","小鹿抬了抬耳朵。轻一点，等它自己探出头来。"],
]
var host: Story
var hill: Mountain
var id: String
var camera: Camera3D
var original: Camera3D
var active:=false
var previous_pause:=false
var old_player:=true
var old_ui:=true
var caption: Label
var detail: Label
var tally: Label
var hints: Label
var bar: Control
var keys:= {}
var state: String
var page:=0
var index:=0
var timer:=0.
var progress:=0.
var points:=0
var answer:=0
var slow:=false
var turn_age:=0.
var dish_index:=0
var cooking: Node3D
var cook_height:=0.
var flips:=0.
var feedback:=""
var _last_pulse:=-1
var _previous_cup:=""


func begin(owner_story: Story, place: String) -> void:
	name="TrailVisit"
	layer=38
	host=owner_story
	hill=host.world.mountain
	id=place.trim_prefix("trail_")
	if id in ["tower","vista"]:
		page=6 if id=="tower" else 7
		id="temple"
	if id=="hall":
		id="temple"
		page=2
	previous_pause=GameState.clock_paused
	old_player=host.player.visible
	old_ui=host.ui.visible
	GameState.clock_paused=true
	GameState.lock_input("cloud_trail")
	host.ui.hide()
	host.player.hide()
	original=get_viewport().get_camera_3d()
	camera=Camera3D.new()
	hill.add_child(camera)
	camera.near=.045
	camera.far=LandscapeCoverage.FAR
	camera.make_current()
	active=true
	_interface()
	if id.begins_with("tap_"):
		index=int(id.right(1))
		id="tap"
	match id:
		"fire","dance":_intro()
		"garden","watch","temple":_read()
		"tap":
			var at: Vector3=hill.taps[index].tree.global_position
			_aim(at+Vector3(1.27,1.31,-.54),at+Vector3(.255,1.105,-.06),40.)
			_cup()
		"depot":
			_aim(CloudTrail.at(14.85,113.6,2.23),CloudTrail.at(13.03,116,.89),42.)
			state="depot"
			var n:=GameState.count("raw_latex")
			_header("林边收胶点","每碗 %d 生活币"%TrailLedger.PRICE)
			detail.text="今天带来了 %d 碗天然乳胶，可以换 %d 生活币。"%[n,n*TrailLedger.PRICE] if n else "沿路上坡，找挂着陶碗的橡胶树。等树液滴满，再送到这里。"
			_options({KEY_E:"交售全部   E"} if n else {KEY_ESCAPE:"去橡胶林   Esc"})


func _aim(from: Vector3,to: Vector3,fov: float) -> void:
	camera.global_position=from
	camera.look_at(to)
	camera.fov=fov
	camera.reset_physics_interpolation()


func _panel(parent: Control, color: Color, pad: int) -> PanelContainer:
	var card:=PanelContainer.new()
	card.add_theme_stylebox_override("panel",UITheme.box(color,Color("fff3d44a"),2,20,pad))
	parent.add_child(card)
	return card


func _button(key: int) -> Button:
	var b:=Button.new()
	b.focus_mode=Control.FOCUS_NONE
	b.custom_minimum_size=Vector2(189,57)
	UIKitComponents.style_button(b,"secondary",true)
	b.add_theme_font_size_override("font_size",25)
	b.pressed.connect(action.bind(key))
	return b


func _interface() -> void:
	var root:=Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme=UITheme.make()
	add_child(root)
	var tag:=_panel(root,FIRE if id=="fire" else GREEN,15)
	tag.position=Vector2(51,39)
	var top:=HBoxContainer.new()
	top.add_theme_constant_override("separation",26)
	tag.add_child(top)
	caption=UITheme.label("",36,IVORY)
	tally=UITheme.label("",24,GOLD)
	top.add_child(caption)
	top.add_child(tally)
	var close:=_button(KEY_ESCAPE)
	close.text="返回   Esc"
	root.add_child(close)
	close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close.offset_left=-250
	close.offset_top=43
	close.offset_right=-55
	close.offset_bottom=103
	var dock:=CenterContainer.new()
	root.add_child(dock)
	dock.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dock.offset_left=-792
	dock.offset_right=792
	dock.offset_top=-255
	dock.offset_bottom=-24
	var card:=_panel(dock,INK,21)
	var col:=VBoxContainer.new()
	col.add_theme_constant_override("separation",10)
	card.add_child(col)
	detail=UITheme.label("",30,IVORY)
	detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(detail)
	hints=UITheme.label("",23,GOLD)
	hints.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(hints)
	bar=Control.new()
	bar.custom_minimum_size=Vector2(856.,36.)
	bar.draw.connect(_meter)
	col.add_child(bar)
	var row:=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",14)
	col.add_child(row)
	for key in [KEY_A,KEY_D,KEY_SPACE,KEY_E,KEY_R,KEY_ESCAPE]:
		keys[key]=_button(key)
		row.add_child(keys[key])


func _header(title: String, note: String) -> void:
	caption.text="  "+title
	tally.text=note+"   "


func _options(choices: Dictionary, tip:="", meter:=false) -> void:
	hints.text=tip
	hints.visible=not tip.is_empty()
	bar.visible=meter
	for key: int in keys:
		keys[key].visible=choices.has(key)
		if choices.has(key):keys[key].text=choices[key]


func _meter() -> void:
	var y:=bar.size.y*.5
	var w:=bar.size.x-40.
	var mid:=.5 if id=="fire" else .17
	var half:=.15 if id=="fire" else .166
	bar.draw_line(Vector2(20,y),Vector2(20+w,y),Color("729686"),7.,true)
	if id=="tap":
		bar.draw_line(Vector2(20,y),Vector2(20+w*progress,y),IVORY,12.,true)
	else:
		bar.draw_line(Vector2(20+w*(mid-half),y),Vector2(20+w*(mid+half),y),GOLD,16.,true)
	var tip:=Vector2(20+w*progress,y)
	bar.draw_circle(tip,15.,Color("833323"),true,-1.,true)
	bar.draw_circle(tip,10.,IVORY,true,-1.,true)

func _cup() -> void:
	var status:=TrailLedger.stage(index)
	_previous_cup=status
	hill.update_cups()
	_header("林间收胶","第 %d 棵  ·  每日一次"%(index+1))
	match status:
		"empty":
			detail.text="导流片下的陶碗已经放好，顺着浅槽接胶。"
			_options({KEY_E:"开始接胶   E"},"等十二秒，也可以先去照看别的树。")
		"filling":
			detail.text="树液正顺着导流片滴到碗里。"
			_options({KEY_ESCAPE:"先去别处   Esc"},"碗里的乳胶会留到你回来。",true)
		"ready":
			detail.text="这碗盛满了。收好乳胶，送到林边收胶点。"
			_options({KEY_E:"收进背包   E"})
		"spent":
			detail.text="今天这棵树已经收过胶了，明天再来。"
			_options({KEY_ESCAPE:"回到林间   Esc"},"背包里有 %d 碗天然乳胶"%GameState.count("raw_latex"))


func _read() -> void:
	state="read"
	var pages: int=GUIDE.size() if id=="garden" else (8 if id=="temple" else 3)
	page=posmod(page,pages)
	var counter:="%02d  /  %02d"%[page+1,pages]
	var name_key:=id+str(page)
	TrailLedger.book().seen[name_key]=true
	if id=="garden":
		var card: Array=GUIDE[page]
		_header(card[0],counter+"  ·  山野手册")
		detail.text=card[1]
		_aim(card[2],card[3],card[4])
	elif id=="watch":
		_header(NOTES[page][0],counter+"  ·  隔栏观兽")
		detail.text=NOTES[page][1]
		_watch()
	else:
		_header("云岭山寺",counter+"  ·  山顶小憩")
		detail.text=[
			"风把树影吹上了石阶，竹竿的声音渐渐远了。",
			"过了朱红的花门，脚步也跟着放轻了。",
			"檐下挂着一排灯。再往里走，金色的佛像就在花窗前。",
			"香炉两侧摆着鲜果和供花。近看，炉耳上还有一道细纹。",
			"一张张拜垫沿着柱子排开，中间留着过道。",
			"回头望去，榕湾寨的屋脊就在树梢之间。",
			"石道绕了一圈，金色的塔刹在花枝间时隐时现。",
			"走到石道尽头，塔影和山寺的重檐终于叠在了一起。"
		][page]
		_vista()
	_options({KEY_A:"上一处   A",KEY_D:"下一处   D"},"也可以用左右方向键切换")


func _watch() -> void:
	var animal: Node3D=hill.wildlife[page].body
	var offset:=animal.global_basis.z.normalized().rotated(Vector3.UP,-.86)
	var height: float=[1.38,.33,.48][page]
	var target:=animal.global_position+Vector3.UP*height
	var eye:=target+offset*float([6.15,1.96,3.15][page])+Vector3.UP*(.21+height*.14)
	_aim(eye,target,41. if page==0 else 36.)


func _vista() -> void:
	var sway:=sin(timer*.16)
	match page:
		0:_aim(Vector3(14.6+sway*1.8,34.4,173.2),Vector3(15,32.9,200),49.)
		1:_aim(Vector3(14.6+sway*.51,29.61,191.15),Vector3(15.,29.77,196.3),53.)
		2:_aim(Vector3(15.+sway*.42,29.61,205.07),Vector3(15.,29.69,213.68),46.)
		3:_aim(Vector3(14.31+sway*.23,29.52,210.70),Vector3(15,29.23,212.27),36.)
		4:_aim(Vector3(14.12+sway*.15,29.84,198.66),Vector3(12.95,28.21,198.16),52.)
		5:_aim(Vector3(14.8+sway*1.7,31.4,191),Vector3(20,11.7,110),46.)
		6:_aim(Vector3(31+sway,31,225),Vector3(18,33,241),48.)
		7:_aim(Vector3(13+sway,35,269),Vector3(18,32,230),43.)


func _intro() -> void:
	state="intro"
	if id=="fire":
		_header("云岭烧烤","帮工 · 炭烤蔬菜串" if dish_index==0 else "自带食材 · "+GameState.recipe_name(VillageFood.FIRE[dish_index]))
		_aim(Vector3(22.43,4.07,94.37),Vector3(26.42,3.55,95.33),46.)
		detail.text="等白点进入金色区域再翻串。四次里烤好三次，今天就能领帮工钱。"
		_stage_dish()
		var choices:={KEY_A:"上一道   A",KEY_D:"下一道   D"}
		var tip:="帮工每天首次达标得 %d 生活币   ·   左右换自带食材的菜"%TrailLedger.REWARD
		if dish_index==0:choices[KEY_E]="接过烤串   E"
		else:
			var rid: String=VillageFood.FIRE[dish_index]
			var why:=GameState.craft_block(rid)
			var recipe:=GameState.recipe(rid)
			var needs:=PackedStringArray()
			for key: String in recipe.inputs:needs.append(GameState.item_name(key)+" ×"+str(int(recipe.inputs[key])))
			detail.text="  +  ".join(needs)+"    ·    "+str(int(recipe.minutes))+" 分钟"
			tip=why+"  ·  "+recipe.source if why!="" else "四次翻面烤好三次即可装盘。没烤好或中途离开，材料都还在。"
			if why=="":choices[KEY_E]="开始烤制   E"
		_options(choices,tip)
	else:
		_header("茶坪竹竿舞","领舞  ·  阿妍")
		_aim(Vector3(26.97,17.39,156.85),Vector3(28.28,17.27,157),45.)
		detail.text="从勐海来做客的哈尼族姑娘阿妍，邀你跟着她跳八拍。"
		_options({KEY_E:"跟着跳   E",KEY_R:"慢拍练习   R"},"开竿按 A 向左或 D 向右，合竿自动收步   ·   最好成绩  %d / 8"%TrailLedger.book().get("dance_best",0))


func _stage_dish() -> void:
	if is_instance_valid(cooking):cooking.free()
	for skewer: Node3D in hill.skewers:skewer.visible=dish_index==0
	if dish_index==0:return
	cooking=Node3D.new()
	cooking.name="GrillPreview"
	# Anchor to the grate, including carts with a sloped serving board.
	var first: Node3D=hill.skewers.front()
	var last: Node3D=hill.skewers.back()
	first.get_parent().add_child(cooking)
	cooking.position=(first.position+last.position)*.5+Vector3(0,-.006,-.022)
	cook_height=cooking.position.y
	var rid: String=VillageFood.FIRE[dish_index]
	var portions:=3 if rid=="bamboo_rice" else 2
	for i in portions:
		var portion:=MealModels.spawn(hill.builder,cooking,rid,.242 if portions==3 else .4)
		portion.position.x+=(i-(portions-1)*.5)*(.29 if portions==3 else .439)
	_food_camera()

func _food_camera() -> void:
	var at:=cooking.global_position+Vector3.UP*.047
	_aim(at+Vector3(-1.12,.91,-.42),at,39.)

func _start(gentle: bool) -> void:
	if dish_index>0 and GameState.craft_block(VillageFood.FIRE[dish_index])!="":
		_intro()
		return
	state="play"
	slow=gentle
	points=0
	index=0
	answer=0
	progress=0
	feedback=""
	_last_pulse=-1
	if id=="dance":
		_aim(Vector3(24.42,18.66,152.1),Vector3(28.5,16.74,157),39.)
		hill.dance.pose(STEPS[0],0,0.)
		_options({KEY_A:"向左   A",KEY_D:"向右   D"},"开竿时跟步，合竿时停。",true)
	else:
		_aim(Vector3(24.51,4.34,95.02),Vector3(25.76,3.636,95.3),38.)
		if dish_index>0:_food_camera()
		_options({KEY_SPACE:"翻串   空格" if dish_index==0 else "翻面   空格"},"白点移进金色区时翻一次。",true)
	_beat()


func _beat() -> void:
	var dance:=id=="dance"
	if _last_pulse!=index:
		_last_pulse=index
		Audio.sfx("mg_count",-6.0)
	_header("茶坪竹竿舞" if dance else ("云岭烧烤" if dish_index==0 else GameState.recipe_name(VillageFood.FIRE[dish_index])),"第 %d / %d %s    ·    成功 %d"%[index+1,8 if dance else 4,"拍" if dance else "次",points])
	if dance:
		var cue: String="←  A    向左跳" if STEPS[index]<0 else "向右跳    D  →"
		detail.text=cue if progress<.34 and answer==0 else ("收步    ·    下一拍  "+("左" if STEPS[index+1]<0 else "右") if index<7 else "最后一拍  ·  收步")
		hill.dance.pose(STEPS[index],answer if answer==STEPS[index] else 0,progress)
	else:
		detail.text="看准火候    ·    翻面" if answer==0 else ("烤得正好" if answer==1 else "火候没到，再试一面")
	if feedback!="":hints.text=feedback
	bar.queue_redraw()


func _strike(key: int) -> void:
	if answer!=0:return
	var hit:=false
	if id=="dance":
		if key not in [KEY_A,KEY_D]:return
		answer=-1 if key==KEY_A else 1
		hit=answer==STEPS[index] and progress<=.34
		if not hit:answer=2
	else:
		if key not in [KEY_E,KEY_SPACE]:return
		hit=absf(progress-.5)<=.15
		answer=1 if hit else -1
		turn_age=.33
		flips+=1
	if hit:points+=1
	feedback="跟上了！" if hit else "等下一次金色区"
	Audio.sfx("mg_good" if hit else "mg_miss",-5.)
	_beat()


func _finish() -> void:
	state="result"
	if dish_index>0:
		var rid: String=VillageFood.FIRE[dish_index]
		var why: String=GameState.craft(rid) if points>=3 else "火候没掌握好，食材留下再试。"
		_header(GameState.recipe_name(rid),"翻面成功 %d / 4"%points)
		detail.text="装盘了！"+GameState.recipe_name(rid)+" ×1 已放进背包。" if why=="" else why
		_options({KEY_E:"返回菜单   E",KEY_ESCAPE:"回山路   Esc"},"家里也能做。带回去吃，或留着赶集。")
		Audio.sfx("mg_result",-5.)
		return
	var gain:=TrailLedger.record(id,points)
	var dance:=id=="dance"
	var success:=points>=(6 if dance else 3)
	if dance:hill.dance.finish(success)
	_header("茶坪竹竿舞" if dance else "炭烤蔬菜串","本轮 %d / %d"%[points,8 if dance else 4])
	if dance:detail.text="合竿、落脚，最后一拍正好落在一起。" if points==8 else "和阿妍跳完一轮。听见开竿声，脚步就跟过去。"
	elif gain:detail.text="两面都烤香了！今天的帮工钱是 %d 生活币。"%gain
	elif success:detail.text="又出炉一盘。今天的帮工钱已经领过啦。"
	else:detail.text="下次等白点走到金色区域再翻。"
	_options({KEY_E:"再来一次   E",KEY_ESCAPE:"回山路   Esc"},"最好成绩  %d"%TrailLedger.book()[id+"_best"])
	Audio.sfx("mg_result",-5.)


func _input(event: InputEvent) -> void:
	if not active:return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.echo:return
		var key: int=event.keycode if event.keycode!=KEY_NONE else event.physical_keycode
		if key in [KEY_ENTER,KEY_KP_ENTER]:key=KEY_E
		if key==KEY_LEFT:key=KEY_A
		if key==KEY_RIGHT:key=KEY_D
		action(key)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
		get_viewport().set_input_as_handled()
		leave()


func action(key: int) -> void:
	if not active:return
	if key==KEY_ESCAPE:
		leave()
		return
	if id=="fire" and state=="intro" and key in [KEY_A,KEY_D]:
		dish_index=posmod(dish_index+(1 if key==KEY_D else -1),VillageFood.FIRE.size())
		_intro()
		return
	if state=="result" and key==KEY_E and dish_index>0:
		_intro()
		return
	if state=="read" and key in [KEY_A,KEY_D]:
		page+=1 if key==KEY_D else -1
		_read()
		return
	if state=="play":
		_strike(key)
		return
	if state=="intro" and (key==KEY_E or (id=="dance" and key==KEY_R)):
		_start(key==KEY_R)
		return
	if state=="result" and key==KEY_E:
		_start(slow)
		return
	if key!=KEY_E:return
	if id=="tap":
		var outcome:=TrailLedger.tap(index)
		_cup()
		if outcome=="full":detail.text="背包满了，先腾一格。乳胶留在碗里。"
		elif outcome=="taken":
			Audio.sfx("fx_pickup")
			detail.text="收好了一碗天然乳胶。下坡一点就是收胶点。"
		elif outcome=="started":Audio.sfx("fx_water_tap",-6.)
	elif id=="depot" and state=="depot":
		var income:=TrailLedger.deliver()
		if income>0:
			detail.text="收胶点已接收，入账 %d 生活币。"%income
			state="paid"
			_options({KEY_ESCAPE:"回到山路   Esc"})


func _process(delta: float) -> void:
	if not active:return
	timer+=delta
	if id=="watch":_watch()
	if id=="temple":_vista()
	if id=="tap":
		if TrailLedger.stage(index)!=_previous_cup:_cup()
		progress=TrailLedger.fill(index)
		bar.queue_redraw()
	if id=="fire":
		turn_age=maxf(0.,turn_age-delta)
		if is_instance_valid(cooking):
			var phase:=smoothstep(0.,.33,turn_age)
			cooking.rotation.x=TAU*phase
			cooking.position.y=cook_height+(.266 if VillageFood.FIRE[dish_index]=="bamboo_rice" else .18)*sin(PI*phase)
		for stick: Node3D in hill.skewers:
			stick.rotation.z=PI*(flips-smoothstep(0.,.33,turn_age))
			stick.position.y=Mountain.SKEWER_REST+.072*sin(PI*turn_age/.33)
	if state!="play":return
	var duration: float=(2.46 if slow else 1.69) if id=="dance" else 2.25-.19*index
	var before:=progress
	progress+=minf(delta,.14)/duration
	if id=="dance" and before<.89 and progress>=.89:Audio.sfx("mg_ka",-6.)
	if progress>=1.:
		if answer==0:feedback="这一拍错过了，跟着下一拍。"
		progress-=1.
		answer=0
		index+=1
		if index>=(8 if id=="dance" else 4):
			_finish()
			return
	_beat()


func _restore() -> void:
	if not active:return
	active=false
	if is_instance_valid(hill):
		if id=="dance":hill.dance.rest()
		if id=="fire":
			if is_instance_valid(cooking):cooking.free()
			for spear: Node3D in hill.skewers:
				spear.visible=true
				spear.rotation.z=0.
				spear.position.y=Mountain.SKEWER_REST
	if is_instance_valid(camera):camera.queue_free()
	if is_instance_valid(original):original.make_current()
	if is_instance_valid(host):
		if is_instance_valid(host.player):host.player.visible=old_player
		if is_instance_valid(host.ui):host.ui.visible=old_ui
	GameState.clock_paused=previous_pause
	GameState.unlock_input("cloud_trail")


func leave() -> void:
	if not active:return
	_restore()
	hide()
	finished.emit()
	queue_free()


func _exit_tree() -> void:
	_restore()
