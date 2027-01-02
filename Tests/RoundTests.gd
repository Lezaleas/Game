extends TestScene

## Checks the rounds of a run: the levels to choose from, what happens after winning or losing one, and saving:
##   godot --headless --path . res://Tests/RoundTests.tscn

const RUNS = 20
const TEMP_FILE = "user://test_run.tres"
const START_DATA = "res://Systems/Run/Logic/DebugData.tres"

func run() -> void:
	check("Every round offers different levels with good teams", _look_at_levels())
	check("Every creature of the enemies has one to catch that is the same, with its stats", _compare_creatures())
	check("The levels get harder, and mana never decays slower", _compare_rounds())
	check("The same seed gives the same levels", _repeat_run())
	check("Winning a level gives the creature and goes to the next round, until the last one", _win_run())
	check("Losing a level leaves the same ones to choose from", _lose_level())
	check("A new run keeps nothing from the last one", _start_again())
	check("A fighter has the stats of its creature and no items, also in an old run", _look_at_stats())
	check("A saved run has the same levels, and one from before the rounds gets new ones", _save_run())
	check("The Battle tab shows the levels, and the end of the run", _show_tab())
	check("Every button of the main menu works, and the small one closes when an option is picked", _use_menu())

func _start_run(run_seed: int) -> void:
	RunManager.start_new_run(run_seed, load(START_DATA).skill_pool)

func _describe_levels() -> Array:
	return RunManager.levels.map(func(level): return [level.id, level.stage, level.losses,
		level.get_enemies().map(func(enemy): return [enemy.id, enemy.get_battle_attributes(), enemy.skills])])

func _compare_creatures() -> PackedStringArray:
	var problems := PackedStringArray()
	for stage in Defines.enemies_by_level.size():
		for enemy: EnemyData in Utils.get_entries(Defines.enemies_by_level[stage]):
			var id := "%s_Stage%d" % [enemy.id, stage]
			if not Defines.critters.has_string_id(id):
				problems.append("%s isn't in the list of creatures" % id)
				continue
			var critter: Critter = Defines.critters.load_entry(id)
			var expected := Critter.from_enemy(enemy)
			if critter.id != enemy.id or critter.skills != expected.skills or critter.sprite != expected.sprite:
				problems.append("%s has another name, skills or picture" % id)
			if critter.attributes != expected.attributes:
				problems.append("%s has the attributes %s instead of %s" % [id, critter.attributes, expected.attributes])
			if Defines.MAIN_ATTRIBUTES.any(func(x): return critter.attributes[x] != enemy.attributes_base[x]):
				problems.append("%s isn't as strong as the enemy" % id)
	return problems

func _look_at_levels() -> PackedStringArray:
	var problems := PackedStringArray()
	var originals := {}
	for registry in Defines.enemies_by_level:
		for enemy in Utils.get_entries(registry):
			originals[enemy.id] = enemy
	for index in RUNS:
		_start_run(index)
		for number in range(1, RunManager.get_number_of_rounds() + 1):
			RunManager.start_round(number)
			var title := "run %d, round %d: " % [index, number]
			var round_data := RunManager.get_round()
			if RunManager.levels.size() != Defines.LEVELS_PER_ROUND:
				problems.append(title + "it offers %d levels" % RunManager.levels.size())
			var teams := {}
			for level in RunManager.levels:
				var ids := level.get_enemies().map(func(enemy): return enemy.id)
				ids.sort()
				teams[ids] = true
				if range(1, ids.size()).any(func(x): return ids[x] == ids[x - 1]):
					problems.append(title + "a creature is twice in the same level")
				if not LevelGenerator.has_needed_roles(level.get_enemies()):
					problems.append(title + "a team has missing roles")
				if level.stage != round_data.stage:
					problems.append(title + "a level has the wrong stage")
				for enemy in level.get_enemies():
					var original: EnemyData = originals[enemy.id]
					for x in Defines.MAIN_ATTRIBUTES:
						if enemy.get_battle_attributes()[x] != roundi(original.attributes_base[x] * round_data.strength):
							problems.append(title + "%s has the wrong attributes" % enemy.id)
			if teams.size() != RunManager.levels.size():
				problems.append(title + "two levels have the same team")
	return problems

func _compare_rounds() -> PackedStringArray:
	var problems := PackedStringArray()
	var last := 0.0
	var last_stage := 0
	for number in range(1, RunManager.get_number_of_rounds() + 1):
		var total := 0.0
		for index in RUNS:
			_start_run(index)
			RunManager.start_round(number)
			for level in RunManager.levels:
				for enemy in level.get_enemies():
					for x in Defines.MAIN_ATTRIBUTES:
						total += enemy.get_battle_attributes()[x]
		if total <= last:
			problems.append("the enemies of round %d are weaker than the ones before" % number)
		if RunManager.get_round().stage < last_stage:
			problems.append("mana decays slower in round %d" % number)
		last = total
		last_stage = RunManager.get_round().stage
	return problems

func _repeat_run() -> PackedStringArray:
	_start_run(5)
	RunManager.start_round(2)
	var first := _describe_levels()
	_start_run(5)
	RunManager.start_round(2)
	return [] if _describe_levels() == first else ["the levels are different"]

func _win_run() -> PackedStringArray:
	var problems := PackedStringArray()
	_start_run(1)
	for number in range(1, RunManager.get_number_of_rounds() + 1):
		if RunManager.round_number != number or RunManager.is_run_over():
			problems.append("round %d is shown as %d" % [number, RunManager.round_number])
		var before := _describe_levels()
		var caught: EnemyData = RunManager.levels[number % Defines.LEVELS_PER_ROUND].enemy2
		var amount := RunManager.critters.size()
		RunManager.win_level(RunManager.levels[number % Defines.LEVELS_PER_ROUND], caught)
		if RunManager.critters.size() != amount + 1 or RunManager.critters[-1].id != caught.id:
			problems.append("round %d didn't give the creature" % number)
		if RunManager.critters[-1].attributes[0] != caught.attributes_base[0]:
			problems.append("the creature of round %d depends on how strong the enemy was" % number)
		if _describe_levels() == before:
			problems.append("round %d didn't change the levels" % number)
	if not RunManager.is_run_over() or RunManager.levels:
		problems.append("the run doesn't end after the last round")
	return problems

func _lose_level() -> PackedStringArray:
	var problems := PackedStringArray()
	_start_run(2)
	RunManager.start_round(3)
	var levels := RunManager.levels.duplicate()
	var critters := RunManager.critters.size()
	RunManager.lose_level(levels[1])
	RunManager.lose_level(levels[1])
	if RunManager.round_number != 3 or RunManager.levels != levels or RunManager.critters.size() != critters:
		problems.append("the run changed")
	if levels.map(func(level): return level.losses) != [0, 2, 0]:
		problems.append("the losses are wrong")
	return problems

func _start_again() -> PackedStringArray:
	var problems := PackedStringArray()
	_start_run(4)
	var amounts := [RunManager.critters.size(), RunManager.equipment.size()]
	RunManager.win_level(RunManager.levels[0], RunManager.levels[0].enemy0)
	RunManager.heroes[0].equip(RunManager.equipment.pop_back())
	RunManager.arena_record = 9
	_start_run(4)
	if [RunManager.critters.size(), RunManager.equipment.size()] != amounts:
		problems.append("the creatures or the items are from the last run")
	if RunManager.heroes[0].weight != 0 or RunManager.arena_record != 0 or RunManager.round_number != 1:
		problems.append("the fighters, the arena or the round are from the last run")
	return problems

func _look_at_stats() -> PackedStringArray:
	var problems := PackedStringArray()
	var look := func(when: String) -> void:
		for hero in RunManager.heroes:
			var original: Critter = Defines.critters.load_entry(Defines.STARTING_COLLECTION[hero.id])
			if hero.critter.attributes != original.attributes or hero.get_attributes() != original.attributes:
				problems.append("%s has the stats %s instead of %s %s" % [hero, hero.get_attributes(), original.attributes, when])
			if hero.weight != 0 or hero.equipment_slots.any(func(item): return item != null):
				problems.append("%s wears items %s" % [hero, when])
		for level in RunManager.levels:
			if level.get_enemies().any(func(enemy): return enemy.strength != RunManager.get_round().strength):
				problems.append("%s is from another round %s" % [level, when])
	_start_run(8)
	look.call("in a new run")
	# the way it was when the fighters wore items
	for hero in RunManager.heroes:
		hero.equip(RunManager.equipment[hero.id])
		hero.critter.attributes = hero.critter.attributes.map(func(value): return value / 2)
	for level in RunManager.levels:
		level.enemy0.strength = 2.0
	RunState.save_run(TEMP_FILE)
	var run := _load_run(RunState.load_run(TEMP_FILE))
	look.call("in an old run")
	run.free()
	DirAccess.remove_absolute(TEMP_FILE)
	return problems

func _save_run() -> PackedStringArray:
	var problems := PackedStringArray()
	_start_run(6)
	RunManager.start_round(4)
	RunManager.lose_level(RunManager.levels[1])
	var levels := _describe_levels()
	RunState.save_run(TEMP_FILE)
	RunManager.start_round(5)
	var next := _describe_levels()
	var run := _load_run(RunState.load_run(TEMP_FILE))
	if RunManager.round_number != 4 or _describe_levels() != levels:
		problems.append("the levels aren't the ones saved")
	RunManager.start_round(5)
	if _describe_levels() != next:
		problems.append("the next round depends on saving")
	run.free()

	var old := RunState.load_run(TEMP_FILE)
	old.round_number = 0
	old.levels.assign(Utils.get_entries(Defines.levels))
	run = _load_run(old)
	if RunManager.round_number != 1 or RunManager.levels.size() != Defines.LEVELS_PER_ROUND:
		problems.append("a save from before the rounds doesn't start with the first one")
	run.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_FILE))
	return problems

func _load_run(state: RunState) -> Node:
	RunManager.loaded_run = state
	RunManager.load_mode = RunManager.RunLoadMode.LOAD_SAVE
	return _open_run()

func _open_run() -> Node:
	var run: Node = load(Defines.RUN_SCENE).instantiate()
	add_child(run)
	return run

func _show_tab() -> PackedStringArray:
	var problems := PackedStringArray()
	_start_run(7)
	RunManager.lose_level(RunManager.levels[2])
	RunManager.load_mode = RunManager.RunLoadMode.RESUME_RUN
	var run := _open_run()
	var tab: LevelSelection = run.find_child("LevelSelectionScreen", true, false)
	var cards := tab.get_node("%Levels").get_children()
	if not tab.visible or cards.size() != Defines.LEVELS_PER_ROUND:
		problems.append("the run doesn't start with the levels")
	for x in cards.size():
		var rows: Array = cards[x].get_node("%Enemies").get_children()
		var enemies: Array = rows.map(func(row): return row.enemy)
		if enemies != RunManager.levels[x].get_enemies():
			problems.append("card %d shows other enemies" % x)
		if cards[x].get_node("%LossesLabel").visible != (x == 2):
			problems.append("card %d is wrong about being lost" % x)
		rows[3].mouse_entered.emit()
		var info: CritterInfoPanel = tab.get_node("%CritterInfoPanel")
		if info.get_node("%NameLabel").text != enemies[3].id:
			problems.append("card %d doesn't show the enemy under the mouse" % x)
	RunManager.start_round(RunManager.get_number_of_rounds() + 1)
	tab.refresh()
	if not tab.get_node("%RunWon").visible or tab.get_node("%Levels").visible:
		problems.append("the end of the run isn't shown")
	run.free()
	return problems

func _use_menu() -> PackedStringArray:
	var problems := PackedStringArray()
	_start_run(7)
	RunManager.load_mode = RunManager.RunLoadMode.RESUME_RUN
	var run := _open_run()
	var screens: Array[Control] = run.get_node("%RunVisuals").all_screens
	var expect := func(button: String, expected: String) -> void:
		var open := screens.filter(func(screen): return screen.visible).map(func(screen): return str(screen.name))
		if open != [expected]:
			problems.append("%s opens %s instead of %s" % [button, open, expected])
	var buttons := {"GameMenuButton": "LevelSelectionScreen", "FighterButton0": "SkillSelectionScreen",
		"ProgressionMenuButton": "ProgressionScreen", "FighterButton3": "SkillSelectionScreen", "ShrinesMenuButton": "LevelSelectionScreen"}
	for button in buttons:
		run.find_child(button, true, false).pressed.emit()
		expect.call(button, buttons[button])
	var menu: GameMenuButton = run.find_child("GameMenuButton", true, false)
	var options := menu.get_node("%Options")
	if not options.visible:
		problems.append("the small menu doesn't open")
	# the other options save, load and quit for real
	var ids := menu.get_node("%OptionList").get_children().map(func(option): return option.item_id)
	var expected_ids := [ButtonHandler.ITEM_IDS.settings_menu_button, ButtonHandler.ITEM_IDS.save_button,
		ButtonHandler.ITEM_IDS.load_button, ButtonHandler.ITEM_IDS.status_menu_button]
	if ids != expected_ids:
		problems.append("the options are %s instead of %s" % [ids, expected_ids])
	menu.get_node("%OptionList").get_child(0).pressed.emit()
	expect.call("Settings", "SettingsScreen")
	if options.visible:
		problems.append("the small menu stays open")
	run.free()
	return problems
