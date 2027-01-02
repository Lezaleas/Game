extends Skill
class_name Rogue

# Rogue: gain a part of my power the less stamina my clashing opponent has.
# after winning a clash, boost links the less stamina the loser has and lose all that power

var stacks: float = 0.0

func ClashStart(command: CmdClashStart) -> CmdClashStart:
	if command.blue_clasher == owner or command.red_clasher == owner:
		var opponent = command.red_clasher if command.blue_clasher == owner else command.blue_clasher
		var gain = opponent.get_missing_stamina() * power
		stacks += gain
		owner.attributes[Defines.ATTRIBUTE.Pwr].increase_mult(gain)
		entry("observed opponent's weakness and gained %s%% power. Total: %s%%" % [int(gain * 100), int(stacks * 100)])
	return command

func SelfClashLink(command: CmdClashLink) -> CmdClashLink:
	# Only triggers if owner is winner
	var bonus = command.loser.get_missing_stamina() * power
	command.damage_mult *= (1.0 + bonus)
	entry("exploited opening with %s%% damage boost and lost %s%% power" % [int(bonus * 100), int(stacks * 100)])
	
	# Reset stacks
	owner.attributes[Defines.ATTRIBUTE.Pwr].increase_mult(-stacks)
	stacks = 0
	return command
