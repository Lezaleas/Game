extends Resource
class_name Critter

## A creature. The fighter that has it gets its stats, looks and mana pair, and its skills are a
## column of the skill grid

@export var id: String
@export var skills: Array[Skill] = [null,null,null,null] # one per slot, empty slots are null
@export var attributes: = [0,0,0,0, 1,1,1,1,1,1,1,]
@export var sprite: SpriteFrames

## returns the creature the player gets by catching an enemy
static func from_enemy(enemy: EnemyData) -> Critter:
	var critter := Critter.new()
	critter.id = enemy.id
	critter.skills = enemy.skills.duplicate()
	critter.sprite = enemy.sprite
	for x in range(4): # hardcoded stats size
		critter.attributes[x] = enemy.attributes_base[x] / 2
	return critter

## returns the skill on a slot, or null if the creature has none there
func get_skill(slot: int) -> Skill:
	return skills[slot] if slot >= 0 and slot < skills.size() else null

func _to_string() -> String:
	return "critter: " + id
