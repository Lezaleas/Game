extends RefCounted
class_name BattleMoment

## How a battle is at one moment. Start from the one in a BattleLog and apply its events in order to get
## to any other moment, without the rules or the state of the battle.
##
## Events add their change instead of setting the new value. So it also works in the order of a
## BattleTimeline, where a slow attack can land after something that the rules did later

var turn: int = 0
var fighters: Array[FighterMoment] = []
var active: Array[int] = [] # the fighter earning mana on each team, or none during a cast
var winner: int = BattleEvent.NONE # team
var stats: BattleStats # what everyone has done until this moment

static func from_state(state: BattleState) -> BattleMoment:
	var moment := BattleMoment.new()
	moment.turn = state.turn
	for fighter in state.fighters:
		moment.fighters.append(FighterMoment.from_state(fighter))
	for team in state.teams:
		var fighter := team.relay.get_active()
		moment.active.append(fighter.id if fighter else BattleEvent.NONE)
	if state.finished:
		moment.winner = 0 if state.won else 1
	moment.stats = BattleStats.new(state.fighters.size()) # the state doesn't have them, only the log
	return moment

func copy() -> BattleMoment:
	var moment := BattleMoment.new()
	moment.turn = turn
	for fighter in fighters:
		moment.fighters.append(fighter.copy())
	moment.active = active.duplicate()
	moment.winner = winner
	moment.stats = stats.copy()
	return moment

func apply(event: BattleEvent) -> void:
	stats.apply(event)
	var source := fighters[event.source] if event.source != BattleEvent.NONE else null
	var target := fighters[event.target] if event.target != BattleEvent.NONE else null
	match event.type:
		BattleEvent.Type.TURN_STARTED:
			turn = event.turn
			for fighter in fighters:
				fighter.attributes = fighter.next_attributes.duplicate()
		BattleEvent.Type.WALKED, BattleEvent.Type.MOVED:
			target.position_x += event.amount
		BattleEvent.Type.HIT:
			target.position_x -= event.amount * get_direction(event.target)
		BattleEvent.Type.STAMINA_CHANGED:
			target.stamina += int(event.amount)
		BattleEvent.Type.ATTRIBUTE_CHANGED:
			target.next_attributes[event.extra] += event.amount
		BattleEvent.Type.MANA_CHANGED:
			target.mana += event.amount
		BattleEvent.Type.UNDECAYABLE_MANA_CHANGED:
			target.undecayable_mana += event.amount
		BattleEvent.Type.RELAY_MOVED:
			active[get_team(event.target)] = event.target
		BattleEvent.Type.ULTIMATE_CAST:
			source.ultimate_active = event.after > 0
			if event.amount > 0:
				active[get_team(event.source)] = BattleEvent.NONE
		BattleEvent.Type.ULTIMATE_ENDED:
			source.ultimate_active = false
		BattleEvent.Type.BUFF_STARTED:
			target.buffs[event.extra] = int(event.after)
		BattleEvent.Type.BUFF_ENDED:
			target.buffs.erase(event.extra)
		BattleEvent.Type.BATTLE_ENDED:
			winner = event.extra

static func get_team(fighter: int) -> int:
	return fighter / Defines.TEAM_SIZE

## 1 if a fighter walks to the right, and -1 if it walks to the left
static func get_direction(fighter: int) -> int:
	return 1 if get_team(fighter) == 0 else -1

## every value, to compare it with another moment. The stats are apart
func to_array() -> Array:
	return [turn, active, winner, fighters.map(func(fighter): return fighter.to_array())]
