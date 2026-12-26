@tool
extends Theme
class_name GameTheme
## The theme of the game, with the colors of Defines.Visuals. The boxes without a texture get theirs
## with ThemeBox, and everything else is in this list

## property of the theme -> name of the color it uses
@export var colors: Dictionary[String, StringName]:
	set(value):
		colors = value
		for property in colors:
			if colors[property]: set_indexed(property, ThemeBox.get_color(colors[property]))
