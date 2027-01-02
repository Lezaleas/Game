extends Resource
class_name Critter

## A creature. The fighter that has it gets its stats, looks and mana pair, and its skills are a
## column of the skill grid

@export var id: String
@export var skills: Array[Skill] = [null,null,null,null] # one per slot, empty slots are null
@export var attributes: = Defines.CRITTER_ATTRIBUTES
@export var sprite: SpriteFrames

## returns the creature the player gets by catching an enemy. It keeps the stats of the enemy
static func from_enemy(enemy: EnemyData) -> Critter:
	var critter := Critter.new()
	critter.id = enemy.id
	critter.skills = enemy.skills.duplicate()
	critter.sprite = enemy.sprite
	critter.attributes = Defines.CRITTER_ATTRIBUTES.duplicate()
	for x in Defines.MAIN_ATTRIBUTES:
		critter.attributes[x] = enemy.attributes_base[x]
	return critter

## returns the skill on a slot, or null if the creature has none there
func get_skill(slot: int) -> Skill:
	return skills[slot] if slot >= 0 and slot < skills.size() else null

## returns a picture of the creature, or null if it has none
func get_portrait() -> Texture2D:
	return sprite.get_frame_texture("default", 0) if sprite and sprite.get_frame_count("default") > 0 else null

func _to_string() -> String:
	return "critter: " + id
