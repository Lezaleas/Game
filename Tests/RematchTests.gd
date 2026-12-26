extends TestScene

## Checks what the summary says after fighting a battle again (BattleRematch):
##   godot --headless --path . res://Tests/RematchTests.tscn

const BATTLES = [0, 28] # the player wins the first one and loses the second one
const FAR = 1.5 # times stronger or weaker than the limit, where it's clear who wins

var _rematches: Dictionary[int, BattleRematch] = {} # by battle

func run() -> void:
	check("The same battle always gives the same answers", _answer_twice())
	check("The answers are what happens in those battles", _check_answers())
	check("The battle that is fought again doesn't change", _compare_setups())
	check("It says something for each question, and it fits", _show_answers())
	check("It can stop in the middle", _stop())

func _answer_twice() -> PackedStringArray:
	var problems := PackedStringArray()
	var second: Dictionary[int, BattleRematch] = {}
	for index in BATTLES: # all at the same time
		_rematches[index] = _start(index)
		second[index] = _start(index)
	for index in BATTLES:
		_rematches[index].wait()
		second[index].wait()
		if _describe(_rematches[index]) != _describe(second[index]):
			problems.append("battle %d: %s\n               and then %s" % [index, _describe(_rematches[index]), _describe(second[index])])
	return problems

func _start(index: int) -> BattleRematch:
	var setup := TestBattles.get_setup(index)
	var rematch := BattleRematch.new(setup, _fight(setup))
	rematch.start()
	return rematch

func _describe(rematch: BattleRematch) -> String:
	return "%s %s %s" % [rematch.decisive_skills, rematch.enemy_strength, rematch.skill_values]

func _fight(setup: BattleSetup) -> bool:
	return Battle.new(setup).simulator.simulate(Defines.BATTLE_SAFETY_LIMIT)

func _check_answers() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in BATTLES:
		var rematch := _rematches[index]
		var won := _fight(TestBattles.get_setup(index))
		var decisive: Array[int] = []
		for id in Defines.TEAM_SIZE:
			for place in TestBattles.get_setup(index).fighters[id].skills.size():
				var setup := TestBattles.get_setup(index)
				if setup.fighters[id].skills[place].show_to_player:
					var skill_id := setup.get_skill_id(id, place)
					setup.fighters[id].skills.remove_at(place)
					if _fight(setup) != won:
						decisive.append(skill_id)
		if decisive != rematch.decisive_skills:
			problems.append("battle %d: the skills %s decide it, not %s" % [index, decisive, rematch.decisive_skills])

		for times in [1.0 / FAR, FAR]:
			var setup := TestBattles.get_setup(index)
			for id in range(Defines.TEAM_SIZE, setup.fighters.size()):
				for x in setup.fighters[id].attributes_base.size():
					setup.fighters[id].attributes_base[x] *= rematch.enemy_strength * times
			if _fight(setup) != (times < 1.0):
				problems.append("battle %d: the limit is %.2f, but it isn't true for %.2f" % [index, rematch.enemy_strength, rematch.enemy_strength * times])
	return problems

func _compare_setups() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in BATTLES:
		var used := Battle.new(_rematches[index]._setup)
		var clean := Battle.new(TestBattles.get_setup(index))
		used.simulator.simulate()
		clean.simulator.simulate()
		if str(BattleMoment.from_state(used.state).to_array()) != str(BattleMoment.from_state(clean.state).to_array()):
			problems.append("battle %d ends in another way" % index)
	return problems

func _show_answers() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in BATTLES:
		var battle := Battle.new(TestBattles.get_setup(index))
		battle.simulator.simulate(Defines.BATTLE_SAFETY_LIMIT)
		var summary: BattleSummary = load("res://Systems/Battle/UI/BattleSummary.tscn").instantiate()
		var info: InfoBox = load("res://Systems/Battle/UI/InfoBox.tscn").instantiate()
		add_child(summary)
		add_child(info)
		summary.start(BattleReport.new(battle), info)
		var box: RematchBox = summary.get_node("%Rematch")
		box._rematch.stop()
		box._rematch = _rematches[index]
		for question in BattleRematch.Question.values():
			box._show_answer(question)
			var label := box._lines[question]
			if label.text == "" or label.text == RematchBox.WAITING or label.get_minimum_size().x > summary.size.x / 2.0 - 60.0:
				problems.append("battle %d: %s" % [index, label.text])
			if info._sources[label].call() == "":
				problems.append("battle %d: there is no more information about: %s" % [index, label.text])
		summary.free()
		info.free()
	return problems

func _stop() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in BATTLES:
		var rematch := _start(index)
		rematch.stop()
		if rematch.skill_values.size() == _rematches[index].skill_values.size() and _describe(rematch) == _describe(_rematches[index]):
			problems.append("battle %d: it went on until the end" % index)
	return problems
