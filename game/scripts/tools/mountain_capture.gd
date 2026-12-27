extends RefCounted

static func capture_views() -> Dictionary:
	var views: Dictionary={}
	for row: Array in [
		["ascent",Vector3(19.3,3,78),Vector3(20,3.5,99),53],
		["fire",Vector3(22,4.18,94.4),Vector3(26.52,3.79,95.5),44],
		["coals",Vector3(24.84,4,95.08),Vector3(26.14,3.48,95.28),33],
		["garden",Vector3(18.5,5.66,103.3),Vector3(11.5,4,98.9),56],
		["cactus",Vector3(11.9,3.3,101.6),Vector3(11.15,2.74,99.02),37],
		["succulents",Vector3(13.28,3.47,101.1),Vector3(13.51,2.52,99.11),36],
		["rubber",Vector3(19,11.25,118.5),Vector3(12.3,11.51,125),54],
		["cup",Vector3(14.23,10.71,121.55),Vector3(13.27,10.465,121.94),39],
		["wild",Vector3(23,11.47,130),Vector3(32,10.56,130),52],
		["elephant",Vector3(28,11.18,131),Vector3(34,10.87,133.2),42],
		["monkey",Vector3(26.7,10.2,129.5),Vector3(28.6,9.68,130),37],
		["deer",Vector3(27,10.31,126.4),Vector3(30.5,9.84,125.4),34],
		["bend",Vector3(19.8,14.75,144),Vector3(23,17,156),48],
		["tea",Vector3(22.5,19,153.2),Vector3(28.5,16.99,157),41],
		["leader",Vector3(25.83,17.21,156.72),Vector3(28.27,17.05,157),43],
		["temple",Vector3(17.85,35.4,172),Vector3(15,33.44,200),50],
		["gate",Vector3(14.18,29.69,191.87),Vector3(15.,29.84,196.3),52],
		["hall",Vector3(15.16,29.52,195.42),Vector3(15.,29.74,213.68),49],
		["censer",Vector3(14.56,29.5,210.87),Vector3(15.,29.25,212.22),40],
		["lanterns",Vector3(15.9,29.45,196.59),Vector3(11.41,30.28,198.62),62],
		["sign",Vector3(19.49,1.64,-7.92),Vector3(22.6,1.36,-6.86),39],
		["fork",Vector3(18.41113,2.68018,-11.70097),Vector3(19.4069,1.12018,-6.62777),47.5],
		["post_back",Vector3(25.44,1.67,-6.14),Vector3(22.63,1.38,-6.89),41],
		["pass",Vector3(19.1,1.68,82.1),Vector3(17.79,.40,84.98),40],
		["pass_back",Vector3(17.65,2.13,88.11),Vector3(17.79,.40,84.98),40],
		["wall",Vector3(19.11,1.67,23.34),Vector3(17.2,1.18,24.42),39],
		["grass",Vector3(19.76,2.46,72.2),Vector3(20.98,.55,79.37),51],
		["grill",Vector3(24.87,4.27,95.66),Vector3(25.76,3.61,95.33),37],
		["jade",Vector3(11.25,3.06,100.12),Vector3(11.77,2.62,99.37),41],
		["zebra",Vector3(14.06,2.94,100.12),Vector3(13.835,2.49,99.34),39],
		["view",Vector3(15,31,192),Vector3(19,11,111),50],
	]:
		var p: Vector3=row[1]
		views["mountain_"+row[0]]={"time":10.55,"weather":"sunny","player":CloudTrail.at(19.7,p.z,.09),
			"camera_at":p,"camera_focus":row[2],"fov":row[3]}
	for shot: Array in [
		["north",Vector3(34,62,-10),Vector3(-6,0,-72),59],
		["pond",Vector3(-17,3.5,-42),Vector3(-11,.74,-59),58],
		["shrimp",Vector3(10,3,-60),Vector3(-1,.68,-63),58],
		["rice",Vector3(17.6,3.1,-39),Vector3(24,1.,-44),55],
		["lime",Vector3(6,3.4,-118),Vector3(2,.71,-110),55],
		["grove",Vector3(-34,2.1,-81),Vector3(-28,1.21,-88),55],
		["banana",Vector3(15.,3.4,-80),Vector3(12,1.,-89),55],
		["herbs",Vector3(19.3,1.47,9.5),Vector3(21.79,.48,10.76),52],
		["terrace",Vector3(18.2,6.4,-38.5),Vector3(11.61,.12,-46.23),53],
		["nets",Vector3(-9.8,4.9,-78.52),Vector3(-13,.15,-72.0),54],
		["market",Vector3(10.41,2.67,-34.63),Vector3(14.12,1.17,-39.6),47],
		["west",Vector3(-34.12,2.13,-60.16),Vector3(-25,.45,-63.5),53],
		["hens",Vector3(28.,4.43,102.84),Vector3(31.67,2.95,101.96),50],
		["tower",Vector3(32,32.8,224),Vector3(18,33.1,241),46],
		["summit",Vector3(63,81,241),Vector3(16,27,225),66]
	]:
		var focus: Vector3=shot[2]
		views["harvest_"+shot[0]]={"time":10.55,"weather":"sunny","player":Vector3(focus.x,focus.y+2,focus.z),
			"camera_at":shot[1],"camera_focus":focus,"fov":shot[3]}
	return views
