extends HBoxContainer
class_name SkillSelection

## The skill screen of a fighter. Shows the fighter, the skill grid of the team and what it picked on it, what
## the skill under the mouse does, and the numbers of the fighter in the last battle

const SKILL_ICON = preload("res://Systems/Run/Visuals/SkillSelection/SkillIcon.tscn")
const NUMBERS = preload("res://Systems/Battle/UI/FighterNumbers.tscn")

@onready var info_panel: AbilityInfoPanel = %SkillInfoPanel
@onready var grid: GridContainer = %Grid

var _hero: HeroState # the one that is picking skills
var _last_battle: BattleReport # it doesn't change until the next battle, which loads this screen again
var _is_battle_ready := false
var _numbers: Dictionary[int, FighterNumbers] = {} # of each fighter that has been shown

func _ready() -> void:
	EventBus.subscribe("skills_changed", self)

func on_skills_changed(_changed_hero: HeroState) -> void:
	%FighterInfoPanel.display(_hero)

func display(hero: HeroState) -> void:
	_hero = hero
	info_panel.set_hero(hero)
	%FighterInfoPanel.display(hero)
	_show_last_battle(RunManager.heroes.find(hero))
	for cell in grid.get_children():
		cell.queue_free()
	grid.columns = RunManager.heroes.size()
	for slot in range(Defines.SKILL_SLOTS):
		for column in range(grid.columns):
			var cell = HBoxContainer.new()
			cell.alignment = BoxContainer.ALIGNMENT_CENTER
			cell.size_flags_horizontal = SIZE_EXPAND_FILL
			cell.add_theme_constant_override("separation", Defines.Visuals.SKILL_GAP)
			grid.add_child(cell)
			for skill in SkillGrid.get_options(hero, column, slot):
				var icon = SKILL_ICON.instantiate()
				cell.add_child(icon)
				icon.setup(hero, column, slot, skill)

func _show_last_battle(id: int) -> void:
	if not _is_battle_ready and RunManager.last_battle:
		_is_battle_ready = true
		var battle := RunManager.last_battle.fight()
		if battle:
			_last_battle = BattleReport.new(battle)
		%InfoBox.add(%LastBattleTitle, func(): return "The numbers of this fighter in the last battle, which may have been with another creature and other skills")
	%LastBattlePanel.visible = _last_battle != null
	if not _last_battle: return
	%LastBattleTitle.text = "Last battle, as %s" % _last_battle.setup.fighters[id].creature_id
	if not id in _numbers:
		_numbers[id] = NUMBERS.instantiate()
		_numbers[id].font_sizes = Defines.Visuals.LAST_BATTLE_FONT_SIZES
		%Numbers.add_child(_numbers[id])
		_numbers[id].set_anchors_preset(PRESET_FULL_RECT)
		_numbers[id].start(id, _last_battle, %InfoBox)
	for x in _numbers:
		_numbers[x].visible = x == id
	_numbers[id].show_moment(_last_battle.end)
