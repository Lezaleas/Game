extends CmdEvent
class_name CmdApplyBuff

var attacker
var defender: FighterState
var buff: Defines.BUFF
var is_debuff: bool
var amount: float

func _init(_attacker, _defender: FighterState, _buff: Buff, _amount: float) -> void:
	type = Defines.CMD_EVENT_TYPE.ApplyBuff
	fighter_trigger = _attacker
	attacker = _attacker
	defender = _defender
	buff = _buff.id
	is_debuff = _buff.is_debuff
	amount = _amount
