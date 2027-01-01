extends VBoxContainer
class_name RematchBox

## What would have changed the result of a battle, and what each skill is worth. BattleRematch works it out
## in the background since the first time that this is on screen, and each part appears when it's known

## the parts that are empty until their answer is known. The skills are added later
const ANSWERS = ["%DecisiveSkills", "%EnemyStrength", "%Advantage", "%Progress", "%BestTitle", "%WorstTitle"]
const WAITING = "Fighting it again to see what decided it..."
const STRENGTH_DESCRIPTION = "The same battle, with enemies that have more or less of every attribute. It can be off by around %d%%."
const ADVANTAGE_DESCRIPTION = "The same battle, fought %d times with a bit of luck, wins or loses about as fast as if one of two equal teams pushed this much harder."
const UNCLEAR = "unclear" # instead of a value, when luck matters more than the skill
const RANGE_DESCRIPTION = "It's worth between %s and %s."
const VALUES_DESCRIPTION = "How much harder your team pushes thanks to each skill, from how long the battle takes without it:\n%s"

var _report: BattleReport
var _rematch: BattleRematch
var _info: InfoBox
var _started := false
var _known: Array[bool] = [false, false, false] # by question

func _ready() -> void:
	visibility_changed.connect(_start_when_visible)

func start(report: BattleReport, info: InfoBox) -> void:
	_report = report
	_info = info
	_rematch = BattleRematch.new(report.setup, report.end.winner == BattleRematch.PLAYER)
	_rematch.answered.connect(_show_answer)
	_describe(%DecisiveSkills, BattleRematch.Question.DECISIVE_SKILLS, _describe_decisive_skills)
	_describe(%EnemyStrength, BattleRematch.Question.ENEMY_STRENGTH, _describe_strength)
	for label in [%Advantage, %Progress]:
		_describe(label, BattleRematch.Question.SKILL_VALUES, _describe_advantage)
	for label in [%BestTitle, %WorstTitle]:
		_describe(label, BattleRematch.Question.SKILL_VALUES, _describe_values)
	_show_values(false)
	_start_when_visible()

## it says nothing until the answer is known
func _describe(label: Label, question: BattleRematch.Question, describe: Callable) -> void:
	_info.add(label, func(): return describe.call() if _known[question] else "")

func _start_when_visible() -> void:
	if _rematch and not _started and is_visible_in_tree():
		_started = true
		%DecisiveSkills.text = WAITING
		_rematch.start()

func _exit_tree() -> void:
	if _rematch:
		_rematch.stop()

func _show_answer(question: BattleRematch.Question) -> void:
	_known[question] = true
	match question:
		BattleRematch.Question.DECISIVE_SKILLS:
			%DecisiveSkills.text = _get_decisive_skills()
			%EnemyStrength.text = WAITING
		BattleRematch.Question.ENEMY_STRENGTH:
			%EnemyStrength.text = _get_enemy_strength()
			%Advantage.text = WAITING
		BattleRematch.Question.SKILL_VALUES:
			_show_values(true)

## the ones at the top and at the bottom. With few skills, none of them is in both lists
func _show_values(are_known: bool) -> void:
	var skills: Array[int] = []
	if are_known:
		skills = _rematch.get_best_skills()
	var shown: int = Defines.Visuals.REMATCH_SHOWN_SKILLS
	var best := skills.slice(0, mini(shown, ceili(skills.size() / 2.0)))
	var worst := skills.slice(maxi(best.size(), skills.size() - shown))
	worst.reverse()
	_fill(%BestSkills, best)
	_fill(%WorstSkills, worst)
	%BestTitle.visible = not best.is_empty()
	%WorstTitle.visible = skills.size() > best.size()
	if are_known:
		%Advantage.text = _get_advantage(_rematch.get_push())
		%Progress.text = "%d of %d battles" % [_rematch.get_number_of_battles(), Defines.REMATCH_ROUNDS * Defines.REMATCH_ROUND_BATTLES]

func _fill(grid: GridContainer, skills: Array[int]) -> void:
	for label in grid.get_children():
		grid.remove_child(label)
		label.queue_free()
	for id in skills:
		_add_label(grid, _get_name(id), id).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_add_label(grid, _get_value(id), id).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _add_label(grid: GridContainer, text: String, id: int) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.add_theme_font_size_override("font_size", Defines.Visuals.SUMMARY_FONT_SIZE)
	grid.add_child(label)
	_info.add(label, _describe_skill.bind(id))
	return label

func _get_value(id: int) -> String:
	var limits := _rematch.get_skill_range(id)
	if limits[0] > 0.0 or limits[1] < 0.0:
		return _get_percent(_rematch.get_skill_value(id))
	return "0%" if maxf(-limits[0], limits[1]) < Defines.REMATCH_NO_VALUE else UNCLEAR

func _get_percent(value: float) -> String:
	var percent := roundi(value * 100.0)
	return "%+d%%" % percent if percent != 0 else "0%"

func _get_advantage(push: float) -> String:
	var percent := roundi((maxf(push, 1.0 / push) - 1.0) * 100.0)
	if percent == 0:
		return "Both teams were even"
	var most := roundi(Defines.ADVANTAGE_STEPS[-1] * 100.0)
	return "%s had an advantage of %s%%" % ["You" if push > 1.0 else "The enemy", percent if percent <= most else "more than %d" % most]

func _describe_advantage() -> String:
	return ADVANTAGE_DESCRIPTION % _rematch.get_number_of_battles()

func _describe_values() -> String:
	return VALUES_DESCRIPTION % "\n".join(_rematch.get_best_skills().map(func(id): return "%s: %s" % [_get_name(id), _get_value(id)]))

func _describe_skill(id: int) -> String:
	var limits := _rematch.get_skill_range(id)
	return "%s\n%s without it. %s" % [_report.describe_skill(_report.setup.get_skill_owner(id), id, _report.end),
		_get_advantage(_rematch.get_push(id)), RANGE_DESCRIPTION % [_get_percent(limits[0]), _get_percent(limits[1])]]

func _get_decisive_skills() -> String:
	var skills := _rematch.decisive_skills
	var won := _report.end.winner == BattleRematch.PLAYER
	if skills.is_empty():
		return "No single skill decided the result."
	var names := PackedStringArray()
	if skills.size() == 1:
		names.append(_get_name(skills[0]))
	elif skills.size() <= Defines.Visuals.REMATCH_SHOWN_SKILLS:
		for id in skills:
			names.append(_report.setup.get_skill(id).skill_name)
	else:
		names.append("any of %d skills" % skills.size())
	return "Without %s you would have %s." % [" or ".join(names), "lost" if won else "won"]

func _describe_decisive_skills() -> String:
	if _rematch.decisive_skills.is_empty():
		return "The same battle, taking away one of your skills at a time. You would still have %s every time." % (
			"won" if _report.end.winner == BattleRematch.PLAYER else "lost")
	var lines := PackedStringArray(["The same battle, taking away one of your skills at a time. These change the result:"])
	for id in _rematch.decisive_skills:
		lines.append(_get_name(id))
	return "\n".join(lines)

func _get_enemy_strength() -> String:
	var strength := _rematch.enemy_strength
	var won := _report.end.winner == BattleRematch.PLAYER
	if _rematch.is_out_of_reach():
		var times := roundi(Defines.REMATCH_MAX_STRENGTH)
		return "You would still win against enemies %d times stronger." % times if won \
			else "You would lose even against enemies %d times weaker." % times
	var percent := absi(roundi((strength - 1.0) * 100.0))
	if percent < roundi(Defines.REMATCH_STRENGTH_ERROR * 100.0):
		return "It was close. Slightly %s enemies would have %s." % ["stronger" if won else "weaker", "won" if won else "lost"]
	return "You would %s against enemies %d%% %s." % ["still win" if won else "win", percent, "stronger" if won else "weaker"]

func _describe_strength() -> String:
	return STRENGTH_DESCRIPTION % roundi(Defines.REMATCH_STRENGTH_ERROR * 100.0)

func _get_name(id: int) -> String:
	return "%s of %s" % [_report.setup.get_skill(id).skill_name, _report.setup.fighters[_report.setup.get_skill_owner(id)].creature_id]
