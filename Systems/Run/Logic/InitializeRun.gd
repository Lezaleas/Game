extends Node

@export var debug_data: InitDebugData

func _ready() -> void:
	match RunManager.load_mode:
		RunManager.RunLoadMode.NEW_RUN: _start_new_run()
		RunManager.RunLoadMode.RESUME_RUN: EventBus.emit("run_resumed")
		RunManager.RunLoadMode.LOAD_SAVE: _load_save()
			
func _load_save() -> void:
	if not RunManager.loaded_run:
		push_error("Tried to load save but loaded_run is null")
		return
	var loaded_run = RunManager.loaded_run
	RunManager.equipment.clear()
	RunManager.heroes.clear()
	RunManager.shrines.clear()
	RunManager.skill_pool.clear()
	RunManager.run_rng = RandomNumberGenerator.new()
	RunManager.run_seed = loaded_run.run_seed
	RunManager.run_rng.seed = loaded_run.run_seed
	RunManager.run_rng.state = loaded_run.rng_state
	RunManager.heroes = loaded_run.heroes
	RunManager.shrines = loaded_run.shrines
	RunManager.equipment = loaded_run.equipment
	RunManager.buildings = loaded_run.buildings
	RunManager.villagers = loaded_run.villagers
	RunManager.reserve_villagers = loaded_run.reserve_villagers
	RunManager.skill_pools = loaded_run.skill_pools
	RunManager.round_number = loaded_run.round_number
	RunManager.levels = loaded_run.levels
	if RunManager.round_number == 0: # it was saved before there were rounds
		RunManager.start_round(1)
	RunManager.critters = loaded_run.critters
	RunManager.arena_record = loaded_run.arena_record
	RunManager.skill_pool = loaded_run.skill_pool
	RunManager.last_battle = loaded_run.last_battle
	_use_current_balance()
	RunManager.loaded_run = null
	RunManager.load_mode = RunManager.RunLoadMode.RESUME_RUN
	EventBus.emit("run_loaded")

## it could be saved when the fighters wore items, or before a change in the creatures or the rounds
func _use_current_balance() -> void:
	for hero in RunManager.heroes:
		for type in Defines.EQUIP_TYPE.values():
			hero.unequip(type)
	for original: Critter in Utils.get_entries(Defines.critters):
		for critter in RunManager.critters:
			if critter.id == original.id:
				critter.attributes = original.attributes.duplicate()
	for level in RunManager.levels:
		for enemy in level.get_enemies():
			enemy.strength = RunManager.get_round().strength

func _start_new_run() -> void:
	randomize()
	RunManager.start_new_run(randi(), debug_data.skill_pool)
	RunManager.load_mode = RunManager.RunLoadMode.RESUME_RUN
	EventBus.emit("run_started")
