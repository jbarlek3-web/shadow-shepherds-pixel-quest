class_name Bosses
extends RefCounted
## Boss roster. Every boss runs the same state machine (Boss.gd):
## PATROL (walks, maybe throws) -> WINDUP -> CHARGE into a wall -> STUNNED (stomp now!)
## A sonic bark also stuns. At 1 HP they ENRAGE (faster, triple volleys).
## Per-boss data changes the look, toughness, speed and what they throw.
##
## projectile: "letter" | "dust" | "snow" | "orb" | "" (none: charges more often instead)

static var SPECS := {
	"mailman": {
		"name": "THE MAILMAN", "sprite": "boss_mailman", "height": 3.5, "half": Vector2(1.0, 1.6),
		"face": 1.0, "hp": 3, "walk": 3.2, "charge": 10.0, "patrol": 3.6,
		"projectile": "letter", "throw_every": 2.2, "intro": "THE MAILMAN!", "defeat": "Mailman defeated!",
	},
	"vacuum": {
		"name": "THE VAC-3000", "sprite": "boss_vacuum", "height": 3.4, "half": Vector2(1.2, 1.5),
		"face": -1.0, "hp": 3, "walk": 2.8, "charge": 11.0, "patrol": 3.4,
		"projectile": "dust", "throw_every": 2.0, "intro": "THE VAC-3000!", "defeat": "Vacuum unplugged!",
	},
	"ratking": {
		"name": "THE RAT KING", "sprite": "boss_ratking", "height": 2.4, "half": Vector2(1.6, 0.9),
		"face": -1.0, "hp": 4, "walk": 4.2, "charge": 12.5, "patrol": 2.2,
		"projectile": "", "throw_every": 0.0, "intro": "THE RAT KING!", "defeat": "The Rat King is dethroned!",
	},
	"yeti": {
		"name": "THE YETI", "sprite": "boss_yeti", "height": 4.0, "half": Vector2(1.2, 1.8),
		"face": -1.0, "hp": 4, "walk": 2.6, "charge": 9.5, "patrol": 3.4,
		"projectile": "snow", "throw_every": 1.8, "intro": "THE YETI!", "defeat": "The Yeti melts away!",
	},
	"wolf": {
		"name": "THE DIRE WOLF", "sprite": "boss_wolf", "height": 2.9, "half": Vector2(1.5, 1.1),
		"face": -1.0, "hp": 4, "walk": 4.6, "charge": 13.5, "patrol": 2.0,
		"projectile": "", "throw_every": 0.0, "intro": "THE DIRE WOLF!", "defeat": "The Dire Wolf flees!",
	},
	"shadow": {
		"name": "THE SHADOW", "sprite": "boss_shadow", "height": 3.1, "half": Vector2(1.6, 1.2),
		"face": -1.0, "hp": 5, "walk": 3.6, "charge": 13.0, "patrol": 2.6,
		"projectile": "orb", "throw_every": 1.6, "intro": "FINAL BOSS: THE SHADOW!", "defeat": "The Shadow is banished!",
	},
}


static func get_spec(id: String) -> Dictionary:
	return SPECS.get(id, SPECS["mailman"])
