class_name FishArt
extends RefCounted
## Imagegen cel-shaded fish cutouts. Atlas regions retain the original alpha.
const REGIONS := {
	"fish_crucian":Rect2(26,156,474,278),
	"fish_carp":Rect2(500,134,515,305),
	"fish_ayu":Rect2(1035,187,484,239),
	"fish_trout":Rect2(16,610,484,254),
	"fish_bass":Rect2(504,596,531,288),
	"fish_eel":Rect2(1046,564,480,274),
}
const VILLAGE := ["lemongrass","mint","bamboo_tube","banana_leaf","lime","hill_chicken","pond_shrimp",
	"bamboo_rice","mint_egg","grass_fish","lime_prawn","leaf_prawn","grass_chicken","lime_chicken","leaf_feast"]
const FIELDS:=["fish_tilapia","fish_loach","fish_lotus","feed_mix","bait_green","bait_prawn","hen","chick","basket_net",
	"tilapia_fire","loach_pot","lotus_lime","corn_cakes","garden_rice","field_order","water_leaf"]
const PADDY:=["paddy_duck","duck_egg","paddy_rice","roast_egg"]
static var _cache: Dictionary={}
static func texture(id: String) -> Texture2D:
	if _cache.has(id):return _cache[id]
	if id in PADDY:
		var paddy:=AtlasTexture.new()
		paddy.atlas=load("res://assets/ui/icons/paddy.svg")
		paddy.region=Rect2(PADDY.find(id)*128,0,128,128)
		paddy.filter_clip=true
		_cache[id]=paddy
		return paddy
	var farming:=id in FIELDS
	var cell:=FIELDS.find(id) if farming else VILLAGE.find(id)
	if cell>=0:
		var tile:=AtlasTexture.new()
		tile.atlas=load("res://assets/ui/icons/field_symbols.svg") if farming else load("res://assets/ui/icons/village_food.svg")
		var span:=tile.atlas.get_width()/4.
		tile.region=Rect2(Vector2(cell%4,cell/4)*span,Vector2.ONE*span)
		tile.filter_clip=true
		_cache[id]=tile
		return tile
	if not REGIONS.has(id):return null
	var icon:=AtlasTexture.new();icon.atlas=load("res://assets/ui/fish/anime_atlas_20261004.png");icon.region=REGIONS[id]
	icon.filter_clip=true;icon.resource_name="AnimeFish/"+id;_cache[id]=icon;return icon
