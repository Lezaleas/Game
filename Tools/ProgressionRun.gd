extends SharedRun

## Plays many whole runs without showing them, to see how hard each round is:
##   godot --headless --path . res://Tools/ProgressionRun.tscn
##
## The numbers of each round are in the Rounds registry. The player of these runs is an average one: it uses its
## strongest creatures, puts on the items that a run starts with, and picks its skills at random. It
## tries every level some times, beats the one that it wins the most, and catches the strongest creature of it.
##
## Options, after "--" and separated by spaces:
##   runs=40        whole runs
##   tries=4        battles for each of the levels to choose from, each time with other skills
## and the ones of SharedRun

const START_DATA = "res://Systems/Run/Logic/DebugData.tres"
const COLUMNS = "  round  runs  any level  easiest one  turns   your team   enemies"

func _get_default_options() -> Dictionary:
	return {"runs": 40, "tries": 4}

func _work(part: int) -> Dictionary:
	var rounds := {} # number: [runs that got there, battles, wins, wins of the easiest level, turns, attributes of both teams]
	for index in range(part, options.runs, options.processes):
		_play_run(get_rng(index), rounds)
	return {"rounds": rounds}

func _finish(parts: Array[Dictionary]) -> void:
	print("\nHow many battles each round wins\n", COLUMNS)
	for number in RunManager.get_number_of_rounds():
		var total := [0, 0, 0, 0, 0, 0, 0]
		for part in parts:
			var values: Array = part.rounds.get(str(number + 1), [0, 0, 0, 0, 0, 0, 0]) # JSON turns the keys into texts
			for x in total.size():
				total[x] += values[x]
		if total[0] == 0:
			print("  %5d     0" % (number + 1))
			continue
		print("  %5d  %4d  %8.0f%%  %10.0f%%  %5d  %10d  %8d" % [number + 1, total[0], 100.0 * total[2] / total[1],
			100.0 * total[3] / (total[0] * options.tries), total[4] / total[1], total[5] / total[0], total[6] / total[0]])
	print("\nA run stops in the round where it loses every battle")

func _play_run(rng: RandomNumberGenerator, rounds: Dictionary) -> void:
	RunManager.start_new_run(rng.randi(), load(START_DATA).skill_pool)
	while not RunManager.is_run_over():
		_prepare_team()
		var total: Array = rounds.get_or_add(str(RunManager.round_number), [0, 0, 0, 0, 0, 0, 0])
		var easiest: LevelData
		var most_wins := 0
		for level in RunManager.levels:
			var wins := 0
			for x in options.tries:
				_pick_skills(rng)
				var setup := BattleSetup.from_level(level, RunManager.heroes, RunManager.run_seed, rng.randi())
				var battle := Battle.new(setup)
				battle.events.recording = false
				wins += int(battle.simulator.simulate())
				total[1] += 1
				total[4] += battle.state.turn
			total[2] += wins
			total[6] += _sum_attributes(level.get_enemies().map(func(enemy): return enemy.get_battle_attributes())) / RunManager.levels.size()
			if wins > most_wins:
				most_wins = wins
				easiest = level
		total[0] += 1
		total[3] += most_wins
		total[5] += _sum_attributes(RunManager.heroes.map(func(hero): return hero.get_base_attributes())) \
			+ _sum_attributes(RunManager.heroes.map(func(hero): return hero.get_equip_attributes()))
		if not easiest: return
		var enemies := easiest.get_enemies()
		enemies.sort_custom(func(a, b): return _sum_attributes([a.attributes_base]) > _sum_attributes([b.attributes_base]))
		RunManager.win_level(easiest, enemies[0])

func _sum_attributes(fighters: Array) -> int:
	var sum := 0
	for attributes in fighters:
		for x in Defines.MAIN_ATTRIBUTES:
			sum += attributes[x]
	return sum

## the strongest creatures, and each item for the fighter that has the most of its attribute
func _prepare_team() -> void:
	var critters := RunManager.critters.duplicate()
	critters.sort_custom(func(a, b): return _sum_attributes([a.attributes]) > _sum_attributes([b.attributes]))
	for hero in RunManager.heroes:
		hero.critter = critters[hero.id]
		for type in hero.equipment_slots.size():
			hero.unequip(type)
	var items := RunManager.equipment.duplicate()
	for type in Defines.EQUIP_TYPE.values():
		var heroes := RunManager.heroes.duplicate()
		heroes.sort_custom(func(a, b): return a.critter.attributes[type] > b.critter.attributes[type])
		for hero in heroes:
			var fitting := items.filter(func(item): return item.type == type and hero.weight + item.weight <= Defines.MAX_WEIGHT)
			fitting.sort_custom(func(a, b): return a.attributes[type] > b.attributes[type])
			if fitting:
				hero.equip(fitting[0])
				items.erase(fitting[0])

## as many as each fighter can have
func _pick_skills(rng: RandomNumberGenerator) -> void:
	for hero in RunManager.heroes:
		hero.picks.fill(SkillGrid.NONE)
		var cells := range(Defines.TEAM_SIZE * Defines.SKILL_SLOTS)
		while cells:
			var cell: int = cells.pop_at(rng.randi_range(0, cells.size() - 1))
			var column := cell / Defines.SKILL_SLOTS
			var slot := cell % Defines.SKILL_SLOTS
			if hero.picks[column] != SkillGrid.NONE or slot in hero.picks: continue
			for skill in SkillGrid.get_options(hero, column, slot):
				if not hero.picks.has(slot) and hero.picks[column] == SkillGrid.NONE \
						and not SkillGrid.get_skills(hero).any(func(other): return other.skill_name == skill.skill_name):
					SkillGrid.toggle_pick(hero, column, slot, skill)
