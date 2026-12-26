extends HBoxContainer
class_name AttributeRow

## The name and the value of an attribute. The main ones also have a bar, like in battle

@export var attribute: Defines.ATTRIBUTE

@onready var bar: Control = %Bar

func _ready() -> void:
	%NameLabel.text = Defines.Visuals.ATTRIBUTE_NAMES[attribute]
	bar.visible = attribute in Defines.MAIN_ATTRIBUTES

func show_value(value: int) -> void:
	%ValueLabel.text = str(value)
	bar.fill_ratio = value / Defines.Visuals.STAT_BAR_MAX
