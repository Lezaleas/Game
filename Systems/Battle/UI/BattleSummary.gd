extends PanelContainer
class_name BattleSummary

## What decided a battle, for when it's over: why the winner won, both teams side by side, how far each one
## got, who did the most, and what would have changed the result

signal closed
signal watch_requested

const TEAM_ROW = preload("res://Systems/Battle/UI/TeamRow.tscn")
const DAMAGE_DESCRIPTION = "Damage that each team did to the other one. Each point pushes a fighter back by 1. What a team does to itself because of a skill of its enemies counts for the enemies."
const WALKED_DESCRIPTION = "How far the four fighters went forward, with the skills that move them."
const CLASHES_DESCRIPTION = "Clashes that each team won."
const ULTIMATES_DESCRIPTION = "How many times each team cast an ultimate."
const CAST_TIME_DESCRIPTION = "How long each team takes to cast an ultimate, on average, since a fighter gets the turn to earn mana. The faster team has the longer bar."

var _report: BattleReport
var _info: InfoBox
var _totals: Array[FighterStats] = []

func start(report: BattleReport, info: InfoBox) -> void:
	_report = report
	_info = info
	info.add(self, func(): return "") # so it doesn't tell about the fighters behind it
	%Close.pressed.connect(closed.emit)
	%Watch.pressed.connect(watch_requested.emit)
	info.add(%Watch, func(): return "Watch this battle again")
	%Result.text = "Victory" if report.end.winner == 0 else "Defeat"
	%Length.text = "%d seconds, %d turns" % [roundi(report.end.turn * Defines.TURN_DURATION), report.end.turn]
	for team in 2:
		_totals.append(report.end.stats.get_total(team))
	%Reason.text = _get_reason()
	_add_teams()
	_add_best()
	%Chart.start(report)
	%Rematch.start(report, info)
	info.add(%Chart, func(): return %Chart.describe(info.mouse.x - %Chart.global_position.x))

## during the battle it's not there, because the controls can already do it
func show_watch_button() -> void:
	%Watch.show()

## Fighters only move by walking and by getting hit, so the team that did more of both wins
func _get_reason() -> String:
	var winner := _report.end.winner
	var won := _totals[winner]
	var lost := _totals[1 - winner]
	var differences := [[lost.received - won.received, "dealt %s more damage"], [won.walked - lost.walked, "walked %s further"]]
	differences.sort_custom(func(a, b): return absf(a[0]) > absf(b[0]))
	var pros := PackedStringArray()
	var cons := PackedStringArray()
	for difference in differences:
		if roundf(difference[0]) != 0.0:
			(pros if difference[0] > 0.0 else cons).append(difference[1] % Utils.format_number(absf(difference[0])))
	if pros.is_empty(): # it's enough with one fighter that gets there
		pros.append("got a fighter to the end first")
	var names := ["you", "the enemy"]
	var reason := "%s because %s %s" % ["You won" if winner == 0 else "You lost", names[winner], " and ".join(pros)]
	if cons:
		reason += ", although %s %s" % [names[1 - winner], " and ".join(cons)]
	return reason + "."

func _add_teams() -> void:
	var blue := _totals[0]
	var red := _totals[1]
	_add_team_row("Damage", DAMAGE_DESCRIPTION, red.received, blue.received)
	_add_team_row("Walked", WALKED_DESCRIPTION, blue.walked, red.walked)
	_add_team_row("Clashes won", CLASHES_DESCRIPTION, blue.clashes_won, red.clashes_won)
	_add_team_row("Ultimates", ULTIMATES_DESCRIPTION, blue.casts, red.casts)
	var times := _totals.map(func(team): return team.get_cast_time() if team.casts > 0 else 0.0)
	var texts := times.map(func(time): return "%.1f s" % time if time > 0.0 else "-")
	# the bar compares how fast they are, so it's longer for the team that takes less time
	var speeds := times.map(func(time): return 1.0 / time if time > 0.0 else 0.0)
	_add_team_row("Time to cast", CAST_TIME_DESCRIPTION, speeds[0], speeds[1], texts)

## the bar compares both numbers, and they are also the texts if there aren't others
func _add_team_row(title: String, description: String, blue: float, red: float, texts := []) -> void:
	var row: TeamRow = TEAM_ROW.instantiate()
	%Teams.add_child(row)
	if texts.is_empty():
		texts = [Utils.format_number(blue), Utils.format_number(red)]
	# walking back gives negative numbers
	var total := maxf(blue, 0.0) + maxf(red, 0.0)
	row.start(title, texts[0], texts[1], maxf(blue, 0.0) / total if total > 0.0 else 0.5)
	_info.add(row, func(): return description)

## the fighters and the skill that did the most, of both teams. RematchBox says which skills helped the most
func _add_best() -> void:
	var fighters := _report.end.stats.fighters
	var ids := range(fighters.size())
	var hitter: int = ids.reduce(func(best, id): return id if fighters[id].dealt > fighters[best].dealt else best)
	var clasher: int = ids.reduce(func(best, id): return id if fighters[id].clashes_won > fighters[best].clashes_won else best)
	_add_best_row("Most damage", hitter, _get_fighter_name(hitter), Utils.format_number(fighters[hitter].dealt),
		_report.describe_fighter.bind(hitter, _report.end))
	_add_best_row("Most clashes", clasher, _get_fighter_name(clasher),
		"%d of %d" % [fighters[clasher].clashes_won, fighters[clasher].clashes_fought],
		_report.describe_fighter.bind(clasher, _report.end))
	var best_skill := BattleEvent.NONE
	var best_damage := 0.0
	for id in _report.end.stats.skills:
		var damage := _report.end.stats.skills[id].get_damage()
		if damage > best_damage:
			best_skill = id
			best_damage = damage
	if best_skill != BattleEvent.NONE:
		var owner_id := _report.setup.get_skill_owner(best_skill)
		_add_best_row("Skill damage", owner_id, "%s of %s" % [_report.setup.get_skill(best_skill).skill_name,
			_get_fighter_name(owner_id)], Utils.format_number(best_damage),
			_report.describe_skill.bind(owner_id, best_skill, _report.end))

func _get_fighter_name(id: int) -> String:
	return _report.setup.fighters[id].creature_id

func _add_best_row(title: String, fighter: int, best: String, number: String, describe: Callable) -> void:
	_add_best_label(title, describe).theme_type_variation = &"NumberNameLabel"
	var label := _add_best_label(best, describe)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# in the color of its team, because both can have the same creature
	label.add_theme_color_override("font_color", Defines.Visuals.TEAM_COLORS[BattleMoment.get_team(fighter)])
	_add_best_label(number, describe).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _add_best_label(text: String, describe: Callable) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_PASS # labels ignore the mouse if you don't say it
	label.add_theme_font_size_override("font_size", Defines.Visuals.SUMMARY_FONT_SIZE)
	%Best.add_child(label)
	_info.add(label, describe)
	return label
