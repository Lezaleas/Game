extends Timer
class_name TurnTimer

signal turn_started
signal speed_changed

@export var turn_duration: float = Defines.TURN_DURATION
var manual_turns: = false
var anim_speed := 1.0

func start_battle() -> void:
	connect("timeout", Callable(self, "_on_timeout"))
	wait_time = turn_duration
	start()

func _on_timeout() -> void:
	turn_started.emit()

func pause_timer(pause: bool) -> void:
	if pause:
		stop()
	else:
		if manual_turns: return
		start()

func set_game_speed(speed_multiplier: float) -> void:
	# Adjust wait_time based on speed_multiplier.
	# A speed_multiplier of 1.0 means normal speed.
	# A speed_multiplier of 0.5 means half speed (turns take longer).
	# A speed_multiplier of 2.0 means double speed (turns are shorter).
	if speed_multiplier == 0:
		manual_turns = true
		if is_stopped():
			_on_timeout()
		else:
			stop()
	else:
		manual_turns = false
		anim_speed = speed_multiplier
		wait_time = turn_duration / speed_multiplier
		if is_stopped():
			start() # Restart if it was paused and speed is changed
	speed_changed.emit()
