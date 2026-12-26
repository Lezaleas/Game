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

func _init(_parent: FighterState) -> void:
	parent = _parent

func total() -> float:
	return regular + undecayable

func is_full() -> bool:
	return total() >= Defines.MANA_ULTIMATE_COST

func decay(amount: float) -> void:
	regular = maxf(0.0, regular - amount)

## empties the bar and returns the mana that was left above the cost
func spend() -> float:
	var overfill := maxf(0.0, total() - Defines.MANA_ULTIMATE_COST)
	regular = 0.0
	undecayable = 0.0
	return overfill

func _to_string() -> String:
	return "Mana: %d + %d" % [regular, undecayable]
