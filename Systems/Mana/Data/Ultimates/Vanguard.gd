extends UltimateSkill
class_name Vanguard

# the next fighter jumps to the front and takes less damage for a while

var protected: FighterState

func _on_cast() -> void:
	protected = owner.get_next_fighter()
	var direction := owner.direction
	var destination := owner.parent.get_front_fighter().position_x + Defines.VANGUARD_JUMP * direction
	var enemy_front := owner.get_enemy_team().get_front_fighter().position_x
	# don't jump past the enemy
	if (enemy_front - destination) * direction < Defines.CLASH_ENGAGE_RANGE:
		destination = enemy_front - Defines.CLASH_ENGAGE_RANGE * direction
	if (destination - protected.position_x) * direction > 0.0:
		protected.position_x = destination

func Attack(command: CmdAttack) -> CmdAttack:
	if is_active() and command.defender == protected:
		command.damage *= 1.0 - minf(strength(), Defines.VANGUARD_MAX_REDUCTION)
	return command
