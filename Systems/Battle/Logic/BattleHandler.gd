extends RefCounted
class_name BattleHandler

## Base class for the parts of a battle that run its rules

## a weak reference, because the battle already points at its parts. Following it is slow, so there's a straight way
## to what they use all the time
var battle: Battle:
	get: return _battle.get_ref()
var setup: BattleSetup
var state: BattleState
var skills: SkillsState
var events: BattleLog
var rng: RandomNumberGenerator
var _battle: WeakRef

func _init(_owner: Battle) -> void:
	_battle = weakref(_owner)
	setup = _owner.setup
	state = _owner.state
	skills = state.skills
	events = _owner.events
	rng = _owner.rng
