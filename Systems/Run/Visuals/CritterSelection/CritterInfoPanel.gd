extends PanelContainer
class_name CritterInfoPanel

## Everything about the creature or the fighter under the mouse

const SKILL_CARD = preload("res://Systems/Run/Visuals/CritterSelection/SkillCard.tscn")

@export var columns := 2 # of skill cards

func _ready() -> void:
	%Cards.columns = columns
	clear()

func display_critter(critter: Critter) -> void:
	if not critter:
		return
	var users := RunManager.heroes.filter(func(hero): return hero.critter == critter)
	var user := "With the %s" % Defines.Visuals.FIGHTER_NAMES[users[0].id] if users else "Not on your team"
	_display(critter, user, critter.attributes, critter.skills)

func display_fighter(fighter: HeroState) -> void:
	if not fighter:
		return
	_display(fighter.critter, Defines.Visuals.FIGHTER_NAMES[fighter.id], fighter.get_attributes(), SkillGrid.get_skills(fighter))

## the creature that the player gets by catching this enemy
func display_enemy(enemy: EnemyData) -> void:
	var owned := RunManager.critters.filter(func(critter): return critter.id == enemy.id).size()
	var critter := Critter.from_enemy(enemy)
	_display(critter, "If you catch it" + (" (you have %d)" % owned if owned else ""), critter.attributes, critter.skills, false)

## the other attributes are the ones that are the same for every creature
func _display(critter: Critter, user: String, attributes: Array, skills: Array[Skill], with_others := true) -> void:
	%Hint.hide()
	%Details.show()
	%NameLabel.text = critter.id
	%UserLabel.text = user
	%Portrait.texture = critter.get_portrait()
	%Attributes.show_values(attributes, with_others)
	var pair := ManaPairing.get_pair(critter.id, critter.skills, RunManager.run_seed)
	skills = skills.filter(func(skill): return skill != null)
	%NoSkillsLabel.visible = skills.is_empty()
	_show_cards(pair + skills)

## the generator and the ultimate go first
func _show_cards(skills: Array[Skill]) -> void:
	while %Cards.get_child_count() < skills.size():
		%Cards.add_child(SKILL_CARD.instantiate())
	for x in %Cards.get_child_count():
		var card: SkillCard = %Cards.get_child(x)
		card.visible = x < skills.size()
		if card.visible:
			card.show_skill(skills[x], ["Generator", "Ultimate"][x] if x < 2 else "Skill")

func clear() -> void:
	%Hint.show()
	%Details.hide()
