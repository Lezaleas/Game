extends Control
class_name LastBattleScreen

## The summary of the last battle and the numbers of its fighters. It opens over any other screen, and
## closing it goes back to that one

var _started := false

func _ready() -> void:
	%Summary.closed.connect(hide)
	%Summary.watch_requested.connect(func(): BattleInstance.watch(RunManager.last_battle))
	%Summary.show_watch_button()
	%CloseMessage.pressed.connect(hide)

func toggle() -> void:
	visible = not visible
	if visible and not _started:
		_start()

## the battle doesn't change until the next one, which loads this screen again
func _start() -> void:
	_started = true
	var battle := RunManager.last_battle.fight()
	%Message.visible = battle == null
	%Summary.visible = battle != null
	%Panels.visible = battle != null
	if battle:
		var report := BattleReport.new(battle)
		%Summary.start(report, %InfoBox)
		%Panels.start(report, %InfoBox)
		%Panels.show_moment(report.end)
		%Panels.show_numbers(true)

func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("numbers"):
		%Panels.toggle_numbers()
		get_viewport().set_input_as_handled() # Tab also moves the focus between buttons
