extends BattleHandler
class_name BattleSimulator

## fights many battles to the end at the same time, on several threads. Their signals come from those
## threads, so don't connect them to nodes. In the editor it's only a bit faster than one by one, since
## its version of Godot makes the threads wait for each other
static func simulate_many(battles: Array[Battle], time_limit: float = Defines.ARENA_TIME_LIMIT) -> void:
	for a_battle in battles:
		a_battle.logging = false # the log can't be written from other threads
	var task := WorkerThreadPool.add_group_task(
		func(index: int): battles[index].simulator.simulate(time_limit), battles.size())
	WorkerThreadPool.wait_for_group_task_completion(task)

## fights the battle to the end at once. The player loses if it takes longer than the limit, in seconds
## of battle time. Returns true if the player won
func simulate(time_limit: float = Defines.ARENA_TIME_LIMIT) -> bool:
	var turn_limit: int = Defines.seconds_to_turns(time_limit)
	while not battle.state.finished:
		process_turn()
		if battle.state.turn >= turn_limit and not battle.state.finished:
			battle.win_handler.lose_by_time()
	return battle.state.won

# Processes a single turn of the battle
func process_turn() -> void:
	var state := battle.state
	if state.finished: return
	state.turn += 1
	battle.events.start_turn(state.turn)

	if battle.logging:
		battle.log_entry("\n")
		battle.log_entry("--- Turn: %d ---" % state.turn)
		battle.log_entry("Positions: %s" % str(state.fighters.map(func(f): return f.position_x)))

	# update entities
	for attribute in state.attributes:
		attribute.update()

	# apply skills timed by turns
	battle.resolve(CmdTurnStart.new())

	# decay mana, cast ultimates and move the relay on
	battle.mana_handler.process_turn()

	# tick buffs
	for fighter in state.fighters:
		fighter.buffs.tick_all()

	# walk all fighters forward and process their turn
	for fighter in state.fighters:
		battle.fighter_handler.walk_forward(fighter)
		battle.fighter_handler.process_turn(fighter)

	# check for clashes and resolve them
	battle.clash_handler.process_clash()

	# check if the battle has ended
	battle.win_handler.check_win_condition()
