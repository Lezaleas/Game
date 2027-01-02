extends Skill
class_name Anger

# when damaged, gain a part of my power until the next clash

func ClashLink(command: CmdClashLink) -> CmdClashLink:
	if owner == command.winner or owner == command.loser:
		owner.attributes[Defines.ATTRIBUTE.Pwr].increase_mult(-power * stacks)
		entry("clashed and lost %s stacks" % stacks)
		stacks = 0
	return command
		
func SelfReceiveDmg(command: CmdReceiveDmg) -> CmdReceiveDmg:
	stacks += 1
	entry("is angry and has %s stacks of power" % stacks)
	owner.attributes[Defines.ATTRIBUTE.Pwr].increase_mult(power)
	return command
	
var stacks: int = 0
