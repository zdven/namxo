extends Node
## Input for the offline castle. Look deltas are pixel equivalents. Pass HUD
## button rects through set_touch_exclusions() before they become interactive.

signal input_mode_changed(active: String)

const AUTO := "Auto"
const TOUCH := "Touch"
const GAMEPAD := "Gamepad"
const KEYBOARD := "Keyboard"
const MODES := [AUTO, TOUCH, GAMEPAD, KEYBOARD]
const ACTIONS := ["attack", "dash", "skill", "potion", "interact", "pause"]
const DEFAULT_KEYS := {
	"attack": KEY_J, "dash": KEY_SPACE, "skill": KEY_Z,
	"potion": KEY_X, "interact": KEY_E, "pause": KEY_ESCAPE,
}
const DEFAULT_JOY := {
	"attack": JOY_BUTTON_X, "dash": JOY_BUTTON_B, "skill": JOY_BUTTON_Y,
	"potion": JOY_BUTTON_RIGHT_SHOULDER, "interact": JOY_BUTTON_A, "pause": JOY_BUTTON_START,
}
const SAVE_PATH := "user://namxo_castle_controls.cfg"
const GAMEPAD_DEAD_ZONE := 0.21
const GAMEPAD_SWITCH_ZONE := 0.34
const LOOK_STICK_PIXELS_PER_SECOND := 440.0
const TOUCH_STICK_RADIUS := 58.0
const MAX_PHYSICAL_CODE := 0x01ffffff
const UNBOUND_KEY := KEY_NONE
const UNBOUND_BUTTON := -1

var mode := AUTO:
	set(value):
		var next: String = value if value in MODES else AUTO
		if next == mode:
			return
		var before := active_mode()
		mode = next
		_reset_gestures()
		_held_keys.clear()
		_held_joy.clear()
		_queued.clear()
		_emit_mode_change(before)

var enabled_controls := true:
	set(value):
		if enabled_controls == value:
			return
		enabled_controls = value
		_reset_gestures()
		_held_keys.clear()
		_held_joy.clear()
		_joy_axes.clear()
		_queued.clear()

var stick_axis := Vector2.ZERO
var stick_origin := Vector2.ZERO
var stick_touch := -1
var _camera_touch := -1
var _right_mouse := false
var _look := Vector2.ZERO
var _last_mode := KEYBOARD
var _joy_device := -1
var _held_keys: Dictionary = {}
var _held_joy: Dictionary = {}
var _joy_axes: Dictionary = {}
var _queued: Dictionary = {}
var _key_bindings: Dictionary = DEFAULT_KEYS.duplicate()
var _joy_bindings: Dictionary = DEFAULT_JOY.duplicate()
var _touch_exclusions: Array[Rect2] = []

func _ready() -> void:
	var before := active_mode()
	if OS.has_feature("mobile") or DisplayServer.is_touchscreen_available():
		_last_mode = TOUCH
	var connected := Input.get_connected_joypads()
	if not connected.is_empty():
		_joy_device = connected[0]
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	_emit_mode_change(before)

func active_mode() -> String:
	return _last_mode if mode == AUTO else mode

func movement() -> Vector2:
	if not enabled_controls:
		return Vector2.ZERO
	match active_mode():
		TOUCH:
			return stick_axis
		GAMEPAD:
			return _axis_vector(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
		_:
			var right := _is_held(KEY_D) or _is_held(KEY_RIGHT)
			var left := _is_held(KEY_A) or _is_held(KEY_LEFT)
			var back := _is_held(KEY_S) or _is_held(KEY_DOWN)
			var forward := _is_held(KEY_W) or _is_held(KEY_UP)
			return Vector2(float(right) - float(left), float(back) - float(forward)).limit_length()

func consume_look() -> Vector2:
	var delta := _look if enabled_controls else Vector2.ZERO
	_look = Vector2.ZERO
	return delta

func consume_action(id: String) -> bool:
	var queued := enabled_controls and _queued.has(id)
	_queued.erase(id)
	return queued

func trigger(id: String) -> void:
	if enabled_controls and id in ACTIONS:
		_queued[id] = true

func get_binding(id: String) -> int:
	return int(_key_bindings.get(id, UNBOUND_KEY))

func get_joy_binding(id: String) -> int:
	return int(_joy_bindings.get(id, UNBOUND_BUTTON))

func set_binding(id: String, key: int) -> bool:
	if not id in ACTIONS or not _valid_key(key):
		return false
	_rebind(_key_bindings, id, key, UNBOUND_KEY)
	return true

func set_joy_binding(id: String, button: int) -> bool:
	if not id in ACTIONS or not _valid_joy_button(button):
		return false
	_rebind(_joy_bindings, id, button, UNBOUND_BUTTON)
	return true

func reset_bindings() -> void:
	_key_bindings = DEFAULT_KEYS.duplicate()
	_joy_bindings = DEFAULT_JOY.duplicate()

func load_bindings() -> Error:
	var cfg := ConfigFile.new()
	var result := cfg.load(SAVE_PATH)
	reset_bindings()
	if result != OK:
		mode = AUTO
		return result
	# Read into new dictionaries rather than swapping during load: saved binds
	# may deliberately exchange multiple original defaults.
	var keys: Dictionary = {}
	var joy: Dictionary = {}
	for id in ACTIONS:
		var key: Variant = cfg.get_value("keyboard", id, DEFAULT_KEYS[id])
		var button: Variant = cfg.get_value("gamepad", id, DEFAULT_JOY[id])
		keys[id] = int(key) if key is int and _valid_key(key) else DEFAULT_KEYS[id]
		joy[id] = int(button) if button is int and _valid_joy_button(button) else DEFAULT_JOY[id]
	_key_bindings = _unique_bindings(keys, UNBOUND_KEY)
	_joy_bindings = _unique_bindings(joy, UNBOUND_BUTTON)
	var saved_mode: Variant = cfg.get_value("input", "mode", AUTO)
	mode = str(saved_mode) if saved_mode is String else AUTO
	return OK

func save_bindings() -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("input", "mode", mode)
	for id in ACTIONS:
		cfg.set_value("keyboard", id, get_binding(id))
		cfg.set_value("gamepad", id, get_joy_binding(id))
	return cfg.save(SAVE_PATH)

func set_touch_exclusions(rects: Array) -> void:
	_touch_exclusions.clear()
	for rect in rects:
		if rect is Rect2:
			_touch_exclusions.append(rect)

func _process(delta: float) -> void:
	if enabled_controls and active_mode() == GAMEPAD:
		_look += _axis_vector(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y) * LOOK_STICK_PIXELS_PER_SECOND * minf(delta, 0.08)

func _input(event: InputEvent) -> void:
	# Capture releases before GUI scoping, because the finger or cursor may
	# finish over a menu/button even though it started on the play surface.
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_note_source(TOUCH)
		else:
			_release_touch(event.index)
	elif event is InputEventKey:
		if not event.pressed:
			_held_keys.erase(_key_code(event))
	elif event is InputEventMouseButton:
		if event.device != InputEvent.DEVICE_ID_EMULATION and not event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			_right_mouse = false
	elif event is InputEventJoypadButton:
		if event.is_pressed():
			_switch_joy(event.device)
			_note_source(GAMEPAD)
		elif _joy_device == event.device:
			_held_joy.erase(event.button_index)
	elif event is InputEventJoypadMotion:
		if absf(event.axis_value) >= GAMEPAD_SWITCH_ZONE:
			_switch_joy(event.device)
			_note_source(GAMEPAD)
		if enabled_controls and event.device == _joy_device:
			_joy_axes[event.axis] = event.axis_value

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		_handle_key(event)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		_handle_mouse_button(event)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.relative.length_squared() > 4.0:
			_note_source(KEYBOARD)
		if enabled_controls and active_mode() == KEYBOARD and _right_mouse:
			_look += event.relative
			_mark_handled()
	elif event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)
	elif event is InputEventJoypadButton:
		_handle_joy_button(event)

func _handle_key(event: InputEventKey) -> void:
	var code := _key_code(event)
	if not event.pressed:
		_held_keys.erase(code)
		return
	if event.echo or code == UNBOUND_KEY:
		return
	_note_source(KEYBOARD)
	if not enabled_controls or active_mode() != KEYBOARD or _held_keys.has(code):
		return
	_held_keys[code] = true
	if _queue_for_code(_key_bindings, code) or code in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT]:
		_mark_handled()

func _handle_mouse_button(event: InputEventMouseButton) -> void:
	if not event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_right_mouse = false
		return
	_note_source(KEYBOARD)
	if not enabled_controls or active_mode() != KEYBOARD:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_right_mouse = true
		_mark_handled()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		trigger("attack")
		_mark_handled()

func _handle_joy_button(event: InputEventJoypadButton) -> void:
	if not event.pressed:
		if _joy_device == event.device:
			_held_joy.erase(event.button_index)
		return
	_switch_joy(event.device)
	_note_source(GAMEPAD)
	if not enabled_controls or active_mode() != GAMEPAD or _held_joy.has(event.button_index):
		return
	_held_joy[event.button_index] = true
	if _queue_for_code(_joy_bindings, event.button_index):
		_mark_handled()

func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.canceled or not event.pressed:
		_release_touch(event.index)
		return
	_note_source(TOUCH)
	if not enabled_controls or active_mode() != TOUCH:
		return
	for rect in _touch_exclusions:
		if rect.has_point(event.position):
			return
	var view := get_viewport()
	if not is_instance_valid(view):
		return
	var center_x := view.get_visible_rect().get_center().x
	if event.position.x < center_x and stick_touch == -1:
		stick_touch = event.index
		stick_origin = event.position
		stick_axis = Vector2.ZERO
		_mark_handled()
	elif event.position.x >= center_x and _camera_touch == -1:
		_camera_touch = event.index
		_mark_handled()

func _handle_drag(event: InputEventScreenDrag) -> void:
	if not enabled_controls or active_mode() != TOUCH:
		return
	if event.index == stick_touch:
		# Relative to the press point, in the game's stretched viewport
		# coordinates. Limit diagonals to the same max speed as cardinals.
		stick_axis = ((event.position - stick_origin) / TOUCH_STICK_RADIUS).limit_length()
		_mark_handled()
	elif event.index == _camera_touch:
		_look += event.relative
		_mark_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reset_gestures()
		_held_keys.clear()
		_held_joy.clear()
		_joy_axes.clear()
		_queued.clear()

func _note_source(source: String) -> void:
	if source == _last_mode:
		return
	var before := active_mode()
	_last_mode = source
	if active_mode() != before:
		_reset_gestures()
		_held_keys.clear()
		_held_joy.clear()
		_queued.clear()
	_emit_mode_change(before)

func _emit_mode_change(before: String) -> void:
	if active_mode() != before:
		input_mode_changed.emit(active_mode())

func _reset_gestures() -> void:
	_release_touch(stick_touch)
	_release_touch(_camera_touch)
	_right_mouse = false
	_look = Vector2.ZERO

func _release_touch(index: int) -> void:
	if index == stick_touch:
		stick_touch = -1
		stick_origin = Vector2.ZERO
		stick_axis = Vector2.ZERO
	if index == _camera_touch:
		_camera_touch = -1

func _key_code(event: InputEventKey) -> int:
	return event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode

func _is_held(code: int) -> bool:
	return _held_keys.has(code)

func _axis_vector(axis_x: int, axis_y: int) -> Vector2:
	var vec := Vector2(float(_joy_axes.get(axis_x, 0.0)), float(_joy_axes.get(axis_y, 0.0)))
	var magnitude := vec.length()
	if magnitude <= GAMEPAD_DEAD_ZONE:
		return Vector2.ZERO
	return vec / magnitude * clampf((magnitude - GAMEPAD_DEAD_ZONE) / (1.0 - GAMEPAD_DEAD_ZONE), 0.0, 1.0)

func _switch_joy(device: int) -> void:
	if _joy_device != device:
		_joy_device = device
		_joy_axes.clear()
		_held_joy.clear()

func _on_joy_connection_changed(device: int, connected: bool) -> void:
	if connected and _joy_device == -1:
		_switch_joy(device)
	elif not connected and _joy_device == device:
		_switch_joy(-1)
		if active_mode() == GAMEPAD and mode == AUTO:
			_note_source(TOUCH if OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() else KEYBOARD)

func _mark_handled() -> void:
	var view := get_viewport()
	if is_instance_valid(view):
		view.set_input_as_handled()

func _queue_for_code(bindings: Dictionary, code: int) -> bool:
	for id in ACTIONS:
		if bindings.get(id) == code:
			trigger(id)
			return true
	return false

func _rebind(bindings: Dictionary, id: String, code: int, unbound: int) -> void:
	var old: int = bindings.get(id, unbound)
	if code == old:
		return
	if code != unbound:
		for other in ACTIONS:
			if other != id and bindings.get(other) == code:
				bindings[other] = old
				break
	bindings[id] = code

func _unique_bindings(bindings: Dictionary, unbound: int) -> Dictionary:
	var seen: Dictionary = {}
	for id in ACTIONS:
		var code: int = bindings[id]
		if code != unbound and seen.has(code):
			bindings[id] = unbound
		elif code != unbound:
			seen[code] = true
	return bindings

func _valid_key(code: int) -> bool:
	return code >= 0 and code <= MAX_PHYSICAL_CODE

func _valid_joy_button(code: int) -> bool:
	return code >= UNBOUND_BUTTON and code < JOY_BUTTON_MAX
