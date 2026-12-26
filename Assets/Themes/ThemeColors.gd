@tool
extends RefCounted
class_name ThemeColors
## The colors of the theme right now: the ones of Defines.Visuals, except the ones the player changed in
## the settings. The player picks one color for each group of Defines.Visuals.THEME_COLORS, and the rest
## of the group follows it

const VISUALS: Script = preload("res://Autoloads/Defines/Visuals.gd") # the theme loads before Defines
const SECTION = "theme_colors" # of the settings file

static var events := Resource.new() # its signal "changed" says that some color is different now
static var _picked: Dictionary[String, Color] = {} # by group
static var _colors: Dictionary[StringName, Color] = {} # the ones that aren't like in Defines.Visuals

static func _static_init() -> void:
	if Engine.is_editor_hint(): return # the editor always shows the original ones
	var file := ConfigFile.new()
	if file.load(VISUALS.SETTINGS_FILE) == OK and file.has_section(SECTION):
		for group in file.get_section_keys(SECTION):
			var color = file.get_value(SECTION, group)
			if color is Color and group in VISUALS.THEME_COLORS:
				_picked[group] = color
	_mix()

## returns the color with that name
static func get_color(color_name: StringName) -> Color:
	return _colors[color_name] if color_name in _colors else get_original(color_name)

## returns the color of Defines.Visuals with that name
static func get_original(color_name: StringName) -> Color:
	var color = VISUALS.get(color_name)
	if color is Color:
		return color
	push_error("There is no color called %s in Defines.Visuals" % color_name)
	return Color.MAGENTA

static func get_color_names() -> PackedStringArray:
	var constants := VISUALS.get_script_constant_map()
	return constants.keys().filter(func(constant): return constants[constant] is Color)

## returns the color that the rest of the group follows
static func get_group_color(group: String) -> Color:
	return get_color(VISUALS.THEME_COLORS[group][0])

static func is_changed(group: String) -> bool:
	return group in _picked

static func get_picked() -> Dictionary[String, Color]:
	return _picked.duplicate()

## changes the colors of several groups at once. The groups that aren't there go back to the original
static func pick(colors: Dictionary[String, Color]) -> void:
	_picked = colors.duplicate()
	_mix()
	# the theme says that it changed once, at the end. If it did with each of its colors, the whole game
	# would update dozens of times
	var theme := ThemeDB.get_project_theme()
	theme.set_block_signals(true)
	events.emit_changed()
	theme.set_block_signals(false)
	theme.emit_changed()

static func pick_group(group: String, color: Color) -> void:
	var colors := get_picked()
	colors[group] = color
	pick(colors)

static func reset_group(group: String) -> void:
	var colors := get_picked()
	colors.erase(group)
	pick(colors)

static func save() -> void:
	var file := ConfigFile.new()
	file.load(VISUALS.SETTINGS_FILE) # keeps the other settings
	if file.has_section(SECTION):
		file.erase_section(SECTION)
	for group in _picked:
		file.set_value(SECTION, group, _picked[group])
	var error := file.save(VISUALS.SETTINGS_FILE)
	if error != OK:
		push_warning("The settings couldn't be saved: " + error_string(error))

static func _mix() -> void:
	_colors.clear()
	for group in _picked:
		var names: Array = VISUALS.THEME_COLORS[group]
		var main := get_original(names[0])
		for color_name in names:
			_colors[color_name] = _follow(get_original(color_name), main, _picked[group])

## changes a color as much as the main one of its group changed
static func _follow(color: Color, main: Color, picked: Color) -> Color:
	return Color.from_hsv(
		fposmod(color.h + picked.h - main.h, 1.0),
		clampf(color.s * picked.s / main.s, 0.0, 1.0) if main.s > 0.0 else picked.s,
		clampf(color.v * picked.v / main.v, 0.0, 1.0) if main.v > 0.0 else picked.v,
		color.a)
