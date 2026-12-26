extends VBoxContainer
class_name FighterNumbers

## The numbers of a fighter and of each of its skills until the moment on screen. See BattleStats

const ROW = preload("res://Systems/Battle/UI/NumberRow.tscn")

var font_sizes := Defines.Visuals.NUMBER_FONT_SIZES # change it before starting
var _id: int
var _report: BattleReport
var _info: InfoBox
var _moment: BattleMoment
var _stats: Dictionary[BattleReport.Stat, NumberRow] = {}
var _skills: Dictionary[int, NumberRow] = {} # by skill id

func start(id: int, report: BattleReport, info: InfoBox) -> void:
	_id = id
	_report = report
	_info = info
	for stat in report.get_stats(id):
		_stats[stat] = _add_row(%Stats, BattleReport.STAT_NAMES[stat],
			func(): return report.describe_stat(id, stat, _moment))
	for skill in report.get_shown_skills(id):
		_skills[skill] = _add_row(%Skills, report.setup.get_skill(skill).skill_name,
			func(): return report.describe_skill(id, skill, _moment))
	# empty lines for the skills it doesn't have, so the lines of all the fighters are at the same height
	for x in BattleReport.MAX_SHOWN_SKILLS + 2 - _skills.size():
		_add_row(%Skills, "", func(): return "").set_number("")
	%StatsPanel.size_flags_stretch_ratio = %Stats.get_child_count()
	%SkillsPanel.size_flags_stretch_ratio = %Skills.get_child_count()

func _add_row(box: Control, title: String, describe: Callable) -> NumberRow:
	var row: NumberRow = ROW.instantiate()
	row.font_sizes = font_sizes
	box.add_child(row)
	row.set_title(title)
	_info.add(row, describe)
	return row

func show_moment(moment: BattleMoment) -> void:
	_moment = moment
	if not is_visible_in_tree(): return
	for stat in _stats:
		_stats[stat].set_number(_report.get_stat(_id, stat, moment), _report.get_stat_detail(_id, stat, moment))
	for skill in _skills:
		_skills[skill].set_number(_report.get_skill_number(_id, skill, moment))
