extends Control
class_name SettingsScreen

## The settings of the player. For now, the theme and its colors

const THEME_ROW = preload("res://Systems/Settings/ThemeRow.tscn")
const COLOR_ROW = preload("res://Systems/Settings/ColorRow.tscn")

var _group: String # the one the picker is changing
var _rows: Dictionary[String, ColorRow] = {}
var _theme_rows: Dictionary[String, ThemeRow] = {}

func _ready() -> void:
	var theme_buttons := ButtonGroup.new()
	for theme_name in Defines.Visuals.THEMES:
		var row: ThemeRow = THEME_ROW.instantiate()
		%Themes.add_child(row)
		row.setup(theme_name, theme_buttons)
		row.selected.connect(_pick_theme)
		_theme_rows[theme_name] = row
	var buttons := ButtonGroup.new()
	for group in Defines.Visuals.THEME_COLORS:
		var row: ColorRow = COLOR_ROW.instantiate()
		%Colors.add_child(row)
		row.setup(group, buttons)
		row.selected.connect(_select)
		row.reset_pressed.connect(_reset)
		_rows[group] = row
	%Picker.color_changed.connect(_on_color_picked)
	%ResetAllButton.pressed.connect(_reset_all)
	%SaveTimer.wait_time = Defines.Visuals.SETTINGS_SAVE_DELAY
	%SaveTimer.timeout.connect(ThemeColors.save)
	%ExampleRow.show_value(int(Defines.Visuals.STAT_BAR_MAX / 2))
	%ExampleCard.show_skill(Utils.get_entries(Defines.skills)[0], "Skill")
	ThemeColors.events.changed.connect(_update)
	_rows.values()[0].select()
	_select(_rows.keys()[0])
	_update()

func _exit_tree() -> void:
	if not %SaveTimer.is_stopped():
		ThemeColors.save()

func _select(group: String) -> void:
	_group = group
	_update()

func _pick_theme(theme_name: String) -> void:
	ThemeColors.pick(theme_name)
	%SaveTimer.start()

func _on_color_picked(color: Color) -> void:
	ThemeColors.pick_group(_group, color)
	%SaveTimer.start()

func _reset(group: String) -> void:
	ThemeColors.reset_group(group)
	%SaveTimer.start()

func _reset_all() -> void:
	ThemeColors.pick(ThemeColors.get_theme())
	%SaveTimer.start()

func _update() -> void:
	for theme_name in _theme_rows:
		_theme_rows[theme_name].update()
	for group in _rows:
		_rows[group].update()
	%ResetAllButton.disabled = ThemeColors.get_picked().is_empty()
	# only when it changed somewhere else, or it would move while the player drags it
	var color := Color(ThemeColors.get_group_color(_group), 1.0)
	if not %Picker.color.is_equal_approx(color):
		%Picker.color = color
