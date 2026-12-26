extends Skill
class_name GeneratorSkill

## Base class for the skills that earn mana. Subclasses listen to battle events like any
## other skill and call generate(). Only the active fighter in the relay actually gains it

## the attribute that makes this generator better. ManaPairing uses it to avoid clean pairs
@export var stat: Defines.PERKATT

func generate(amount: float) -> void:
	owner.battle.mana_handler.gain_mana(owner, amount)
