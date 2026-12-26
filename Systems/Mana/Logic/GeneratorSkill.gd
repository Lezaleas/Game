extends Skill
class_name GeneratorSkill

## Base class for the skills that earn mana. Subclasses listen to battle events like any
## other skill and call generate(). Only the active fighter in the relay actually gains it

## the attribute that makes this generator better. ManaPairing uses it to avoid clean pairs
@export var stat: Defines.PERKATT
## the skills that are too strong together with this generator. A fighter that has it can't use them
@export var exclusive_skills: Array[Skill] = []

func generate(amount: float) -> void:
	owner.battle.mana_handler.gain_mana(owner, amount)

func can_go_with(skill: Skill) -> bool:
	return not exclusive_skills.any(func(exclusive): return exclusive.skill_name == skill.skill_name)

func get_text() -> String:
	if exclusive_skills.is_empty():
		return super()
	return "%s. Can't go with %s" % [super(), ", ".join(exclusive_skills.map(func(skill): return skill.skill_name))]
