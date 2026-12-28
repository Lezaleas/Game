extends Resource
class_name BattleSetup

## Everything that decides how a battle goes: both teams, the stage and the seed. The same setup always
## gives the same battle. A battle never looks at the run, so whatever it needs from it goes here

@export var fighters: Array[FighterSetup] = [] # the four of the blue team, and then the four of the red one
@export var stage: int = 0 # sets how fast mana decays
@export var rng_seed: int
## only to measure how much each thing helps to win (see BattleRematch), never in the battles of the game
var push_advantage := 0.0 # how much harder the blue team pushes. 0.1 is 10%, and if it's negative it's the red team
var push_luck := 0.0 # each attack pushes up to this much more or less. 0.1 is 10%

## a copy with its own lists. Two threads can't use the same ones, not even to save them: Godot may move a list
## while it saves it
func copy() -> BattleSetup:
	var copied := duplicate() as BattleSetup
	copied.fighters = []
	for fighter in fighters:
		copied.fighters.append(fighter.copy())
	copied.push_advantage = push_advantage
	copied.push_luck = push_luck
	return copied

## the skills of a battle have an id, which the log uses. They go in this order: the skills of every
## fighter, and then the generator and the ultimate of every fighter
func get_skill_id(fighter: int, place: int) -> int:
	for x in fighter:
		place += fighters[x].skills.size()
	return place

func get_generator_id(fighter: int) -> int:
	return get_skill_id(fighters.size(), fighter * 2)

func get_ultimate_id(fighter: int) -> int:
	return get_generator_id(fighter) + 1

func get_skill(id: int) -> Skill:
	for fighter in fighters:
		if id < fighter.skills.size():
			return fighter.skills[id]
		id -= fighter.skills.size()
	return fighters[id / 2].generator if id % 2 == 0 else fighters[id / 2].ultimate

## the fighter that has a skill
func get_skill_owner(id: int) -> int:
	for x in fighters.size():
		if id < fighters[x].skills.size():
			return x
		id -= fighters[x].skills.size()
	return id / 2

## a battle between a team and the enemies of a level. Some levels bring their own team for the player
static func from_level(level: LevelData, team: Array[HeroState], run_seed: int, _rng_seed: int = randi()) -> BattleSetup:
	var heroes := level.player_team if level.player_team else team
	var setup := BattleSetup.new()
	for hero in heroes:
		setup.fighters.append(FighterSetup.from_hero(hero, heroes, run_seed))
	for enemy in level.get_enemies():
		setup.fighters.append(FighterSetup.from_enemy(enemy, run_seed))
	setup.stage = level.stage
	setup.rng_seed = _rng_seed
	return setup
