extends GeneratorSkill
class_name Slipstream

# gain mana when overtaking an ally

func SelfOvertake(command: CmdOvertake) -> CmdOvertake:
	generate(power)
	return command
