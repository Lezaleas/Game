extends RefCounted
class_name BattleLog

## Everything that happened in a battle, in order. The rules write it and never read it. With the start
## of the battle, it's enough to know how everything was at any moment (see BattleMoment)

var events: Array[BattleEvent] = []
var start: BattleMoment # before the first turn
var turn: int = 0
var skill: int = BattleEvent.NONE # the skill acting now
## can be turned off for battles where only the result matters
var recording := true

var _causes: Array[int] = []

func start_turn(number: int) -> void:
	turn = number
	add(BattleEvent.Type.TURN_STARTED)

## writes an event and returns its id. See BattleEvent.Type for what each value is
func add(type: BattleEvent.Type, source: FighterState = null, target: FighterState = null,
		amount: float = 0.0, after: float = 0.0, extra: int = 0, text: String = "") -> int:
	if not recording: return BattleEvent.NONE
	var event := BattleEvent.new()
	event.id = events.size()
	event.cause = _causes.back() if _causes else BattleEvent.NONE
	event.turn = turn
	event.type = type
	event.source = source.id if source else BattleEvent.NONE
	event.target = target.id if target else BattleEvent.NONE
	event.skill = skill
	event.amount = amount
	event.after = after
	event.extra = extra
	event.text = text
	events.append(event)
	return event.id

## writes what each skill changed of something, as done by that skill
func add_changes(type: BattleEvent.Type, changes: Array, target: FighterState,
		scale: float = 1.0, extra: int = 0) -> void:
	var acting := skill
	for change: CmdEvent.Change in changes:
		skill = change.skill
		add(type, null, target, change.amount * scale, 0.0, extra)
	skill = acting

## makes an event the cause of the ones that are added until close() is called
func open(event_id: int) -> void:
	_causes.append(event_id)

func close() -> void:
	_causes.pop_back()

## returns what an event caused directly, in order
func get_results(event: BattleEvent) -> Array[BattleEvent]:
	var results: Array[BattleEvent] = []
	for id in range(event.id + 1, events.size()):
		if events[id].cause < event.id: # everything it caused comes right after it
			break
		if events[id].cause == event.id:
			results.append(events[id])
	return results
