extends UltimateSkill
class_name Slingshot

# overtaking an ally makes the next attack stronger. It adds up until the attack

var _stored: float = 0.0
var _boost: float = 0.0 # of the attack that is being cast now

func SelfOvertake(command: CmdOvertake) -> CmdOvertake:
	if is_active():
		_stored += strength()
		entry("overtakes %s, so its next attack will deal %d%% more damage" % [command.overtaken, _stored * 100])
	return command

func SelfCast(command: CmdCast) -> CmdCast:
	_boost = _stored
	_stored = 0.0
	return command

func SelfAttack(command: CmdAttack) -> CmdAttack:
	command.damage *= 1.0 + _boost
	return command
