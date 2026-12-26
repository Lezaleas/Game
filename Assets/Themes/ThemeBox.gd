@tool
extends StyleBoxFlat
class_name ThemeBox
## A box that takes its colors from Defines.Visuals, or from the settings of the player. Pick the name
## of a color for its background or its border and it uses that one, both in the game and in the editor

const COLORS = preload("res://Assets/Themes/ThemeColors.gd") # the theme can load before the names of the classes

@export var background: StringName:
	set(value):
		background = value
		if value: bg_color = COLORS.get_color(value)
		notify_property_list_changed()
@export var border: StringName:
	set(value):
		border = value
		if value: border_color = COLORS.get_color(value)
		notify_property_list_changed()

func _init() -> void:
	COLORS.events.changed.connect(_update)

func _update() -> void:
	if background: bg_color = COLORS.get_color(background)
	if border: border_color = COLORS.get_color(border)

func _validate_property(property: Dictionary) -> void:
	if property.name in ["background", "border"]:
		if Engine.is_editor_hint(): # the list to pick from in the inspector
			property.hint = PROPERTY_HINT_ENUM_SUGGESTION
			property.hint_string = ",".join(COLORS.get_color_names())
	# a color that comes from a name can't be edited here and isn't saved with the box
	elif (property.name == "bg_color" and background) or (property.name == "border_color" and border):
		property.usage = PROPERTY_USAGE_EDITOR | PROPERTY_USAGE_READ_ONLY
