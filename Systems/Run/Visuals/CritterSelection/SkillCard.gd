extends PanelContainer
class_name SkillCard

## A box with the name of a skill, its kind and what it does

func show_skill(skill: Skill, kind: String) -> void:
	%KindLabel.text = kind
	%NameLabel.text = skill.skill_name
	# some descriptions already start with the name
	%DescriptionLabel.text = skill.description.trim_prefix(skill.skill_name + ": ")
