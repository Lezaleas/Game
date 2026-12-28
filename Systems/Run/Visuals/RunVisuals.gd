extends Node2D

@onready var skill_selection_screen := %SkillSelectionScreen
@onready var level_selection_screen := %LevelSelectionScreen
@onready var progression_screen := %ProgressionScreen
@onready var settings_screen := %SettingsScreen
@onready var last_battle_screen: LastBattleScreen = %LastBattleScreen # over any of the others

@onready var all_screens: Array[Control] = [
	skill_selection_screen,
	level_selection_screen,
	progression_screen,
	settings_screen,
	last_battle_screen
]

func _ready() -> void:
	ThemeColors.events.changed.connect(_update_background)
	_update_background()
	add_child(ThemePainter.new())
	%LastBattleButton.disabled = RunManager.last_battle == null
	open_level_selection_screen()

func _update_background() -> void:
	RenderingServer.set_default_clear_color(ThemeColors.get_color(&"SCREEN_BACKGROUND"))

func hide_all_screens() -> void:
	for screen in all_screens:
		screen.visible = false

func open_skill_screen(hero_id: int) -> void:
	hide_all_screens()
	skill_selection_screen.visible = true
	skill_selection_screen.display(RunManager.heroes[hero_id])

func open_level_selection_screen() -> void:
	hide_all_screens()
	level_selection_screen.visible = true
	level_selection_screen.refresh()

func open_progression_screen() -> void:
	hide_all_screens()
	progression_screen.visible = true
	
func open_settings_screen() -> void:
	hide_all_screens()
	settings_screen.visible = true
