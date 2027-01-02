extends RefCounted
class_name BattleEvent

## Something that happened in a battle. It never changes after it's written, and it says what
## happened, never how it looks

## The target is always the fighter it happens to, and the source the one who does it.
## The comments say what the other values are, when they are used
enum Type {
	TURN_STARTED,
	WALKED, # amount: distance, after: position
	MOVED, # any other movement of its own. amount: distance, after: position
	CLASH_STARTED, # source: blue, target: red
	CLASH_WON, # source: winner, target: loser, amount: strength of the winner, after: strength of the loser
	CLASH_EVADED, # source: winner, target: loser
	CLASH_CRITICAL, # source: winner, target: loser, amount: damage multiplier
	CAST, # an attack that starts. target: only when it's a single one, extra: element
	HIT, # an attack that lands. amount: damage, after: position, extra: 1 if it's critical
	EVADED, # an attack that misses
	DAMAGE_CHANGED, # a skill changed a hit, which is its cause. target: who was hit, amount: change, extra: the skill that attacked, or NONE. Without a skill it was a critical, or the least that an attack pushes
	WALK_CHANGED, # a skill changed a walk, which is its cause. amount: change
	STRENGTH_CHANGED, # a skill changed the strength of a clasher. amount: change, extra: 1 if the clash was won because of it
	STAMINA_CHANGED, # amount: change, after: stamina
	ATTRIBUTE_CHANGED, # from the next turn. amount: change, after: value, extra: attribute
	MANA_CHANGED, # amount: change, after: mana that decays
	UNDECAYABLE_MANA_CHANGED, # amount: change, after: mana that doesn't decay
	RELAY_MOVED, # target: who earns mana now, source: the last one, if it ran out of time
	ULTIMATE_CAST, # amount: turns to cast it, after: turns its effect lasts
	ULTIMATE_ENDED, # source: who cast it
	BUFF_STARTED, # amount: turns, after: stacks, extra: buff
	BUFF_ENDED, # extra: buff
	SKILL_TRIGGERED, # source: its owner, text: what it did
	BATTLE_ENDED, # extra: team that won
}

const NONE := -1

var id: int # its place in the log
var cause: int = NONE # id of the event that made this one happen
var turn: int
var type: Type
var source: int = NONE # id of a fighter
var target: int = NONE # id of a fighter
var skill: int = NONE # id of the skill that did it. The rules do things without any skill too
var amount: float
var after: float
var extra: int
var text: String

## if both fighters had the same strength in a won clash
func is_tie() -> bool:
	return type == Type.CLASH_WON and amount == after

func _to_string() -> String:
	return "%d (turn %d, cause %d) %s %d > %d, skill %d: %s, %s, %d %s" % [
		id, turn, cause, Type.find_key(type), source, target, skill, amount, after, extra, text]
