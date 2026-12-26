extends Node
class_name ButtonHandler

@onready var run_visuals := %RunVisuals

enum ITEM_IDS {
	status_menu_button,
	perks_menu_button,
	equip_menu_button,
	shrines_menu_button,
	fighter_0,
	fighter_1,
	fighter_2,
	fighter_3,
	events,
	save_button,
	load_button,
	progression_menu_button,
	settings_menu_button,
	last_battle_button, }
	
func _ready() -> void:
	EventBus.subscribe("item_activated", self )
	
func on_item_activated(item_id: ITEM_IDS) -> void:
	match item_id:
		ITEM_IDS.equip_menu_button:
			run_visuals.open_equipment_screen()
		ITEM_IDS.status_menu_button:
			get_tree().quit()
		ITEM_IDS.shrines_menu_button:
			run_visuals.open_level_selection_screen()
		ITEM_IDS.fighter_0:
			run_visuals.open_skill_screen(0)
		ITEM_IDS.fighter_1:
			run_visuals.open_skill_screen(1)
		ITEM_IDS.fighter_2:
			run_visuals.open_skill_screen(2)
		ITEM_IDS.fighter_3:
			run_visuals.open_skill_screen(3)
		ITEM_IDS.events:
			run_visuals.open_events_screen()
		ITEM_IDS.save_button:
			RunState.save_run()
		ITEM_IDS.load_button:
			var saved_run := RunState.load_run()
			if saved_run:
				RunManager.loaded_run = saved_run
				RunManager.load_mode = RunManager.RunLoadMode.LOAD_SAVE
				get_tree().reload_current_scene()
		ITEM_IDS.progression_menu_button:
			run_visuals.open_progression_screen()
		ITEM_IDS.settings_menu_button:
			run_visuals.open_settings_screen()
		ITEM_IDS.last_battle_button:
			run_visuals.last_battle_screen.toggle()
