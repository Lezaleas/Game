extends Control
class_name FrontChart

## How far the first fighter of each team was in each turn. Blue goes up and wins at the top, and red goes
## down and wins at the bottom. The dots are the ultimates

var _report: BattleReport

func start(report: BattleReport) -> void:
	_report = report
	queue_redraw()

func _draw() -> void:
	if not _report: return
	var edges := [size.y, 0.0] # where the color of each team starts
	for team in edges.size():
		var line := PackedVector2Array()
		for turn in _report.fronts.size():
			line.append(_get_point(team, turn))
		if line.size() < 2: # it ended in the first turn
			line.append(Vector2(size.x, line[0].y))
		var color: Color = Defines.Visuals.TEAM_COLORS[team]
		var fill := PackedColorArray()
		fill.resize(4)
		fill.fill(Color(color, Defines.Visuals.FRONT_FILL_ALPHA))
		# one piece for each turn, because Godot can't fill a shape that touches its own edge
		for x in line.size() - 1:
			if absf(line[x].y - edges[team]) > 1.0 or absf(line[x + 1].y - edges[team]) > 1.0:
				var piece := PackedVector2Array([line[x], line[x + 1], Vector2(line[x + 1].x, edges[team]), Vector2(line[x].x, edges[team])])
				draw_primitive(piece, fill, PackedVector2Array())
		draw_polyline(line, color, Defines.Visuals.FRONT_LINE_WIDTH, true)
	for event in _report.ultimates:
		var team := BattleMoment.get_team(event.source)
		var point := _get_point(team, event.turn - 1)
		draw_circle(point, Defines.Visuals.FRONT_ULTIMATE_SIZE, Defines.Visuals.ULTIMATE_COLOR, true, -1.0, true)
		draw_circle(point, Defines.Visuals.FRONT_ULTIMATE_SIZE / 2.0, Defines.Visuals.TEAM_COLORS[team], true, -1.0, true)

func _get_point(team: int, turn: int) -> Vector2:
	return Vector2(size.x * turn / maxi(1, _report.fronts.size() - 1), size.y * (1.0 - _get_height(_report.fronts[turn][team])))

## from 0, where red wins, to 1, where blue wins
func _get_height(position_x: float) -> float:
	return clampf(inverse_lerp(Defines.WIN_TRESHOLD_RED, Defines.WIN_TRESHOLD_BLUE, position_x), 0.0, 1.0)

## what happens at a point of the chart
func describe(x: float) -> String:
	var turn := roundi(clampf(x / size.x, 0.0, 1.0) * (_report.fronts.size() - 1))
	var front := _report.fronts[turn]
	var lines := PackedStringArray(["Turn %d" % (turn + 1),
		"You: %d%% of the way" % roundi(_get_height(front.x) * 100.0),
		"The enemy: %d%% of the way" % roundi((1.0 - _get_height(front.y)) * 100.0)])
	for event in _report.ultimates:
		if absf(_get_point(0, event.turn - 1).x - x) <= Defines.Visuals.FRONT_ULTIMATE_SIZE:
			lines.append(_report.text.describe(event))
	return "\n".join(lines)
