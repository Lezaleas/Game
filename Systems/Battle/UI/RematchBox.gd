extends VBoxContainer
class_name RematchBox

## What would have changed the result of a battle. BattleRematch works it out in the background since the
## first time that this is on screen, and each line appears when it's known

const WAITING = "Fighting it again to see what decided it..."
const STRENGTH_DESCRIPTION = "The same battle, with enemies that have more or less of every attribute. It can be off by around %d%%."
const VALUES_DESCRIPTION = "What each skill is worth: without it, the enemies would have to be this much weaker for the same result.\n%s\nThe others are worth around %d%% or less."

var _report: BattleReport
var _rematch: BattleRematch
var _started := false
var _known := 0 # how many of the questions are answered

@onready var _lines: Array[Label] = [%DecisiveSkills, %EnemyStrength, %SkillValues] # one for each question

func _ready() -> void:
	visibility_changed.connect(_start_when_visible)

func start(report: BattleReport, info: InfoBox) -> void:
	_report = report
	_rematch = BattleRematch.new(report.setup, report.end.winner == BattleRematch.PLAYER)
	_rematch.answered.connect(_show_answer)
	var descriptions: Array[Callable] = [_describe_decisive_skills, _describe_strength, _describe_values]
	for question in _lines.size():
		info.add(_lines[question], func(): return descriptions[question].call() if question < _known else "")
	_start_when_visible()

func _start_when_visible() -> void:
	if _rematch and not _started and is_visible_in_tree():
		_started = true
		_lines[0].text = WAITING
		_rematch.start()

func _exit_tree() -> void:
	if _rematch:
		_rematch.stop()

func _show_answer(question: BattleRematch.Question) -> void:
	match question:
		BattleRematch.Question.DECISIVE_SKILLS: _lines[question].text = _get_decisive_skills()
		BattleRematch.Question.ENEMY_STRENGTH: _lines[question].text = _get_enemy_strength()
		BattleRematch.Question.SKILL_VALUES: _lines[question].text = _get_best_skill()
	_known = question + 1
	if _known < _lines.size():
		_lines[_known].text = WAITING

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
	if percent < roundi(Defines.REMATCH_MIN_VALUE * 100.0):
		return "It was close. Slightly %s enemies would have %s." % ["stronger" if won else "weaker", "won" if won else "lost"]
	return "You would %s against enemies %d%% %s." % ["still win" if won else "win", percent, "stronger" if won else "weaker"]

func _describe_strength() -> String:
	return STRENGTH_DESCRIPTION % roundi(Defines.REMATCH_MIN_VALUE * 100.0)

func _get_best_skill() -> String:
	if _rematch.is_out_of_reach():
		return "No skill of yours could change that."
	var values := _rematch.skill_values
	var best: int = values.keys().reduce(func(a, b): return b if values[b] > values[a] else a, BattleEvent.NONE if values.is_empty() else values.keys()[0])
	if best == BattleEvent.NONE or values[best] <= 0.0:
		return "None of your skills made a big difference."
	return "%s helped you the most." % _get_name(best)

func _describe_values() -> String:
	if _rematch.is_out_of_reach():
		return "The teams were too far apart to tell what each skill is worth."
	var values := _rematch.skill_values
	var ids := values.keys().filter(func(id): return values[id] != 0.0)
	ids.sort_custom(func(a, b): return values[a] > values[b])
	var lines := PackedStringArray()
	for id in ids:
		lines.append("%s: %d%%" % [_get_name(id), roundi(values[id] * 100.0)] + (", it made things worse" if values[id] < 0.0 else ""))
	return VALUES_DESCRIPTION % ["\n".join(lines), roundi(Defines.REMATCH_MIN_VALUE * 100.0)]

func _get_name(id: int) -> String:
	return "%s of %s" % [_report.setup.get_skill(id).skill_name, _report.setup.fighters[_report.setup.get_skill_owner(id)].creature_id]
