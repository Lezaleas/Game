extends TestScene

## Checks the battles without showing them. Run the scene from the editor, or without a window with
##   godot --headless --path . res://Tests/BattleTests.tscn
##
## The results of the battles are compared with the ones in battle_reference.txt. After changing the
## balance on purpose they are different, so save them again by adding "-- save" at the end

const REFERENCE = "res://Tests/battle_reference.txt"

func run() -> void:
	if "save" in OS.get_cmdline_user_args():
		_save_reference()
	else:
		_check_every_battle()
		check("The same setup gives the same battle", _compare_repeated())
		check("The log is enough to rebuild every battle", _compare_with_log())
		check("Writing the log doesn't change the battle", _compare_without_log())
		check("Battles at the same time don't affect each other", _compare_threads())

func _save_reference() -> void:
	var file := FileAccess.open(REFERENCE, FileAccess.WRITE)
	for index in TestBattles.COUNT:
		file.store_line(_describe(index, _fight(index)))
	print("Saved the results of %d battles" % TestBattles.COUNT)

## fights each battle once, for the checks that only need the result and the log
func _check_every_battle() -> void:
	var reference := FileAccess.get_file_as_string(REFERENCE).strip_edges().split("\n")
	var different := PackedStringArray()
	var wrong_causes := PackedStringArray()
	var wrong_changes := PackedStringArray()
	if reference.size() != TestBattles.COUNT:
		different.append("The reference has %d battles instead of %d" % [reference.size(), TestBattles.COUNT])
		reference.resize(TestBattles.COUNT)
	for index in TestBattles.COUNT:
		var battle := _fight(index)
		var result := _describe(index, battle)
		if result != reference[index].strip_edges():
			different.append("was: %s\n               now: %s" % [reference[index], result])
		_find_wrong_causes(index, battle, wrong_causes)
		_find_wrong_changes(index, battle, wrong_changes)
	check("Same results as the reference", different)
	check("Every event comes after its cause", wrong_causes)
	check("What skills change adds up to the total", wrong_changes)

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
	if _are_equal(from_log.to_array(), real.to_array()):
		return ""
	for x in real.fighters.size():
		if not _are_equal(from_log.fighters[x].to_array(), real.fighters[x].to_array()):
			return "fighter %d is %s,\n               the log says %s" % [
				x, real.fighters[x].to_array(), from_log.fighters[x].to_array()]
	return "the log says %s" % [[from_log.turn, from_log.active, from_log.winner]]

## the log adds up changes, so a number can have a tiny difference
func _are_equal(a: Variant, b: Variant) -> bool:
	if a is Array:
		if a.size() != b.size(): return false
		for x in a.size():
			if not _are_equal(a[x], b[x]): return false
		return true
	return absf(a - b) < 0.0001 if a is float else a == b

## an event has to come after its cause, in the same turn
func _find_wrong_causes(index: int, battle: Battle, problems: PackedStringArray) -> void:
	var events := battle.events.events
	for event in events:
		if event.cause == BattleEvent.NONE: continue
		if event.cause >= event.id or events[event.cause].turn != event.turn:
			problems.append("battle %d: %s" % [index, event])

## hits, walks and clashes have to be the same as the rules give, plus what the log says that each skill changed
func _find_wrong_changes(index: int, battle: Battle, problems: PackedStringArray) -> void:
	var moment := battle.events.start.copy()
	for event in battle.events.events:
		var wrong := _find_wrong_change(event, battle.events.get_results(event), moment)
		if wrong:
			problems.append("battle %d: %s: %s" % [index, event, wrong])
			return
		moment.apply(event)

func _find_wrong_change(event: BattleEvent, results: Array[BattleEvent], moment: BattleMoment) -> String:
	var get_attribute := func(id: int, attribute: Defines.ATTRIBUTE) -> float:
		return moment.fighters[id].attributes[attribute]
	match event.type:
		BattleEvent.Type.HIT:
			var plain: float = Defines.ATTACK_MULT * get_attribute.call(event.source, Defines.ATTRIBUTE.Spi) \
				/ get_attribute.call(event.target, Defines.ATTRIBUTE.Wis)
			var base := event.amount - _add_changes(results, BattleEvent.Type.DAMAGE_CHANGED)
			# the attacks of skills have their own strength
			if base <= 0.0 or (event.skill == BattleEvent.NONE and not is_equal_approx(base, plain)):
				return "%f without skills instead of %f" % [base, plain]
		BattleEvent.Type.WALKED:
			var plain: float = get_attribute.call(event.target, Defines.ATTRIBUTE.Agi) * Defines.MOVE_SPEED
			if moment.fighters[event.target].buffs.has(Defines.BUFF.Freeze):
				plain /= Defines.FREEZE_SLOW
			var base := absf(event.amount - _add_changes(results, BattleEvent.Type.WALK_CHANGED))
			if not is_equal_approx(base, plain):
				return "%f without skills instead of %f" % [base, plain]
		BattleEvent.Type.CLASH_WON:
			for id: int in [event.source, event.target]:
				var strength: float = get_attribute.call(id, Defines.ATTRIBUTE.Pwr) * moment.fighters[id].stamina \
					+ _add_changes(results, BattleEvent.Type.STRENGTH_CHANGED, id)
				var written := event.amount if id == event.source else event.after
				if written > strength + 0.001 or written < strength - 1.001: # the rules cut the decimals
					return "the strength of fighter %d is %f instead of %f" % [id, strength, written]
	return ""

func _add_changes(results: Array[BattleEvent], type: BattleEvent.Type, target: int = BattleEvent.NONE) -> float:
	var sum := 0.0
	for event in results:
		if event.type == type and (target == BattleEvent.NONE or event.target == target):
			sum += event.amount
	return sum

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
