extends Resource
class_name FighterSetup

## A fighter before the battle starts. The battle doesn't change it

@export var creature_id: String = ""
@export var attributes_base: Array = []
@export var attributes_mult: Array = []
@export var skills: Array[Skill] = []
@export var generator: GeneratorSkill
@export var ultimate: UltimateSkill
@export var sprite: SpriteFrames
var enemy: EnemyData # the enemy it comes from, which can be caught. The fighters of the player have none

## the skills of a fighter depend on the creatures of its whole team
static func from_hero(hero: HeroState, team: Array[HeroState], run_seed: int) -> FighterSetup:
	var setup := FighterSetup.new()
	var base := hero.get_base_attributes()
	var equipment := hero.get_equip_attributes()
	for x in range(Defines.ATTRIBUTE.size()):
		setup.attributes_base.append(base[x] + equipment[x])
	setup.attributes_mult = hero.attributes_mult.duplicate()
	setup.skills.assign(SkillGrid.get_skills(hero, team, run_seed) + hero.passives)
	setup.sprite = hero.critter.sprite
	setup.set_creature(hero.critter.id, hero.critter.skills, run_seed)
	return setup

static func from_enemy(_enemy: EnemyData, run_seed: int) -> FighterSetup:
	var setup := FighterSetup.new()
	setup.attributes_base = _enemy.get_battle_attributes()
	setup.attributes_mult = _enemy.attributes_mult.duplicate()
	setup.skills.assign((_enemy.skills + _enemy.passives).filter(func(skill): return skill != null))
	setup.sprite = _enemy.sprite
	setup.enemy = _enemy
	setup.set_creature(_enemy.id, _enemy.skills, run_seed)
	return setup

## the creature decides the generator and the ultimate, which are the same for the whole run
func set_creature(id: String, creature_skills: Array[Skill], run_seed: int) -> void:
	creature_id = id
	var pair := ManaPairing.get_pair(id, creature_skills, run_seed)
	generator = pair[0]
	ultimate = pair[1]

## a copy with its own lists
func copy() -> FighterSetup:
	var copied := duplicate() as FighterSetup
	copied.attributes_base = attributes_base.duplicate()
	copied.attributes_mult = attributes_mult.duplicate()
	copied.skills = skills.duplicate()
	copied.enemy = enemy
	return copied
