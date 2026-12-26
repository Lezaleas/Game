extends HBoxContainer
class_name NumberRow

## A line with a name, its number, and sometimes something else about it, like a percentage. The text gets
## smaller when it doesn't fit

var font_sizes := Defines.Visuals.NUMBER_FONT_SIZES
@onready var _labels: Array[Label] = [%Name, %Number, %Detail]

func _ready() -> void:
	resized.connect(_fit)

func set_title(title: String) -> void:
	%Name.text = title
	_fit()

func set_number(number: String, detail: String = "") -> void:
	if %Number.text == number and %Detail.text == detail: return
	%Number.text = number
	%Detail.text = detail
	%Detail.visible = detail != ""
	_fit()

func _fit() -> void:
	for font_size: int in font_sizes:
		var width := 0.0
		for label in _labels:
			if not label.visible: continue
			label.add_theme_font_size_override("font_size", font_size)
			width += maxf(label.custom_minimum_size.x, label.get_theme_font("font").get_string_size(
				label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x) + get_theme_constant("separation")
		if width <= size.x: return
