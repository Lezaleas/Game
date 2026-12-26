extends RefCounted
class_name BattleHandler

## Base class for the parts of a battle that run its rules

var battle: Battle:
	get: return _battle.get_ref()
var _battle: WeakRef

func _init(_owner: Battle) -> void:
	_battle = weakref(_owner)
