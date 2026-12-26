extends Resource
class_name BuffState

var data: Buff
var parent: FighterState

var progress: float = 0.0
var stacks: int = 0
var remaining_turns: int = 0

func _init(_data: Buff, _parent: FighterState) -> void:
	data = _data
	parent = _parent

func add_amount(amount: float, _applier: FighterState = null) -> bool:
	# returns true if the buff triggers/refreshes
	if data.apply_immediately:
		stacks += int(amount)
		remaining_turns = data.duration_turns
		return true
	
	progress += amount
	if progress >= data.trigger_threshold:
		progress -= data.trigger_threshold
		remaining_turns = data.duration_turns
		return true
		
	return false

func tick() -> void:
	if data.apply_immediately: return # early exit for buffs that don't tick

	if remaining_turns > 0:
		remaining_turns -= 1
		if remaining_turns == 0:
			clear()
			parent.battle.events.add(BattleEvent.Type.BUFF_ENDED, null, parent, 0.0, 0.0, data.id)

func clear() -> void:
	progress = 0.0
	stacks = 0
	remaining_turns = 0

func is_active() -> bool:
	return remaining_turns > 0

func _to_string() -> String:
	return "%s (%s/%d, S:%s, T:%s)" % [data.display_name, progress, data.trigger_threshold, stacks, remaining_turns]
