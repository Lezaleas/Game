extends PanelContainer
class_name AbilityInfoPanel

## What the skill under the mouse does, and if the fighter that is picking skills can't use it

@onready var name_label: Label = %NameLabel
@onready var description: RichTextLabel = %DescriptionLabel

var _hero: HeroState
var _skill: Skill

func _ready() -> void:
	EventBus.subscribe("skill_hovered", self, "show_skill")

## changes the fighter that is picking skills
func set_hero(hero: HeroState) -> void:
	_hero = hero
	if _skill:
		show_skill(_skill)

func show_skill(skill: Skill) -> void:
	_skill = skill
	%Hint.hide()
	%Details.show()
	name_label.text = skill.skill_name
	description.text = skill.get_text()
	var generator := SkillGrid.get_generator(_hero)
	if not generator.can_go_with(skill):
		description.text += "\n\nThis fighter can't use it, because it can't go with its generator, %s" % generator.skill_name
