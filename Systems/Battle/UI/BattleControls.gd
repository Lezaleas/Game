extends HBoxContainer
class_name BattleControls

## The buttons that move the battle on screen, and its line

signal leave_requested # after losing, or at any time of a replay
signal summary_toggled(open: bool)

var _player: BattlePlayer
var _is_replay: bool
var _speed_buttons: Dictionary[float, Button] = {}

func start(player: BattlePlayer, report: BattleReport, info: InfoBox, is_replay: bool) -> void:
	_player = player
	_is_replay = is_replay
	if is_replay:
		%Continue.text = "Back"
	_add_button(%Restart, info, "Go to the start", player.go_to.bind(0.0))
	_add_button(%Rewind, info, "Play backwards", func(): player.pause() if player.rewinding else player.rewind())
	_add_button(%StepBack, info, "Go back one turn (left arrow)", player.step_back)
	_add_button(%Play, info, "Play or stop (space)", player.toggle)
	_add_button(%Step, info, "Play one turn (right arrow)", player.play_turn)
	_add_button(%End, info, "Go to the end", player.go_to.bind(player.timeline.duration))
	%Continue.pressed.connect(leave_requested.emit)
	%Summary.toggled.connect(summary_toggled.emit)
	info.add(%Summary, func(): return "Open or close the summary of the battle")
	for speed: float in Defines.Visuals.BATTLE_SPEED_KEYS:
		if speed > 0.0: # 0 is the key that plays one turn, which has its own button
			var button := Button.new()
			button.text = "x%s" % str(speed).trim_suffix(".0")
			button.toggle_mode = true
			button.focus_mode = Control.FOCUS_NONE
			_speed_buttons[speed] = button
			%Speeds.add_child(button)
			_add_button(button, info, "Play at speed %s" % button.text, player.play.bind(speed))
	%Line.start(player, report)
	info.add(%Line, func(): return %Line.describe(info.mouse.x - %Line.global_position.x))

func _add_button(button: Button, info: InfoBox, description: String, action: Callable) -> void:
	button.pressed.connect(action)
	info.add(button, func(): return description)

func show_summary_button(shown: bool, is_open: bool) -> void:
	%Summary.visible = shown
	%Summary.set_pressed_no_signal(is_open)

func _process(_delta: float) -> void:
	if not _player: return
	%Play.symbol = ControlButton.Symbol.PAUSE if _player.is_playing() else ControlButton.Symbol.PLAY
	%Rewind.set_pressed_no_signal(_player.rewinding)
	for speed in _speed_buttons:
		_speed_buttons[speed].set_pressed_no_signal(is_equal_approx(speed, _player.speed))
	%Turn.text = "Turn %d of %d" % [_player.timeline.get_turn(_player.time) + 1, _player.timeline.turns.size()]
	if _player.moment.winner >= 0:
		%Turn.text = "Victory" if _player.moment.winner == 0 else "Defeat"
	%Continue.visible = _is_replay or _player.moment.winner == 1
