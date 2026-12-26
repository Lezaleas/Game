extends Node2D
class_name BattleView

## The battle screen. It shows the moment that BattlePlayer says, on the field and on the panel of each
## fighter

signal capture_requested(fighter_id: int) # the player picked the creature to capture after winning

var always_capture := false # for the debug key that wins the battle

@onready var field: BattleField = %Field
@onready var panels := %BottomPanel.find_children("*", "FighterPanel", true, false)
@onready var debug = %DebugOverlay

func start(setup: BattleSetup, timeline: BattleTimeline) -> void:
	field.start(timeline, setup)
	for panel in panels:
		panel.start(setup.fighters[panel.id])
		panel.capture_pressed.connect(func(): capture_requested.emit(panel.id))

func show_time(player: BattlePlayer) -> void:
	field.show_time(player.time, player.speed)
	for panel in panels:
		panel.show_moment(player.moment)
		panel.show_capture(player.moment.winner == 0 or always_capture)
	debug.set_debug_text("FPS: %s\nTurn: %d" % [Engine.get_frames_per_second(), player.moment.turn])
