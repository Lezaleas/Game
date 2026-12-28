extends CmdEvent
class_name CmdOvertake

## A fighter is now ahead of an ally that was ahead of it. See OvertakeHandler

var fighter: FighterState
var overtaken: FighterState

func _init(_fighter: FighterState, _overtaken: FighterState) -> void:
	type = Defines.CMD_EVENT_TYPE.Overtake
	fighter_trigger = _fighter
	fighter = _fighter
	overtaken = _overtaken
