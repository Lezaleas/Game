extends PanelContainer
class_name EnemyRow

## An enemy of a level, with its skills. The player can catch it by beating the level

signal hovered(enemy: EnemyData)

var enemy: EnemyData

func _ready() -> void:
	mouse_entered.connect(func(): hovered.emit(enemy))

func display(_enemy: EnemyData) -> void:
	enemy = _enemy
	%NameLabel.text = enemy.id
	%NewLabel.visible = not RunManager.critters.any(func(critter): return critter.id == enemy.id)
	var skills := enemy.skills.filter(func(skill): return skill != null)
	%SkillsLabel.text = ", ".join(skills.map(func(skill): return skill.skill_name)) if skills else "No skills"
	if enemy.sprite and enemy.sprite.get_frame_count("default") > 0:
		%Portrait.texture = enemy.sprite.get_frame_texture("default", 0)

## the enemy that the panel on the right shows has a lighter box
func set_shown(shown: bool) -> void:
	%Highlight.visible = shown
