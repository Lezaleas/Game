extends HBoxContainer
class_name ThemeRow

## One of the themes that the player can pick

signal selected(theme_name: String)

var theme_name: String

func setup(_theme_name: String, buttons: ButtonGroup) -> void:
	theme_name = _theme_name
	%PanelsSwatch.color = Color(ThemeColors.get_theme_color(theme_name, "Panels"), 1.0)
	%BordersSwatch.color = Color(ThemeColors.get_theme_color(theme_name, "Borders"), 1.0)
	%TitlesSwatch.color = Color(ThemeColors.get_theme_color(theme_name, "Titles"), 1.0)
	%NameButton.button_group = buttons
	%NameButton.pressed.connect(func(): selected.emit(theme_name))

func update() -> void:
	var is_picked := ThemeColors.get_theme() == theme_name
	%NameButton.set_pressed_no_signal(is_picked)
	%NameButton.text = theme_name + (" *" if is_picked and ThemeColors.get_picked() else "") # with changes
