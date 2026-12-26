extends CmdEvent
class_name CmdCast

var caster: FighterState

func _init(_caster: FighterState, _tags: Array = []) -> void:
	type = Defines.CMD_EVENT_TYPE.Cast
	fighter_trigger = _caster
	caster = _caster
	tags = _tags
