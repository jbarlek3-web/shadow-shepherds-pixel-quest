class_name Dogs
extends RefCounted
## Character roster. Art comes from the pixel sprite pack (assets/sprites/<sprite>_*.png).
## Sniper = dark black-and-tan shepherd, blue collar. Stealth: fast, double jump, Shadow Dash.
## Keeley = golden-tan shepherd, red collar. Power: high jump, Sonic Bark, ground pound, breaks bricks.

static var SPECS := {
	"sniper": {
		"id": "sniper",
		"name": "Sniper",
		"title": "Stealth Specialist",
		"sprite": "sniper",
		"run": 9.2,
		"jump": 16.0,
		"air_jumps": 1,
		"ability": "dash",
		"ability_name": "Shadow Dash",
		"can_pound": false,
		"breaks_bricks": false,
		"length": 2.25,             ## on-screen body length in meters (idle frame)
		"glow": Color("ffcf33"),
		"aura": Color("3a3340"),
	},
	"keeley": {
		"id": "keeley",
		"name": "Keeley",
		"title": "Power Specialist",
		"sprite": "keeley",
		"run": 8.4,
		"jump": 18.2,
		"air_jumps": 0,
		"ability": "bark",
		"ability_name": "Sonic Bark",
		"can_pound": true,
		"breaks_bricks": true,
		"length": 2.05,
		"glow": Color("4de3ff"),
		"aura": Color("7fe9ff"),
	},
}


static func get_spec(id: String) -> Dictionary:
	return SPECS[id]


static func other(id: String) -> String:
	return "keeley" if id == "sniper" else "sniper"
