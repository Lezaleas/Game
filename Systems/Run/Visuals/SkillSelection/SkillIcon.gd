extends Button
class_name SkillIcon

## A skill that a fighter can pick. Left click picks it and right click marks it as a favorite.
## It has the portrait of the creature of its column.
## It only shows the result, the rules are in SkillGrid

var hero: HeroState
var column: int
var slot: int
var skill: Skill

func setup(_hero: HeroState, _column: int, _slot: int, _skill: Skill) -> void:
	hero = _hero
	column = _column
	slot = _slot
	skill = _skill
	%SkillNameLabel.text = skill.skill_name
	%Portrait.texture = RunManager.heroes[column].critter.get_portrait()
	disabled = not SkillGrid.get_generator(hero).can_go_with(skill)
	modulate = Defines.Visuals.SKILL_EXCLUSIVE_SHADE if disabled else Color.WHITE
	mouse_entered.connect(_on_mouse_entered)
	EventBus.subscribe("skills_changed", self)
	on_skills_changed(hero)

func on_skills_changed(_changed_hero: HeroState) -> void:
	%Selector.visible = SkillGrid.is_picked(hero, column, slot, skill)
	%Favorite.visible = hero.is_favorite(skill)

func _pressed() -> void:
	SkillGrid.toggle_pick(hero, column, slot, skill)
	EventBus.emit("skills_changed", hero)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		hero.toggle_favorite(skill)
		EventBus.emit("skills_changed", hero)

func _on_mouse_entered() -> void:
	EventBus.emit("skill_hovered", skill)
