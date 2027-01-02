extends UltimateSkill
class_name TagTeam

# winning a clash moves the caster back, and the ally with the most wisdom forward. Both recover stamina

@export var push_back: float = 0.0 # distance
@export var stamina: float = 25.0 # for each of them

func SelfClashLink(command: CmdClashLink) -> CmdClashLink:
	if is_active():
		var wisest := _get_wisest_ally()
		owner.jump(-push_back)
		wisest.advance_to(wisest.position_x + power * wisest.direction)
		owner.gain_stamina(stamina)
		wisest.gain_stamina(stamina)
		entry("makes room for %s", wisest)
	return command

func _get_wisest_ally() -> FighterState:
	var wisest: FighterState = null
	for ally in owner.parent.fighters:
		if ally != owner and (not wisest or _get_wisdom(ally) > _get_wisdom(wisest)):
			wisest = ally
	return wisest

func _get_wisdom(fighter: FighterState) -> float:
	return fighter.attributes[Defines.ATTRIBUTE.Wis].current
