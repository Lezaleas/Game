extends Skill
class_name Jump

# jump every 5 seconds

var cooldown = Defines.JUMP_COOLDOWN

func TurnStart(command: CmdTurnStart) -> CmdTurnStart:
	cooldown -= 1
	if cooldown == 0:
		cooldown = Defines.JUMP_COOLDOWN
		owner.jump(power)
		entry("jumps forward")
	return command
