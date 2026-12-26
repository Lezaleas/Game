extends BattleHandler
class_name WinHandler

func check_win_condition() -> void:
	for fighter in battle.state.fighters:
		# Blue Team (Left) wins if > 75% (Right Side)
		if fighter.parent.id == 0: # Blue Team
			if fighter.position_x >= Defines.WIN_TRESHOLD_BLUE:
				_trigger_win(0)

		# Red Team (Right) wins if < 25% (Left Side)
		elif fighter.parent.id == 1: # Red Team
			if fighter.position_x <= Defines.WIN_TRESHOLD_RED:
				_trigger_win(1)

## ends a battle that takes too long as a loss for the player
func lose_by_time() -> void:
	_trigger_win(1)

func _trigger_win(team_id: int) -> void:
	if battle.state.finished: return # only the first to cross wins
	battle.state.finished = true
	battle.state.won = (team_id == 0)
	battle.events.add(BattleEvent.Type.BATTLE_ENDED, null, null, 0.0, 0.0, team_id)
	battle.log_entry("Battle Ended! Team %d Wins!" % team_id)
	battle.ended.emit(team_id)
