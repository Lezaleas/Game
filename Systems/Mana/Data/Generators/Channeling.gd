extends GeneratorSkill
class_name Channeling

# gain mana on each attack cast

func SelfCast(command: CmdCast) -> CmdCast:
	generate(power)
	return command
