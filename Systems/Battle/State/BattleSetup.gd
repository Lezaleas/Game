extends RefCounted
class_name BattleSetup

## Everything that decides how a battle goes: both teams, the stage and the seed. The same setup always
## gives the same battle. A battle never looks at the run, so whatever it needs from it goes here

var fighters: Array[FighterSetup] = [] # the four of the blue team, and then the four of the red one
var stage: int = 0 # sets how fast mana decays
var rng_seed: int

## a battle between a team and the enemies of a level. Some levels bring their own team for the player
static func from_level(level: LevelData, team: Array[HeroState], run_seed: int, _rng_seed: int = randi()) -> BattleSetup:
	var heroes := level.player_team if level.player_team else team
	var setup := BattleSetup.new()
	for hero in heroes:
		setup.fighters.append(FighterSetup.from_hero(hero, heroes, run_seed))
	for enemy in [level.enemy0, level.enemy1, level.enemy2, level.enemy3]:
		setup.fighters.append(FighterSetup.from_enemy(enemy, run_seed))
	setup.stage = level.stage
	setup.rng_seed = _rng_seed
	return setup
