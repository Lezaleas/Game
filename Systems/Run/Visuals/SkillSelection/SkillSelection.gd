extends VBoxContainer
class_name SkillSelection

## The skill screen. Shows the skill grid of the team and what one fighter picked on it

const SKILL_ICON = preload("res://Systems/Run/Visuals/SkillSelection/SkillIcon.tscn")

@onready var info_panel: AbilityInfoPanel = %SkillInfoPanel
@onready var grid: GridContainer = %Grid

func display(hero: HeroState) -> void:
	info_panel.show_mana_pair(hero)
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
