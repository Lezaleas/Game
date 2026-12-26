extends GeneratorSkill
class_name Siphon

# gain mana by dealing damage. The bigger the hit, the more mana

func SelfDealDmg(command: CmdDealDmg) -> CmdDealDmg:
	generate(power * command.damage)
	return command
