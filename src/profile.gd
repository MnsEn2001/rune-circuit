extends RefCounted
## Independent gameplay state. JSON-only save; no networking or external services.
signal changed
const Catalog = preload("res://src/catalog.gd")
const SAVE_VERSION := 1
const DEFAULT_PATH := "user://rune_circuit_profile.json"

var level: int = 1
var xp: int = 0
var gold: int = 65
var shards: int = 2
var weapon: String = "blade"
var weapons: Array = ["blade"]
var gear_owned: Array = ["linen"]
var equipment: Dictionary = {"armor":"linen","charm":""}
var ranks: Dictionary = {"strike":1,"pulse":1,"dash":1,"nova":1}
var counters: Dictionary = {"kills":0,"waves":0,"bosses":0}
var claimed: Array = []
var unlocked_wave: Dictionary = {"grove":1,"quarry":1,"vault":1}
var zone: String = "grove"
var save_path: String = DEFAULT_PATH

func xp_target() -> int:
	return 70 + (level - 1) * 40

func max_hp() -> int:
	var n: int = 110 + (level - 1) * 16
	for key in equipment.values():
		if Catalog.GEAR.has(key):
			n += int(Catalog.GEAR[key].hp)
	return n

func power() -> int:
	var n: int = int(Catalog.WEAPONS[weapon].power) + (level - 1) * 3
	for key in equipment.values():
		if Catalog.GEAR.has(key):
			n += int(Catalog.GEAR[key].power)
	return n

func skill_damage(id: String) -> float:
	var s: Dictionary = Catalog.SKILLS[id]
	return (float(s.base) + power()) * (1.0 + (int(ranks[id])-1)*0.24)

func skill_cooldown(id: String) -> float:
	return maxf(0.24,float(Catalog.SKILLS[id].cooldown) * (1.0 - 0.035*(int(ranks[id])-1)))

func add_xp(amount: int) -> int:
	xp += maxi(0,amount)
	var count := 0
	while xp >= xp_target() and level < 99:
		xp -= xp_target()
		level += 1
		count += 1
		shards += 2
	changed.emit()
	return count

func defeat_enemy(reward: int, experience: int, boss: bool) -> int:
	gold += maxi(0,reward)
	counters.kills += 1
	if boss:
		counters.bosses += 1
		shards += 4
	elif int(counters.kills) % 5 == 0:
		shards += 1
	return add_xp(experience)

func finish_wave(wave: int) -> void:
	counters.waves += 1
	gold += 15 + 7 * wave
	shards += 1
	unlocked_wave[zone] = maxi(int(unlocked_wave[zone]),wave+1)
	changed.emit()

func upgrade_cost(id: String) -> int:
	return 2 + int(ranks.get(id,1)) * 2

func upgrade_skill(id: String) -> bool:
	if not ranks.has(id) or int(ranks[id]) >= 10:
		return false
	var cost := upgrade_cost(id)
	if shards < cost:
		return false
	shards -= cost
	ranks[id] += 1
	changed.emit()
	return true

func choose_weapon(id: String) -> bool:
	if not Catalog.WEAPONS.has(id):
		return false
	if not weapons.has(id):
		var cost: int = Catalog.WEAPONS[id].cost
		if gold < cost:
			return false
		gold -= cost
		weapons.append(id)
	weapon = id
	changed.emit()
	return true

func choose_gear(id: String) -> bool:
	if not Catalog.GEAR.has(id):
		return false
	var item: Dictionary = Catalog.GEAR[id]
	if not gear_owned.has(id):
		if gold < int(item.cost):
			return false
		gold -= int(item.cost)
		gear_owned.append(id)
	equipment[item.slot] = id
	changed.emit()
	return true

func claim_contract(id: String) -> bool:
	for quest in Catalog.CONTRACTS:
		if quest.id == id and not claimed.has(id) and int(counters[quest.counter]) >= int(quest.goal):
			gold += int(quest.gold)
			shards += int(quest.shards)
			claimed.append(id)
			changed.emit()
			return true
	return false

func choose_zone(id: String) -> bool:
	if not Catalog.ZONES.has(id) or level < int(Catalog.ZONES[id].min_level):
		return false
	zone = id
	changed.emit()
	return true

func serialize() -> Dictionary:
	return {"version":SAVE_VERSION,"level":level,"xp":xp,"gold":gold,"shards":shards,
		"weapon":weapon,"weapons":weapons,"gear_owned":gear_owned,"equipment":equipment,
		"ranks":ranks,"counters":counters,"claimed":claimed,"unlocked_wave":unlocked_wave,"zone":zone}

func save() -> bool:
	var tmp := save_path + ".tmp"
	var file := FileAccess.open(tmp,FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(serialize()))
	file.flush()
	file.close()
	return DirAccess.rename_absolute(tmp,save_path) == OK

func load_profile() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var file := FileAccess.open(save_path,FileAccess.READ)
	if file == null:
		return false
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:
		return false
	var data: Variant = json.data
	if not data is Dictionary or int(data.get("version",-1)) != SAVE_VERSION:
		return false
	for key in ["ranks","counters","equipment","unlocked_wave"]:
		if not data.get(key) is Dictionary:
			return false
	for key in ["weapons","gear_owned","claimed"]:
		if not data.get(key) is Array:
			return false
	level = clampi(int(data.get("level",1)),1,99)
	xp = clampi(int(data.get("xp",0)),0,xp_target()-1)
	gold = clampi(int(data.get("gold",65)),0,1000000000)
	shards = clampi(int(data.get("shards",2)),0,1000000000)
	weapons = ["blade"]
	for key in data.weapons:
		if Catalog.WEAPONS.has(key) and not weapons.has(key):
			weapons.append(key)
	weapon = str(data.get("weapon","blade"))
	if not weapons.has(weapon):
		weapon = "blade"
	gear_owned = ["linen"]
	for key in data.gear_owned:
		if Catalog.GEAR.has(key) and not gear_owned.has(key):
			gear_owned.append(key)
	for slot in equipment.keys():
		var id: String = str(data.equipment.get(slot,""))
		if gear_owned.has(id) and Catalog.GEAR[id].slot == slot:
			equipment[slot] = id
	for key in ranks.keys():
		ranks[key] = clampi(int(data.ranks.get(key,1)),1,10)
	for key in counters.keys():
		counters[key] = clampi(int(data.counters.get(key,0)),0,1000000000)
	claimed = []
	for quest in Catalog.CONTRACTS:
		if data.claimed.has(quest.id):
			claimed.append(quest.id)
	for key in unlocked_wave.keys():
		unlocked_wave[key] = clampi(int(data.unlocked_wave.get(key,1)),1,9999)
	zone = str(data.get("zone","grove"))
	if not Catalog.ZONES.has(zone) or level < int(Catalog.ZONES[zone].min_level):
		zone = "grove"
	changed.emit()
	return true
