extends HBoxContainer
class_name TeamRow

## Compares a number of both teams, with a bar split between them

@export var name_width := 160.0
@export var number_width := 100.0

func _ready() -> void:
	%Name.custom_minimum_size.x = name_width
	%Blue.custom_minimum_size.x = number_width
	%Red.custom_minimum_size.x = number_width

func start(title: String, blue: String, red: String, blue_share: float) -> void:
	%Name.text = title
	%Blue.text = blue
	%Red.text = red
	%BlueBar.color = Defines.Visuals.TEAM_COLORS[0]
	%RedBar.color = Defines.Visuals.TEAM_COLORS[1]
	%BlueBar.size_flags_stretch_ratio = maxf(blue_share, 0.001)
	%RedBar.size_flags_stretch_ratio = maxf(1.0 - blue_share, 0.001)
