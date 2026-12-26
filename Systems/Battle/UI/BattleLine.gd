extends Control
class_name BattleLine

## The whole battle as a line. Click or drag on it to go to any moment. The clashes and ultimates are
## marked over it for blue, and under it for red

var _player: BattlePlayer
var _report: BattleReport
var _dragging := false
var _was_playing := false

func start(player: BattlePlayer, report: BattleReport) -> void:
	_player = player
	_report = report
	%Marks.draw.connect(_draw_marks)
	%Marks.queue_redraw()

func _process(_delta: float) -> void:
	if _player:
		%Bar.fill_ratio = _player.time / _player.timeline.duration

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			_was_playing = _player.is_playing()
			_player.pause()
			_player.go_to(_get_time(event.position.x))
		elif _was_playing:
			_player.play()
	elif event is InputEventMouseMotion and _dragging:
		_player.go_to(_get_time(event.position.x))

func _get_time(x: float) -> float:
	return clampf(x / size.x, 0.0, 1.0) * _player.timeline.duration

func _get_x(time: float) -> float:
	return time / _player.timeline.duration * size.x

## what happens at a point of the line
func describe(x: float) -> String:
	var lines := PackedStringArray(["Turn %d" % (_player.timeline.get_turn(_get_time(x)) + 1)])
	for cues in [_player.timeline.clashes, _player.timeline.ultimates]:
		for cue in cues.cues:
			if absf(_get_x(cue.start) - x) <= Defines.Visuals.MARK_NEAR:
				lines.append(_report.text.describe(cue.event))
	if lines.size() > Defines.Visuals.MARK_MAX_LINES:
		var hidden := lines.size() - Defines.Visuals.MARK_MAX_LINES
		lines.resize(Defines.Visuals.MARK_MAX_LINES)
		lines.append("and %d more" % hidden)
	return "\n".join(lines)

func _draw_marks() -> void:
	for clash in _player.timeline.clashes.cues:
		var is_blue := BattleMoment.get_team(clash.event.source) == 0
		_draw_mark(clash, Defines.Visuals.MARK_BLUE if is_blue else Defines.Visuals.MARK_RED)
	for ultimate in _player.timeline.ultimates.cues:
		_draw_mark(ultimate, Defines.Visuals.ULTIMATE_COLOR)

func _draw_mark(cue: BattleTimeline.Cue, color: Color) -> void:
	var mark := Rect2(Vector2(_get_x(cue.start), 0.0), Defines.Visuals.MARK_SIZE)
	mark.position.x -= mark.size.x / 2.0
	if BattleMoment.get_team(cue.event.source) == 1:
		mark.position.y = size.y - mark.size.y
	%Marks.draw_rect(mark, color)
