extends CmdEvent
class_name CmdReceiveDmg

var damage: float
var potency: float # the base damage of the attack: how strong it was before spirit, wisdom and skills. 1 is a normal one
var fighter: FighterState
var attacker: FighterState

func _init(_fighter: FighterState, _attacker: FighterState, _damage: float, _potency: float, _tags: Array = []) -> void:
	type = Defines.CMD_EVENT_TYPE.ReceiveDmg
	fighter_trigger = _fighter
	fighter = _fighter
	attacker = _attacker
	damage = _damage
	potency = _potency
	tags = _tags
