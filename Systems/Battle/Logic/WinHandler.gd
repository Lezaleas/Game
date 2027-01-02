extends BattleHandler
class_name WinHandler

func check_win_condition() -> void:
	# Blue Team (Left) wins if > 75% (Right Side)
	if state.teams[0].get_front_fighter().position_x >= Defines.WIN_TRESHOLD_BLUE:
		_trigger_win(0)
	# Red Team (Right) wins if < 25% (Left Side)
	elif state.teams[1].get_front_fighter().position_x <= Defines.WIN_TRESHOLD_RED:
		_trigger_win(1)

## ends a battle that takes too long as a loss for the player
func lose_by_time() -> void:
	_trigger_win(1)

func _trigger_win(team_id: int) -> void:
	if state.finished: return # only the first to cross wins
	state.finished = true
	state.won = (team_id == 0)
	events.add(BattleEvent.Type.BATTLE_ENDED, null, null, 0.0, 0.0, team_id)
