class_name FieldAlbum
extends RefCounted
## The 12 slots remember the player's own pictures, even if a save travels
## without the pictures folder. New photos never overwrite a different slot.
const SUBJECTS:=["harvest","hen_rice","hen_longan","hen_bean","pullet","duck",
	"fish_crucian","fish_carp","fish_loach","fish_tilapia","fish_lotus","pond_shrimp"]
const LABELS:=["菜园丰收","糯米","桂圆","红豆","新伙伴","巡田鸭"]
const ICONS:=["farm","hen","hen","hen","chick","paddy_duck"]
const GIFTS:=[{"bait_green":3},{"feed_mix":3},{"seed_watermelon":2,"fertilizer":2}]

static func title(i: int) -> String:
	if i==4 and HillFlock.age()>=0:return HillFlock.name_of_chick()
	return LABELS[i] if i<6 else GameState.item_name(SUBJECTS[i])

static func file(i: int) -> String:
	return str(record(i).get("file",""))

static func record(i: int) -> Dictionary:
	return GameState.flags.get("country_album",{}).get(SUBJECTS[i],{})

static func total() -> int:
	var count:=0
	for i in SUBJECTS.size():
		if not record(i).is_empty():count+=1
	return count

static func folder() -> String:
	return SaveDB.directory.path_join("field_photos")

static func photo(i: int) -> Image:
	var entry:=file(i)
	if entry=="" or entry!=entry.get_file() or not entry.begins_with(SUBJECTS[i]+"-") or not entry.ends_with(".jpg"):return null
	var path:=folder().path_join(entry)
	if not FileAccess.file_exists(path):return null
	var image:=Image.new()
	if image.load(path)!=OK or image.is_empty():return null
	return image

static func keep(i: int,pixels: Image) -> String:
	if i<0 or i>=SUBJECTS.size() or pixels==null or pixels.is_empty():return "照片还没拍好。"
	var output:=folder()
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))!=OK:return "相册目录暂时无法写入。"
	var subject: String=SUBJECTS[i]
	var stamp:="%s-%d-%d"%[subject,int(Time.get_unix_time_from_system()),Time.get_ticks_usec()]
	var name:=stamp+".jpg"
	var path:=output.path_join(name)
	if FileAccess.file_exists(path) or pixels.save_jpg(path,.95)!=OK:return "未能写入相册，原有照片没有改动。"
	var photos: Dictionary=GameState.flags.get("country_album",{})
	photos[subject]={"day":GameState.day,"file":name,"minute":int(GameState.minute)}
	GameState.flags.country_album=photos
	return ""

static func gift_level() -> int:
	return clampi(FieldJournal.progress("album_gifts"),0,3)

static func collect() -> String:
	var level:=gift_level()
	if level>=3 or total()<(level+1)*4:return "下一页还没拍满。"
	var gift: Dictionary=GIFTS[level]
	var why:=FieldJournal.block({},gift)
	if why!="":return why
	FieldJournal.record("album_gifts")
	FieldJournal.exchange({},gift)
	return "相册礼物　"+FieldJournal.contents(gift)

static func place(i: int) -> String:
	if i==0:return "plot_bed4"
	if i<5:return "harvest_coop"
	if i==5:return "paddy_board"
	return "net_board"

static func hint(i: int) -> String:
	if i==0:return "挑一畦成熟的菜，收之前先拍。种上青菜，两晚就能收。"
	if i<4:return "山腰鸡舍里有三只母鸡。留意它们啄食、抬头的样子。"
	if i==4:return "给鸡蛋铺好窝，喂饱并换水一夜就能拍到小鸡。长大也能补拍。"
	if i==5:return "在稻花田拍小鸭。放好秧苗，可以赶鸭巡田。"
	return "在荷塘北岸的网箱里养"+title(i)+"，起网前都能拍。钓上来时按 T，也可以从背包放入。"

static func find(book: FieldBook,i: int) -> Node3D:
	var at:=book.location()
	var yard: VillageOrchard=book.ui.world_main.world.harvest
	if i==0:
		if not TerraceGarden.near(at):return null
		var ripe:=GardenStore.ripe()
		if ripe.is_empty():return null
		var id: String=TerraceGarden.BEDS[book.bed]
		return yard.beds[book.bed if id in ripe else TerraceGarden.BEDS.find(ripe[0])]
	if i<5:
		if not HillFlock.near(at):return null
		if i<4:return yard.hens[i-1]
		if HillFlock.age()>0 and is_instance_valid(yard.pullet) and yard.pullet.visible:return yard.pullet
		return null
	if i==5:return yard.paddy.duck if RicePaddy.near(at) else null
	if not PondNets.near(at):return null
	var pens:=yard.get_node("Nursery") as PondNursery
	for n in [book.tank,1-book.tank]:
		var school: Node3D=pens.schools[n]
		if PondNets.get_net(n).get("fish","")==SUBJECTS[i] and school.get_child_count()>0:
			var fish:=school.get_child(0) as FieldAnimal
			if fish and fish.visible and fish.species==SUBJECTS[i]:return fish
	return null
