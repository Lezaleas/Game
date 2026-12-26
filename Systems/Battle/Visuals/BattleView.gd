extends Node2D
class_name BattleView

## The battle screen. It shows the moment that BattlePlayer says, on the field and on the panel of each
## fighter

signal capture_requested(fighter_id: int) # the player picked the creature to capture after winning
signal leave_requested # the player wants to go on after losing

var always_capture := false # for the debug key that wins the battle
var _player: BattlePlayer
var _summary_closed := false # by the player. It opens again the next time that the battle ends
var _open_numbers: Array[bool] = [] # which panels had them open before the summary

@onready var field: BattleField = %Field
@onready var panels := %BottomPanel.find_children("*", "FighterPanel", true, false)
@onready var debug = %DebugOverlay

func start(player: BattlePlayer, report: BattleReport) -> void:
	_player = player
	field.start(player.timeline, report.setup)
	%InfoBox.start(field, func(id): return report.describe_fighter(id, player.moment))
	%Controls.start(player, report, %InfoBox)
	%Controls.leave_requested.connect(leave_requested.emit)
	%Controls.summary_toggled.connect(func(open: bool): _summary_closed = not open)
	%Summary.start(report, %InfoBox)
	%Summary.closed.connect(func(): _summary_closed = true)
	for panel in panels:
		panel.start(report, %InfoBox)
		panel.capture_pressed.connect(func(): capture_requested.emit(panel.id))

## turns every panel to its numbers, or back if they all show them already
func toggle_numbers() -> void:
	var show_numbers := panels.any(func(panel): return not panel.show_numbers)
	for panel in panels:
		panel.show_numbers = show_numbers

func _process(_delta: float) -> void:
	if not _player: return
	if not _player.is_over():
		_summary_closed = false
	_show_summary(_player.is_finished() and not _summary_closed)
	%Controls.show_summary_button(_player.is_finished(), %Summary.visible)

## the panels of the fighters show their numbers too while the summary is open
func _show_summary(open: bool) -> void:
	if %Summary.visible == open: return
	%Summary.visible = open
	if open:
		_open_numbers.assign(panels.map(func(panel): return panel.show_numbers))
	for x in panels.size():
		panels[x].show_numbers = open or _open_numbers[x]

func show_time(player: BattlePlayer) -> void:
	field.show_time(player.time, player.speed)
	for panel in panels:
		panel.show_moment(player.moment)
		panel.show_capture(player.moment.winner == 0 or always_capture)
	debug.set_debug_text("FPS: %s\nTurn: %d" % [Engine.get_frames_per_second(), player.moment.turn])
