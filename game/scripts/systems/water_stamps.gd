class_name WaterStamps
extends RefCounted
## One stop per dawn. A week's circuit repeats with a different technique.
## Stamps stay in the book. Coupons can be used on a later day or after loading.
const TOUR:=["pond_south","pond_east","pond_west","fish_river","fish_bend","fish_pier","fish_reeds"]
const STYLES:=[0,2,1,2,0,1,0]
const EMBLEMS:=["fish_crucian","pond_shrimp","fish_lotus","fish_ayu","fish_trout","fish_carp","fish_bass"]
const COUPONS:={"fishing_bait":4,"bait_green":2,"bait_prawn":2}

static func index() -> int:
	return posmod(GameState.day-1,TOUR.size())

static func site() -> String:
	return TOUR[index()]

static func method() -> int:
	return (STYLES[index()]+(GameState.day-1)/TOUR.size())%3

static func record_at(spot: String) -> Dictionary:
	return GameState.flags.get("water_stamps",{}).get(spot,{})

static func count() -> int:
	var total:=0
	for spot: String in TOUR:
		if not record_at(spot).is_empty():total+=1
	return total

static func done() -> bool:
	return int(record_at(site()).get("day",-1))==GameState.day

static func coupons() -> int:
	return maxi(0,FieldJournal.progress("seals")+FieldJournal.progress("derby_coupons")-FieldJournal.progress("redeemed"))

static func objective() -> String:
	return "%s · %s"%[LakesideLayout.spot(site()).name,FieldTackle.METHODS[method()]]

static func stamp(cast: Dictionary, cm: float, skill: float) -> bool:
	if cast.spot!=site() or int(cast.method)!=method() or done():return false
	if float(cast.precision)<.8 and skill<.65:return false
	var g:=GameState
	var log: Dictionary=g.flags.get("water_stamps",{})
	var times:=int(record_at(site()).get("times",0))
	log[site()]={"day":g.day,"times":times+1,"fish":cast.fish,"cm":cm,"method":method(),"bait":cast.bait,
		"aim":roundi(float(cast.precision)*100.),"score":roundi(clampf(skill,0.,1.)*100.)}
	g.flags.water_stamps=log
	FieldJournal.record("seals")
	return true

static func redeem(id: String) -> String:
	if not COUPONS.has(id) or coupons()==0:return "先盖巡水印，或在三竿赛得到奖牌。"
	var gift:={id:COUPONS[id]}
	var why:=FieldJournal.block({},gift)
	if why!="":return why
	FieldJournal.record("redeemed")
	FieldJournal.exchange({},gift)
	Audio.sting("item")
	return "用了一张饵券，拿到"+FieldJournal.contents(gift)+"。图章会留在手记里。"
