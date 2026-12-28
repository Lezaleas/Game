extends Resource
class_name RunState

@export var version: int = 0
@export var heroes: Array[HeroState]
@export var shrines: Array[PerkTree]
@export var equipment: Array[EquipmentState]
@export var buildings: Array[Building]
@export var villagers: Array[Villager]
@export var reserve_villagers: Array[Villager]
@export var skill_pools: Dictionary
@export var run_seed: int
@export var rng_state: int
@export var round_number: int
@export var levels: Array[LevelData]
@export var critters: Array[Critter]
@export var arena_record: int
@export var skill_pool: SkillPool
@export var last_battle: LastBattle

static func save_run(path: String = Defines.SAVE_PATH) -> RunState:
	var state = RunState.new()
	state.version = Defines.SAVE_VERSION
	state.run_seed = RunManager.run_seed
	state.rng_state = RunManager.run_rng.state
	state.heroes = RunManager.heroes.duplicate(true)
	state.shrines = RunManager.shrines.duplicate(true)
	state.equipment = RunManager.equipment.duplicate(true)
	state.buildings = RunManager.buildings.duplicate(true)
	state.villagers = RunManager.villagers.duplicate(true)
	state.reserve_villagers = RunManager.reserve_villagers.duplicate(true)
	state.skill_pools = RunManager.skill_pools.duplicate(true)
	state.round_number = RunManager.round_number
	state.levels = RunManager.levels.duplicate(true)
	state.critters = RunManager.critters.duplicate(true)
	state.arena_record = RunManager.arena_record
	state.skill_pool = RunManager.skill_pool.duplicate(true)
	state.last_battle = RunManager.last_battle # nobody changes it
	
	var err = ResourceSaver.save(state, path)
	if err != OK:
		push_warning("Failed to save run: %s" % err)
		print("Error Code: ", err)
	return state

## returns the saved run, or null if there is none that can be continued
static func load_run(path: String = Defines.SAVE_PATH) -> RunState:
	if not FileAccess.file_exists(path):
		push_warning("There is no saved run")
		return null
	# without the cache, or loading twice would return the first load with the changes made since
	var state = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as RunState
	if not state or state.version != Defines.SAVE_VERSION:
		push_warning("The saved run is from another version of the game and can't be continued")
		return null
	return state
