extends TestScene

## Plays a whole run with the buttons of the real screens: loses a level, beats one in every round, and
## starts another run. It wins with the debug key:
##   godot --headless --path . res://Tests/PlayTests.tscn

const MAX_FRAMES = 300 # to wait for a screen

var _problems := PackedStringArray()

func run() -> void:
	get_tree().current_scene = null # so this scene stays while the others change
	RunManager.load_mode = RunManager.RunLoadMode.NEW_RUN
	get_tree().change_scene_to_file.call_deferred(Defines.RUN_SCENE)
	var tab := await _wait_for_tab()

	var level := RunManager.levels[1]
	for enemy in level.get_enemies():
		enemy.strength = 100.0
	await _fight(tab, 1)
	var battle: BattleInstance = get_tree().current_scene
	battle.player.go_to(battle.player.timeline.duration)
	battle.view.get_node("%Controls").get_node("%Continue").pressed.emit()
	tab = await _wait_for_tab()
	if RunManager.round_number != 1 or RunManager.levels[1] != level or level.losses != 1:
		_problems.append("the round isn't the same after losing")
	check("Losing goes back to the same levels", _take_problems())

	for number in range(1, RunManager.get_number_of_rounds() + 1):
		var picked := number % Defines.LEVELS_PER_ROUND
		var fighter := Defines.TEAM_SIZE + number % Defines.TEAM_SIZE
		var enemy: EnemyData = RunManager.levels[picked].get_enemies()[number % Defines.TEAM_SIZE]
		await _fight(tab, picked)
		battle = get_tree().current_scene
		battle.on_q_pressed()
		await get_tree().process_frame
		battle.view.panels[fighter].capture_pressed.emit()
		tab = await _wait_for_tab()
		if RunManager.round_number != number + 1 or RunManager.critters[-1].id != enemy.id:
			_problems.append("round %d didn't end with the creature" % number)
		if not RunManager.last_battle:
			_problems.append("round %d didn't leave its battle" % number)
	check("Beating one level of each round goes on until the end", _take_problems())

	if not tab.get_node("%RunWon").is_visible_in_tree():
		_problems.append("the last round doesn't end the run")
	tab.get_node("%NewRunButton").pressed.emit()
	await get_tree().process_frame
	tab = await _wait_for_tab()
	if RunManager.round_number != 1 or RunManager.critters.size() != Defines.STARTING_COLLECTION.size():
		_problems.append("the new run isn't new")
	check("A new run can start after the last one", _take_problems())

func _fight(tab: LevelSelection, picked: int) -> void:
	tab.get_node("%Levels").get_child(picked).get_node("%FightButton").pressed.emit()
	await _wait_for(func(): return get_tree().current_scene is BattleInstance)

func _wait_for_tab() -> LevelSelection:
	await _wait_for(func(): return get_tree().current_scene and get_tree().current_scene.has_node("%RunVisuals"))
	var tab: LevelSelection = get_tree().current_scene.get_node("%RunVisuals").level_selection_screen
	if not tab.is_visible_in_tree():
		_problems.append("the first screen isn't the Battle tab")
	return tab

func _wait_for(is_ready: Callable) -> void:
	for x in MAX_FRAMES:
		await get_tree().process_frame
		if is_ready.call(): return
	_problems.append("a screen didn't open")

func _take_problems() -> PackedStringArray:
	var problems := _problems
	_problems = PackedStringArray()
	return problems
