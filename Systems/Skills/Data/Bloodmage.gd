extends Skill
class_name Bloodmage

# Bloodmage: Every x attacks received, counterattack

@export var attacks_needed: int

var received_attacks: int = 0

func Attack(command: CmdAttack) -> CmdAttack:
	if command.defender == owner:
		if AttackHandler.Tag.COUNTER in command.tags:
			return command
		
		received_attacks += 1
		if received_attacks >= attacks_needed:
			entry("blood boiled after receiving %s attacks, counterattacking %s!" % [received_attacks, command.attacker])
			
			# Trigger counterattack
			owner.battle.attack_handler.cast(owner, element, power, Defines.TARGETING_TYPE.Choose, command.attacker, [AttackHandler.Tag.COUNTER])
			
			received_attacks = 0
	return command
