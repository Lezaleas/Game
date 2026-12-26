extends GeneratorSkill
class_name Conquest

# gain mana when winning a clash

func SelfClashLink(command: CmdClashLink) -> CmdClashLink:
	generate(power)
	return command
