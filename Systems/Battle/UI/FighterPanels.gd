extends HBoxContainer
class_name FighterPanels

## The panels of the eight fighters of a battle, from the player's team to the enemies

@onready var list := find_children("*", "FighterPanel", true, false)

func start(report: BattleReport, info: InfoBox) -> void:
	for panel in list:
		panel.start(report, info)

func show_moment(moment: BattleMoment) -> void:
	for panel in list:
		panel.show_moment(moment)

## turns every panel to its numbers, or back if they all show them already
func toggle_numbers() -> void:
	show_numbers(list.any(func(panel): return not panel.show_numbers))

func show_numbers(open: bool) -> void:
	for panel in list:
		panel.show_numbers = open
