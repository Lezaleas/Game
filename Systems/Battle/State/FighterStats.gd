extends RefCounted
class_name FighterStats

## The numbers of a fighter until a moment of a battle. See BattleStats

var dealt: float # damage to the enemies. Only the attacks of this fighter count
var own_team: float # damage to its own team
var received: float
var walked: float # forward, with the skills that move it
var clashes_won: int
var clashes_fought: int
var casts: int
var timeouts: int # how many times it ran out of time before casting
var cast_turns: int # turns between getting the mana turn and casting, all casts together

## how many seconds it takes to cast its ultimate since it gets the mana turn. Only if it has cast it
func get_cast_time() -> float:
	return cast_turns * Defines.TURN_DURATION / casts

func copy() -> FighterStats:
	var stats := FighterStats.new()
	stats.dealt = dealt
	stats.own_team = own_team
	stats.received = received
	stats.walked = walked
	stats.clashes_won = clashes_won
	stats.clashes_fought = clashes_fought
	stats.casts = casts
	stats.timeouts = timeouts
	stats.cast_turns = cast_turns
	return stats

## every value, to compare it with others
func to_array() -> Array:
	return [dealt, own_team, received, walked, clashes_won, clashes_fought, casts, timeouts, cast_turns]
