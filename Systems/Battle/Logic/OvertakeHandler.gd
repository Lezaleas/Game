extends BattleHandler
class_name OvertakeHandler

## Notices when a fighter gets ahead of an ally, no matter how: walking, with a skill, or because the ally was
## pushed back. It looks once at the end of each turn, so two allies that walk together don't pass each other
## all the time

var _orders: Array[Array] = [] # the fighters of each team, from the one ahead of all to the last one

func prepare() -> void:
	for team in state.teams:
		var order := team.fighters.duplicate()
		order.sort_custom(_is_ahead)
		_orders.append(order)

func process_turn() -> void:
	var overtakes := []
	for order in _orders:
		if _is_sorted(order): continue
		for x in range(1, order.size()):
			var place := x
			# with both at the same place, the one that was ahead still is
			while place > 0 and _is_ahead(order[place], order[place - 1]):
				var overtaken: FighterState = order[place - 1]
				order[place - 1] = order[place]
				order[place] = overtaken
				place -= 1
				if skills.is_heard(Defines.CMD_EVENT_TYPE.Overtake, order[place]):
					overtakes.append(CmdOvertake.new(order[place], overtaken))
	if overtakes:
		overtakes.sort_custom(_sort_by_id)
		for overtake in overtakes:
			skills.resolve(overtake)

## almost always nobody got ahead of anybody, so this is the fast way to know
func _is_sorted(order: Array) -> bool:
	var last := INF
	for fighter: FighterState in order:
		var place := fighter.position_x * fighter.direction
		if place > last: return false
		last = place
	return true

func _is_ahead(fighter: FighterState, ally: FighterState) -> bool:
	return (fighter.position_x - ally.position_x) * fighter.direction > 0.0

func _sort_by_id(a: CmdOvertake, b: CmdOvertake) -> bool:
	return a.fighter.id < b.fighter.id if a.fighter != b.fighter else a.overtaken.id < b.overtaken.id
