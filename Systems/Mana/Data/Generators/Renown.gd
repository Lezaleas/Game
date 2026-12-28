extends GeneratorSkill
class_name Renown

# gain mana each second. power is for a fighter that has won all the clashes of its team

func TurnStart(command: CmdTurnStart) -> CmdTurnStart:
	var team_wins: int = owner.parent.fighters.reduce(func(sum, fighter): return sum + fighter.clash_won, 0)
	if team_wins > 0:
		generate_over_time(power * owner.clash_won / team_wins)
	return command
