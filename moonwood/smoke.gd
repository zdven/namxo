extends SceneTree

var failures: PackedStringArray = []

func _initialize() -> void:
	_run.call_deferred()

func _assert(ok: bool, context: String) -> void:
	if not ok:
		failures.append(context)
		push_error(context)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

func _touch(index: int, at: Vector2, pressed: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = pressed
	return e

func _drag(index: int, at: Vector2, relative: Vector2) -> InputEventScreenDrag:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = at
	e.relative = relative
	return e

func _key(code: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)

func _run() -> void:
	var main_scene := str(ProjectSettings.get_setting("application/run/main_scene"))
	var game = load(main_scene).instantiate()
	root.add_child(game)
	await _frames(7)
	_assert(game is Node3D and game.camera is Camera3D and game.camera.current, "Main scene must start in 3D with a current camera.")
	_assert(game.player.is_on_floor(), "Spawn must settle on the ground.")
	_assert(game.music.playing and game.music.stream.loop and game.step_sound.stream != null and game.rune_sound.stream != null, "Ambient loop and effects must be loaded.")
	var local_start: Vector3 = game.player.position
	_key(KEY_D, true)
	await _frames(21)
	_key(KEY_D, false)
	_assert(game.player.position.x > local_start.x + 1.0, "Keyboard right must move on X: %s to %s." % [local_start, game.player.position])
	await _frames(12)
	var before: Vector3 = game.player.position
	_key(KEY_W, true)
	await _frames(21)
	_key(KEY_W, false)
	await _frames(12)
	_assert(game.player.position.z < before.z - 1.0, "Keyboard forward must move in depth.")
	before = game.player.position
	_key(KEY_A, true)
	await _frames(21)
	_key(KEY_A, false)
	_assert(game.player.position.x < before.x - 1.0, "Keyboard left must move on X: %s to %s." % [before, game.player.position])
	await _frames(12)
	before = game.player.position
	_key(KEY_S, true)
	await _frames(21)
	_key(KEY_S, false)
	_assert(game.player.position.z > before.z + 1.0, "Keyboard back must move in depth.")

	await _frames(12)
	var viewport_size: Vector2 = root.get_visible_rect().size
	var p1 := Vector2(88.0, viewport_size.y * 0.77)
	var p2 := Vector2(viewport_size.x * 0.80, viewport_size.y * 0.72)
	game._input(_touch(2, p1, true))
	game._input(_touch(4, p2, true))
	game._input(_drag(4, p2 + Vector2(196.35,0), Vector2(196.35,0)))
	game._input(_drag(2, p1 + Vector2(0,-56), Vector2(0,-56)))
	before = game.player.position
	await _frames(20)
	_assert(game.player.position.x > before.x + 0.9 and absf(game.player.position.z - before.z) < 0.6, "Touch forward must follow the camera when looking and moving simultaneously.")
	game._input(_touch(2, p1, false))
	game._input(_touch(4, p2, false))
	await _frames(13)
	_assert(game.move_finger == -1 and game.look_finger == -1 and game.player.velocity.length() < 1.0, "Touch release must reset drag and stop the character.")

	game.yaw = 0.0
	game.rig.rotation.y = 0.0
	game.player.position = Vector3(3.2,0.05,-17.0)
	game.player.velocity = Vector3.ZERO
	_key(KEY_D, true)
	await _frames(30)
	_key(KEY_D, false)
	_assert(game.player.position.x > 3.55 and game.player.position.x < 4.22, "Ruins must stop the character at the wall.")
	game.player.position = Vector3(43.5,0.05,38)
	game.player.velocity = Vector3.ZERO
	_key(KEY_D, true)
	await _frames(36)
	_key(KEY_D, false)
	_assert(game.player.position.x < 45.0, "Map boundary must stop the character.")

	for rune in game.runes:
		var at: Vector3 = rune["at"]
		game.player.position = at + Vector3(1.35,0.07,0.0)
		game.player.velocity = Vector3.ZERO
		await _frames(5)
	_assert(game.sigils == 3 and game.rune_sound.playing, "Each reachable shrine must award one shard and play its effect.")
	await _frames(8)
	_assert(game.sigils == 3, "Staying in a shrine must not award another shard.")
	game.player.position = Vector3(0,0.07,-33.0)
	game.player.velocity = Vector3.ZERO
	await _frames(4)
	_assert(game.finished, "Crossing the gate with all shards must complete the map.")
	if failures.is_empty():
		print("NAMXO SMOKE PASS: main scene, four directions, two-finger camera-relative touch, collision, audio, three shrines, gate")
	game.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
