extends SharedRun

## Fights thousands of battles without showing them and sums up who wins, to balance the game:
##   godot --headless --path . res://Tools/BalanceRun.tscn
##
## It fights two kinds of battles:
## - Random teams against each other: creatures of the same stage, with random skills, generators and
##   ultimates. Each thing should win about 50%. If a skill wins 60%, it's better than the others.
##   The worth of a skill is how much it helps next to the BaselineSkill, and the one of an ultimate next to the
##   BaselineUltimate, so it should be about 1. It takes many battles to know it: with 25000 it can be off by 0.2,
##   and they take about 5 minutes.
## - Every level, against random teams of its stage with their own skills.
##
## The results are also saved in RESULTS_TEXT. Each run says how much it changed since the last one, so
## run it once, change the balance, and run it again. With the same options the battles are the same.
##
## Options, after "--" and separated by spaces:
##   battles=5000   between random teams
##   levels=200     battles for each level
##   skills=2       random skills of each fighter
##   team=run       fights the levels with the team of the saved run, and nothing else
## and the ones of SharedRun

const LAST_RESULTS = "user://balance.json"
const RESULTS_TEXT = "user://balance.txt"
const COMPARED = 0.4 # how many fighters have one of the skills that the others are compared with

var _run: RunState # only with team=run
var _compared_with := [BaselineSkill.create(BaselineSkill.NOTHING, 0.0),
	BaselineSkill.create(BaselineSkill.BASELINE, Defines.SKILL_BASELINE)]
var _compared_ultimates := [BaselineUltimate.create(BaselineSkill.NOTHING, 0.0),
	BaselineUltimate.create(BaselineSkill.BASELINE, Defines.ULTIMATE_BASELINE)]

func _get_default_options() -> Dictionary:
	return {"battles": 5000, "levels": 200, "skills": 2, "team": "random"}

func _prepare() -> bool:
	if options.team == "run":
		_run = load(Defines.SAVE_PATH) as RunState if ResourceLoader.exists(Defines.SAVE_PATH) else null
		options.battles = 0
		if not _run:
			printerr("There is no saved run")
			return false
		if _run.version != Defines.SAVE_VERSION and options.part < 0:
			print("The saved run is from an older version, so its fighters may have fewer skills. Save it again")
	return true

## a battle always goes the same way, no matter which part it's in
func _work(part: int) -> Dictionary:
	var results := BalanceResults.new()
	var levels := Utils.get_entries(Defines.levels)
	for index in range(part, options.battles + levels.size() * options.levels, options.processes):
		var rng := get_rng(index)
		if index < options.battles:
			results.add_random_battle(_fight(_get_random_setup(rng)))
		else:
			var level: LevelData = levels[index % levels.size()]
			results.add_level_battle(level, _fight(_get_level_setup(level, rng)))
	return results.data

func _finish(parts: Array[Dictionary]) -> void:
	var results := BalanceResults.new()
	for part in parts:
		results.add_results(part)
	var used := options.duplicate()
	used.erase("processes") # they don't change the results
	used.erase("part")
	results.data.options = used
	var text := results.describe(load_data(LAST_RESULTS))
	print("\n%s\n\nSaved in %s" % [text, ProjectSettings.globalize_path(RESULTS_TEXT)])
	FileAccess.open(RESULTS_TEXT, FileAccess.WRITE).store_string(text)
	save_data(LAST_RESULTS, results.data)

func _fight(setup: BattleSetup) -> Battle:
	var battle := Battle.new(setup, false)
	battle.simulator.simulate()
	return battle

func _get_random_setup(rng: RandomNumberGenerator) -> BattleSetup:
	var setup := BattleSetup.new()
	var stages := range(Defines.enemies_by_level.size()).filter(
		func(stage): return not Utils.get_entries(Defines.enemies_by_level[stage]).is_empty())
	setup.stage = stages[rng.randi_range(0, stages.size() - 1)]
	setup.rng_seed = rng.randi()
	# the two that the others are compared with are as common as any other, or the battles wouldn't be like the real ones
	var compared_chance := 2.0 / (Utils.get_entries(Defines.ultimates).size() + 2)
	for x in Defines.TEAM_SIZE * Defines.NUMBER_OF_TEAMS:
		var fighter := get_random_fighter(setup.stage, options.skills, rng)
		if fighter.skills and rng.randf() < COMPARED:
			fighter.skills[0] = _compared_with[rng.randi_range(0, 1)]
		if rng.randf() < compared_chance:
			fighter.ultimate = _compared_ultimates[rng.randi_range(0, 1)]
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
		setup.fighters.append(FighterSetup.from_enemy(pick_enemy(level.stage, rng), run_seed))
	for enemy in [level.enemy0, level.enemy1, level.enemy2, level.enemy3]:
		setup.fighters.append(FighterSetup.from_enemy(enemy, run_seed))
	return setup
