extends UltimateSkill
class_name WarCry

# the whole team gains power in clashes for a while

func ClashStart(command: CmdClashStart) -> CmdClashStart:
	if is_helping(command.blue_clasher):
		command.blue_strength_bonus += strength()
	if is_helping(command.red_clasher):
		command.red_strength_bonus += strength()
	return command
