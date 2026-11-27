extends SceneTree
## Pure helpers behind the desktop camera: frame-time scaling, direction and
## the merge rule between touch and keyboard.
const Bindings = preload("res://game/scripts/input_bindings.gd")
const Controls = preload("res://game/scripts/desktop_controls.gd")
var failures := 0


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _initialize() -> void:
	Bindings.ensure()
	check(Controls.movement() == Vector2.ZERO, "No keys and no touch means no movement")
	check(Controls.look_delta(0.1) == Vector2.ZERO, "Idle right stick does not turn the view")
	check(is_equal_approx(Controls.zoom_factor(0.5), 1.0), "Idle shoulders keep the zoom unchanged")
	check(Controls.pan_pixels(0.5) == Vector2.ZERO, "Idle keys do not pan the camera")
	Input.action_press("move_left")
	check(Controls.movement() == Vector2(-1.0, 0.0), "A moves left")
	check(Controls.pan_pixels(0.5).x < 0.0, "A pans the top-down view left")
	check(absf(absf(Controls.pan_pixels(0.5).x) - Controls.PAN_PIXELS_PER_SECOND * 0.5) < 0.001, "Panning scales with frame time")
	check(Controls.movement(Vector2(0.2, 0.2)) == Vector2(-1.0, 0.0), "A keyboard direction beats a weaker drag")
	Input.action_release("move_left")
	Input.action_press("look_right")
	var look := Controls.look_delta(0.25)
	check(look.x > 0.0 and is_zero_approx(look.y), "Right stick turns right only")
	check(absf(look.x - Controls.LOOK_SPEED * 0.25) < 0.001, "Look speed scales with frame time")
	Input.action_release("look_right")
	Input.action_press("look_up")
	check(Controls.look_delta(0.25).y < 0.0, "Stick up looks up")
	Input.action_release("look_up")
	Input.action_press("zoom_in")
	var zoom_in := Controls.zoom_factor(0.25)
	check(zoom_in < 1.0, "Zoom in shrinks the orthographic size")
	Input.action_release("zoom_in")
	Input.action_press("zoom_out")
	var zoom_out := Controls.zoom_factor(0.25)
	check(zoom_out > 1.0, "Zoom out grows the orthographic size")
	check(absf(zoom_in * zoom_out - 1.0) < 0.0001, "Zoom directions cancel each other")
	Input.action_release("zoom_out")
	check(Controls.PITCH_LIMIT > 0.0 and Controls.PITCH_LIMIT < PI * 0.5, "Pitch limit keeps the camera level of vertical")
	print("Desktop control helpers failures: ", failures)
	quit(1 if failures else 0)
