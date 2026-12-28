extends Resource
class_name BuffsState

var owner: FighterState
var buffs: Dictionary[Defines.BUFF, BuffState] = {}

func _init(_owner: FighterState) -> void:
	owner = _owner

func apply_buff(buff_data: Buff, amount: float, applier: FighterState = null) -> void:
	var id = buff_data.id
	#region Buff Event
	var buff_event = CmdApplyBuff.new(applier, owner, buff_data, amount)
	buff_event = owner.battle.resolve(buff_event)
	if buff_event.is_cancelled: return
	amount = buff_event.amount
	#endregion
	if not buffs.has(id):
		buffs[id] = BuffState.new(buff_data, owner)
	
	if buffs[id].add_amount(amount, applier):
		owner.battle.events.add(BattleEvent.Type.BUFF_STARTED, applier, owner,
			buffs[id].remaining_turns, buffs[id].stacks, id)

func tick_all() -> void:
	for id in buffs:
		buffs[id].tick()

func get_buff_state(id: Defines.BUFF) -> BuffState:
	return buffs.get(id)

## true while a buff has effect. With an applier, only if it's the last one that made it start
func has(id: Defines.BUFF, applier: FighterState = null) -> bool:
	return buffs.has(id) and buffs[id].is_active() and (not applier or buffs[id].applier == applier)

func remove(id: Defines.BUFF) -> void:
	if has(id):
		buffs[id].end()

func _to_string() -> String:
	return "Buffs: " + str(buffs)
