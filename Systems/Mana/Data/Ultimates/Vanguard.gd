extends UltimateSkill
class_name Vanguard

# the next fighter jumps to the front and takes less damage for a while

var protected: FighterState

func _on_cast() -> void:
	protected = owner.get_next_fighter()
	protected.advance_to(owner.parent.get_front_fighter().position_x + Defines.VANGUARD_JUMP * owner.direction)

func Attack(command: CmdAttack) -> CmdAttack:
	if is_active() and command.defender == protected:
		command.damage *= 1.0 - minf(strength(), Defines.VANGUARD_MAX_REDUCTION)
	return command
