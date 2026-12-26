# RunManager
extends Node

enum RunLoadMode {NEW_RUN,RESUME_RUN,LOAD_SAVE}

var load_mode: RunLoadMode = RunLoadMode.NEW_RUN
var run_seed: int
var run_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var run: RunState
var shrines: Array[PerkTree]
var heroes: Array[HeroState]
var equipment: Array[EquipmentState]
var buildings: Array[Building]
var villagers: Array[Villager]
var reserve_villagers: Array[Villager]
var loaded_run: RunState
var levels: Array[LevelData] = []
var critters: Array[Critter] = []
var arena_record: = 0
var skill_pool: SkillPool

@export var skill_pools: Dictionary = {
	Defines.PROG_TAG.Smithing: [] as Array[Skill],
	Defines.PROG_TAG.Warfare: [] as Array[Skill],
	Defines.PROG_TAG.Arcane: [] as Array[Skill],
	Defines.PROG_TAG.Learning: [] as Array[Skill],
	Defines.PROG_TAG.Crafting: [] as Array[Skill],
	Defines.PROG_TAG.Stewardry: [] as Array[Skill],
	Defines.PROG_TAG.Charisma: [] as Array[Skill],
	Defines.PROG_TAG.Wildcraft: [] as Array[Skill]
}

func _ready() -> void:
	equipment.assign(_load_copies(Defines.EQUIPMENT_FOLDER, Defines.STARTING_EQUIPMENT))

	if levels.is_empty():
		reset_levels()

	# Initialize skill pools if empty
	var all_empty = true
	for pool in skill_pools.values():
		if not pool.is_empty():
			all_empty = false
			break
	
	if all_empty:
		reset_skill_pools()
		
	if buildings.is_empty():
		reset_progression_data()
		
	if critters.is_empty():
		reset_critters()

func reset_levels() -> void:
	levels.assign(_load_copies(Defines.LEVELS_FOLDER, Defines.STARTING_LEVELS))

func reset_critters() -> void:
	critters.assign(_load_copies(Defines.CRITTERS_FOLDER, Defines.STARTING_COLLECTION))

func reset_skill_pools() -> void:
	for tag in skill_pools:
		skill_pools[tag].assign(_load_files(Defines.SKILLS_FOLDER, Defines.STARTING_SKILL_POOLS[tag]))

func reset_progression_data() -> void:
	buildings.assign(_load_copies(Defines.BUILDINGS_FOLDER, Defines.STARTING_BUILDINGS.keys()))
	for x in range(buildings.size()):
		buildings[x].rooms.assign(_load_copies(Defines.ROOMS_FOLDER, Defines.STARTING_BUILDINGS.values()[x]))
	villagers.clear()
	reserve_villagers.assign(_load_copies(Defines.VILLAGERS_FOLDER, Defines.STARTING_VILLAGERS))

## returns the resources with these names from a folder
func _load_files(folder: String, names: Array) -> Array:
	return names.map(func(file_name): return load(folder + file_name + ".tres"))

## same, but the run can change what it gets
func _load_copies(folder: String, names: Array) -> Array:
	return _load_files(folder, names).map(func(resource): return resource.duplicate(true))
