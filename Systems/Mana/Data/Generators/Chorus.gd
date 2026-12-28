extends GeneratorSkill
class_name Chorus

# gain mana on each attack that an ally casts

func Cast(command: CmdCast) -> CmdCast:
	if owner.are_allied(command.caster):
		generate(power)
	return command
