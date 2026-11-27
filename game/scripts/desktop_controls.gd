extends RefCounted
## Keyboard and gamepad layer for the bunker.
##
## Touch gestures keep working exactly as before: these helpers only add a
## second input source. ``movement()`` never overrides a stronger touch stick,
## so a player who drags a finger and holds W at the same time keeps the
## behaviour they expect.

const DEADZONE := 0.2
const LOOK_DEADZONE := 0.25
## Radians per second at full stick deflection (about 109 degrees).
const LOOK_SPEED := 1.9
## Same limit as the touch camera, so neither source can look through the walls.
const PITCH_LIMIT := 1.05
## Zoom is applied exponentially: holding the button for one second changes the
## orthographic size by ZOOM_STEP ** ZOOM_SPEED.
const ZOOM_STEP := 0.85
const ZOOM_SPEED := 4.0
## Top-down panning is measured in screen pixels, so it feels the same at every
## zoom level.
const PAN_PIXELS_PER_SECOND := 420.0


## Keyboard/left-stick movement, unless the touch stick is pushed harder.
static func movement(touch: Vector2 = Vector2.ZERO) -> Vector2:
	var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down", DEADZONE)
	return keys if keys.length_squared() >= touch.length_squared() else touch


## Right-stick look, already scaled by frame time.
static func look_delta(delta: float) -> Vector2:
	var look := Input.get_vector("look_left", "look_right", "look_up", "look_down", LOOK_DEADZONE)
	if look.length_squared() == 0.0:
		return Vector2.ZERO
	return look * LOOK_SPEED * delta


## Multiplier for the orthographic camera size; 1.0 means "no zoom button held".
static func zoom_factor(delta: float) -> float:
	var direction := Input.get_axis("zoom_out", "zoom_in")
	if is_zero_approx(direction):
		return 1.0
	return pow(ZOOM_STEP, direction * ZOOM_SPEED * delta)


## Screen-space pan for the top-down camera, already scaled by frame time.
static func pan_pixels(delta: float) -> Vector2:
	var pan := Input.get_vector("move_left", "move_right", "move_up", "move_down", DEADZONE)
	if pan.length_squared() == 0.0:
		return Vector2.ZERO
	return pan * PAN_PIXELS_PER_SECOND * delta
