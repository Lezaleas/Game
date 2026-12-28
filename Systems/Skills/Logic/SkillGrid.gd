extends RefCounted
class_name SkillGrid

## The rules for picking skills between battles. The creatures of the team form a grid: a column
## per fighter, with the skills of its creature, and a row per slot. A fighter can use one skill
## per column, one per row, never the same skill twice, and none of the ones that can't go with the
## generator of its creature.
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

## returns the generation skill of a fighter
static func get_generator(hero: HeroState, run_seed := RunManager.run_seed) -> GeneratorSkill:
	return ManaPairing.get_pair(hero.critter.id, hero.critter.skills, run_seed)[0]

## returns the skill a fighter picked on a column, or null if there is none
static func get_pick(hero: HeroState, column: int, team := RunManager.heroes, run_seed := RunManager.run_seed) -> Skill:
	var options := get_options(hero, column, hero.picks[column], team).filter(get_generator(hero, run_seed).can_go_with)
	for skill in options:
		if skill.skill_name == hero.item_skill:
			return skill
	return options[0] if options else null

## returns the skill a fighter takes to battle from a slot, or null if there is none
static func get_slot_skill(hero: HeroState, slot: int, team := RunManager.heroes, run_seed := RunManager.run_seed) -> Skill:
	var column := hero.picks.find(slot)
	return get_pick(hero, column, team, run_seed) if column != NONE else null

## returns the skills a fighter takes to battle: its picks from the first slot to the last, and
## then the ones that don't come from the grid
static func get_skills(hero: HeroState, team := RunManager.heroes, run_seed := RunManager.run_seed) -> Array[Skill]:
	var skills: Array[Skill] = []
	for slot in range(Defines.SKILL_SLOTS):
		var skill := get_slot_skill(hero, slot, team, run_seed)
		if skill: # a saved run can have picks from before the skill became exclusive
			skills.append(skill)
	skills.append_array(hero.granted_skills)
	return skills

static func is_picked(hero: HeroState, column: int, slot: int, skill: Skill) -> bool:
	return hero.picks[column] == slot and _is_same(get_pick(hero, column), skill)

## picks a skill in place of the picks it clashes with, or removes the pick if it was already on. Does
## nothing if the skill can't go with the generator
static func toggle_pick(hero: HeroState, column: int, slot: int, skill: Skill) -> void:
	if not get_generator(hero).can_go_with(skill):
		return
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
## follow them. If not, the picks on the old creature move to the same slot of the new one. The
## picks that can't go with the generator of the new creature are removed
static func give_critter(hero: HeroState, critter: Critter) -> void:
	for other in RunManager.heroes:
		if other.critter == critter:
			_trade_critters(hero, other)
			return
	hero.critter = critter
	for other in RunManager.heroes:
		check_pick(other, hero.id)
	_check_picks(hero)

## call it after the skills of a column change. Removes the pick if its slot has no skill now, or
## if the fighter can't have that skill or already has it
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
	_check_picks(a)
	_check_picks(b)

static func _check_picks(hero: HeroState) -> void:
	for column in range(hero.picks.size()):
		check_pick(hero, column)

static func _is_same(a: Skill, b: Skill) -> bool:
	return a and b and a.skill_name == b.skill_name
