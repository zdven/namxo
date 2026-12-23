extends SceneTree

const Controls := preload("res://castle/controls.gd")
var control: Node
var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _assert(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		push_error(label)

func _send(event: InputEvent) -> void:
	# Actual viewport routing exercises both callbacks in their real order.
	root.push_input(event, true)

func _key(code: int, pressed: bool, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	_send(event)

func _touch(index: int, pressed: bool, pos: Vector2, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = pos
	event.pressed = pressed
	event.canceled = canceled
	_send(event)

func _drag(index: int, pos: Vector2, rel: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = pos
	event.relative = rel
	_send(event)

func _mouse(index: int, pressed: bool, device: int = 0) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = pressed
	event.device = device
	_send(event)

func _motion(rel: Vector2, device: int = 0) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = rel
	event.device = device
	_send(event)

func _joy_axis(axis: int, value: float, device: int = 0) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	_send(event)

func _joy(index: int, pressed: bool, device: int = 0) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = index
	event.pressed = pressed
	_send(event)

func _run() -> void:
	control = Controls.new()
	root.add_child(control)
	var rect := root.get_visible_rect()
	var left := rect.position + rect.size * Vector2(0.25, 0.62)
	var right := rect.position + rect.size * Vector2(0.72, 0.51)

	_key(KEY_W, true)
	_key(KEY_D, true)
	_assert(control.movement().is_equal_approx(Vector2(1,-1).normalized()), "Keyboard diagonal normalization")
	_key(KEY_D, false)
	_assert(control.movement().is_equal_approx(Vector2(0,-1)), "Keyboard release and negative Y forward")
	_key(KEY_W, false)
	_key(KEY_Z, true)
	_assert(control.consume_action("skill"), "Z queues skill")
	_assert(not control.consume_action("skill"), "Action consumption is edge-triggered")
	_key(KEY_Z, true, true)
	_assert(not control.consume_action("skill"), "Key repeat does not retrigger")
	_key(KEY_Z, false)
	_mouse(MOUSE_BUTTON_LEFT, true, InputEvent.DEVICE_ID_EMULATION)
	_assert(not control.consume_action("attack"), "Synthetic touch-as-mouse does not trigger attack")
	_mouse(MOUSE_BUTTON_LEFT, true)
	_assert(control.consume_action("attack"), "Left click attacks")
	_mouse(MOUSE_BUTTON_RIGHT, true)
	_motion(Vector2(9,-4))
	_assert(control.consume_look().is_equal_approx(Vector2(9,-4)), "RMB-drag queues mouse look")
	_mouse(MOUSE_BUTTON_RIGHT, false)
	_motion(Vector2(9,-4))
	_assert(control.consume_look().is_zero_approx(), "RMB release stops camera drag")

	_touch(6, true, left)
	_touch(9, true, right)
	_drag(6, left+Vector2(100,-100), Vector2(100,-100))
	_drag(9, right+Vector2(12,11), Vector2(12,11))
	_assert(control.active_mode() == "Touch" and control.stick_touch == 6, "Auto enters Touch; left finger owns joystick")
	_assert(control.movement().is_equal_approx(Vector2(1,-1).normalized()), "Touch movement clamps to one")
	_assert(control.consume_look().is_equal_approx(Vector2(12,11)), "Two-finger virtual stick and camera")
	_touch(6, false, left, true)
	_assert(control.stick_touch == -1 and control.movement().is_zero_approx(), "Canceled touch releases left stick")
	_touch(9, false, right)
	control.set_touch_exclusions([Rect2(right-Vector2.ONE*10,Vector2.ONE*20)])
	_touch(9, true, right)
	_drag(9, right+Vector2(12,11), Vector2(12,11))
	_assert(control.consume_look().is_zero_approx(), "GUI exclusion reserves touch")
	_touch(9, false, right)

	_joy_axis(JOY_AXIS_LEFT_Y, 0.15, 1)
	_assert(control.active_mode() == "Touch", "Minor analog drift does not change input mode")
	_joy_axis(JOY_AXIS_LEFT_Y, -1, 1)
	_assert(control.active_mode() == "Gamepad" and control.movement().is_equal_approx(Vector2(0,-1)), "Gamepad switch and forward movement")
	_joy_axis(JOY_AXIS_RIGHT_X, 1, 1)
	control._process(0.02)
	_assert(control.consume_look().x > 7.0, "Right stick camera look")
	_joy(JOY_BUTTON_RIGHT_SHOULDER, true, 1)
	_assert(control.consume_action("potion"), "Gamepad potion")
	_joy(JOY_BUTTON_RIGHT_SHOULDER, false, 1)
	_key(KEY_W, true)
	_assert(control.active_mode() == "Keyboard", "Keyboard input returns to Keyboard mode")

	_assert(control.set_binding("skill", KEY_X), "Keyboard remap success")
	_assert(control.get_binding("skill") == KEY_X and control.get_binding("potion") == KEY_Z, "Remap swaps conflict")
	_assert(control.set_joy_binding("attack", JOY_BUTTON_Y), "Gamepad remap success")
	_assert(control.get_joy_binding("skill") == JOY_BUTTON_X, "Gamepad remap swaps conflict")
	control.mode = "Gamepad"
	_assert(control.save_bindings() == OK, "Save controls")
	control.mode = "Touch"
	control.reset_bindings()
	_assert(control.load_bindings() == OK, "Load controls")
	_assert(control.mode == "Gamepad" and control.get_binding("skill") == KEY_X and control.get_joy_binding("attack") == JOY_BUTTON_Y, "Controls persist")
	control.enabled_controls = false
	control.trigger("attack")
	_assert(control.movement().is_zero_approx() and not control.consume_action("attack"), "Menus suppress movement and actions")
	control.enabled_controls = true
	control.trigger("attack")
	_assert(control.consume_action("attack"), "HUD actions use same queue")
	if failures.is_empty():
		print("PASS: keyboard, mouse, touch, gamepad, controls remap and menus")
	control.queue_free()
	await process_frame
	quit(failures.size())
