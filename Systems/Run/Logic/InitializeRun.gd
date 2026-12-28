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
	if RunManager.heroes.all(func(hero): return hero.weight == 0): # it was saved before new runs did this
		RunManager.wear_items()
	RunManager.loaded_run = null
	RunManager.load_mode = RunManager.RunLoadMode.RESUME_RUN
	EventBus.emit("run_loaded")

func _start_new_run() -> void:
	randomize()
	RunManager.start_new_run(randi(), debug_data.skill_pool)
	RunManager.load_mode = RunManager.RunLoadMode.RESUME_RUN
	EventBus.emit("run_started")
