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
var round_number: int = 0 # the first one is 1
var levels: Array[LevelData] = [] # the ones to choose from in this round
var critters: Array[Critter] = []
var arena_record: = 0
var last_battle: LastBattle: # null before the first one
	set(value):
		if last_battle and last_battle != value:
			last_battle.forget()
		last_battle = value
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
	reset()

func _exit_tree() -> void:
	last_battle = null # or it could still be working when the game closes

## everything that a new run starts with
func start_new_run(new_seed: int, skills: Array[Skill]) -> void:
	reset()
	run_seed = new_seed
	run_rng.seed = new_seed
	skill_pool = SkillPool.new()
	skill_pool.setup(skills)
	shrines.assign(Utils.get_entries(Defines.perktrees))
	heroes = []
	for x in Defines.TEAM_SIZE:
		var hero := HeroState.new()
		hero.id = x
		hero.critter = _find_critter(Defines.STARTING_CRITTERS[x])
		hero.picks[x] = 0 # start with the first skill of its own creature
		heroes.append(hero)
	wear_items()
	start_round(1)

func reset() -> void:
	equipment.assign(_load_copies(Defines.equipment, Defines.STARTING_EQUIPMENT))
	arena_record = 0
	last_battle = null
	reset_skill_pools()
	reset_progression_data()
	reset_critters()

## puts on every fighter one item of each kind, because no screen can do it for now. A fighter never
## gets the best of everything: together, the starting items of each one weigh the most it can carry
func wear_items() -> void:
	for type in Defines.EQUIP_TYPE.values():
		var items := equipment.filter(func(item): return item.type == type)
		items.sort_custom(func(a, b): return a.weight < b.weight)
		for x in mini(items.size(), heroes.size()):
			var hero := heroes[(x + type) % heroes.size()]
			if hero.weight + items[x].weight <= Defines.MAX_WEIGHT:
				hero.equip(items[x])

## the player gets other levels to choose from. There are none after the last round, because the run is over
func start_round(number: int) -> void:
	round_number = number
	levels = []
	if not is_run_over():
		levels = LevelGenerator.generate_levels(get_round(), run_rng)

func get_round() -> RoundData:
	return Utils.get_entries(Defines.rounds)[round_number - 1]

func get_number_of_rounds() -> int:
	return Defines.rounds.size()

func is_run_over() -> bool:
	return round_number > get_number_of_rounds()

## the player beat a level and caught one of its enemies
func win_level(level: LevelData, caught: EnemyData) -> void:
	critters.append(Critter.from_enemy(caught))
	for reward in level.rewards:
		if reward:
			reward.apply_reward()
	start_round(round_number + 1)

## the player can try again as many times as they want
func lose_level(level: LevelData) -> void:
	level.losses += 1

func reset_critters() -> void:
	critters.assign(_load_copies(Defines.critters, Defines.STARTING_COLLECTION))

func reset_skill_pools() -> void:
	for tag in skill_pools:
		skill_pools[tag].assign(_load_entries(Defines.skills, Defines.STARTING_SKILL_POOLS[tag]))

func reset_progression_data() -> void:
	buildings.assign(_load_copies(Defines.buildings, Defines.STARTING_BUILDINGS.keys()))
	for x in range(buildings.size()):
		buildings[x].rooms.assign(_load_copies(Defines.rooms, Defines.STARTING_BUILDINGS.values()[x]))
	villagers.clear()
	reserve_villagers.assign(_load_copies(Defines.villagers, Defines.STARTING_VILLAGERS))

func _find_critter(critter_id: String) -> Critter:
	for critter in critters:
		if critter.id == critter_id:
			return critter
	push_error("The player has no critter called " + critter_id)
	return null

## returns the entries with these names from a registry
func _load_entries(registry: Registry, names: Array) -> Array:
	var entries := []
	for entry_name in names:
		var entry := registry.load_entry(entry_name)
		if entry:
			entries.append(entry)
		else:
			push_error("There is no %s in %s" % [entry_name, registry.resource_path.get_file()])
	return entries

## same, but the run can change what it gets
func _load_copies(registry: Registry, names: Array) -> Array:
	return _load_entries(registry, names).map(func(entry): return entry.duplicate(true))
