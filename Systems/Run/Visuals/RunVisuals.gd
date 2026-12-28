extends Node2D

@onready var skill_selection_screen := %SkillSelectionScreen
@onready var equipment_selection_screen := %EquipmentSelectionScreen
@onready var level_selection_screen := %LevelSelectionScreen
@onready var progression_screen := %ProgressionScreen
@onready var events_screen := %EventsScreen
@onready var settings_screen := %SettingsScreen
@onready var last_battle_screen: LastBattleScreen = %LastBattleScreen # over any of the others

@onready var all_screens: Array[Control] = [
	skill_selection_screen,
	equipment_selection_screen,
	level_selection_screen,
	progression_screen,
	events_screen,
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

func open_equipment_screen() -> void:
	hide_all_screens()
	equipment_selection_screen.visible = true
	equipment_selection_screen.refresh()

func open_level_selection_screen() -> void:
	hide_all_screens()
	level_selection_screen.visible = true
	level_selection_screen.refresh()

func open_progression_screen() -> void:
	hide_all_screens()
	progression_screen.visible = true
	
func open_events_screen() -> void:
	hide_all_screens()
	%ChoiceMatrix.setup(ChoiceSession.new(), ChoiceMatrix.new())
	events_screen.visible = true

func open_settings_screen() -> void:
	hide_all_screens()
	settings_screen.visible = true

func open_save_load_screen() -> void:
	# Note: save_load_screen reference was commented out in original code
	# but for consistency we should probably add it to all_screens if implemented
	hide_all_screens()
	# save_load_screen.visible = true

#func open_save_load_screen() -> void:
	#skill_selection_screen.visible = false
	#equipment_selection_screen.visible = false
	#level_selection_screen.visible = false
	#save_load_screen.visible = true
