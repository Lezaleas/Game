extends Control
class_name AbilityInfoPanel

#@onready var icon: TextureRect = %Icon
@onready var name_label: Label = %NameLabel
@onready var description: RichTextLabel = %DescriptionLabel

var _hero: HeroState

func _ready() -> void:
	EventBus.subscribe("skill_hovered", self, "show_skill")

func show_skill(skill: Skill) -> void:
	name_label.text = skill.skill_name
	description.text = skill.description
	var generator := SkillGrid.get_generator(_hero)
	if not generator.can_go_with(skill):
		description.text += "\n\nThis fighter can't use it, because it can't go with its generator, %s" % generator.skill_name

## shows the generator and ultimate of a fighter at the bottom of the panel
func show_mana_pair(hero: HeroState) -> void:
	_hero = hero
	%ManaTitleLabel.text = "Fighter %d mana" % hero.id
	%ManaLabel.text = ManaPairing.describe(hero.critter)

func clear() -> void:
	name_label.text = ""
	description.clear()
