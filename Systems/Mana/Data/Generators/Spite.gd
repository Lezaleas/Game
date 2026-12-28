extends GeneratorSkill
class_name Spite

# gain mana when damaged, from the base damage of the attack. power is for a normal attack

func SelfReceiveDmg(command: CmdReceiveDmg) -> CmdReceiveDmg:
	if command.damage > 0.0:
		generate(power * command.potency)
	return command
