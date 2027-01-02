extends TestScene

## Checks what the summary says after fighting a battle again (BattleRematch), and the table that it uses to
## know how big an advantage is (AdvantageTable):
##   godot --headless --path . res://Tests/RematchTests.tscn

const BATTLES = [299, 202] # the player wins the first one and loses the second one. Some skills decide both
const SKILLS = 2 # for each creature of the player, like in the last rounds of a run. With all of them it takes longer
const FAR = 1.5 # times stronger or weaker than the limit, where it's clear who wins
# to see if the table is too old, some battles like the ones that made it
const TABLE_ADVANTAGE = 0.8
const TABLE_PAIRS = 32 # for each stage
const TABLE_ERROR = 1.4 # times faster or slower than what the table says. Less than that can be luck
const MAX_FRAMES = 600 # to wait for the first answer

var _reports: Dictionary[int, BattleReport] = {} # by battle
var _rematches: Dictionary[int, BattleRematch] = {} # of each report

func run() -> void:
	check("The table gives back the advantages that it was made with", _read_table())
	check("Battles take as long to win as the table says. If not, run Tools/AdvantageRun.tscn", _compare_table())
	check("The same battle always gives the same answers", await _answer_twice())
	check("The answers are what happens in those battles", _check_answers())
	check("It knows how far off each value can be", _check_ranges())
	check("A skill gets battles until its value is good enough", await _count_battles())
	check("The battle that is fought again doesn't change", _compare_setups())
	check("It says something for each question, and it fits", _show_answers())
	check("It can stop in the middle", _stop())
	check("It starts with the battle, and goes on until another battle takes its place", await _keep_answers())
	check("It shares no list with the battle, which can be saved meanwhile", _compare_lists())

func _read_table() -> PackedStringArray:
	var problems := PackedStringArray()
	var table := Defines.advantage_table
	if table.advantages != Array(Defines.ADVANTAGE_STEPS, TYPE_FLOAT, "", null) or table.seconds.size() != Defines.enemies_by_level.size():
		return ["it has %d stages and the advantages %s. Run Tools/AdvantageRun.tscn" % [table.seconds.size(), table.advantages]]
	for stage in table.seconds.size():
		if table.get_push(stage, 0.0) != 1.0:
			problems.append("stage %d: a tie is a push of %f" % [stage, table.get_push(stage, 0.0)])
		for x in table.advantages.size():
			var speed := 1.0 / table.seconds[stage][x]
			var push := 1.0 + table.advantages[x]
			if not is_equal_approx(table.get_push(stage, speed), push) or not is_equal_approx(table.get_push(stage, -speed), 1.0 / push):
				problems.append("stage %d: %.1f seconds are a push of %f and %f, not %f" % [
					stage, 1.0 / speed, table.get_push(stage, speed), table.get_push(stage, -speed), push])
		var last := 0.0
		for x in range(-100, 101): # also for battles faster than the table
			var push := table.get_push(stage, x / 200.0)
			if push <= last:
				problems.append("stage %d: winning faster than %.3f isn't better" % [stage, (x - 1) / 200.0])
			last = push
	return problems

func _compare_table() -> PackedStringArray:
	var problems := PackedStringArray()
	var tool := AdvantageRun.new()
	tool.options.merge(tool._get_default_options())
	tool.options.seed = 2 # not the battles that made it
	var stages := Defines.enemies_by_level.size()
	var speeds := []
	speeds.resize(stages * TABLE_PAIRS)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(index: int):
		speeds[index] = tool.measure_pair(index / TABLE_PAIRS, TABLE_ADVANTAGE, index), speeds.size()))
	for stage in stages:
		var speed: float = speeds.slice(stage * TABLE_PAIRS, (stage + 1) * TABLE_PAIRS).reduce(func(sum, x): return sum + x) / TABLE_PAIRS
		var expected := 1.0 / Defines.advantage_table.seconds[stage][Defines.ADVANTAGE_STEPS.find(TABLE_ADVANTAGE)]
		if speed > expected * TABLE_ERROR or speed < expected / TABLE_ERROR:
			problems.append("stage %d: a team that pushes %d%% harder takes %.1f seconds, not %.1f" % [
				stage, roundi(TABLE_ADVANTAGE * 100.0), 1.0 / speed, 1.0 / expected])
	tool.free()
	return problems

func _answer_twice() -> PackedStringArray:
	for index in BATTLES: # all at the same time
		_reports[index] = _start(index)
		_rematches[index] = _reports[index].rematch
	var first := _rematches[BATTLES[1]]
	var second := _start(BATTLES[1]).rematch
	for rematch in _rematches.values() + [second]:
		rematch.wait()
	await get_tree().process_frame # it tells them in the next one
	if _describe(first) != _describe(second):
		return ["%s\n               and then %s" % [_describe(first), _describe(second)]]
	return []

## a test battle, without some of its skills
func _get_setup(index: int) -> BattleSetup:
	var setup := TestBattles.get_setup(index)
	for id in Defines.TEAM_SIZE:
		setup.fighters[id].skills.resize(mini(SKILLS, setup.fighters[id].skills.size()))
	return setup

func _start(index: int) -> BattleReport:
	var battle := Battle.new(_get_setup(index))
	battle.simulator.simulate(Defines.BATTLE_SAFETY_LIMIT)
	var report := BattleReport.new(battle)
	report.rematch.start()
	return report

func _describe(rematch: BattleRematch) -> String:
	return "%s %s %s %s" % [rematch.decisive_skills, rematch.enemy_strength, rematch.get_push(),
		rematch.get_best_skills().map(func(id): return [id, rematch.get_skill_value(id), rematch.get_number_of_battles(id)])]

func _fight(setup: BattleSetup) -> bool:
	return Battle.new(setup).simulator.simulate(Defines.BATTLE_SAFETY_LIMIT)

func _check_answers() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in BATTLES:
		var rematch := _rematches[index]
		var won := _fight(_get_setup(index))
		var decisive: Array[int] = []
		for id in Defines.TEAM_SIZE:
			for place in _get_setup(index).fighters[id].skills.size():
				var setup := _get_setup(index)
				if setup.fighters[id].skills[place].show_to_player:
					var skill_id := setup.get_skill_id(id, place)
					setup.fighters[id].skills.remove_at(place)
					if _fight(setup) != won:
						decisive.append(skill_id)
		if decisive != rematch.decisive_skills:
			problems.append("battle %d: the skills %s decide it, not %s" % [index, decisive, rematch.decisive_skills])

		for times in [1.0 / FAR, FAR]:
			var setup := _get_setup(index)
			for id in range(Defines.TEAM_SIZE, setup.fighters.size()):
				for x in setup.fighters[id].attributes_base.size():
					setup.fighters[id].attributes_base[x] *= rematch.enemy_strength * times
			if _fight(setup) != (times < 1.0):
				problems.append("battle %d: the limit is %.2f, but it isn't true for %.2f" % [index, rematch.enemy_strength, rematch.enemy_strength * times])

		# the best skill has to be worth what it changes in the battles with it and without it
		var best := rematch.get_best_skills()[0]
		var battles := rematch.get_number_of_battles(best)
		var pushes: Array[float] = []
		for without_best in [false, true]:
			var sum := 0.0
			for x in battles:
				var setup := _get_setup(index)
				var owner_id := setup.get_skill_owner(best)
				if without_best:
					setup.fighters[owner_id].skills.erase(setup.get_skill(best))
				setup.rng_seed = hash([setup.rng_seed, x])
				setup.push_luck = Defines.ADVANTAGE_LUCK
				sum += AdvantageTable.measure(setup)
			pushes.append(Defines.advantage_table.get_push(_get_setup(index).stage, sum / battles))
		if not is_equal_approx(pushes[0] / pushes[1] - 1.0, rematch.get_skill_value(best)) or pushes[1] >= pushes[0]:
			problems.append("battle %d: the best skill is worth %.3f, not %.3f" % [index, pushes[0] / pushes[1] - 1.0, rematch.get_skill_value(best)])
	return problems

## the value has to be inside of its range
func _check_ranges() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in BATTLES:
		var rematch := _rematches[index]
		for skill_id in rematch.get_best_skills():
			var limits := rematch.get_skill_range(skill_id)
			var value := rematch.get_skill_value(skill_id)
			if limits[0] > value or limits[1] < value or (limits[0] == limits[1] and not is_zero_approx(value)):
				problems.append("battle %d: skill %d is worth %.3f, and its range is %s" % [index, skill_id, value, limits])
	return problems

func _count_battles() -> PackedStringArray:
	var problems := PackedStringArray()
	var limits := Defines.REMATCH_BATTLES
	for index in BATTLES:
		var rematch := _rematches[index]
		if not rematch.get_unsure_skills().is_empty():
			problems.append("battle %d: it isn't sure of %s" % [index, rematch.get_unsure_skills()])
		var most := 0
		for skill_id in rematch.get_best_skills():
			var battles := rematch.get_number_of_battles(skill_id)
			most = maxi(most, battles)
			if battles > limits.least and rematch._is_sure(skill_id, battles - Defines.REMATCH_ROUND_BATTLES):
				problems.append("battle %d: skill %d didn't need %d battles" % [index, skill_id, battles])
		if most != rematch.get_number_of_battles():
			problems.append("battle %d: %d battles with all the skills, and %d without one" % [index, rematch.get_number_of_battles(), most])

	# a skill that does nothing can't be good or bad, and a team without skills also has an advantage
	for skills in [[Skill.new()], []]:
		var setup := _get_setup(BATTLES[0])
		for id in Defines.TEAM_SIZE:
			setup.fighters[id].skills = Array(skills if id == 0 else [], TYPE_OBJECT, "Resource", Skill)
		var rematch := BattleRematch.new(setup, true)
		rematch.start()
		rematch.wait()
		await get_tree().process_frame
		if rematch.get_number_of_battles() != limits.least or not rematch.is_known(BattleRematch.Question.SKILL_VALUES):
			problems.append("with %d skills that do nothing, it fights %d battles" % [skills.size(), rematch.get_number_of_battles()])
		for skill_id in rematch.get_best_skills():
			if rematch.get_skill_range(skill_id) != ([0.0, 0.0] as Array[float]):
				problems.append("a skill that does nothing is worth %s" % [rematch.get_skill_range(skill_id)])
	return problems

func _compare_setups() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in BATTLES:
		var used := Battle.new(_rematches[index]._setup)
		var clean := Battle.new(_get_setup(index))
		used.simulator.simulate()
		clean.simulator.simulate()
		if str(BattleMoment.from_state(used.state).to_array()) != str(BattleMoment.from_state(clean.state).to_array()):
			problems.append("battle %d ends in another way" % index)
	return problems

func _show_answers() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in BATTLES:
		var summary: BattleSummary = load("res://Systems/Battle/UI/BattleSummary.tscn").instantiate()
		var info: InfoBox = load("res://Systems/Battle/UI/InfoBox.tscn").instantiate()
		add_child(summary)
		add_child(info)
		summary.start(_reports[index], info)
		var labels := RematchBox.ANSWERS.map(func(path): return summary.get_node(path))
		var skills := summary.get_node("%BestSkills").get_children() + summary.get_node("%WorstSkills").get_children()
		if skills.size() != Defines.Visuals.REMATCH_SHOWN_SKILLS * 4: # two lists with a name and a number
			problems.append("battle %d: it shows %s" % [index, skills.map(func(label): return label.text)])
		for label: Label in labels + skills:
			if label.text == "" or label.text == RematchBox.WAITING:
				problems.append("battle %d: %s says \"%s\"" % [index, label.name, label.text])
			if info._sources[label].call() == "":
				problems.append("battle %d: there is no more information about: %s" % [index, label.text])
		if summary.get_minimum_size().x > summary.size.x or summary.get_minimum_size().y > summary.size.y:
			problems.append("battle %d: it needs %s and there is %s" % [index, summary.get_minimum_size(), summary.size])
		summary.free()
		info.free()
	return problems

func _stop() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in BATTLES:
		var rematch := _start(index).rematch
		rematch.stop()
		if rematch._fought[BattleEvent.NONE] == _rematches[index].get_number_of_battles():
			problems.append("battle %d: it went on until the end" % index)
	return problems

## the player can leave the battle, look at it later and watch it again, and it never starts from zero
func _keep_answers() -> PackedStringArray:
	var problems := PackedStringArray()
	var kept := RunManager.last_battle
	RunManager.last_battle = null
	var first := _open(BATTLES[0])
	var rematch := first.last_battle.get_report().rematch
	if not rematch._thread.is_alive():
		problems.append("it doesn't start with the battle")
	RunManager.last_battle = first.last_battle # like when leaving
	first.free()
	for x in MAX_FRAMES:
		if rematch.is_known(BattleRematch.Question.DECISIVE_SKILLS): break
		await get_tree().process_frame
	var screen: LastBattleScreen = load(Defines.LAST_BATTLE_SCENE).instantiate()
	screen.visible = false
	add_child(screen)
	screen.toggle()
	if screen.get_node("%Summary").get_node("%DecisiveSkills").text in ["", RematchBox.WAITING]:
		problems.append("the last battle forgot its answers")
	screen.free()
	if rematch._stopped:
		problems.append("it stops after leaving")

	var second := _open(BATTLES[1])
	if rematch._thread.is_started():
		problems.append("it goes on when there is another battle")
	rematch = second.last_battle.get_report().rematch
	second.free() # without leaving, like when a run is loaded
	if rematch._thread.is_started():
		problems.append("it goes on after a battle that the run doesn't keep")
	RunManager.last_battle = kept
	return problems

func _open(index: int) -> BattleInstance:
	var instance := BattleInstance.create(_get_setup(index))
	add_child(instance)
	return instance

func _compare_lists() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in BATTLES:
		var setup := _get_setup(index)
		var copied := BattleRematch.new(setup, true)._setup
		if is_same(setup.fighters, copied.fighters):
			problems.append("battle %d: it has the same fighters" % index)
		for id in setup.fighters.size():
			for list in ["attributes_base", "attributes_mult", "skills"]:
				if is_same(setup.fighters[id][list], copied.fighters[id][list]):
					problems.append("battle %d: fighter %d has the same %s" % [index, id, list])
				if setup.fighters[id][list] != copied.fighters[id][list]:
					problems.append("battle %d: fighter %d has other %s" % [index, id, list])
	return problems
