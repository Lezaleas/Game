extends GeneratorSkill
class_name Scatter

# gain mana when an attack hits another target than the one before

var last_target: FighterState

func SelfDealDmg(command: CmdDealDmg) -> CmdDealDmg:
	if last_target and command.target != last_target:
		generate(power)
	last_target = command.target
	return command
