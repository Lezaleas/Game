extends GeneratorSkill
class_name Fixation

# gain mana when an attack hits the same target as the one before

var last_target: FighterState

func SelfDealDmg(command: CmdDealDmg) -> CmdDealDmg:
	if command.target == last_target:
		generate(power)
	last_target = command.target
	return command
