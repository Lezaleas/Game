extends Skill
class_name Adrenaline

# Gain stamina when losing a clash

func ClashLink(command: CmdClashLink) -> CmdClashLink:
	if owner == command.loser:
		owner.gain_stamina(power)
		entry("gained stamina")
	return command
