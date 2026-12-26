extends RefCounted
class_name FighterMoment

## How a fighter is at one moment of a battle. See BattleMoment

var position_x: float
var stamina: int
var mana: float # the part that decays
var undecayable_mana: float
var attributes: Array[float] = []
var next_attributes: Array[float] = [] # the ones from the next turn
var ultimate_active: bool
var buffs: Dictionary[int, int] = {} # stacks of the ones that are active

static func from_state(state: FighterState) -> FighterMoment:
	var moment := FighterMoment.new()
	moment.position_x = state.position_x
	moment.stamina = state.stamina
	moment.mana = state.mana.regular
	moment.undecayable_mana = state.mana.undecayable
	for attribute in state.attributes:
		moment.attributes.append(attribute.current)
		moment.next_attributes.append(attribute.get_next())
	moment.ultimate_active = state.mana.ultimate.is_active()
	for id in state.buffs.buffs:
		if state.buffs.buffs[id].is_active():
			moment.buffs[id] = state.buffs.buffs[id].stacks
	return moment

func copy() -> FighterMoment:
	var moment := FighterMoment.new()
	moment.position_x = position_x
	moment.stamina = stamina
	moment.mana = mana
	moment.undecayable_mana = undecayable_mana
	moment.attributes = attributes.duplicate()
	moment.next_attributes = next_attributes.duplicate()
	moment.ultimate_active = ultimate_active
	moment.buffs = buffs.duplicate()
	return moment

## every value, to compare it with another moment
func to_array() -> Array:
	return [position_x, stamina, mana, undecayable_mana, attributes, next_attributes, ultimate_active, buffs]
