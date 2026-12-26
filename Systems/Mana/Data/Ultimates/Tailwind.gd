extends UltimateSkill
class_name Tailwind

# the whole team walks faster for a while

func Walk(command: CmdWalk) -> CmdWalk:
	if is_helping(command.fighter):
		command.distance *= 1.0 + strength()
	return command
