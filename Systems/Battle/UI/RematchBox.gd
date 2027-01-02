extends VBoxContainer
class_name RematchBox

## What would have changed the result of a battle, and what each skill is worth. BattleRematch works it out in the
## background since the battle starts, and each part appears when it's known

## the parts that are empty until their answer is known. The skills are added later
const ANSWERS = ["%DecisiveSkills", "%EnemyStrength", "%Advantage", "%Progress", "%BestTitle", "%WorstTitle"]
const WAITING = "Fighting it again to see what decided it..."
const STRENGTH_DESCRIPTION = "The same battle, with enemies that have more or less of every attribute. It can be off by around %d%%."
const ADVANTAGE_DESCRIPTION = "The same battle, fought %d times with a bit of luck, wins or loses about as fast as if one of two equal teams pushed this much harder."
const PROGRESS_DESCRIPTION = "The same battle is fought from %d to %d times without each skill. The ones that clearly help need fewer battles than the rest."
const RANGE_DESCRIPTION = "It's worth between %s and %s."
const VALUES_DESCRIPTION = "How much harder your team pushes thanks to each skill, from how long the battle takes without it:\n%s"

var _report: BattleReport
var _rematch: BattleRematch
var _info: InfoBox
var _skills: Dictionary[Label, int] = {} # the one that each label is about

func _ready() -> void:
	visibility_changed.connect(_show_answers)

func start(report: BattleReport, info: InfoBox) -> void:
	_report = report
	_info = info
	_rematch = report.rematch
	_rematch.answered.connect(_show_answers.unbind(1))
	_describe(%DecisiveSkills, BattleRematch.Question.DECISIVE_SKILLS, _describe_decisive_skills)
	_describe(%EnemyStrength, BattleRematch.Question.ENEMY_STRENGTH, _describe_strength)
	_describe(%Advantage, BattleRematch.Question.SKILL_VALUES, _describe_advantage)
	_describe(%Progress, BattleRematch.Question.SKILL_VALUES, _describe_progress)
	for label in [%BestTitle, %WorstTitle]:
		_describe(label, BattleRematch.Question.SKILL_VALUES, _describe_values)
	_show_answers()

## it says nothing until the answer is known
func _describe(label: Label, question: BattleRematch.Question, describe: Callable) -> void:
	_info.add(label, func(): return describe.call() if _rematch.is_known(question) else "")

## everything that is known now. It does nothing until somebody can see it
func _show_answers() -> void:
	if not _rematch or not is_visible_in_tree(): return
	_rematch.start() # it already did when the battle started, except for the last battle of a run that was loaded
	%DecisiveSkills.text = _get_answer(BattleRematch.Question.DECISIVE_SKILLS, _get_decisive_skills)
	%EnemyStrength.text = _get_answer(BattleRematch.Question.ENEMY_STRENGTH, _get_enemy_strength)
	%Advantage.text = _get_answer(BattleRematch.Question.SKILL_VALUES, func(): return _get_advantage(_rematch.get_push()))
	if _rematch.is_known(BattleRematch.Question.SKILL_VALUES):
		%Progress.text = _get_progress()
		_show_skills()

## the first one that isn't known says that it's coming
func _get_answer(question: BattleRematch.Question, answer: Callable) -> String:
	if _rematch.is_known(question): return answer.call()
	return WAITING if question == 0 or _rematch.is_known(question - 1) else ""

## the ones at the top and at the bottom. With few skills, none of them is in both lists
func _show_skills() -> void:
	var skills := _rematch.get_best_skills()
	var shown: int = Defines.Visuals.REMATCH_SHOWN_SKILLS
	var best := skills.slice(0, mini(shown, ceili(skills.size() / 2.0)))
	var worst := skills.slice(maxi(best.size(), skills.size() - shown))
	worst.reverse()
	_fill(%BestSkills, best)
	_fill(%WorstSkills, worst)
	%BestTitle.visible = not best.is_empty()
	%WorstTitle.visible = not worst.is_empty()

## with a name and a value for each skill. There are always as many, so the labels are made only once
func _fill(grid: GridContainer, skills: Array[int]) -> void:
	for x in skills.size():
		if grid.get_child_count() == x * 2:
			_add_label(grid).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_add_label(grid).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_set_skill(grid.get_child(x * 2), skills[x], _get_name(skills[x]))
		_set_skill(grid.get_child(x * 2 + 1), skills[x], _get_value(skills[x]))

func _add_label(grid: GridContainer) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.add_theme_font_size_override("font_size", Defines.Visuals.SUMMARY_FONT_SIZE)
	grid.add_child(label)
	_info.add(label, func(): return _describe_skill(_skills[label]))
	return label

func _set_skill(label: Label, id: int, text: String) -> void:
	_skills[label] = id
	label.text = text

func _get_value(id: int) -> String:
	return _get_percent(_rematch.get_skill_value(id))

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

## how many values can still change
func _get_progress() -> String:
	var skills := _rematch.get_unsure_skills().size()
	return "Still checking %d skill%s" % [skills, "" if skills == 1 else "s"] if skills > 0 else "All skills checked"

func _describe_progress() -> String:
	return PROGRESS_DESCRIPTION % [Defines.REMATCH_BATTLES.least, Defines.REMATCH_BATTLES.most]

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
