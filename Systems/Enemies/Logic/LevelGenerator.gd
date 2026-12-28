extends RefCounted
class_name LevelGenerator

## Makes the levels that the player can choose in each round of a run

## returns the levels of a round. Their creatures are as different as they can be
static func generate_levels(round_data: RoundData, rng: RandomNumberGenerator) -> Array[LevelData]:
	var levels: Array[LevelData] = []
	for x in Defines.LEVELS_PER_ROUND:
		var team := _pick_team(round_data, levels, rng)
		var level := LevelData.new()
		level.id = "Fight %d" % (x + 1)
		level.stage = round_data.stage
		level.array_to_enemies(team)
		levels.append(level)
	return levels

## a team needs at least one enemy with each of the roles in Defines.NEEDED_ROLES
static func has_needed_roles(team: Array[EnemyData]) -> bool:
	return Defines.NEEDED_ROLES.all(func(roles):
		return team.any(func(enemy): return enemy.role in roles))

## tries many random teams, and returns the one that is the most different from the other levels. If it can,
## with all the roles
static func _pick_team(round_data: RoundData, others: Array[LevelData], rng: RandomNumberGenerator) -> Array[EnemyData]:
	var best: Array[EnemyData] = []
	var best_score := -INF
	for attempt in Defines.TEAM_ATTEMPTS:
		var team := _pick_creatures(round_data.creature_stage + 1, round_data.evolved, [], rng)
		team = _pick_creatures(round_data.creature_stage, Defines.TEAM_SIZE, team, rng)
		var score := 0.0
		for level in others:
			var ids := level.get_enemies().map(func(enemy): return enemy.id)
			var repeated := team.filter(func(enemy): return enemy.id in ids).size()
			score -= repeated * repeated # so one creature from each is better than two from the same
		if not has_needed_roles(team):
			score -= others.size() * Defines.TEAM_SIZE * Defines.TEAM_SIZE + 1 # worse than repeating every team
		if score > best_score:
			best_score = score
			best = team
	best.assign(best.map(func(enemy): return enemy.with_strength(round_data.strength)))
	return best

## adds random creatures of a stage to a team until it has this many, without repeating any
static func _pick_creatures(stage: int, size: int, team: Array[EnemyData], rng: RandomNumberGenerator) -> Array[EnemyData]:
	var creatures := _get_creatures(stage).filter(func(enemy): return not enemy in team)
	while team.size() < size and creatures:
		team.append(creatures.pop_at(rng.randi_range(0, creatures.size() - 1)))
	return team

## stages without creatures yet use the ones of the last stage that has them
static func _get_creatures(stage: int) -> Array:
	stage = mini(stage, Defines.NUMBER_OF_STAGES - 1)
	var creatures := Utils.get_entries(Defines.enemies_by_level[stage])
	while creatures.is_empty() and stage > 0:
		stage -= 1
		creatures = Utils.get_entries(Defines.enemies_by_level[stage])
	return creatures
