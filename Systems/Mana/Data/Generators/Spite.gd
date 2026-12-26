extends GeneratorSkill
class_name Spite

# gain mana when damaged

func SelfReceiveDmg(command: CmdReceiveDmg) -> CmdReceiveDmg:
	if command.damage > 0.0:
		generate(power)
	return command
