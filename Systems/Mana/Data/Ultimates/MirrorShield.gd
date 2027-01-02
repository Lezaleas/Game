extends UltimateSkill
class_name MirrorShield

# the leader of the team reflects the attacks that it gets, with power times their strength. An attack that was already
# an answer to another one isn't reflected, or two mirrors would never stop

func _on_cast() -> void:
	owner.parent.get_front_fighter().apply_buff(Defines.BUFF.Mirror, Defines.BUFF_TRIGGER, owner)

func ReceiveDmg(command: CmdReceiveDmg) -> CmdReceiveDmg:
	if command.fighter.buffs.has(Defines.BUFF.Mirror, owner) and not AttackHandler.Tag.COUNTER in command.tags:
		owner.battle.attack_handler.cast(command.fighter, element, command.potency * power, Defines.TARGETING_TYPE.Choose,
			command.attacker, [AttackHandler.Tag.COUNTER])
		entry("makes %s reflect an attack", command.fighter)
	return command
