extends BattleHandler
class_name BattleSimulator

## fights many battles to the end, some of them at the same time
static func simulate_many(battles: Array[Battle], time_limit: float = Defines.ARENA_TIME_LIMIT) -> void:
	var task := WorkerThreadPool.add_group_task(
		func(index: int): battles[index].simulator.simulate(time_limit), battles.size(), Defines.BATTLE_THREADS)
	WorkerThreadPool.wait_for_group_task_completion(task)

## fights the battle to the end. The player loses if it takes longer than the limit, in seconds of battle
## time. Returns true if the player won
func simulate(time_limit: float = Defines.ARENA_TIME_LIMIT) -> bool:
	var turn_limit: int = Defines.seconds_to_turns(time_limit)
	while not state.finished:
		process_turn()
		if state.turn >= turn_limit and not state.finished:
			battle.win_handler.lose_by_time()
	return state.won

# Processes a single turn of the battle
func process_turn() -> void:
	if state.finished: return
	var parts := battle
	var fighter_handler := parts.fighter_handler
	state.turn += 1
	events.start_turn(state.turn)

	# update entities
	for attribute in state.changed_attributes:
		attribute.update()
	state.changed_attributes.clear()

	# apply skills timed by turns
	skills.resolve(CmdTurnStart.new())

	# decay mana, cast ultimates and move the relay on
	parts.mana_handler.process_turn()

	# tick buffs
	for fighter in state.fighters:
		fighter.buffs.tick_all()

	# walk all fighters forward and process their turn
	for fighter in state.fighters:
		fighter_handler.walk_forward(fighter)
		fighter_handler.process_turn(fighter)

	# check for clashes and resolve them
	parts.clash_handler.process_clash()

	# see who got ahead of an ally
	parts.overtake_handler.process_turn()

	# check if the battle has ended
	parts.win_handler.check_win_condition()
