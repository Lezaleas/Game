extends RefCounted
class_name TestBattles

## Battles that are always the same, to check that the rules still give the same results. They don't
## depend on the current run

const COUNT = 320
## what every fighter gets on top of its own, so the battles have plenty of everything
const EXTRA_CRIT = 20
const EXTRA_EVASION = 20
const EXTRA_SKILLS = 2

## the battle with this number, from 0 to COUNT - 1. Each one is a level against a team of random enemies
## of the same stage or below
static func get_setup(index: int) -> BattleSetup:
	var rng := RandomNumberGenerator.new()
	rng.seed = index
	var levels := Utils.get_entries(Defines.levels)
	var level: LevelData = levels[index % levels.size()]
	var skills := Utils.get_entries(Defines.skills)
	var run_seed := index / levels.size() # which changes the mana pairs

	var setup := BattleSetup.new()
	setup.stage = level.stage
	setup.rng_seed = index
	for x in range(Defines.TEAM_SIZE):
		setup.fighters.append(FighterSetup.from_enemy(_pick_enemy(level.stage, rng), run_seed))
	for enemy in [level.enemy0, level.enemy1, level.enemy2, level.enemy3]:
		setup.fighters.append(FighterSetup.from_enemy(enemy, run_seed))

	for fighter in setup.fighters:
		fighter.attributes_base[Defines.ATTRIBUTE.Crit] += EXTRA_CRIT
		fighter.attributes_base[Defines.ATTRIBUTE.Eva] += EXTRA_EVASION
		for i in range(EXTRA_SKILLS):
			fighter.skills.append(skills[rng.randi_range(0, skills.size() - 1)])
	return setup

static func _pick_enemy(stage: int, rng: RandomNumberGenerator) -> EnemyData:
	var enemies := Utils.get_entries(Defines.enemies_by_level[stage])
	while enemies.is_empty() and stage > 0: # some stages have no enemies yet
		stage -= 1
		enemies = Utils.get_entries(Defines.enemies_by_level[stage])
	return enemies[rng.randi_range(0, enemies.size() - 1)]
