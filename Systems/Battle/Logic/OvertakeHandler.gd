extends BattleHandler
class_name OvertakeHandler

## Notices when a fighter gets ahead of an ally, no matter how: walking, with a skill, or because the ally was
## pushed back. It looks once at the end of each turn, so two allies that walk together don't pass each other
## all the time

var _behind: Array[Array] = [] # the allies that are behind each fighter, by id

func setup() -> void:
	for fighter in battle.state.fighters:
		_behind.append(fighter.parent.fighters.filter(func(ally): return _is_ahead(fighter, ally)))

func process_turn() -> void:
	var overtakes: Array[CmdOvertake] = []
	for fighter in battle.state.fighters:
		for ally in fighter.parent.fighters:
			# with both at the same place, the one that was ahead still is
			if not ally in _behind[fighter.id] and _is_ahead(fighter, ally):
				_behind[fighter.id].append(ally)
				_behind[ally.id].erase(fighter)
				overtakes.append(CmdOvertake.new(fighter, ally))
	for overtake in overtakes:
		battle.resolve(overtake)

func _is_ahead(fighter: FighterState, ally: FighterState) -> bool:
	return (fighter.position_x - ally.position_x) * fighter.direction > 0.0
