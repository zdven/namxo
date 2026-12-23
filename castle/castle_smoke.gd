extends SceneTree

var failures := PackedStringArray()

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, msg: String) -> void:
	if not ok:
		failures.append(msg)
		push_error(msg)

func _settle(n := 3) -> void:
	for i in n:
		await physics_frame

func _run() -> void:
	var game = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(game)
	await _settle()
	game.progress.save_path = "user://namxo_castle_e2e_smoke.cfg"
	_check(game.scene_name == "lobby" and game.camera.current and game.avatar.hips.size() == 2,"Godot entry must open the 3D lobby with the jointed hero")
	_check(game.bank.records.size() >= 4 and game.bank.foliage_keys.size() == 2,"Castle models and fir material swaps load without network")
	game.open_menu("Loadout")
	_check(game.menu == "Loadout" and not game.controls.enabled_controls,"Loadout must disable gameplay inputs")
	game.open_menu("Loadout")
	game.choose_map("castle")
	game.controls.mode = "Keyboard"
	await _settle(9)
	_check(game.player.is_on_floor() and game.foes.size() == 2,"Castle floor and two goblins")
	_check(not game.ui.quick.visible and not game.ui.joystick.visible,"Keyboard hides only touch controls")
	_check(game.ui.meter.visible and game.ui.minimap.visible and game.ui.hp.text.ends_with("HP"),"Keyboard preserves readable health and minimap")
	game.controls.mode = "Touch"
	await process_frame
	await process_frame
	_check(game.ui.quick.visible and game.ui.joystick.visible and game.ui.quick.get_child_count() == 5,"Touch HUD has five round actions and a joystick")
	_check(game.ui.potion.icon != null and game.ui.potion_count.text == str(game.progress.potions),"Potion action keeps a legible count")
	game.controls.mode = "Keyboard"
	await _settle()
	var start: Vector3 = game.player.position
	var e := InputEventKey.new()
	e.physical_keycode = KEY_W
	e.keycode = KEY_W
	e.pressed = true
	Input.parse_input_event(e)
	await _settle(17)
	e = InputEventKey.new()
	e.physical_keycode = KEY_W
	e.keycode = KEY_W
	e.pressed = false
	Input.parse_input_event(e)
	await _settle(3)
	_check(game.player.position.distance_to(start) > .80 and game.avatar.motion > .07,"Movement must advance and animate the hero")
	game.player.position = Vector3(0,.05,-6)
	game._interact()
	_check(game.scene_name=="castle","Gate stays locked while goblin guards remain")
	for goblin: Dictionary in game.foes:
		var actor: Node3D = goblin["node"]
		game.player.position = actor.position + Vector3(0,.05,1.15)
		game.avatar.rotation.y = PI
		game.attack_cooldown = 0
		game._attack(false)
		game.attack_cooldown = 0
		game._attack(false)
		game.attack_cooldown = 0
		game._attack(false)
	_check(game.kills==2 and game.progress.essence>=20,"Combat defeats guards and awards essence")
	game.player.position = Vector3(0,.05,-6)
	game._interact()
	await _settle()
	_check(game.scene_name=="nursery","Defeating both guards opens the nursery")
	game.player.position = Vector3(1,0,1.1)
	game._interact();game._interact()
	_check(game.progress.hatched and "dragon" in game.progress.pet_ids and game.companions.size()>0,"Find, hatch, and carry an offline dragon pet")
	game.player.position = Vector3(0,.05,-3.2)
	game._interact()
	await _settle()
	_check(game.scene_name=="summit" and game.boss_hp==1000,"Nursery connects to full-HP dragon")
	game.player.position = Vector3(0,.05,-2.5)
	game.avatar.rotation.y = PI
	for i in 11:
		game.attack_cooldown = 0
		game._attack(false)
	_check(game.boss_hp<=0 and game.progress.fire_unlocked and game.progress.fire_rank>=1,"Boss defeat grants Fire skill")
	game._interact()
	await _settle()
	_check(game.scene_name=="lobby" and game.progress.fire_unlocked,"Return to lobby with reward retained")
	game.choose_map("forest")
	await _settle()
	_check(game.scene_name=="forest" and game.forest.camera.current,"Existing Moonwood remains playable from lobby")
	game.choose_map("lobby")
	await _settle()
	game.queue_free()
	await process_frame
	var file := ProjectSettings.globalize_path("user://namxo_castle_e2e_smoke.cfg")
	if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	if failures.is_empty(): print("CASTLE SMOKE PASS: lobby, movement/animation, goblins, progression, hatch/pet, boss, reward, Moonwood.")
	quit(0 if failures.is_empty() else 1)
