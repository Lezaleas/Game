extends CmdEvent
class_name CmdDealDmg

var damage: float
var fighter: FighterState
var target: FighterState # who got it

func _init(_fighter: FighterState, _target: FighterState, _damage: float, _tags: Array = []) -> void:
	type = Defines.CMD_EVENT_TYPE.DealDmg
	fighter_trigger = _fighter
	fighter = _fighter
	target = _target
	damage = _damage
	tags = _tags
