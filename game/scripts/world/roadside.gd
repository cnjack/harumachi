extends RefCounted
## Logical IDs and paths still drive save data, interactions and material passes.
## Only the foreground instances take the close-range Rodin mesh. Meadow
## batches and the distant rubber grove continue to use their shared LOD.
const MODELS := {
	"A11_bicycle": "RS_bicycle",
	"RV_pennant": "RS_pennant",
	"RV_lamppost": "RS_lamppost",
	"Y09_path_lamp": "RS_gardenlamp",
	"RV_tea": "RS_kiosk",
	"P08": "RS_bench",
	"P07": "RS_vegetables",
	"MT_barbecue": "RS_booth",
	"RV_shed": "RS_shed",
	"Y04_postbox": "RS_mailbox",
	"P_library_stool": "RS_stool",
	"N16_wooden_crate_seat": "RS_seat",
	"D02_rain_barrel": "RS_barrel",
	"H12a_box": "RS_basin",
	"A14_hydrangea_pot": "RS_hydrangea",
	"V21_white_hydrangea": "RS_porcelain",
	"A15_potted_plant": "RS_potted",
	"A16_planter_box": "RS_flowerbox",
	"M12d_flower_bush": "RS_camellia",
	"M12b_shrub": "RS_shrub",
	"V10_leaf_shrub": "RS_shrub",
	"V01_fern": "RS_fern",
	"V02_wildflowers": "RS_wildflowers",
	"V13_pampas": "RS_silvergrass",
	"V08_blade_rosette": "RS_rosette",
	"V15_wheat_stem": "RS_straw",
	"V03_grass_clump": "RS_grass",
	"V14_broad_grass": "RS_grassblade",
	"MT_echeveria": "RS_agave",
	"MT_sedum": "RS_sedum",
	"MT_opuntia": "RS_prickly",
	"MT_barrel": "RS_echino",
	"D10_rocks": "RS_boulder",
	"CC_rail": "RS_reed",
	"CC_stake": "RS_stake",
	"MT_rubber": "RS_hevea",
}

# The low, distant instances continue to use the original diversity catalog.
# These budgets apply only to the two detailed courtyard variants.
const FOREGROUND_BUDGET := {"RS_seat":23600,"RS_porcelain":27900,"RS_vegetables":67000}

static func asset(id: String, pos: Vector3) -> String:
	if id=="MT_rubber" and pos==Vector3.ZERO:return id
	if id in ["N16_wooden_crate_seat","P_library_stool"] and (pos.x<0 or pos.x>60):return id
	if pos.x>100:return id
	return MODELS.get(id,id)
