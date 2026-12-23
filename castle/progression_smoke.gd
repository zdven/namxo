extends SceneTree

const Progression = preload("./progression.gd")
const SAVE_PATH = "user://qa_castle_progress.cfg"
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)


func _run() -> void:
	var path := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var progress = Progression.new()
	progress.save_path = SAVE_PATH
	check(not progress.load_progress() and progress.hp == 100 and progress.level == 1, "missing save defaults")
	check(not progress.heal() and progress.potions == 2, "full HP cannot waste potion")
	progress.hp = 31
	check(progress.heal() and progress.hp == 73 and progress.potions == 1, "potion heals 42")
	check(progress.claim_egg() and not progress.claim_egg(), "egg once")
	check(progress.hatch_egg() and not progress.hatch_egg(), "hatch once")
	check(progress.active_pets == ["dragon"] and progress.pet_level("Anak Naga") == 1, "auto equip and alias")
	check(progress.acquire_cloud() and not progress.acquire_cloud(), "acquire cloud once")
	check(not progress.toggle_pet("cloud") and not progress.toggle_pet("unknown"), "limit and invalid pet")
	for i in range(10):
		progress.defeat_goblin()
	check(progress.essence == 100 and progress.goblin_skill_unlocked and progress.xp == 360, "goblin loot and XP")
	check(progress.pet_level("dragon") == 4, "pet XP trains equipped pet")
	check(progress.upgrade_pet("dragon") and progress.pet_level("dragon") == 5 and progress.essence == 65, "pet essence upgrade")
	progress.defeat_boss()
	check(progress.max_hp == 125 and progress.hp == 98 and progress.fire_unlocked and progress.fire_rank == 1, "first boss reward")
	check(progress.upgrade_fire() and progress.fire_rank == 2 and progress.essence == 35, "fire upgrade")
	check(progress.slot_limit() == 2 and progress.toggle_pet("cloud"), "level 10 slot")
	progress.defeat_boss()
	check(progress.max_hp == 125 and progress.fire_rank == 2, "boss cannot stack first-time reward")
	progress.gain_xp(600)
	check(progress.level == 26 and progress.slot_limit() == 3, "level 25 slot")
	check(progress.acquire_fox() and progress.active_pets == ["dragon", "cloud", "fox"], "third slot equips fox")
	check(progress.cycle_weapon() == "Pedang Penjaga", "weapon rotation")
	check(progress.save_progress() == OK, "save succeeds")
	var restored = Progression.new()
	restored.save_path = SAVE_PATH
	check(restored.load_progress(), "read from disk")
	check(restored.active_pets == ["dragon", "cloud", "fox"] and restored.max_hp == 125 and restored.fire_rank == 2, "party/core persist")
	check(restored.weapon_name() == "Pedang Penjaga" and restored.essence == 35 and restored.potions == 1, "gear/consumables persist")
	restored.reset_run()
	check(restored.hp == 125 and restored.potions == 2 and restored.fire_unlocked, "reset heals, preserves progression")
	var fp := FileAccess.open(path, FileAccess.WRITE)
	fp.store_string("invalid save data, not config")
	fp.close()
	check(not restored.load_progress() and restored.hp == 100 and restored.pet_ids.is_empty(), "corrupt file defaults")
	DirAccess.remove_absolute(path)
	for failure in failures:
		push_error(failure)
	print("progression smoke: ", "PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)
