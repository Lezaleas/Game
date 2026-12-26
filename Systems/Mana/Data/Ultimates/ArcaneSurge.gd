extends UltimateSkill
class_name ArcaneSurge

# the whole team deals more magic damage for a while

func Attack(command: CmdAttack) -> CmdAttack:
	if is_helping(command.attacker):
		command.damage *= 1.0 + strength()
	return command
