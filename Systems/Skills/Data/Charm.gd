extends Skill
class_name Charm

# When winning a clash, the loser gets attacked by his allies instead of yours

func SelfClashLink(command: CmdClashLink) -> CmdClashLink:
	command.links = command.loser.get_allied_team().fighters.duplicate()
	command.links.erase(command.loser)
	command.damage_mult *= power
	entry("won a clash and %s gets attacked by his team" % command.loser)
	return command
