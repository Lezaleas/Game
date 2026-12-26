extends Resource
class_name CmdEvent

var type: Defines.CMD_EVENT_TYPE
var is_cancelled: bool = false
var fighter_trigger: FighterState	# fighter that triggered the skill
var tags: Array = []
var changes: Array[Change] = [] # what the skills did to its numbers. Only when the log is recording

## what a skill did to one of the numbers of an event
class Change:
	var skill: int # its id, or BattleEvent.NONE if it was the rules, like with a critical
	var number: int # its place in get_numbers()
	var amount: float

	func _init(_skill: int, _amount: float, _number: int = 0) -> void:
		skill = _skill
		amount = _amount
		number = _number

## the numbers that skills change and that the log explains. Events without any don't need this
func get_numbers() -> Array[float]:
	return []

## called after each skill, with the numbers from before it
func add_changes(skill: int, before: Array[float]) -> void:
	var after := get_numbers()
	for x in after.size():
		if after[x] != before[x]:
			changes.append(Change.new(skill, after[x] - before[x], x))

func _to_string():
	return ("CmdEvent: " + str(type))

# the parent class for all events. events are used as a data pack you can pass to the skill handler
# so it can alter it as needed and return it to the logical pipeline
