extends Node2D
class_name BattleView

## The battle screen. It shows the moment that BattlePlayer says, on the field and on the panel of each
## fighter

signal capture_requested(fighter_id: int) # the player picked the creature to capture after winning
signal leave_requested # the player wants to go on after losing

var always_capture := false # for the debug key that wins the battle

@onready var field: BattleField = %Field
@onready var panels := %BottomPanel.find_children("*", "FighterPanel", true, false)
@onready var debug = %DebugOverlay

func start(player: BattlePlayer, report: BattleReport) -> void:
	field.start(player.timeline, report.setup)
	%InfoBox.start(field, func(id): return report.describe_fighter(id, player.moment))
	%Controls.start(player, report, %InfoBox)
	%Controls.leave_requested.connect(leave_requested.emit)
	for panel in panels:
		panel.start(player, report, %InfoBox)
		panel.capture_pressed.connect(func(): capture_requested.emit(panel.id))

func show_time(player: BattlePlayer) -> void:
	field.show_time(player.time, player.speed)
	for panel in panels:
		panel.show_moment(player.moment)
		panel.show_capture(player.moment.winner == 0 or always_capture)
	debug.set_debug_text("FPS: %s\nTurn: %d" % [Engine.get_frames_per_second(), player.moment.turn])
