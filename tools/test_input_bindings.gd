extends SceneTree
## Keyboard/gamepad actions must exist, keep working after a second startup
## pass and reach the same values the bunker reads.
const Bindings = preload("res://game/scripts/input_bindings.gd")
const Controls = preload("res://game/scripts/desktop_controls.gd")
var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func key_press(code: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func has_kind(action: String, kind: String) -> bool:
	for event in InputMap.action_get_events(action):
		if event.get_class() == kind:
			return true
	return false


func _initialize() -> void:
	Bindings.ensure()
	# Pitch has no dedicated key: a mouse or the right stick does that job.
	var gamepad_only := ["look_up", "look_down"]
	for action in Bindings.GAMEPLAY_ACTIONS:
		check(InputMap.has_action(action), "Action registered: " + action)
		check(InputMap.action_get_deadzone(action) > 0.0, "Deadzone set: " + action)
		check(InputMap.action_get_events(action).size() >= 1, "Action has at least one event: " + action)
		if not gamepad_only.has(action):
			check(has_kind(action, "InputEventKey"), "Keyboard binding: " + action)
		check(has_kind(action, "InputEventJoypadMotion") or has_kind(action, "InputEventJoypadButton"), "Gamepad binding: " + action)
	for pair in [["move_left", KEY_A], ["move_right", KEY_D], ["move_up", KEY_W], ["move_down", KEY_S], ["toggle_view", KEY_V], ["pause_menu", KEY_ESCAPE], ["card_flip", KEY_SPACE], ["zoom_in", KEY_EQUAL], ["zoom_out", KEY_MINUS], ["look_left", KEY_Q], ["look_right", KEY_E]]:
		var action: String = pair[0]
		var code: int = pair[1]
		check(key_press(code).is_action_pressed(action), "Key %s drives %s" % [OS.get_keycode_string(code), action])
	# An action may carry several events: arrows mirror WASD without stealing it.
	check(key_press(KEY_LEFT).is_action_pressed("move_left"), "Arrow left mirrors A")
	check(not key_press(KEY_LEFT).is_action_pressed("move_right"), "Arrow left does not move right")
	check(key_press(KEY_UP).is_action_pressed("move_up"), "Arrow up mirrors W")
	# Gamepad: left stick, D-pad, right stick, shoulders, face button.
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_Y
	stick.axis_value = -1.0
	check(stick.is_action_pressed("move_up"), "Left stick up moves forward")
	var dpad := InputEventJoypadButton.new()
	dpad.button_index = JOY_BUTTON_DPAD_RIGHT
	dpad.pressed = true
	check(dpad.is_action_pressed("move_right"), "D-pad right moves right")
	var look := InputEventJoypadMotion.new()
	look.axis = JOY_AXIS_RIGHT_X
	look.axis_value = 1.0
	check(look.is_action_pressed("look_right"), "Right stick turns the view")
	check(not look.is_action_pressed("look_left"), "Right stick direction is not inverted")
	var start := InputEventJoypadButton.new()
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	check(start.is_action_pressed("pause_menu"), "Start opens the party menu")
	var face := InputEventJoypadButton.new()
	face.button_index = JOY_BUTTON_A
	face.pressed = true
	check(face.is_action_pressed("card_flip"), "Face button flips the card")
	# Startup runs before every frame; a second pass must not duplicate events.
	var before := InputMap.action_get_events("move_left").size()
	Bindings.ensure()
	check(InputMap.action_get_events("move_left").size() == before, "ensure() is idempotent")
	# A diagonal is normalised, so it is not faster than a straight line.
	Input.action_press("move_right")
	Input.action_press("move_down")
	var diagonal := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	check(is_equal_approx(diagonal.length(), 1.0), "Diagonal input stays unit length")
	check(diagonal.x > 0.0 and diagonal.y > 0.0, "Diagonal input keeps both directions")
	Input.action_release("move_right")
	Input.action_release("move_down")
	check(Input.get_vector("move_left", "move_right", "move_up", "move_down") == Vector2.ZERO, "Released keys stop movement")
	# Touch keeps working: the keyboard only wins when it is pushed at least as hard.
	Input.action_press("move_up")
	check(Controls.movement(Vector2(0.4, 0.0)) == Vector2(0.0, -1.0), "Keyboard beats a weaker touch drag")
	Input.action_release("move_up")
	check(Controls.movement(Vector2(0.4, 0.0)) == Vector2(0.4, 0.0), "Touch drag still moves without a keyboard")
	print("Input bindings failures: ", failures)
	quit(1 if failures else 0)
