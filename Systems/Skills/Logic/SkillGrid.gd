extends RefCounted
class_name SkillGrid

## The rules for picking skills between battles. The creatures of the team form a grid: a column
## per fighter, with the skills of its creature, and a row per slot. A fighter can use one skill
## per column, one per row, and never the same skill twice.
##
## Fighters only store the slot they picked on each column. This is the only script that knows
## the rules, so anything that shows skills or changes picks or creatures goes through it

const NONE := -1

## returns the skills a fighter can pick on a cell of the grid. Items with skills replace the
## skills of the creature wearing them, but only for its own fighter. The grid is the one of the run's
## team, unless you give another
static func get_options(hero: HeroState, column: int, slot: int, team := RunManager.heroes) -> Array[Skill]:
	var options: Array[Skill] = []
	var skill := team[column].critter.get_skill(slot)
	if not skill:
		return options
	if column == hero.id:
		options = hero.get_item_skills()
	if options.is_empty():
		options.append(skill)
	return options

## returns the skill a fighter picked on a column, or null if there is none
static func get_pick(hero: HeroState, column: int, team := RunManager.heroes) -> Skill:
	var options := get_options(hero, column, hero.picks[column], team)
	for skill in options:
		if skill.skill_name == hero.item_skill:
			return skill
	return options[0] if options else null

## returns the skills a fighter takes to battle: its picks from the first slot to the last, and
## then the ones that don't come from the grid
static func get_skills(hero: HeroState, team := RunManager.heroes) -> Array[Skill]:
	var skills: Array[Skill] = []
	for slot in range(Defines.SKILL_SLOTS):
		var column := hero.picks.find(slot)
		if column != NONE:
			skills.append(get_pick(hero, column, team))
	skills.append_array(hero.granted_skills)
	return skills

static func is_picked(hero: HeroState, column: int, slot: int, skill: Skill) -> bool:
	return hero.picks[column] == slot and _is_same(get_pick(hero, column), skill)

## picks a skill in place of the picks it clashes with, or removes the pick if it was already on
static func toggle_pick(hero: HeroState, column: int, slot: int, skill: Skill) -> void:
	if is_picked(hero, column, slot, skill):
		hero.picks[column] = NONE
		return
	for other in range(hero.picks.size()):
		if hero.picks[other] == slot or _is_same(get_pick(hero, other), skill):
			hero.picks[other] = NONE
	hero.picks[column] = slot
	if column == hero.id:
		hero.item_skill = skill.skill_name # in case it wears several items with skills

## gives a creature to a fighter. If another fighter has it, the two trade creatures and all picks
## follow them. If not, the picks on the old creature move to the same slot of the new one
static func give_critter(hero: HeroState, critter: Critter) -> void:
	for other in RunManager.heroes:
		if other.critter == critter:
			_trade_critters(hero, other)
			return
	hero.critter = critter
	for other in RunManager.heroes:
		check_pick(other, hero.id)

## call it after the skills of a column change. Removes the pick if its slot has no skill now, or
## if the fighter already has that skill
static func check_pick(hero: HeroState, column: int) -> void:
	var skill := get_pick(hero, column)
	for other in range(hero.picks.size()):
		if other != column and _is_same(get_pick(hero, other), skill):
			skill = null
	if not skill:
		hero.picks[column] = NONE

static func _trade_critters(a: HeroState, b: HeroState) -> void:
	var critter := a.critter
	a.critter = b.critter
	b.critter = critter
	for hero in RunManager.heroes:
		var pick := hero.picks[a.id]
		hero.picks[a.id] = hero.picks[b.id]
		hero.picks[b.id] = pick
	# items with skills now replace the skills of another creature
	check_pick(a, b.id)
	check_pick(a, a.id)
	check_pick(b, a.id)
	check_pick(b, b.id)

static func _is_same(a: Skill, b: Skill) -> bool:
	return a and b and a.skill_name == b.skill_name
