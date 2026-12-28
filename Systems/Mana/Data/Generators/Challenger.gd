extends GeneratorSkill
class_name Challenger

# gain mana when winning a clash against an enemy with full stamina

@export var regen: float = 0.0 # mana each second

func TurnStart(command: CmdTurnStart) -> CmdTurnStart:
	generate_over_time(regen)
	return command

func SelfClashLink(command: CmdClashLink) -> CmdClashLink:
	if command.loser_stamina >= Defines.MAX_STAMINA:
		generate(power)
	return command
