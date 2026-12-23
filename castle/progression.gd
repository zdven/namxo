extends RefCounted

const BASE_HP: int = 100
const BOSS_HP_BONUS: int = 25
const INITIAL_POTIONS: int = 2
const MAX_PLAYER_LEVEL: int = 60
const MAX_PET_LEVEL: int = 10
const XP_PER_LEVEL: int = 50
const MAX_XP: int = XP_PER_LEVEL * (MAX_PLAYER_LEVEL - 1)
const GOBLIN_ESSENCE: int = 10
const DRAGON: String = "dragon"
const CLOUD: String = "cloud"
const FOX: String = "fox"
const ALL_PETS: Array[String] = [DRAGON, CLOUD, FOX]
const WEAPONS: Array[String] = ["Bilah Bara", "Pedang Penjaga", "Tongkat Awan"]
const PET_LABELS: Dictionary = {DRAGON: "Anak Naga", CLOUD: "Kera Awan", FOX: "Rubah Roh"}

var save_path: String = "user://namxo_castle_progress.cfg"
var last_save_error: Error = OK

var hp: int = BASE_HP
var max_hp: int = BASE_HP
var xp: int = 0
var level: int = 1
var potions: int = INITIAL_POTIONS
var essence: int = 0
var fire_unlocked: bool = false
var fire_rank: int = 0
var goblin_skill_unlocked: bool = false
var goblin_defeats: int = 0
var pet_ids: Array[String] = []
var active_pets: Array[String] = []
var weapon_index: int = 0
var egg_found: bool = false
var hatched: bool = false
var boss_defeated: bool = false

var _pet_levels: Dictionary = {}
var _pet_xp: Dictionary = {}


func load_progress() -> bool:
	_new_profile()
	var data := ConfigFile.new()
	if data.load(save_path) != OK:
		return false
	var version: Variant = data.get_value("meta", "version", 0)
	if typeof(version) != TYPE_INT or version != 1:
		return false
	xp = _int_in(data.get_value("hero", "xp", 0), 0, MAX_XP, 0)
	level = _level_for(xp)
	potions = _int_in(data.get_value("hero", "potions", INITIAL_POTIONS), 0, INITIAL_POTIONS, INITIAL_POTIONS)
	essence = _int_in(data.get_value("hero", "essence", 0), 0, 100, 0)
	weapon_index = _int_in(data.get_value("hero", "weapon_index", 0), 0, WEAPONS.size() - 1, 0)
	goblin_defeats = _int_in(data.get_value("castle", "goblin_defeats", 0), 0, 99999, 0)
	goblin_skill_unlocked = goblin_defeats >= 10
	boss_defeated = _flag(data.get_value("castle", "boss_defeated", false))
	fire_unlocked = boss_defeated
	fire_rank = _int_in(data.get_value("hero", "fire_rank", 1), 1, 3, 1) if fire_unlocked else 0
	max_hp = BASE_HP + (BOSS_HP_BONUS if boss_defeated else 0)
	hp = _int_in(data.get_value("hero", "hp", max_hp), 0, max_hp, max_hp)
	egg_found = _flag(data.get_value("castle", "egg_found", false))
	hatched = _flag(data.get_value("castle", "hatched", false)) and egg_found
	var saved_pets := _pets_in(data.get_value("pets", "owned", []))
	for id in saved_pets:
		if id != DRAGON or hatched:
			pet_ids.append(id)
	if hatched and DRAGON not in pet_ids:
		pet_ids.append(DRAGON)
	var saved_active := _pets_in(data.get_value("pets", "active", []))
	for id in saved_active:
		if id in pet_ids and active_pets.size() < slot_limit():
			active_pets.append(id)
	for id in pet_ids:
		_pet_levels[id] = _int_in(data.get_value("pets", "lv_" + id, 1), 1, MAX_PET_LEVEL, 1)
		_pet_xp[id] = _int_in(data.get_value("pets", "xp_" + id, 0), 0, 49, 0)
	return true


func save_progress() -> Error:
	var data := ConfigFile.new()
	data.set_value("meta", "version", 1)
	data.set_value("hero", "hp", hp)
	data.set_value("hero", "xp", xp)
	data.set_value("hero", "potions", potions)
	data.set_value("hero", "essence", essence)
	data.set_value("hero", "weapon_index", weapon_index)
	data.set_value("hero", "fire_rank", fire_rank)
	data.set_value("castle", "egg_found", egg_found)
	data.set_value("castle", "hatched", hatched)
	data.set_value("castle", "boss_defeated", boss_defeated)
	data.set_value("castle", "goblin_defeats", goblin_defeats)
	data.set_value("pets", "owned", pet_ids)
	data.set_value("pets", "active", active_pets)
	for id in pet_ids:
		data.set_value("pets", "lv_" + id, pet_level(id))
		data.set_value("pets", "xp_" + id, int(_pet_xp.get(id, 0)))
	var temporary := save_path + ".tmp"
	last_save_error = data.save(temporary)
	if last_save_error != OK:
		return last_save_error
	last_save_error = DirAccess.rename_absolute(
		ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(save_path)
	)
	if last_save_error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
	return last_save_error


func reset_run() -> void:
	hp = max_hp
	potions = INITIAL_POTIONS
	save_progress()


func slot_limit() -> int:
	if level >= 25:
		return 3
	if level >= 10:
		return 2
	return 1


func heal() -> bool:
	if potions <= 0 or hp <= 0 or hp >= max_hp:
		return false
	potions -= 1
	hp = mini(hp + 42, max_hp)
	save_progress()
	return true


func gain_xp(amount: int) -> void:
	if amount <= 0:
		return
	_add_xp(amount)
	save_progress()


func defeat_goblin() -> void:
	goblin_defeats = mini(goblin_defeats + 1, 99999)
	goblin_skill_unlocked = goblin_defeats >= 10
	essence = mini(essence + GOBLIN_ESSENCE, 100)
	_add_xp(36)
	save_progress()


func defeat_boss() -> void:
	if boss_defeated:
		_add_xp(90)
	else:
		boss_defeated = true
		fire_unlocked = true
		fire_rank = 1
		max_hp = BASE_HP + BOSS_HP_BONUS
		hp = mini(hp + BOSS_HP_BONUS, max_hp)
		_add_xp(200)
	save_progress()


func claim_egg() -> bool:
	if egg_found:
		return false
	egg_found = true
	save_progress()
	return true


func hatch_egg() -> bool:
	if not egg_found or hatched:
		return false
	hatched = true
	_add_pet(DRAGON)
	save_progress()
	return true


func acquire_cloud() -> bool:
	if CLOUD in pet_ids:
		return false
	_add_pet(CLOUD)
	save_progress()
	return true


func acquire_fox() -> bool:
	if FOX in pet_ids:
		return false
	_add_pet(FOX)
	save_progress()
	return true


func toggle_pet(id: String) -> bool:
	var key := _pet_key(id)
	if key not in pet_ids:
		return false
	if key in active_pets:
		active_pets.erase(key)
	elif active_pets.size() < slot_limit():
		active_pets.append(key)
	else:
		return false
	save_progress()
	return true


func weapon_name() -> String:
	return WEAPONS[clampi(weapon_index, 0, WEAPONS.size() - 1)]


func cycle_weapon() -> String:
	weapon_index = posmod(weapon_index + 1, WEAPONS.size())
	save_progress()
	return weapon_name()


func pet_name(id: String) -> String:
	return str(PET_LABELS.get(_pet_key(id), ""))


func pet_level(id: String) -> int:
	var key := _pet_key(id)
	return int(_pet_levels.get(key, 0)) if key in pet_ids else 0


func upgrade_pet(id: String) -> bool:
	var key := _pet_key(id)
	var current := pet_level(key)
	if current <= 0 or current >= MAX_PET_LEVEL:
		return false
	var cost := 20 + (current - 1) * 5
	if essence < cost:
		return false
	essence -= cost
	_pet_levels[key] = current + 1
	_pet_xp[key] = 0
	save_progress()
	return true


func upgrade_fire() -> bool:
	if not fire_unlocked or fire_rank >= 3:
		return false
	var cost := 20 + fire_rank * 10
	if essence < cost:
		return false
	essence -= cost
	fire_rank += 1
	save_progress()
	return true


func _new_profile() -> void:
	hp = BASE_HP
	max_hp = BASE_HP
	xp = 0
	level = 1
	potions = INITIAL_POTIONS
	essence = 0
	fire_unlocked = false
	fire_rank = 0
	goblin_skill_unlocked = false
	goblin_defeats = 0
	pet_ids.clear()
	active_pets.clear()
	weapon_index = 0
	egg_found = false
	hatched = false
	boss_defeated = false
	_pet_levels.clear()
	_pet_xp.clear()


func _add_pet(id: String) -> void:
	if id not in pet_ids:
		pet_ids.append(id)
		_pet_levels[id] = 1
		_pet_xp[id] = 0
		if active_pets.size() < slot_limit():
			active_pets.append(id)


func _add_xp(amount: int) -> void:
	var safe_amount := clampi(amount, 0, MAX_XP)
	xp = mini(MAX_XP, xp + safe_amount)
	level = _level_for(xp)
	# Active pets train alongside the player, even after the hero reaches the cap.
	for id in active_pets:
		var current := pet_level(id)
		if current <= 0 or current >= MAX_PET_LEVEL:
			continue
		var total: int = int(_pet_xp.get(id, 0)) + floori(float(safe_amount) * 0.5)
		var gained := floori(float(total) / 50.0)
		_pet_levels[id] = mini(current + gained, MAX_PET_LEVEL)
		_pet_xp[id] = total % 50 if int(_pet_levels[id]) < MAX_PET_LEVEL else 0


func _level_for(amount: int) -> int:
	return clampi(1 + floori(float(amount) / float(XP_PER_LEVEL)), 1, MAX_PLAYER_LEVEL)


func _int_in(value: Variant, low: int, high: int, fallback: int) -> int:
	if typeof(value) == TYPE_INT:
		return clampi(value, low, high)
	if typeof(value) == TYPE_FLOAT and is_finite(value):
		return int(clampf(value, low, high))
	return fallback


func _flag(value: Variant) -> bool:
	return value if typeof(value) == TYPE_BOOL else false


func _pet_key(value: String) -> String:
	match value.strip_edges().to_lower():
		"dragon", "anak naga", "anak_naga":
			return DRAGON
		"cloud", "kera awan", "kera_awan":
			return CLOUD
		"fox", "rubah roh", "rubah_roh":
			return FOX
		_:
			return ""


func _pets_in(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if typeof(value) != TYPE_ARRAY and typeof(value) != TYPE_PACKED_STRING_ARRAY:
		return result
	for item in value:
		if typeof(item) != TYPE_STRING:
			continue
		var key := _pet_key(item)
		if key in ALL_PETS and key not in result:
			result.append(key)
	return result
