class_name CloudTrail
extends RefCounted
## Trail, map, tap assemblies and save positions use the same town-space coordinates.
const BOUNDS := Rect2(-6,85.2,52,188.8)
# Centre and half extents of contiguous stone walks on the summit.
const COURT_PATHS := [[15.,190.,16.9,1.85],[15.,204.,11.8,12.2],
	[.7,206.,1.9,16.],[30.3,206.,1.9,16.],[15.,221.,17.2,2.],
	[18.,227.,2.,5.],[18.,241.,7.,7.],[18.,258.,1.9,9.],[18.,266.,9.,4.]]
const TAPS := [Vector2(13,122), Vector2(12,126), Vector2(13,130)]
const STOPS := [
	{"id":"trail_back","name":"下山回寨","icon":"exit","at":Vector2(19.7,85.5),"info":"沿石板路回寨南民居"},
	{"id":"trail_fire","name":"炭火烧烤","icon":"store","at":Vector2(25.1,95.5),"info":"左右换菜，带鱼、虾、鸡肉或竹筒饭的食材来烤。也可翻串赚帮工钱"},
	{"id":"trail_garden","name":"引种园","icon":"florist","at":Vector2(16.3,101.5),"info":"猴面包树下的多肉、小仙人掌和兰花"},
	{"id":"trail_depot","name":"收胶点","icon":"store","at":Vector2(13.36,116),"info":"收集到的乳胶在此交售，每碗 36 生活币"},
	{"id":"trail_rubber","name":"橡胶林","icon":"tree","at":Vector2(14.08,126),"info":"从树身导流到陶碗，收好乳胶交给收胶点"},
	{"id":"trail_watch","name":"林缘观兽台","icon":"book","at":Vector2(25,133),"info":"隔栏看亚洲象、猕猴和赤麂，请勿投食"},
	{"id":"trail_dance","name":"茶坪竹竿舞","icon":"hall","at":Vector2(25,157),"info":"参加哈尼族领舞阿妍带来的竹竿舞"},
	{"id":"harvest_coop","name":"山腰鸡舍","icon":"home","at":Vector2(30,103),"info":"鸡舍旁按 G 照料、孵雏，或靠近食槽按 E 快速喂米、收蛋。每两次另分土鸡肉"},
	{"id":"trail_tower","name":"云岭塔院","icon":"hall","at":Vector2(18,235),"info":"沿大殿东侧石道，绕塔看花，再往深处走到望山台"},
	{"id":"trail_temple","name":"云岭山寺","icon":"hall","at":Vector2(15,190),"info":"上石阶，穿过花门，到殿中看香炉和供花"},
]
const POINTS := {
	"trail_fire":[25.7,95.5,1.16,2.05],
	"trail_garden":[15.95,101.5,1.15,2.15],
	"trail_depot":[13.36,116,1.07,1.95],
	"trail_watch":[25.35,133,1.08,2.05],
	"trail_dance":[25.5,157,1.12,2.6],
	"trail_temple":[15,193.25,2.55,2.6],
	"trail_hall":[15,211.86,2.55,2.32],
	"trail_tower":[18,235,1.1,2.8],
	"trail_vista":[18,266,1.1,2.7],
}
const LEVELS := [[85.2,.002],[94,2.35],[104,2.35],[120,9.35],[138,9.35],
	[152,16.1],[166,16.1],[187,26.55],[274,26.55],[299,33.5],[330,27.0]]


static func on_hill(p: Vector3) -> bool:
	return BOUNDS.grow(.01).has_point(Vector2(p.x,p.z))


static func lane(z: float) -> float:
	var t:=z-85.2
	return lerpf(19.7+sin(t*.135)*sin(t*.072)*5.5,15.,smoothstep(173.,187.,z))


static func height_at(x: float,z: float) -> float:
	var h: float=LEVELS.back()[1]
	for i in range(1,LEVELS.size()):
		var a: Array=LEVELS[i-1]
		var b: Array=LEVELS[i]
		if z<=b[0]:
			h=lerpf(a[1],b[1],clampf((z-a[0])/(b[0]-a[0]),0,1))
			break
	# A small landing at the collection point. Keep the lane at x >= 16
	# unchanged. Interpolate over three rows on both sides of the level pad.
	if x>9. and x<16. and z>112. and z<120.:
		var across:=clampf((3.5-absf(x-12.5))*.5,0.,1.)
		var along:=clampf((4.-absf(z-116.))/3.,0.,1.)
		var rise:=(9.35-2.35)/(120.-104.)
		h+=across*along*clampf(116.-z,-1.,1.)*rise
	# Outside the terraces, broken green spurs continue beyond the last rail.
	var side:=smoothstep(18,48,absf(x-20))
	var sus:=smoothstep(85.2,112,z)*side*(1.-smoothstep(177.,187.,z))+smoothstep(275,315,z)
	return h+sus*(5.1+3.7*sin(.079*x+.084*z)+1.38*cos(.151*x-.086*z)+.57*sin(z*.35))


static func at(x: float,z: float,lift:=0.0) -> Vector3:
	return Vector3(x,height_at(x,z)+lift,z)


static func tap_at(i: int) -> Vector3:
	var p: Vector2=TAPS[i]
	return at(p.x,p.y)


static func trail_points() -> PackedVector2Array:
	var result:=PackedVector2Array()
	for z in range(85,193): result.append(Vector2(lane(z),z))
	return result
