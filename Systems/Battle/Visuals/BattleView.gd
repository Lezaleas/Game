extends Node2D
class_name BattleView

## The battle screen. It shows the moment that BattlePlayer says, on the field and on the panel of each
## fighter

signal capture_requested(fighter_id: int) # the player picked the creature to capture after winning
signal leave_requested # the player wants to go on after losing, or has seen enough of a replay

var is_replay := false # nothing can be captured, and the player can leave at any time
var always_capture := false # for the debug key that wins the battle
var _player: BattlePlayer
var _summary_closed := false # by the player. It opens again the next time that the battle ends
var _open_numbers: Array[bool] = [] # which panels had them open before the summary

@onready var field: BattleField = %Field
@onready var panels: Array[Node] = %Panels.list # of each fighter
@onready var debug = %DebugOverlay

func _ready() -> void:
	get_viewport().size_changed.connect(_fit_window)
	_fit_window()

## the battle takes the whole width of the window, and the scenery behind it fills all of it
func _fit_window() -> void:
	var stretch := get_viewport_rect().size / Defines.Visuals.SCREEN_SIZE
	_place(field, stretch.x)
	_place(%Scenery, maxf(stretch.x, stretch.y))

## makes a layer bigger, with the middle of the fighters at the same height of the window as always
func _place(layer: Node2D, zoom: float) -> void:
	var middle := Vector2(Defines.Visuals.SCREEN_SIZE.x / 2.0,
		Defines.Visuals.FIRST_ROW + Defines.Visuals.ROW_GAP * (Defines.TEAM_SIZE - 1) / 2.0)
	layer.scale = Vector2.ONE * zoom
	layer.position = middle * (get_viewport_rect().size / Defines.Visuals.SCREEN_SIZE - layer.scale)

func start(player: BattlePlayer, report: BattleReport) -> void:
	_player = player
	field.start(player.timeline, report.setup)
	%InfoBox.start(field, func(id): return report.describe_fighter(id, player.moment))
	%Controls.start(player, report, %InfoBox, is_replay)
	%Controls.leave_requested.connect(leave_requested.emit)
	%Controls.summary_toggled.connect(func(open: bool): _summary_closed = not open)
	%Summary.start(report, %InfoBox)
	%Summary.closed.connect(func(): _summary_closed = true)
	%Panels.start(report, %InfoBox)
	for panel in panels:
		panel.capture_pressed.connect(func(): capture_requested.emit(panel.id))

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
	field.show_time(player.time, player.speed, player.moment)
	%Panels.show_moment(player.moment)
	for panel in panels:
		panel.show_capture((player.moment.winner == 0 or always_capture) and not is_replay)
	debug.set_debug_text("FPS: %s\nTurn: %d" % [Engine.get_frames_per_second(), player.moment.turn])
