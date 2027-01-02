@icon("res://Assets/Sprites/Common/ElementalIcons/Red.tres")
extends Resource
class_name Skill

@export var skill_name: String
## what it does. {power} is changed to the value of power, and {power%} to the same as a percentage. It works with
## any other number of the skill too
@export_multiline var description: String
@export var power: float = 0.0
## smaller goes first. The skills that limit a hit, like Block, go after the ones that make it stronger
@export var order: int = 0
@export var mana_cost:int = 0
## what the number next to it in the panels of the battle is about
@export var number_shown := SkillStats.Kind.AUTOMATIC
var show_to_player: bool = true
var owner: FighterState
var id: int # its place among all the skills of the battle
var element: int = 0
static var _numbers := RegEx.create_from_string("{(?<name>\\w+)(?<percent>%?)}") # in the description

func _to_string():
	return (skill_name)

## what the skill does, with its numbers
func get_description() -> String:
	# some descriptions already start with the name
	var text := description.trim_prefix(skill_name + ": ")
	for place in _numbers.search_all(text):
		var number: float = get(place.get_string("name"))
		var percent := place.get_string("percent")
		text = text.replace(place.get_string(), String.num(number * 100.0 if percent else number, 2).trim_suffix(".0") + percent)
	return text

## what the screens say about the skill when choosing it
func get_text() -> String:
	return get_description()

## writes down what the skill did. Call it every time it does something. The values go where the text has a %s, and they
## are only put in it if somebody is going to read it, because that's slow
func entry(text: String, ...values: Array) -> void:
	if owner.events.recording:
		owner.events.add(BattleEvent.Type.SKILL_TRIGGERED, owner, null, 0.0, 0.0, 0, text % values if values else text)
