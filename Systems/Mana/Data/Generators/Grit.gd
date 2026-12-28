extends GeneratorSkill
class_name Grit

# gain mana each second, and more for each point of stamina missing

@export var regen: float = 0.0 # mana each second with full stamina

func TurnStart(command: CmdTurnStart) -> CmdTurnStart:
	generate_over_time(regen + power * (Defines.MAX_STAMINA - owner.stamina))
	return command
