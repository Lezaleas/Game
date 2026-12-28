extends PanelContainer
class_name FighterInfoPanel

## The fighter that is picking skills: its creature, its stats, the skills it takes to battle and its
## generator and ultimate

func display(hero: HeroState) -> void:
	%Portrait.texture = hero.critter.get_portrait()
	%NameLabel.text = hero.critter.id
	%FighterLabel.text = Defines.Visuals.FIGHTER_NAMES[hero.id]
	%Attributes.show_values(hero.get_attributes())
	for picked: PickedSkill in %Skills.get_children():
		picked.display(hero)
	var pair := ManaPairing.get_pair(hero.critter.id, hero.critter.skills, RunManager.run_seed)
	%GeneratorCard.show_skill(pair[0], "Generator")
	%UltimateCard.show_skill(pair[1], "Ultimate")
