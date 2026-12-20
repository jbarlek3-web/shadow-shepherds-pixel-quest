class_name Levels
extends RefCounted
## Data-driven level definitions. Geometry is authored on a 1 m grid; ground tops
## are usually y = 0, treat-block rows sit 3.5 m above the floor they hang over.
##
## Reach budget (see Tuning + Dogs): Sniper jumps ~3.4 m (~6.1 m with double jump),
## Keeley ~4.4 m, both clear ~6.5 m gaps on the flat. Mandatory climbs stay <= 3 m
## so either dog can finish every level; secrets may need a specific dog.
##
## Block row legend: ? bone | M multi-bone brick | B brick | H heart | S steak (BEEF)
##                   C collar (shield) | U 1UP | u used/solid | - gap

const ROW_CONTENTS := {
	"?": ["q", "bone", 1], "H": ["q", "heart", 1], "S": ["q", "steak", 1],
	"C": ["q", "collar", 1], "U": ["q", "oneup", 1], "M": ["brick", "bone", 8],
	"B": ["brick", "", 1], "u": ["used", "", 1],
}


static func row(x0: float, y: float, pattern: String) -> Array:
	var out := []
	for i in pattern.length():
		var ch := pattern[i]
		if not ROW_CONTENTS.has(ch):
			continue
		var c: Array = ROW_CONTENTS[ch]
		out.append({"x": x0 + i, "y": y, "type": c[0], "contents": c[1], "count": c[2]})
	return out


static func bones(x0: float, y: float, n: int, gap := 1.5) -> Array:
	var out := []
	for i in n:
		out.append(["bone", x0 + i * gap, y])
	return out


static func arc(x0: float, y: float, width := 3.0) -> Array:
	return [["bone", x0, y + 1.2], ["bone", x0 + width * 0.5, y + 2.2], ["bone", x0 + width, y + 1.2]]


static func all() -> Array:
	return [meadow(), rooftops(), park(), depot(), kitchen(), laundry(), sewer(), snow(), forest(), lair()]


# ---------------------------------------------------------------------------
static func meadow() -> Dictionary:
	var blocks := []
	blocks += row(10, 3.5, "?")
	blocks += row(16, 3.5, "B?BCB")
	blocks += row(18, 7.5, "?")
	blocks += row(40, 3.5, "BMB")
	blocks += row(95, 3.5, "BSB")
	blocks += row(130, 3.5, "B?B?B")
	blocks += row(132, 7.5, "U")
	blocks += row(141, 3.5, "BBBBB")
	var items := []
	items += bones(3, 0.8, 4)
	items += arc(30.5, 0)
	items += bones(36, 0.8, 3)
	items += [["bone", 48, 3.4], ["bone", 52, 5.4]]
	items += bones(62, 0.8, 4)
	items += bones(85, 2.2, 4, 1.8)
	items += bones(110, 11.0, 4, 1.2)
	items += arc(147.8, 0)
	items += bones(154, 0.8, 6)
	items += [["heart", 100, 1.0]]
	return {
		"id": "meadow", "name": "Backyard Meadow", "subtitle": "Fetch the bones. Learn the ropes.",
		"theme": "meadow", "spawn": Vector2(0, 0.2), "goal": Vector2(172, 0), "kill_y": -12.0,
		"ground": [[-12, 30, 0], [34, 56, 0], [60, 84, 0], [92, 118, 0], [122, 148, 0], [152, 186, 0]],
		"plats": [
			{"x": 48, "y": 2.5, "w": 3, "kind": "wood"},
			{"x": 52, "y": 4.5, "w": 3, "kind": "wood"},
			{"x": 88, "y": 0, "w": 3.5, "kind": "cloud", "move": {"axis": "x", "range": 2.6, "speed": 2.2}},
			{"x": 112, "y": 9.5, "w": 4.5, "kind": "cloud"},
		],
		"crumble": [{"x": 120, "y": 0, "w": 4}],
		"springs": [{"x": 107, "y": 0}],
		"blocks": blocks,
		"enemies": [
			{"kind": "roomba", "x": 24, "y": 0, "range": 4, "speed": 2.5, "passive": true},
			{"kind": "roomba", "x": 46, "y": 0, "range": 6, "speed": 3},
			{"kind": "dustbunny", "x": 72, "y": 0, "range": 4, "speed": 2},
			{"kind": "drone", "x": 100, "y": 2.6, "range": 4, "speed": 3},
			{"kind": "roomba", "x": 113, "y": 0, "range": 3, "speed": 3},
			{"kind": "burr", "x": 136, "y": 0, "range": 6, "speed": 2.5},
			{"kind": "dustbunny", "x": 143, "y": 4.0, "range": 1.5, "speed": 1.5, "passive": true},
			{"kind": "roomba", "x": 160, "y": 0, "range": 5, "speed": 3.5},
		],
		"items": items,
		"tags": [Vector2(18, 9.6), Vector2(113, 10.6), Vector2(143, 5.6)],
		"checkpoints": [Vector2(102, 0)],
		"hazards": [[64.5, 66.5, 0]],
	}


# ---------------------------------------------------------------------------
static func rooftops() -> Dictionary:
	var blocks := []
	blocks += row(8, 3.5, "B?B")
	blocks += row(28, 5.5, "?C?")
	blocks += row(46, 7.5, "BMB")
	blocks += row(64, 4.5, "B?B?B")
	blocks += row(66, 8.5, "S")
	blocks += row(104, 3.5, "?H?")
	blocks += row(122, 6.5, "BBUBB")
	blocks += row(144, 4.5, "???")
	var items := []
	items += bones(2, 0.8, 4)
	items += arc(18.5, 0.5)
	items += bones(24, 2.8, 4)
	items += arc(52.5, 2.5)
	items += bones(80, 3.8, 4, 2.5)
	items += bones(102.5, 11.6, 5, 1.2)
	items += bones(140, 1.8, 4)
	items += arc(152.5, 0.5)
	items += bones(162, 0.8, 6)
	return {
		"id": "rooftops", "name": "Midnight Rooftops", "subtitle": "The chase goes up. Mind the gaps.",
		"theme": "rooftops", "spawn": Vector2(0, 0.2), "goal": Vector2(180, 0), "kill_y": -10.0,
		"ground": [[-12, 18, 0], [22, 38, 2], [42, 52, 4], [58, 72, 1], [78, 92, 3], [98, 112, 0], [118, 132, 3], [138, 152, 1], [158, 190, 0]],
		"plats": [
			{"x": 75, "y": 2.0, "w": 2.5, "kind": "metal", "move": {"axis": "y", "range": 1.2, "speed": 1.5}},
			{"x": 86, "y": 6.0, "w": 1.6, "kind": "chimney", "h": 3.0},
			{"x": 115, "y": 1.5, "w": 2.5, "kind": "wood"},
			{"x": 135, "y": 1.8, "w": 3, "kind": "metal", "move": {"axis": "x", "range": 1.5, "speed": 2}},
			{"x": 105, "y": 10.5, "w": 7, "kind": "cloud"},
		],
		"crumble": [{"x": 95, "y": 1.5, "w": 2}, {"x": 155, "y": 0.8, "w": 2.5}],
		"springs": [{"x": 99, "y": 0}],
		"blocks": blocks,
		"enemies": [
			{"kind": "roomba", "x": 10, "y": 0, "range": 5, "speed": 3},
			{"kind": "dustbunny", "x": 32, "y": 2, "range": 4, "speed": 2},
			{"kind": "drone", "x": 55, "y": 6, "range": 3, "speed": 2.5},
			{"kind": "roomba", "x": 66, "y": 1, "range": 5, "speed": 3.5},
			{"kind": "burr", "x": 82, "y": 3, "range": 4, "speed": 2.5},
			{"kind": "drone", "x": 95, "y": 5, "range": 3, "speed": 3},
			{"kind": "roomba", "x": 107, "y": 0, "range": 4, "speed": 3},
			{"kind": "dustbunny", "x": 127, "y": 3, "range": 4, "speed": 2},
			{"kind": "roomba", "x": 145, "y": 1, "range": 5, "speed": 3.5},
			{"kind": "drone", "x": 165, "y": 4, "range": 4, "speed": 3},
			{"kind": "burr", "x": 172, "y": 0, "range": 6, "speed": 3},
		],
		"items": items,
		"tags": [Vector2(86, 6.9), Vector2(107, 11.6), Vector2(148, 8.6)],
		"checkpoints": [Vector2(109, 0)],
		"hazards": [],
	}


# ---------------------------------------------------------------------------
static func park() -> Dictionary:
	var blocks := []
	blocks += row(10, 3.5, "?B?B?")
	blocks += row(12, 7.5, "C")
	blocks += row(30, 3.5, "BBMBB")
	blocks += row(64, 3.5, "?S?")
	blocks += row(95, 3.5, "B?B")
	blocks += row(112, 4.5, "BHB")
	blocks += row(146, 3.5, "?B?B?")
	blocks += row(148, 7.5, "U")
	blocks += row(190, 3.5, "BBB")
	var items := []
	items += bones(2, 0.8, 4)
	items += arc(20.8, 0)
	items += bones(47, 2.8, 4)
	items += arc(54.5, 1)
	items += [["bone", 74, 1.8], ["bone", 79, 3.4], ["bone", 83, 2.8]]
	items += bones(94.3, 11.6, 4, 1.1)
	items += bones(107, 1.8, 6)
	items += arc(136.5, 1.5)
	items += bones(168, 2.8, 5)
	items += arc(176.5, 0.5)
	items += bones(194, 0.8, 5)
	return {
		"id": "park", "name": "Puppy Park", "subtitle": "Squirrels, skaters and things that go bump.",
		"theme": "park", "spawn": Vector2(0, 0.2), "goal": Vector2(204, 0), "kill_y": -10.0,
		"ground": [[-12, 20, 0], [25, 40, 0], [45, 54, 2], [60, 70, 0], [86, 100, 0], [106, 124, 1], [130, 136, 3], [142, 160, 0], [166, 176, 2], [182, 212, 0]],
		"plats": [
			{"x": 42.5, "y": 1.0, "w": 3, "kind": "wood"},
			{"x": 74, "y": 0.5, "w": 3, "kind": "cloud", "move": {"axis": "x", "range": 2, "speed": 2}},
			{"x": 83, "y": 1.5, "w": 2.5, "kind": "cloud", "move": {"axis": "y", "range": 1.4, "speed": 1.6}},
			{"x": 127, "y": 2.2, "w": 2, "kind": "wood"},
			{"x": 163, "y": 1.2, "w": 2.5, "kind": "cloud", "move": {"axis": "x", "range": 1.0, "speed": 1.5}},
			{"x": 96, "y": 10.5, "w": 5, "kind": "cloud"},
		],
		"crumble": [{"x": 79, "y": 2.0, "w": 2}, {"x": 103, "y": 0.6, "w": 2.2}],
		"springs": [{"x": 89.5, "y": 0}],
		"blocks": blocks,
		"enemies": [
			{"kind": "roomba", "x": 15, "y": 0, "range": 4, "speed": 3},
			{"kind": "dustbunny", "x": 35, "y": 0, "range": 4, "speed": 2.2},
			{"kind": "burr", "x": 50, "y": 2, "range": 3, "speed": 2},
			{"kind": "drone", "x": 66, "y": 3, "range": 3.5, "speed": 3},
			{"kind": "roomba", "x": 96, "y": 0, "range": 3, "speed": 4},
			{"kind": "drone", "x": 103, "y": 4.2, "range": 2, "speed": 2.5},
			{"kind": "roomba", "x": 115, "y": 1, "range": 6, "speed": 3.5},
			{"kind": "burr", "x": 152, "y": 0, "range": 6, "speed": 3},
			{"kind": "dustbunny", "x": 156, "y": 0, "range": 3, "speed": 2.2},
			{"kind": "drone", "x": 170, "y": 5, "range": 3, "speed": 3},
			{"kind": "roomba", "x": 190, "y": 0, "range": 6, "speed": 4},
			{"kind": "burr", "x": 198, "y": 0, "range": 3, "speed": 2.5},
		],
		"items": items,
		"tags": [Vector2(12, 9.6), Vector2(97, 12.1), Vector2(133, 7.2)],
		"checkpoints": [Vector2(87, 0)],
		"hazards": [[62, 63.4, 0], [186, 188, 0]],
	}


# ---------------------------------------------------------------------------
static func depot() -> Dictionary:
	var blocks := []
	blocks += row(8, 3.5, "?C?")
	blocks += row(32, 3.5, "BSB")
	blocks += row(48, 5.0, "?H?")
	var items := []
	items += bones(2, 0.8, 3)
	items += arc(22.5, 0)
	items += bones(28, 0.8, 3)
	items += arc(40.5, 0.5)
	items += bones(58, 0.8, 3)
	return {
		"id": "depot", "name": "Mailman's Junkyard", "subtitle": "He's been delivering bad news for years. Bark back.",
		"theme": "depot", "spawn": Vector2(0, 0.2), "goal": Vector2(97, 0), "kill_y": -10.0,
		"ground": [[-12, 22, 0], [27, 40, 0], [45, 52, 1.5], [57, 104, 0]],
		"plats": [],
		"crumble": [],
		"springs": [],
		"blocks": blocks,
		"enemies": [
			{"kind": "roomba", "x": 15, "y": 0, "range": 4, "speed": 3.5},
			{"kind": "burr", "x": 34, "y": 0, "range": 4, "speed": 2.5},
			{"kind": "drone", "x": 42.5, "y": 3.5, "range": 2, "speed": 2.5},
			{"kind": "roomba", "x": 49, "y": 1.5, "range": 2, "speed": 3},
		],
		"items": items,
		"tags": [Vector2(9, 7.2), Vector2(42.5, 6.0), Vector2(78, 6.0)],
		"checkpoints": [Vector2(60, 0)],
		"hazards": [],
		"boss": {"id": "mailman", "x": 87, "y": 0, "arena_min": 64, "arena_max": 92},
	}


# ---------------------------------------------------------------------------
static func kitchen() -> Dictionary:
	var blocks := []
	blocks += row(10, 3.5, "B?B")
	blocks += row(34, 3.5, "?M?")
	blocks += row(36, 7.5, "H")
	blocks += row(70, 3.5, "BSB")
	blocks += row(104, 3.5, "?B?B?")
	blocks += row(106, 7.5, "U")
	blocks += row(138, 3.5, "BCB")
	blocks += row(160, 3.5, "???")
	var items := []
	items += bones(2, 0.8, 4)
	items += arc(24.5, 0)
	items += bones(30, 0.8, 4)
	items += arc(46.5, 0.5)
	items += bones(64, 0.8, 5)
	items += [["bone", 86, 2.8], ["bone", 88, 2.8]]
	items += bones(100, 0.8, 3)
	items += arc(126.5, 0.5)
	items += bones(140, 0.8, 3)
	items += bones(152, 0.8, 6)
	return {
		"id": "kitchen", "name": "Kitchen Chaos", "subtitle": "Somebody left the pantry open.",
		"theme": "kitchen", "spawn": Vector2(0, 0.2), "goal": Vector2(176, 0), "kill_y": -10.0,
		"ground": [[-12, 24, 0], [28, 46, 0], [50, 58, 1.5], [62, 78, 0], [82, 96, 2], [99, 114, 0], [118, 126, 1.5], [130, 146, 0], [150, 184, 0]],
		"plats": [
			{"x": 72, "y": 6.5, "w": 4, "kind": "wood"},
			{"x": 94, "y": 10.0, "w": 4, "kind": "cloud"},
			{"x": 112, "y": 6.0, "w": 4, "kind": "wood", "move": {"axis": "x", "range": 1.5, "speed": 1.5}},
		],
		"crumble": [{"x": 128, "y": 2.2, "w": 2}],
		"springs": [{"x": 91, "y": 2}],
		"blocks": blocks,
		"enemies": [
			{"kind": "roomba", "x": 14, "y": 0, "range": 4, "speed": 3},
			{"kind": "dustbunny", "x": 38, "y": 0, "range": 4, "speed": 2},
			{"kind": "roomba", "x": 55, "y": 1.5, "range": 2.5, "speed": 3},
			{"kind": "drone", "x": 67, "y": 3.2, "range": 3, "speed": 3},
			{"kind": "roomba", "x": 86, "y": 2, "range": 2.5, "speed": 3},
			{"kind": "burr", "x": 108, "y": 0, "range": 4, "speed": 2.5},
			{"kind": "dustbunny", "x": 122, "y": 1.5, "range": 2, "speed": 2},
			{"kind": "roomba", "x": 141, "y": 0, "range": 4, "speed": 3.5},
			{"kind": "drone", "x": 157, "y": 3.2, "range": 3, "speed": 3},
			{"kind": "burr", "x": 168, "y": 0, "range": 5, "speed": 3},
		],
		"items": items,
		"tags": [Vector2(36, 9.6), Vector2(94, 11.2), Vector2(161, 6.8)],
		"checkpoints": [Vector2(100, 0)],
		"hazards": [[65, 66.5, 0]],
	}


# ---------------------------------------------------------------------------
static func laundry() -> Dictionary:
	var blocks := []
	blocks += row(8, 3.5, "?C?")
	blocks += row(28, 3.5, "BSB")
	blocks += row(44, 5.0, "?H?")
	var items := []
	items += bones(2, 0.8, 3)
	items += arc(20.5, 0)
	items += bones(25, 0.8, 2)
	items += arc(48.5, 1)
	items += arc(60.5, 0)
	items += bones(66, 0.8, 3)
	return {
		"id": "laundry", "name": "Laundry Day", "subtitle": "Something is humming behind the dryer...",
		"theme": "laundry", "spawn": Vector2(0, 0.2), "goal": Vector2(109, 0), "kill_y": -10.0,
		"ground": [[-12, 20, 0], [24, 36, 0], [40, 48, 1.5], [52, 60, 0], [64, 118, 0]],
		"plats": [{"x": 32, "y": 6.5, "w": 3, "kind": "wood"}],
		"crumble": [],
		"springs": [],
		"blocks": blocks,
		"enemies": [
			{"kind": "roomba", "x": 14, "y": 0, "range": 4, "speed": 3.5},
			{"kind": "burr", "x": 31, "y": 0, "range": 3, "speed": 2.5},
			{"kind": "drone", "x": 50, "y": 3.0, "range": 2, "speed": 2.5},
			{"kind": "roomba", "x": 56, "y": 0, "range": 2, "speed": 3},
		],
		"items": items,
		"tags": [Vector2(9, 7.2), Vector2(32, 8.0), Vector2(86, 6.0)],
		"checkpoints": [Vector2(67, 0)],
		"hazards": [],
		"boss": {"id": "vacuum", "x": 98, "y": 0, "arena_min": 74, "arena_max": 104},
	}


# ---------------------------------------------------------------------------
static func sewer() -> Dictionary:
	var blocks := []
	blocks += row(10, 3.5, "B?B")
	blocks += row(30, 3.5, "?M?")
	blocks += row(60, 3.5, "BHB")
	blocks += row(90, 3.5, "?B?B?")
	blocks += row(92, 7.5, "C")
	var items := []
	items += bones(2, 0.8, 4)
	items += arc(22.5, 0)
	items += bones(27, 0.8, 2)
	items += bones(45, -0.2, 4)
	items += arc(52.5, -0.5)
	items += bones(72, 2.3, 4)
	items += arc(100.5, 0.5)
	items += bones(105, 1.8, 3)
	items += arc(112.5, 0.5)
	return {
		"id": "sewer", "name": "Sewer Run", "subtitle": "Long live the king? Not on our watch.",
		"theme": "sewer", "spawn": Vector2(0, 0.2), "goal": Vector2(160, 0), "kill_y": -10.0,
		"ground": [[-12, 22, 0], [26, 40, 0], [44, 52, -1], [56, 66, 0], [70, 82, 1.5], [86, 100, 0], [104, 112, 1], [116, 176, 0]],
		"plats": [
			{"x": 76, "y": 5.5, "w": 3, "kind": "metal", "move": {"axis": "x", "range": 2, "speed": 1.5}},
			{"x": 108, "y": 5.0, "w": 3, "kind": "metal"},
		],
		"crumble": [{"x": 54, "y": 0.5, "w": 2}],
		"springs": [],
		"blocks": blocks,
		"enemies": [
			{"kind": "roomba", "x": 14, "y": 0, "range": 4, "speed": 3.5},
			{"kind": "dustbunny", "x": 34, "y": 0, "range": 3, "speed": 2.2},
			{"kind": "roomba", "x": 48, "y": -1, "range": 3, "speed": 3},
			{"kind": "drone", "x": 68, "y": 5.5, "range": 3, "speed": 3},
			{"kind": "roomba", "x": 76, "y": 1.5, "range": 4, "speed": 3.5},
			{"kind": "burr", "x": 95, "y": 0, "range": 4, "speed": 3},
			{"kind": "dustbunny", "x": 108, "y": 1, "range": 2, "speed": 2},
			{"kind": "drone", "x": 113, "y": 4.5, "range": 3, "speed": 3},
		],
		"items": items,
		"tags": [Vector2(92, 9.6), Vector2(108, 6.6), Vector2(132, 6.0)],
		"checkpoints": [Vector2(118, 0)],
		"hazards": [[63, 64.5, 0]],
		"boss": {"id": "ratking", "x": 148, "y": 0, "arena_min": 124, "arena_max": 154},
	}


# ---------------------------------------------------------------------------
static func snow() -> Dictionary:
	var blocks := []
	blocks += row(8, 3.5, "B?B?B")
	blocks += row(42, 6.0, "?S?")
	blocks += row(68, 3.5, "BMB")
	blocks += row(96, 3.5, "?H?")
	var items := []
	items += bones(2, 0.8, 4)
	items += arc(20.5, 0.3)
	items += bones(26, 1.8, 4)
	items += arc(48.5, 1.5)
	items += bones(54, 1.8, 3)
	items += bones(64, 0.8, 3)
	items += arc(90.5, 0.8)
	items += bones(99, 0.8, 3)
	items += arc(104.5, 0)
	return {
		"id": "snow", "name": "Snowy Peaks", "subtitle": "Big footprints in fresh snow...",
		"theme": "snow", "spawn": Vector2(0, 0.2), "goal": Vector2(151, 0), "kill_y": -10.0,
		"ground": [[-12, 20, 0], [24, 34, 1], [38, 48, 2.5], [52, 60, 1], [64, 78, 0], [82, 90, 2], [94, 104, 0], [108, 166, 0]],
		"plats": [
			{"x": 30, "y": 5.5, "w": 3, "kind": "ice"},
			{"x": 73, "y": 7.5, "w": 4, "kind": "ice", "move": {"axis": "x", "range": 2, "speed": 1.5}},
		],
		"crumble": [{"x": 62, "y": 2, "w": 2}],
		"springs": [],
		"blocks": blocks,
		"enemies": [
			{"kind": "roomba", "x": 13, "y": 0, "range": 4, "speed": 3},
			{"kind": "dustbunny", "x": 28, "y": 1, "range": 3, "speed": 2},
			{"kind": "drone", "x": 56, "y": 4.5, "range": 3, "speed": 2.5},
			{"kind": "roomba", "x": 71, "y": 0, "range": 4, "speed": 3.5},
			{"kind": "burr", "x": 86, "y": 2, "range": 2, "speed": 2.5},
			{"kind": "dustbunny", "x": 100, "y": 0, "range": 3, "speed": 2},
			{"kind": "drone", "x": 101, "y": 4.5, "range": 2, "speed": 3},
		],
		"items": items,
		"tags": [Vector2(30, 7.0), Vector2(73, 9.2), Vector2(122, 6.0)],
		"checkpoints": [Vector2(110, 0)],
		"hazards": [],
		"boss": {"id": "yeti", "x": 142, "y": 0, "arena_min": 116, "arena_max": 146},
	}


# ---------------------------------------------------------------------------
static func forest() -> Dictionary:
	var blocks := []
	blocks += row(10, 3.5, "?B?")
	blocks += row(32, 3.5, "BSB")
	blocks += row(62, 3.5, "B?B?B")
	blocks += row(64, 7.5, "U")
	blocks += row(93, 3.5, "BHB")
	var items := []
	items += bones(2, 0.8, 4)
	items += arc(24.5, 0)
	items += bones(29, 0.8, 2)
	items += bones(46, 2.8, 4)
	items += arc(54.5, 0.5)
	items += bones(76, 2.3, 4)
	items += arc(86.5, 0.5)
	items += bones(91, 0.8, 2)
	items += bones(108, 2.8, 3)
	return {
		"id": "forest", "name": "Howling Woods", "subtitle": "Stay on the path. Something is watching.",
		"theme": "forest", "spawn": Vector2(0, 0.2), "goal": Vector2(163, 0), "kill_y": -10.0,
		"ground": [[-12, 24, 0], [28, 40, 0], [44, 54, 2], [58, 70, 0], [74, 86, 1.5], [90, 102, 0], [106, 116, 2], [120, 180, 0]],
		"plats": [
			{"x": 49, "y": 6.5, "w": 3, "kind": "wood"},
			{"x": 111, "y": 6.0, "w": 3, "kind": "wood", "move": {"axis": "y", "range": 1.2, "speed": 1.5}},
		],
		"crumble": [],
		"springs": [],
		"blocks": blocks,
		"enemies": [
			{"kind": "roomba", "x": 14, "y": 0, "range": 4, "speed": 3.5},
			{"kind": "drone", "x": 36, "y": 5.5, "range": 3, "speed": 3},
			{"kind": "burr", "x": 49, "y": 2, "range": 3, "speed": 2.5},
			{"kind": "roomba", "x": 66, "y": 0, "range": 3, "speed": 3.5},
			{"kind": "dustbunny", "x": 80, "y": 1.5, "range": 3, "speed": 2.2},
			{"kind": "drone", "x": 88, "y": 4.0, "range": 2, "speed": 3},
			{"kind": "burr", "x": 92, "y": 0, "range": 1.5, "speed": 2},
			{"kind": "roomba", "x": 110, "y": 2, "range": 3, "speed": 3},
		],
		"items": items,
		"tags": [Vector2(64, 9.6), Vector2(49, 8.0), Vector2(134, 6.0)],
		"checkpoints": [Vector2(122, 0)],
		"hazards": [[98, 99.5, 0]],
		"boss": {"id": "wolf", "x": 152, "y": 0, "arena_min": 128, "arena_max": 158},
	}


# ---------------------------------------------------------------------------
static func lair() -> Dictionary:
	var blocks := []
	blocks += row(8, 3.5, "?C?")
	blocks += row(30, 5.0, "BSB")
	blocks += row(56, 4.0, "?H?")
	blocks += row(70, 3.5, "BMB")
	blocks += row(98, 3.5, "?B?")
	var items := []
	items += bones(2, 0.8, 4)
	items += arc(22.5, 0.5)
	items += bones(27, 1.8, 2)
	items += arc(48.5, 1.5)
	items += bones(53, 1.3, 2)
	items += arc(62.5, 0)
	items += bones(67, 0.8, 2)
	items += bones(84, 2.3, 3)
	items += arc(92.5, 0.5)
	items += bones(112, 1.8, 3)
	return {
		"id": "lair", "name": "The Shadow's Lair", "subtitle": "The source of every nightmare. End it.",
		"theme": "lair", "spawn": Vector2(0, 0.2), "goal": Vector2(167, 0), "kill_y": -10.0,
		"ground": [[-12, 22, 0], [26, 36, 1], [40, 48, 2.5], [52, 62, 0.5], [66, 78, 0], [82, 92, 1.5], [96, 106, 0], [110, 118, 1], [122, 184, 0]],
		"plats": [
			{"x": 45, "y": 6.5, "w": 3, "kind": "stone", "move": {"axis": "x", "range": 2, "speed": 1.8}},
			{"x": 101, "y": 7.0, "w": 3, "kind": "stone"},
		],
		"crumble": [{"x": 80, "y": 1.0, "w": 2}],
		"springs": [],
		"blocks": blocks,
		"enemies": [
			{"kind": "roomba", "x": 14, "y": 0, "range": 4, "speed": 3.5},
			{"kind": "drone", "x": 18, "y": 4.0, "range": 3, "speed": 3},
			{"kind": "dustbunny", "x": 33, "y": 1, "range": 2.5, "speed": 2.2},
			{"kind": "burr", "x": 44, "y": 2.5, "range": 3, "speed": 2.5},
			{"kind": "roomba", "x": 58, "y": 0.5, "range": 3, "speed": 3.5},
			{"kind": "drone", "x": 72, "y": 6.0, "range": 3, "speed": 3},
			{"kind": "roomba", "x": 88, "y": 1.5, "range": 3, "speed": 3.5},
			{"kind": "dustbunny", "x": 101, "y": 0, "range": 3, "speed": 2.2},
			{"kind": "drone", "x": 114, "y": 4.5, "range": 3, "speed": 3},
		],
		"items": items,
		"tags": [Vector2(31, 7.1), Vector2(101, 8.6), Vector2(138, 6.0)],
		"checkpoints": [Vector2(124, 0)],
		"hazards": [[74, 75.5, 0], [103, 104.5, 0]],
		"boss": {"id": "shadow", "x": 156, "y": 0, "arena_min": 132, "arena_max": 162},
	}
