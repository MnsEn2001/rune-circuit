extends RefCounted
## Original, project-owned rules and content. No imported reference resources.

const WEAPONS := {
	"blade": {"name":"Cinder glaive","role":"Vanguard • close range","power":8,"speed":225.0,"reach":112.0,"color":"f2b66d","cost":0,"description":"A hooked, ember-forged polearm. Fast, sweeping strikes."},
	"bow": {"name":"Briar bow","role":"Ranger • long range","power":11,"speed":248.0,"reach":360.0,"color":"8ed8a5","cost":130,"description":"A curved living-wood bow. Keep your distance and kite."},
	"staff": {"name":"Tide scepter","role":"Channeler • area magic","power":15,"speed":205.0,"reach":270.0,"color":"8bb9ff","cost":180,"description":"A tidal crystal focus with wide arcs of magical energy."}
}
const WEAPON_ORDER := ["blade","bow","staff"]
const SKILLS := {
	"strike":{"name":"Arc strike","kind":"basic","symbol":"✦","base":14,"cooldown":0.62,"energy":0,"color":"edd8a0","description":"A weapon-dependent, targeted attack."},
	"pulse":{"name":"Prism pulse","kind":"burst","symbol":"◎","base":30,"cooldown":3.6,"energy":12,"color":"6ef0cf","description":"Cast a circular burst at the nearest enemy."},
	"dash":{"name":"Rift step","kind":"dash","symbol":"➤","base":24,"cooldown":4.8,"energy":10,"color":"a8b6ff","description":"Blink in your movement direction, slicing nearby foes."},
	"nova":{"name":"Starfall","kind":"ultimate","symbol":"※","base":73,"cooldown":13.0,"energy":35,"color":"ffcb77","description":"Unleash a stellar shockwave around yourself."}
}
const SKILL_ORDER := ["strike","pulse","dash","nova"]
const ZONES := {
	"grove":{"name":"Lantern Grove","subtitle":"Moss-covered ruins beneath a starlit canopy","min_level":1,"mult":1.0,"gold":1.0,"color":"163b3a","accent":"4b8880","enemy":"mote"},
	"quarry":{"name":"Copper Quarry","subtitle":"Silt and copper among abandoned extractors","min_level":3,"mult":1.45,"gold":1.5,"color":"453b34","accent":"b68157","enemy":"crawler"},
	"vault":{"name":"Astral Vault","subtitle":"A fractured observatory suspended in the void","min_level":5,"mult":2.1,"gold":2.0,"color":"282942","accent":"8c87c5","enemy":"wisp"}
}
const ZONE_ORDER := ["grove","quarry","vault"]
const ENEMIES := {
	"mote":{"name":"Lantern mite","hp":45.0,"speed":71.0,"damage":7.0,"reward":9,"xp":10,"radius":21.0,"color":"79d2b0"},
	"crawler":{"name":"Copper hound","hp":65.0,"speed":93.0,"damage":9.0,"reward":12,"xp":15,"radius":24.0,"color":"e7aa77"},
	"wisp":{"name":"Vault phantom","hp":80.0,"speed":81.0,"damage":12.0,"reward":16,"xp":19,"radius":25.0,"color":"a29ce8"},
	"boss":{"name":"Obsidian herald","hp":350.0,"speed":62.0,"damage":19.0,"reward":95,"xp":80,"radius":42.0,"color":"f2b66d"}
}
const GEAR := {
	"linen":{"name":"Wayfarer mantle","slot":"armor","hp":0,"power":0,"rarity":"Common","color":"a1b5b2","cost":0},
	"amber":{"name":"Amberguard vest","slot":"armor","hp":34,"power":2,"rarity":"Rare","color":"85b9ff","cost":100},
	"astral":{"name":"Astral shell","slot":"armor","hp":70,"power":5,"rarity":"Epic","color":"c8a7ff","cost":240},
	"copper_ring":{"name":"Copper coil","slot":"charm","hp":4,"power":4,"rarity":"Common","color":"d0a083","cost":65},
	"star_ring":{"name":"Starglass ring","slot":"charm","hp":14,"power":9,"rarity":"Rare","color":"85b9ff","cost":170}
}
const GEAR_ORDER := ["linen","amber","astral","copper_ring","star_ring"]
const CONTRACTS := [
	{"id":"first_light","name":"First light","description":"Defeat 12 hostile creatures.","counter":"kills","goal":12,"gold":80,"shards":3},
	{"id":"circuit_runner","name":"Circuit runner","description":"Clear 3 combat waves.","counter":"waves","goal":3,"gold":120,"shards":5},
	{"id":"break_the_seal","name":"Break the seal","description":"Defeat an Obsidian herald.","counter":"bosses","goal":1,"gold":220,"shards":8}
]
