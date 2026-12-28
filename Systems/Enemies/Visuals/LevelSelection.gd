extends Control
class_name LevelSelection

## The Battle tab: the levels to choose from in this round, and the creature that the player would get
## by catching the enemy under the mouse

const LEVEL_CARD = preload("res://Systems/Enemies/Visuals/LevelCard.tscn")

func _ready() -> void:
	%ProduceButton.pressed.connect(ProgressionManager.produce_items)
	%QualityButton.pressed.connect(_increase_quality)
	%NewRunButton.pressed.connect(_start_new_run)

func refresh() -> void:
	var rounds := RunManager.get_number_of_rounds()
	var is_over := RunManager.is_run_over()
	%RoundLabel.text = "Run complete" if is_over else "Round %d of %d" % [RunManager.round_number, rounds]
	%RoundBar.fill_ratio = (RunManager.round_number - 1) / float(rounds)
	%RulesLabel.visible = not is_over
	%ItemsLabel.visible = not is_over and RunManager.can_wear_more_items()
	%Levels.visible = not is_over
	%CritterInfoPanel.visible = not is_over
	%RunWon.visible = is_over
	for card in %Levels.get_children():
		%Levels.remove_child(card)
		card.queue_free()
	for level in RunManager.levels:
		var card: LevelCard = LEVEL_CARD.instantiate()
		%Levels.add_child(card)
		card.display(level)
		card.selected.connect(BattleInstance.open)
		card.hovered.connect(_show_enemy)
	if RunManager.levels:
		_show_enemy(RunManager.levels[0].enemy0)

func _show_enemy(enemy: EnemyData) -> void:
	for card: LevelCard in %Levels.get_children():
		card.show_enemy(enemy)
	%CritterInfoPanel.display_enemy(enemy)

func _start_new_run() -> void:
	RunManager.load_mode = RunManager.RunLoadMode.NEW_RUN
	get_tree().change_scene_to_file(Defines.RUN_SCENE)

func _increase_quality() -> void:
	for building in RunManager.buildings:
		if building:
			building.quality += Defines.BUILDING_QUALITY_UP
