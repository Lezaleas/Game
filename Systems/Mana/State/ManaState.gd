extends Resource
class_name ManaState

## A fighter's mana, plus the two skills that earn it and spend it

var parent: FighterState
var generator: GeneratorSkill
var ultimate: UltimateSkill

## Earned by the generator. Decays while the fighter is active
var regular: float = 0.0
## Given by enemy casts. Never decays
var undecayable: float = 0.0

# of the whole battle, for the tools
var earned: float = 0.0 # by the generator
var turns_active: int = 0
var casts: int = 0

func _init(_parent: FighterState) -> void:
	parent = _parent

func total() -> float:
	return regular + undecayable

func is_full() -> bool:
	return regular + undecayable >= Defines.MANA_ULTIMATE_COST

## called by generators. Does nothing unless it's the fighter's turn in the relay
func generate(amount: float) -> void:
	if amount > 0.0 and parent.parent.relay.get_active() == parent:
		earned += amount
		gain(amount)

func gain(amount: float) -> void:
	_set_regular(regular + amount)

func gain_undecayable(amount: float) -> void:
	_set_undecayable(undecayable + amount)

func decay(amount: float) -> void:
	_set_regular(maxf(0.0, regular - amount))

## empties the bar and returns the mana that was left above the cost
func spend() -> float:
	var overfill := maxf(0.0, total() - Defines.MANA_ULTIMATE_COST)
	casts += 1
	_set_regular(0.0)
	_set_undecayable(0.0)
	return overfill

func _set_regular(amount: float) -> void:
	var change := amount - regular
	regular = amount
	if change != 0.0 and parent.events.recording:
		parent.events.add(BattleEvent.Type.MANA_CHANGED, null, parent, change, regular)

func _set_undecayable(amount: float) -> void:
	var change := amount - undecayable
	undecayable = amount
	if change != 0.0:
		parent.events.add(BattleEvent.Type.UNDECAYABLE_MANA_CHANGED, null, parent, change, undecayable)

func _to_string() -> String:
	return "Mana: %d + %d" % [regular, undecayable]
