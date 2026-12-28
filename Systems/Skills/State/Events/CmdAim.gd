extends CmdEvent
class_name CmdAim

## An attack with a single target is about to start, and skills can change who gets it

var caster: FighterState
var target: FighterState

func _init(_caster: FighterState, _target: FighterState) -> void:
	type = Defines.CMD_EVENT_TYPE.Aim
	fighter_trigger = _caster
	caster = _caster
	target = _target
