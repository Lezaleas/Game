extends Node

## Checks the battles without showing them. Run the scene from the editor, or without a window with
##   godot --headless --path . res://Tests/BattleTests.tscn
##
## The results of the battles are compared with the ones in battle_reference.txt. After changing the
## balance on purpose they are different, so save them again by adding "-- save" at the end

const REFERENCE = "res://Tests/battle_reference.txt"
const MAX_SHOWN = 5 # how many problems of each check are printed

var failed := false

func _ready() -> void:
	if "save" in OS.get_cmdline_user_args():
		_save_reference()
	else:
		_check("Same results as the reference", _compare_with_reference())
		_check("The same setup gives the same battle", _compare_repeated())
		_check("The log is enough to rebuild every battle", _compare_with_log())
		_check("Every event comes after its cause", _find_wrong_causes())
		_check("Writing the log doesn't change the battle", _compare_without_log())
		_check("Battles at the same time don't affect each other", _compare_threads())
		print("TESTS ", "FAILED" if failed else "passed")
	get_tree().quit(1 if failed else 0)

func _check(title: String, problems: PackedStringArray) -> void:
	print("%s  %s" % ["ok    " if problems.is_empty() else "FAILED", title])
	for problem in problems.slice(0, MAX_SHOWN):
		print("          ", problem)
	if problems.size() > MAX_SHOWN:
		print("          and %d more" % (problems.size() - MAX_SHOWN))
	failed = failed or not problems.is_empty()

func _save_reference() -> void:
	var file := FileAccess.open(REFERENCE, FileAccess.WRITE)
	for index in TestBattles.COUNT:
		file.store_line(_describe(index, _fight(index)))
	print("Saved the results of %d battles" % TestBattles.COUNT)

func _compare_with_reference() -> PackedStringArray:
	var problems := PackedStringArray()
	var reference := FileAccess.get_file_as_string(REFERENCE).strip_edges().split("\n")
	if reference.size() != TestBattles.COUNT:
		return ["The reference has %d battles instead of %d" % [reference.size(), TestBattles.COUNT]]
	for index in TestBattles.COUNT:
		var result := _describe(index, _fight(index))
		if result != reference[index].strip_edges():
			problems.append("was: %s\n               now: %s" % [reference[index], result])
	return problems

func _compare_repeated() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in range(0, TestBattles.COUNT, 10):
		var setup := TestBattles.get_setup(index)
		var first := Battle.new(setup)
		var second := Battle.new(setup)
		first.simulator.simulate()
		second.simulator.simulate()
		if _describe(index, first) != _describe(index, second):
			problems.append("battle %d" % index)
	return problems

## fights turn by turn, and after each one compares the fighters with the ones worked out from the log
func _compare_with_log() -> PackedStringArray:
	var problems := PackedStringArray()
	var turn_limit := Defines.seconds_to_turns(Defines.ARENA_TIME_LIMIT)
	for index in TestBattles.COUNT:
		var battle := Battle.new(TestBattles.get_setup(index))
		var moment := battle.events.start.copy()
		var next := 0
		while not battle.state.finished and battle.state.turn < turn_limit:
			battle.simulator.process_turn()
			while next < battle.events.events.size():
				moment.apply(battle.events.events[next])
				next += 1
			var difference := _find_difference(moment, BattleMoment.from_state(battle.state))
			if difference:
				problems.append("battle %d, turn %d: %s" % [index, battle.state.turn, difference])
				break
	return problems

func _find_difference(from_log: BattleMoment, real: BattleMoment) -> String:
	if from_log.turn != real.turn or from_log.active != real.active or from_log.winner != real.winner:
		return "the log says %s" % [[from_log.turn, from_log.active, from_log.winner]]
	for x in real.fighters.size():
		if from_log.fighters[x].to_array() != real.fighters[x].to_array():
			return "fighter %d is %s,\n               the log says %s" % [
				x, real.fighters[x].to_array(), from_log.fighters[x].to_array()]
	return ""

## an event has to come after its cause, in the same turn
func _find_wrong_causes() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in range(0, TestBattles.COUNT, 5):
		var events := _fight(index).events.events
		for event in events:
			if event.cause == BattleEvent.NONE: continue
			if event.cause >= event.id or events[event.cause].turn != event.turn:
				problems.append("battle %d: %s" % [index, event])
	return problems

func _compare_without_log() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in range(0, TestBattles.COUNT, 5):
		var battle := Battle.new(TestBattles.get_setup(index))
		battle.events.recording = false
		battle.simulator.simulate()
		if battle.events.events or _describe(index, battle) != _describe(index, _fight(index)):
			problems.append("battle %d" % index)
	return problems

func _compare_threads() -> PackedStringArray:
	var problems := PackedStringArray()
	var battles: Array[Battle] = []
	for index in range(0, TestBattles.COUNT, 5):
		battles.append(Battle.new(TestBattles.get_setup(index)))
	BattleSimulator.simulate_many(battles)
	for x in battles.size():
		if _describe(x * 5, battles[x]) != _describe(x * 5, _fight(x * 5)):
			problems.append("battle %d" % (x * 5))
	return problems

func _fight(index: int) -> Battle:
	var battle := Battle.new(TestBattles.get_setup(index))
	battle.simulator.simulate()
	return battle

## the result of a battle in one line. The code at the end changes if anything about the fighters does
func _describe(index: int, battle: Battle) -> String:
	var state := battle.state
	var fighters := []
	for fighter in state.fighters:
		fighters.append([fighter.position_x, fighter.stamina, fighter.mana.regular, fighter.mana.undecayable,
			fighter.dmg_del, fighter.dmg_rec, fighter.clash_won, fighter.clash_fought,
			fighter.attributes.map(func(attribute): return attribute.current)])
	var positions := state.fighters.map(func(fighter): return str(roundi(fighter.position_x)))
	return "battle %d: %s won, turns %d, clashes %d, damage %d, positions %s, code %s" % [
		index, "blue" if state.won else "red", state.turn,
		state.teams[0].fighters.reduce(func(sum, fighter): return sum + fighter.clash_fought, 0),
		state.fighters.reduce(func(sum, fighter): return sum + fighter.dmg_del, 0.0),
		" ".join(positions), str(var_to_bytes(fighters).hex_encode().md5_text()).left(12)]
