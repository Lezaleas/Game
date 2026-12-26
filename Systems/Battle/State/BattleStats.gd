extends RefCounted
class_name BattleStats

## What each fighter and each skill has done until a moment of a battle, added up from its log. It's part of
## BattleMoment, so it goes forward and back with it.
##
## Damage belongs to the fighter who hits. The part of a hit that a skill adds or prevents belongs to that
## skill, and the rest to the skill that attacked, if it wasn't the attack after a clash

var fighters: Array[FighterStats] = []
var skills: Dictionary[int, SkillStats] = {} # by id, only the ones that did something
var _mana_turns: Array[int] = [] # when the fighter who earns mana in each team got its turn

func _init(count: int = 0) -> void:
	for x in count:
		fighters.append(FighterStats.new())
	for x in count / Defines.TEAM_SIZE:
		_mana_turns.append(0)

func apply(event: BattleEvent) -> void:
	var source := fighters[event.source] if event.source != BattleEvent.NONE else null
	var target := fighters[event.target] if event.target != BattleEvent.NONE else null
	match event.type:
		BattleEvent.Type.WALKED:
			target.walked += event.amount * BattleMoment.get_direction(event.target)
		BattleEvent.Type.MOVED:
			target.walked += event.amount * BattleMoment.get_direction(event.target)
			_add(event, SkillStats.Kind.DISTANCE, event.amount * BattleMoment.get_direction(event.target))
		BattleEvent.Type.WALK_CHANGED:
			_add(event, SkillStats.Kind.DISTANCE, event.amount * BattleMoment.get_direction(event.target))
		BattleEvent.Type.CLASH_WON:
			source.clashes_won += 1
			source.clashes_fought += 1
			target.clashes_fought += 1
		BattleEvent.Type.STRENGTH_CHANGED:
			_add(event, SkillStats.Kind.STRENGTH, event.amount)
			_add(event, SkillStats.Kind.CLASHES, event.extra)
		BattleEvent.Type.HIT:
			target.received += event.amount
			if BattleMoment.get_team(event.source) == BattleMoment.get_team(event.target):
				source.own_team += event.amount
			else:
				source.dealt += event.amount
			_add(event, SkillStats.Kind.DAMAGE, event.amount)
		BattleEvent.Type.DAMAGE_CHANGED:
			if event.extra != BattleEvent.NONE: # this part isn't of the skill that attacked
				_get_skill(event.extra).add(SkillStats.Kind.DAMAGE, event.target, -event.amount)
			if event.amount > 0.0:
				_add(event, SkillStats.Kind.DAMAGE_ADDED, event.amount)
			else:
				_add(event, SkillStats.Kind.DAMAGE_PREVENTED, -event.amount)
		BattleEvent.Type.STAMINA_CHANGED:
			_add(event, SkillStats.Kind.STAMINA, event.amount)
		BattleEvent.Type.ATTRIBUTE_CHANGED:
			if event.skill != BattleEvent.NONE:
				_get_skill(event.skill).add_attribute(event.extra, event.target, event.amount, event.turn)
		BattleEvent.Type.MANA_CHANGED, BattleEvent.Type.UNDECAYABLE_MANA_CHANGED:
			_add(event, SkillStats.Kind.MANA, event.amount)
		BattleEvent.Type.BUFF_STARTED:
			_add(event, SkillStats.Kind.BUFF, 1.0, event.extra)
		BattleEvent.Type.RELAY_MOVED:
			_mana_turns[BattleMoment.get_team(event.target)] = event.turn
			if source:
				source.timeouts += 1
		BattleEvent.Type.ULTIMATE_CAST:
			source.casts += 1
			source.cast_turns += event.turn - _mana_turns[BattleMoment.get_team(event.source)]
			_get_skill(event.skill).uses += 1
		BattleEvent.Type.SKILL_TRIGGERED:
			_get_skill(event.skill).uses += 1
			_get_skill(event.skill).last = event

## which part of the damage that its team dealt to the enemies is from this fighter, from 0 to 1
func get_dealt_share(fighter: int) -> float:
	return _get_share(fighter, func(stats: FighterStats): return stats.dealt)

func get_received_share(fighter: int) -> float:
	return _get_share(fighter, func(stats: FighterStats): return stats.received)

func get_team(team: int) -> Array[FighterStats]:
	return fighters.slice(team * Defines.TEAM_SIZE, (team + 1) * Defines.TEAM_SIZE)

## the numbers of all the fighters of a team together
func get_total(team: int) -> FighterStats:
	var total := FighterStats.new()
	for fighter in get_team(team):
		total.add(fighter)
	return total

func copy() -> BattleStats:
	var stats := BattleStats.new()
	for fighter in fighters:
		stats.fighters.append(fighter.copy())
	for id in skills:
		stats.skills[id] = skills[id].copy()
	stats._mana_turns = _mana_turns.duplicate()
	return stats

## every value, to compare it with others
func to_array() -> Array:
	return [fighters.map(func(fighter): return fighter.to_array()), _mana_turns,
		skills.keys().map(func(id): return [id, skills[id].to_array()])]

## adds something to the skill behind an event, if there's one
func _add(event: BattleEvent, kind: SkillStats.Kind, amount: float, detail: int = 0) -> void:
	if event.skill != BattleEvent.NONE:
		_get_skill(event.skill).add(kind, event.target, amount, detail)

func _get_skill(id: int) -> SkillStats:
	if not id in skills:
		skills[id] = SkillStats.new()
	return skills[id]

func _get_share(fighter: int, get_amount: Callable) -> float:
	var total := 0.0
	for stats in get_team(BattleMoment.get_team(fighter)):
		total += get_amount.call(stats)
	return get_amount.call(fighters[fighter]) / total if total > 0.0 else 0.0
