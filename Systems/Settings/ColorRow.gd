extends HBoxContainer
class_name ColorRow

## One of the colors of the theme that the player can change

signal selected(group: String)
signal reset_pressed(group: String)

var group: String

func setup(_group: String, buttons: ButtonGroup) -> void:
	group = _group
	%NameButton.text = group
	%NameButton.button_group = buttons
	%NameButton.pressed.connect(func(): selected.emit(group))
	%ResetButton.pressed.connect(func(): reset_pressed.emit(group))

func select() -> void:
	%NameButton.button_pressed = true

func update() -> void:
	%Swatch.color = Color(ThemeColors.get_group_color(group), 1.0)
	%ResetButton.disabled = not ThemeColors.is_changed(group)
