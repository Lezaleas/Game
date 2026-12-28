extends Resource
class_name Buff

@export var id: Defines.BUFF
@export var display_name: String
@export var description: String # what it does to who has it
@export var icon: Texture2D
@export var tint := Color.WHITE # of the fighter that has it, on the field
@export var ring := Color.TRANSPARENT # around it
@export var is_debuff: bool = true
@export var trigger_threshold: float = Defines.BUFF_TRIGGER
@export var duration_turns: int = Defines.BUFF_DURATION
@export var apply_immediately: bool = false # False: progress logic. True: stack logic.

## the data of some buffs, by their id in Defines.BUFF
static func get_all(ids: Dictionary[int, int]) -> Array[Buff]:
	var found: Array[Buff] = []
	if not ids.is_empty():
		found.assign(Utils.get_entries(Defines.buffs).filter(func(buff): return buff.id in ids))
	return found

func _to_string() -> String:
	return display_name
