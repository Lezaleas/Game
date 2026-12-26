extends Skill
class_name Reprisal

# when ally loses a clash, attack the winner

func ClashLink(command: CmdClashLink) -> CmdClashLink:
	if owner.are_allied(command.loser):
		owner.battle.attack_handler.cast(owner, element, Defines.COUNTER_POTENCY, Defines.TARGETING_TYPE.Choose, command.winner, [AttackHandler.Tag.COUNTER])
		entry("counter attacks after %s lost a clash" % command.loser)
	return command
