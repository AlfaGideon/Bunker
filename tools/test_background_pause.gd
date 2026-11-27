extends SceneTree
## Android keeps the process alive when the app is hidden. Before 0.53 the
## discussion and ballot clocks kept running there, the radio kept playing and
## queued narration was spoken to an empty room.

var failures := 0


func check(condition: bool, title: String) -> void:
	if not condition:
		failures += 1
		push_error(title)


func _initialize() -> void:
	call_deferred("run_test")


func run_test() -> void:
	var room := (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(room)
	room.set_physics_process(false)
	room.begin_game()
	# The briefing opens the menu, and the menu already pauses the clocks.
	room.menu.visible = false
	room.phase = "discussion"
	room.discussion_remaining = 60.0
	# Queue narration directly: the headless engine has no TTS voice to use.
	room.audio.speech_queue.append({"text": "Проверка очереди озвучки.", "kind": "radio"})
	room._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(room.backgrounded, "Focus loss marks the app as backgrounded")
	room._physics_process(10.0)
	check(is_equal_approx(room.discussion_remaining, 60.0), "Discussion clock is frozen in the background")
	check(room.vote_remaining == 0.0 or room.phase != "vote", "Voting never starts while hidden")
	check(room.audio.suspended, "Audio is suspended in the background")
	check(room.audio.speech_queue.is_empty(), "Queued narration is dropped instead of talking in a pocket")
	check(not room.audio.air.playing, "Ambience stops in the background")
	room._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(not room.backgrounded and not room.audio.suspended, "Focus return resumes the bunker")
	room._physics_process(5.0)
	check(room.discussion_remaining < 60.0, "Discussion clock runs again after focus returns")
	check(room.audio.air.playing, "Ambience comes back after focus returns")
	# The three cues that used to be plain log lines.
	room.audio.blip("alert")
	check(room.audio.effect.stream != null and room.audio.effect.stream.get_length() >= 0.8, "Round cue is a full chime")
	room.audio.blip("vote")
	check(room.audio.effect.stream.get_length() >= 0.3, "Ballot cue is a full sound")
	room.audio.blip("hatch")
	check(room.audio.effect.stream.get_length() >= 1.0, "Hatch cue is a full mechanism")
	room.queue_free()
	await process_frame
	print("Background pause failures: ", failures)
	quit(1 if failures else 0)
