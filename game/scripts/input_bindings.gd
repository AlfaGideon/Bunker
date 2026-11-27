extends RefCounted
## Gameplay actions for keyboard and gamepad.
##
## The table is registered once at startup (see ``main.gd``) instead of being
## duplicated inside ``project.godot``: bindings live next to the code that
## reads them, they are covered by ``tools/test_input_bindings.gd``, and the
## bunker stays playable in the browser and on desktop, where there is no
## touch screen. Godot's built-in ``ui_*`` actions keep driving menus/buttons.
##
## One action can carry several events: a key, an arrow, a stick axis and a
## D-pad button. Code only ever asks for the action name.

const DEADZONE := 0.2
const STICK_DEADZONE := 0.25

const GAMEPLAY_ACTIONS := [
	"move_left", "move_right", "move_up", "move_down",
	"look_left", "look_right", "look_up", "look_down",
	"zoom_in", "zoom_out",
	"toggle_view", "pause_menu",
	"card_prev", "card_next", "card_flip",
]


static func ensure() -> void:
	var table := _bindings()
	for action in GAMEPLAY_ACTIONS:
		var definition: Dictionary = table[action]
		if not InputMap.has_action(action):
			InputMap.add_action(action, float(definition["deadzone"]))
		var existing: Array = InputMap.action_get_events(action)
		for event in definition["events"]:
			# Compare the bindings ourselves, so a second startup pass does
			# not depend on how ``action_add_event`` compares equal events.
			if not _has_event(existing, event):
				InputMap.action_add_event(action, event)
				existing.append(event)


static func _has_event(existing: Array, event: InputEvent) -> bool:
	for other in existing:
		if _same_event(other, event):
			return true
	return false


static func _same_event(first: InputEvent, second: InputEvent) -> bool:
	var first_key := first as InputEventKey
	var second_key := second as InputEventKey
	if first_key != null and second_key != null:
		return (first_key.physical_keycode == second_key.physical_keycode
				and first_key.keycode == second_key.keycode)
	var first_axis := first as InputEventJoypadMotion
	var second_axis := second as InputEventJoypadMotion
	if first_axis != null and second_axis != null:
		return (first_axis.axis == second_axis.axis
				and is_equal_approx(first_axis.axis_value, second_axis.axis_value))
	var first_button := first as InputEventJoypadButton
	var second_button := second as InputEventJoypadButton
	if first_button != null and second_button != null:
		return first_button.button_index == second_button.button_index
	return false


static func _bindings() -> Dictionary:
	return {
		"move_left": _entry(DEADZONE, [
			_key(KEY_A), _key(KEY_LEFT),
			_axis(JOY_AXIS_LEFT_X, -1.0), _button(JOY_BUTTON_DPAD_LEFT),
		]),
		"move_right": _entry(DEADZONE, [
			_key(KEY_D), _key(KEY_RIGHT),
			_axis(JOY_AXIS_LEFT_X, 1.0), _button(JOY_BUTTON_DPAD_RIGHT),
		]),
		"move_up": _entry(DEADZONE, [
			_key(KEY_W), _key(KEY_UP),
			_axis(JOY_AXIS_LEFT_Y, -1.0), _button(JOY_BUTTON_DPAD_UP),
		]),
		"move_down": _entry(DEADZONE, [
			_key(KEY_S), _key(KEY_DOWN),
			_axis(JOY_AXIS_LEFT_Y, 1.0), _button(JOY_BUTTON_DPAD_DOWN),
		]),
		"look_left": _entry(STICK_DEADZONE, [
			_key(KEY_Q), _axis(JOY_AXIS_RIGHT_X, -1.0),
		]),
		"look_right": _entry(STICK_DEADZONE, [
			_key(KEY_E), _axis(JOY_AXIS_RIGHT_X, 1.0),
		]),
		"look_up": _entry(STICK_DEADZONE, [
			_axis(JOY_AXIS_RIGHT_Y, -1.0),
		]),
		"look_down": _entry(STICK_DEADZONE, [
			_axis(JOY_AXIS_RIGHT_Y, 1.0),
		]),
		"zoom_in": _entry(DEADZONE, [
			_key(KEY_EQUAL), _key(KEY_KP_ADD), _button(JOY_BUTTON_RIGHT_SHOULDER),
		]),
		"zoom_out": _entry(DEADZONE, [
			_key(KEY_MINUS), _key(KEY_KP_SUBTRACT), _button(JOY_BUTTON_LEFT_SHOULDER),
		]),
		"toggle_view": _entry(DEADZONE, [
			_key(KEY_V), _key(KEY_TAB), _button(JOY_BUTTON_Y),
		]),
		"pause_menu": _entry(DEADZONE, [
			_key(KEY_ESCAPE), _button(JOY_BUTTON_START),
		]),
		"card_prev": _entry(DEADZONE, [
			_key(KEY_LEFT), _button(JOY_BUTTON_DPAD_LEFT),
		]),
		"card_next": _entry(DEADZONE, [
			_key(KEY_RIGHT), _button(JOY_BUTTON_DPAD_RIGHT),
		]),
		"card_flip": _entry(DEADZONE, [
			_key(KEY_SPACE), _key(KEY_F), _button(JOY_BUTTON_A),
		]),
	}


static func _entry(deadzone: float, events: Array) -> Dictionary:
	return {"deadzone": deadzone, "events": events}


static func _key(code: int) -> InputEventKey:
	var event := InputEventKey.new()
	# Physical codes keep WASD in place on non-Latin keyboard layouts, where
	# the logical keycode of the same cap is a different letter.
	event.physical_keycode = code
	event.device = -1
	return event


static func _axis(axis: int, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	event.device = -1
	return event


static func _button(index: int) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.device = -1
	return event
