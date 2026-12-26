extends PanelContainer
class_name CritterInfoPanel

@onready var name_label: Label = %NameLabel
@onready var attributes_label: Label = %AttributesLabel
@onready var mana_label: Label = %ManaLabel
@onready var skills_label: Label = %SkillsLabel

func display_critter(critter: Critter) -> void:
	if not critter:
		return
	name_label.text = "Critter: " + str(critter.id)
	attributes_label.text = "Attributes: " + str(critter.attributes)
	mana_label.text = ManaPairing.describe(critter.id)
	skills_label.text = _list_skills(critter.skills)

func display_fighter(fighter: HeroState) -> void:
	if not fighter:
		return
	name_label.text = "Fighter: " + str(fighter.id)
	attributes_label.text = "Base Attributes: " + str(fighter.get_base_attributes())
	mana_label.text = ManaPairing.describe(fighter.critter.id)
	skills_label.text = _list_skills(SkillGrid.get_skills(fighter))

func _list_skills(skills: Array[Skill]) -> String:
	var text = "Skills:\n"
	for skill in skills:
		if skill:
			text += "- " + skill.skill_name + "\n"
	return text

func clear() -> void:
	name_label.text = "Hover an item to see details"
	attributes_label.text = ""
	mana_label.text = ""
	skills_label.text = ""
