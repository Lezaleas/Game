extends PanelContainer
class_name PickedSkill

## The skill that a fighter takes to battle from a slot, with the creature it comes from

@export var slot: int

var _skill: Skill

func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)

func display(hero: HeroState) -> void:
	_skill = SkillGrid.get_slot_skill(hero, slot)
	%Portrait.visible = _skill != null
	%NameLabel.visible = _skill != null
	%EmptyLabel.visible = _skill == null
	if _skill:
		%NameLabel.text = _skill.skill_name
		%Portrait.texture = RunManager.heroes[hero.picks.find(slot)].critter.get_portrait()

func _on_mouse_entered() -> void:
	if _skill:
		EventBus.emit("skill_hovered", _skill)
