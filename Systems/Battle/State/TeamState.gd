extends Resource
class_name TeamState

var id: int
var parent: BattleState
var fighters: Array[FighterState] = []
var relay: RelayState
## blue side is 1, red side is -1
var direction: int

func setup() -> void:
	relay = RelayState.new(self)
	if id == 0:
		direction = 1
	elif id == 1:
		direction = -1

## returns the fighter closest to the enemy side
func get_front_fighter() -> FighterState:
	return _get_farthest_fighter(direction)

## returns the fighter farthest from the enemy side
func get_back_fighter() -> FighterState:
	return _get_farthest_fighter(-direction)

## the one that is farthest to the right, or to the left with -1
func _get_farthest_fighter(side: int) -> FighterState:
	var farthest := fighters[0]
	var place := farthest.position_x
	for fighter in fighters:
		if (fighter.position_x - place) * side > 0.0:
			farthest = fighter
			place = fighter.position_x
	return farthest

func _to_string() -> String:
	return("Team: " + str(id))
