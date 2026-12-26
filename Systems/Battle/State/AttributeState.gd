extends Resource
class_name AttributeState

var id: int
var parent: FighterState

var base: float = Defines.ATTRIBUTE_STARTING
var mult: float = 1
var current: float = Defines.ATTRIBUTE_STARTING
var up_to_date: float = false

## the value from the next turn
func get_next() -> float:
	return base * mult

## updates the attribute current value
func update() -> AttributeState:
	if not up_to_date:
		current = get_next()
		up_to_date = true
	return self

## increases the multiplier on the attribute
func increase_mult(increase: float) -> AttributeState:
	return _change(base, mult + increase)

## increases the base power on the attribute
func increase_base(increase: float) -> AttributeState:
	return _change(base + increase, mult)
	
## sets the base power at amount
func set_base(amount: float) -> AttributeState:
	return _change(amount, mult)

func _change(new_base: float, new_mult: float) -> AttributeState:
	var before := get_next()
	base = new_base
	mult = new_mult
	up_to_date = false
	if get_next() != before:
		parent.battle.events.add(BattleEvent.Type.ATTRIBUTE_CHANGED, null, parent, get_next() - before,
			get_next(), id % Defines.ATTRIBUTE.size())
	return self

func _to_string() -> String:
	return("Attribute: " + str(id))
