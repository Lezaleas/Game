extends Skill
class_name Counter

# when losing a clash, cast a link attack

func ClashLink(command: CmdClashLink) -> CmdClashLink:
	if owner == command.loser:
		owner.battle.attack_handler.cast(owner, element, Defines.COUNTER_POTENCY, Defines.TARGETING_TYPE.Choose, command.winner, [AttackHandler.Tag.COUNTER])
		entry("attacks the clash winner")
	return command
