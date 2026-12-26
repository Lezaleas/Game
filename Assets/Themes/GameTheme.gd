@tool
extends Theme
class_name GameTheme
## The theme of the game, with the colors of Defines.Visuals or of the settings of the player. The boxes without a texture get theirs
## with ThemeBox, and everything else is in this list

const COLORS = preload("res://Assets/Themes/ThemeColors.gd") # the theme can load before the names of the classes

## property of the theme -> name of the color it uses
@export var colors: Dictionary[String, StringName]:
	set(value):
		colors = value
		_update()

func _init() -> void:
	COLORS.events.changed.connect(_update)

func _update() -> void:
	for property in colors:
		if colors[property]: set_indexed(property, COLORS.get_color(colors[property]))
