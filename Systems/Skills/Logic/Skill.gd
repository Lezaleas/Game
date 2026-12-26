@icon("res://Assets/Sprites/Common/ElementalIcons/Red.tres")
extends Resource
class_name Skill

@export var skill_name: String
@export_multiline var description: String
@export var power: float = 0.0
@export var order: int = 0		# smaller goes first
@export var mana_cost:int = 0
## what the number next to it in the panels of the battle is about
@export var number_shown := SkillStats.Kind.AUTOMATIC
var show_to_player: bool = true
var owner: FighterState
var id: int # its place among all the skills of the battle
var element: int = 0

func _to_string():
	return (skill_name)

## what the screens say about the skill
func get_text() -> String:
	# some descriptions already start with the name
	return description.trim_prefix(skill_name + ": ")

## writes down what the skill did. Call it every time it does something
func entry(log_entry: String) -> void:
	owner.battle.events.add(BattleEvent.Type.SKILL_TRIGGERED, owner, null, 0.0, 0.0, 0, log_entry)
