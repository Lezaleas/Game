@tool
extends Resource
class_name EnemyData

@export var id: String
@export var skills: Array[Skill] = [null,null,null,null]
@export var passives: Array[Skill] = [null,null,null,null]
@export var attributes_base = Defines.ENEMY_ATTRIBUTES.duplicate()
@export var attributes_mult = [1,1,1,1, 1,1,1,1,1,1,1]
@export var strength: float = 1.0 # multiplies its attributes in battle, but not the ones that the player gets by catching it
@export var sprite: SpriteFrames:
	set(value):
		sprite = value
		_update_icon()

@export var icon : Texture2D
@export var role: Defines.ENEMY_ROLES = Defines.ENEMY_ROLES.SP

func get_battle_attributes() -> Array:
	return attributes_base.map(func(value): return roundi(value * strength))

## returns the same enemy with another strength
func with_strength(new_strength: float) -> EnemyData:
	var enemy: EnemyData = duplicate()
	enemy.strength = new_strength
	return enemy

func _update_icon():
	if sprite == null:
		return

	if not sprite.has_animation("default"):
		return

	var anim = "default"

	if sprite.get_frame_count(anim) == 0:
		return

	icon = sprite.get_frame_texture(anim, 0)
