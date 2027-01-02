extends Resource
class_name RelayState

## Tracks whose turn it is to earn mana in a team. Goes 1-2-3-4-1-2-3-4

var parent: TeamState
var active_index: int = 0
## turns the active fighter has been trying to fill the bar
var turns_active: int = 0
## turns until the ultimate being cast ends. Nobody in the team is active until then
var cast_turns_left: int = 0

func _init(_parent: TeamState) -> void:
	parent = _parent

func is_casting() -> bool:
	return cast_turns_left > 0

## the fighter who can earn mana, or null during a cast time
func get_active() -> FighterState:
	return null if cast_turns_left > 0 else parent.fighters[active_index]

func get_next() -> FighterState:
	return parent.fighters[(active_index + 1) % parent.fighters.size()]

## the fighter who gets the mana given by enemy casts
func get_receiver() -> FighterState:
	return get_next() if is_casting() else get_active()

func advance(out_of_time := false) -> void:
	var last := get_active() if out_of_time else null
	active_index = (active_index + 1) % parent.fighters.size()
	turns_active = 0
	parent.parent.battle.events.add(BattleEvent.Type.RELAY_MOVED, last, get_active())

func _to_string() -> String:
	return "Relay: active %d, casting %s" % [active_index, is_casting()]
