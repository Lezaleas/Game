extends GeneratorSkill
class_name Predator

# gain mana when winning a clash, for each point of stamina that the enemy is missing

@export var regen: float = 0.0 # mana each second

func TurnStart(command: CmdTurnStart) -> CmdTurnStart:
	generate_over_time(regen)
	return command

func SelfClashLink(command: CmdClashLink) -> CmdClashLink:
	generate(power * (Defines.MAX_STAMINA - command.loser_stamina))
	return command
