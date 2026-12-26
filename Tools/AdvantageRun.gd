extends SharedRun
class_name AdvantageRun

## Measures how long it takes to win with each advantage, and saves it in Defines.advantage_table:
##   godot --headless --path . res://Tools/AdvantageRun.tscn
##
## Each battle is a random team against an identical one, and one of them pushes harder. Run it again after
## big changes to the balance. RematchTests says if the table is too old.
##
## The default run takes some minutes. Options, after "--" and separated by spaces:
##   battles=1000   for each advantage in each stage
##   skills=3       random skills of each fighter
## and the ones of SharedRun

func _get_default_options() -> Dictionary:
	return {"battles": 1000, "skills": 3}

func _work(part: int) -> Dictionary:
	var stages := Defines.enemies_by_level.size()
	var steps := Defines.ADVANTAGE_STEPS.size()
	var data := {"sums": [], "squares": []} # by stage and advantage
	for key in data:
		data[key].resize(stages * steps)
		data[key].fill(0.0)
	for index in range(part, options.battles / 2 * stages * steps, options.processes):
		var row := index % (stages * steps)
		var speed := measure_pair(row / steps, Defines.ADVANTAGE_STEPS[row % steps], index)
		data.sums[row] += speed
		data.squares[row] += speed * speed
	return data

## how fast a team wins with an advantage. It's the average of two battles, each one with the advantage for a
## different color, so it doesn't matter if one of them is better
func measure_pair(stage: int, advantage: float, index: int) -> float:
	var setup := _get_setup(stage, get_rng(index))
	setup.push_advantage = advantage
	var speed := AdvantageTable.measure(setup)
	setup.push_advantage = -advantage
	return (speed - AdvantageTable.measure(setup)) / 2.0

func _get_setup(stage: int, rng: RandomNumberGenerator) -> BattleSetup:
	var setup := BattleSetup.new()
	setup.stage = stage
	setup.rng_seed = rng.randi()
	setup.push_luck = Defines.ADVANTAGE_LUCK
	for x in Defines.TEAM_SIZE:
		setup.fighters.append(get_random_fighter(stage, options.skills, rng))
	setup.fighters.append_array(setup.fighters.duplicate())
	return setup

func _finish(parts: Array[Dictionary]) -> void:
	var table := Defines.advantage_table
	var steps := Defines.ADVANTAGE_STEPS.size()
	var pairs: int = options.battles / 2
	table.advantages.assign(Defines.ADVANTAGE_STEPS)
	table.seconds.clear()
	var can_save := true
	for stage in Defines.enemies_by_level.size():
		var speeds := PackedFloat64Array()
		var line := "Stage %d " % stage
		for step in steps:
			var row: int = stage * steps + step
			var speed: float = parts.reduce(func(sum, part): return sum + part.sums[row], 0.0) / pairs
			var square: float = parts.reduce(func(sum, part): return sum + part.squares[row], 0.0) / pairs
			var error := 2.0 * sqrt(maxf(square - speed * speed, 0.0) / pairs)
			speeds.append(speed)
			line += "  %d%%: %.1f s +-%d%%" % [roundi(Defines.ADVANTAGE_STEPS[step] * 100.0), 1.0 / speed, roundi(error / absf(speed) * 100.0)]
		print(line)
		for step in steps:
			if speeds[step] <= (speeds[step - 1] if step > 0 else 0.0):
				can_save = false
		table.seconds.append(PackedFloat64Array(Array(speeds).map(func(speed): return ("%.2f" % (1.0 / speed)).to_float())))
	if not can_save:
		printerr("A bigger advantage takes longer to win. Try again with more battles. The table is still the old one")
		return
	ResourceSaver.save(table)
	print("Saved in ", table.resource_path)
