extends Node
class_name Arena

var current_wave: int
var current_encounter: LevelData

func start_arena() -> void:
	current_wave = max(0, RunManager.arena_record - Defines.ARENA_OFFSET)
	EventBus.subscribe("battle_won", self)
	start_next_wave()

func start_next_wave() -> void:
	current_wave += 1
	current_encounter = generate_wave()
	Situation.start_battle(current_encounter)

func generate_wave() -> LevelData:
	var tier: int = mini(Defines.NUMBER_OF_STAGES - 1, (current_wave - 1) / Defines.ARENA_WAVES_PER_STAGE)
	# each wave of a tier swaps one more enemy for one of the next tier
	var stronger: int = mini((current_wave - 1) % Defines.ARENA_WAVES_PER_STAGE, Defines.TEAM_SIZE)
	var enemy_team: Array[EnemyData] = []
	for attempt in Defines.ARENA_TEAM_ATTEMPTS:
		enemy_team.clear()
		enemy_team.append_array(_pick_random_enemies(tier, Defines.TEAM_SIZE - stronger))
		enemy_team.append_array(_pick_random_enemies(tier + 1, stronger))
		if _encounter_validated(enemy_team):
			break
	var level := LevelData.new()
	level.stage = tier
	level.battle_type = BattleState.BattleType.ARENA
	level.array_to_enemies(enemy_team)
	return level

func _pick_random_enemies(tier: int, amount: int) -> Array[EnemyData]:
	tier = clampi(tier, 0, Defines.NUMBER_OF_STAGES - 1)
	var registry: Array[EnemyData] = Utils.get_enemy_registry(tier)
	# tiers without enemies yet use the strongest tier that has them
	while registry.is_empty() and tier > 0:
		tier -= 1
		registry = Utils.get_enemy_registry(tier)
	var result: Array[EnemyData] = []
	for i in range(amount):
		result.append(registry.pick_random())
	return result

## a team needs at least one enemy with each of the roles in Defines.ARENA_NEEDED_ROLES
func _encounter_validated(enemy_team) -> bool:
	for roles in Defines.ARENA_NEEDED_ROLES:
		if not enemy_team.any(func(enemy): return enemy.role in roles):
			return false
	return true

func on_battle_won(team_id) -> void:
	# the arena ends with the last wave that has a reward
	if team_id == 0 and current_wave < Defines.ARENA_REWARDS.size() - 1:
		start_next_wave()
		return
	RunManager.arena_record = max(RunManager.arena_record, current_wave)
	var rewards = generate_rewards(current_wave)
	for item in rewards:
		RunManager.equipment.append(item)
	Situation.clear_state_generic()
	RunManager.get_tree().change_scene_to_file(Defines.RUN_SCENE)
	queue_free()

func generate_rewards(wave: int) -> Array:
	var rewards: Array = []
	for x in range(Defines.ARENA_DROPS):
		var get_skill = Utils.roll_dice(Defines.ARENA_SKILL_ODDS, RunManager.run_rng) == 1
		var quality = Defines.ARENA_REWARDS[wave]
		rewards.append(EquipmentGenerator.generate_item(quality, x % Defines.EQUIP_TYPE.size(), get_skill))
	return rewards
