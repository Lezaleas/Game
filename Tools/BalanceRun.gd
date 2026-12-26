extends Node

## Fights thousands of battles without showing them and sums up who wins, to balance the game:
##   godot --headless --path . res://Tools/BalanceRun.tscn
##
## It fights two kinds of battles:
## - Random teams against each other: creatures of the same stage, with random skills, generators and
##   ultimates. Each thing should win about 50%. If a skill wins 60%, it's better than the others.
## - Every level, against random teams of its stage with their own skills.
##
## The results are also saved in RESULTS_TEXT. Each run says how much it changed since the last one, so
## run it once, change the balance, and run it again. With the same options the battles are the same.
##
## Options, after "--" and separated by spaces:
##   battles=5000   between random teams
##   levels=200     battles for each level
##   skills=2       random skills of each fighter
##   seed=1         other battles
##   team=run       fights the levels with the team of the saved run, and nothing else
##   processes=4    how many copies of the game share the work

const PART_FILE = "user://balance_part_%d.json"
const LAST_RESULTS = "user://balance.json"
const RESULTS_TEXT = "user://balance.txt"

var _options := {
	"battles": 5000, "levels": 200, "skills": 2, "seed": 1, "team": "random",
	"processes": maxi(1, OS.get_processor_count() / 2), "part": -1}
var _run: RunState # only with team=run

func _ready() -> void:
	if not _read_options():
		get_tree().quit(1)
	elif _options.part >= 0: # started by another one to help it
		_save(PART_FILE % _options.part, _fight_part(_options.part).data)
		get_tree().quit()
	else:
		get_tree().quit(0 if _fight_all() else 1)

func _read_options() -> bool:
	for argument in OS.get_cmdline_user_args():
		var key := argument.get_slice("=", 0)
		if not key in _options or not "=" in argument:
			printerr("There is no option like %s. The options are: %s" % [argument, ", ".join(_options.keys())])
			return false
		var value := argument.get_slice("=", 1)
		_options[key] = value if _options[key] is String else int(value)
	if _options.team == "run":
		_run = load(Defines.SAVE_PATH) as RunState if ResourceLoader.exists(Defines.SAVE_PATH) else null
		_options.battles = 0
		if not _run:
			printerr("There is no saved run")
			return false
		if _run.version != Defines.SAVE_VERSION and _options.part < 0:
			print("The saved run is from an older version, so its fighters may have fewer skills. Save it again")
	return true

func _fight_all() -> bool:
	var start := Time.get_ticks_msec()
	var processes: int = maxi(1, _options.processes)
	print("Fighting with %d processes..." % processes)
	var helpers := {} # part: id of its process
	for part in range(1, processes):
		DirAccess.remove_absolute(PART_FILE % part)
		helpers[part] = OS.create_process(OS.get_executable_path(), ["--headless", "--path",
			ProjectSettings.globalize_path("res://"), scene_file_path, "--"] + _get_arguments(part))
	var results := _fight_part(0)
	for part in helpers:
		while helpers[part] > 0 and OS.is_process_running(helpers[part]):
			OS.delay_msec(20)
		var other := _load(PART_FILE % part)
		DirAccess.remove_absolute(PART_FILE % part)
		if other.is_empty():
			printerr("Part %d of the battles failed" % part)
			return false
		results.add_results(other)

	var options := _options.duplicate()
	options.erase("processes") # they don't change the results
	options.erase("part")
	results.data.options = options
	var text := results.describe(_load(LAST_RESULTS))
	print("Took %.0f seconds\n\n%s" % [(Time.get_ticks_msec() - start) / 1000.0, text])
	print("\nSaved in ", ProjectSettings.globalize_path(RESULTS_TEXT))
	FileAccess.open(RESULTS_TEXT, FileAccess.WRITE).store_string(text)
	_save(LAST_RESULTS, results.data)
	return true

func _get_arguments(part: int) -> Array:
	var arguments := []
	for key in _options:
		arguments.append("%s=%s" % [key, part if key == "part" else _options[key]])
	return arguments

## a battle always goes the same way, no matter which part it's in
func _fight_part(part: int) -> BalanceResults:
	var results := BalanceResults.new()
	var levels := Utils.get_entries(Defines.levels)
	for index in range(part, _options.battles + levels.size() * _options.levels, maxi(1, _options.processes)):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([_options.seed, index])
		if index < _options.battles:
			results.add_random_battle(_fight(_get_random_setup(rng)))
		else:
			var level: LevelData = levels[index % levels.size()]
			results.add_level_battle(level, _fight(_get_level_setup(level, rng)))
	return results

func _fight(setup: BattleSetup) -> Battle:
	var battle := Battle.new(setup)
	battle.events.recording = false
	battle.simulator.simulate()
	return battle

func _get_random_setup(rng: RandomNumberGenerator) -> BattleSetup:
	var setup := BattleSetup.new()
	var stages := range(Defines.enemies_by_level.size()).filter(
		func(stage): return not Utils.get_entries(Defines.enemies_by_level[stage]).is_empty())
	setup.stage = stages[rng.randi_range(0, stages.size() - 1)]
	setup.rng_seed = rng.randi()
	var skills := Utils.get_entries(Defines.skills)
	for x in Defines.TEAM_SIZE * Defines.NUMBER_OF_TEAMS:
		var fighter := FighterSetup.from_enemy(_pick_enemy(setup.stage, rng), rng.randi()) # with any mana pair
		fighter.skills.clear()
		while fighter.skills.size() < _options.skills:
			var skill: Skill = skills[rng.randi_range(0, skills.size() - 1)]
			if not skill in fighter.skills:
				fighter.skills.append(skill)
		setup.fighters.append(fighter)
	return setup

func _get_level_setup(level: LevelData, rng: RandomNumberGenerator) -> BattleSetup:
	if _run:
		return BattleSetup.from_level(level, _run.heroes, _run.run_seed, rng.randi())
	var setup := BattleSetup.new()
	var run_seed := rng.randi()
	setup.stage = level.stage
	setup.rng_seed = rng.randi()
	for x in Defines.TEAM_SIZE:
		setup.fighters.append(FighterSetup.from_enemy(_pick_enemy(level.stage, rng), run_seed))
	for enemy in [level.enemy0, level.enemy1, level.enemy2, level.enemy3]:
		setup.fighters.append(FighterSetup.from_enemy(enemy, run_seed))
	return setup

func _pick_enemy(stage: int, rng: RandomNumberGenerator) -> EnemyData:
	var enemies := Utils.get_entries(Defines.enemies_by_level[stage])
	while enemies.is_empty() and stage > 0: # some stages have no enemies yet
		stage -= 1
		enemies = Utils.get_entries(Defines.enemies_by_level[stage])
	return enemies[rng.randi_range(0, enemies.size() - 1)]

func _save(path: String, data: Dictionary) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(data))

func _load(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return data if data is Dictionary else {}
