extends Skill
class_name Teleport

# Teleport: use a part of my magic instead of agility to move, when it's faster

func SelfWalk(command: CmdWalk) -> CmdWalk:
	var magic_val = owner.attributes[Defines.ATTRIBUTE.Spi].current # Using Spirit as magic
	var times_faster = magic_val * power / owner.attributes[Defines.ATTRIBUTE.Agi].current
	if times_faster <= 1.0: return command

	command.distance *= times_faster # so it keeps what anything else did to the walk
	entry("warped time to walk %s distance using magic" % int(abs(command.distance)))
	return command
