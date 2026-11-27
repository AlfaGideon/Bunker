extends SceneTree
## The real bunker scene must react to keys and gamepad actions: walking,
## looking, switching the view, zooming, panning and the pause menu.
const Controls = preload("res://game/scripts/desktop_controls.gd")
var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func key(code: int, pressed: bool = true) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	return event


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var room := (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(room)
	room.set_physics_process(false)
	for frame in 5:
		await process_frame
	room.menu.visible = false
	check(room.first_person and room.camera == room.first_camera, "First-person is still the default view")
	check(InputMap.has_action("move_up"), "The scene registers the actions on startup")

	# Walking with the keyboard. The player may start facing a wall, so every
	# direction gets a chance and at least one of them has to move.
	var moved := 0.0
	for action in ["move_up", "move_down", "move_left", "move_right"]:
		var start: Vector3 = room.actors[0].position
		Input.action_press(action)
		for step in 5:
			room._tick_first_person(0.1)
		Input.action_release(action)
		moved = maxf(moved, start.distance_to(room.actors[0].position))
		check(room.navigation.is_walkable(room.actors[0].position), "Keyboard walking never leaves the floor")
	check(moved > 0.05, "WASD walks the player in first person")

	# A diagonal is normalised, so one frame never covers more than a straight line.
	var diagonal_start: Vector3 = room.actors[0].position
	Input.action_press("move_up")
	Input.action_press("move_right")
	room._tick_first_person(0.1)
	Input.action_release("move_up")
	Input.action_release("move_right")
	var diagonal_step: float = room.actors[0].position.distance_to(diagonal_start)
	check(diagonal_step <= 0.1 * 1.6 * 1.001, "Diagonal walking is not faster than one direction")

	# Looking around with the right stick and Q/E.
	var yaw_before: float = room.view_yaw
	Input.action_press("look_right")
	room._tick_first_person(0.1)
	Input.action_release("look_right")
	check(absf(room.view_yaw - yaw_before) > 0.01, "Right stick turns the view")
	Input.action_press("look_down")
	for step in 40:
		room._tick_first_person(0.1)
	Input.action_release("look_down")
	check(absf(room.view_pitch) <= Controls.PITCH_LIMIT + 0.0001, "Keyboard and stick look stay inside the pitch limit")

	# V switches to the top-down camera even from the first-person view.
	room._unhandled_input(key(KEY_V))
	check(not room.first_person and room.camera == room.top_camera, "V switches to the top-down view")
	check(room.view_button.text == "ВИД ОТ ПЕРВОГО ЛИЦА", "The view button follows the shortcut")

	# WASD pans the top-down camera and the shoulders zoom it.
	var camera_before: Vector3 = room.camera.position
	Input.action_press("move_right")
	room._tick_top_view(0.2)
	Input.action_release("move_right")
	check(room.camera.position.distance_to(camera_before) > 0.01, "D pans the top-down camera")
	# Start from a known zoom so the clamp at the minimum cannot mask the step.
	room.camera.size = 12.0
	var size_before: float = room.camera.size
	Input.action_press("zoom_in")
	for step in 5:
		room._tick_top_view(0.1)
	Input.action_release("zoom_in")
	check(room.camera.size < size_before, "Zoom in brings the bunker closer")
	check(room.camera.size >= 7.0, "Zoom stays inside the existing limits")

	# Escape still opens and closes the party menu, now also from a gamepad.
	check(room.menu.visible == false, "Menu starts hidden in this test")
	room._unhandled_input(key(KEY_ESCAPE))
	check(room.menu.visible, "Escape reopens the party menu")
	room._unhandled_input(key(KEY_ESCAPE))
	check(not room.menu.visible, "Escape closes the party menu again")

	# Card shortcuts are actions too: arrows leaf, Space flips, Escape closes.
	room.open_character_card(0)
	for frame in 3:
		await process_frame
	var card = room.character_card
	check(is_instance_valid(card) and card.visible, "Card opens for the keyboard test")
	var card_index: int = card.index
	room._unhandled_input(key(KEY_RIGHT))
	check(card.index != card_index, "Right arrow leaves to the next survivor")
	room._unhandled_input(key(KEY_LEFT))
	check(card.index == card_index, "Left arrow returns to the previous survivor")
	room._unhandled_input(key(KEY_SPACE))
	check(card.flipping or card.showing_back, "Space flips the card")
	room._unhandled_input(key(KEY_ESCAPE))
	check(not card.visible, "Escape closes the card instead of opening the menu")

	# A second press of V returns to the first-person view.
	room._unhandled_input(key(KEY_V))
	check(room.first_person and room.camera == room.first_camera, "V returns to the first-person view")
	print("Desktop input failures: ", failures)
	quit(1 if failures else 0)
