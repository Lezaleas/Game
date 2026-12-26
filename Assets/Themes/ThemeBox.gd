@tool
extends StyleBoxFlat
class_name ThemeBox
## A box that takes its colors from Defines.Visuals. Pick the name of a color for its background or
## its border and it uses that one, both in the game and in the editor

const VISUALS: Script = preload("res://Autoloads/Defines/Visuals.gd") # the theme loads before Defines

@export var background: StringName:
	set(value):
		background = value
		if value: bg_color = get_color(value)
		notify_property_list_changed()
@export var border: StringName:
	set(value):
		border = value
		if value: border_color = get_color(value)
		notify_property_list_changed()

## returns the color of Defines.Visuals with that name
static func get_color(color_name: StringName) -> Color:
	var color = VISUALS.get(color_name)
	if color is Color:
		return color
	push_error("There is no color called %s in Defines.Visuals" % color_name)
	return Color.MAGENTA

static func get_color_names() -> PackedStringArray:
	var constants := VISUALS.get_script_constant_map()
	return constants.keys().filter(func(constant): return constants[constant] is Color)

func _validate_property(property: Dictionary) -> void:
	if property.name in ["background", "border"]:
		if Engine.is_editor_hint(): # the list to pick from in the inspector
			property.hint = PROPERTY_HINT_ENUM_SUGGESTION
			property.hint_string = ",".join(get_color_names())
	# a color that comes from a name can't be edited here and isn't saved with the box
	elif (property.name == "bg_color" and background) or (property.name == "border_color" and border):
		property.usage = PROPERTY_USAGE_EDITOR | PROPERTY_USAGE_READ_ONLY
