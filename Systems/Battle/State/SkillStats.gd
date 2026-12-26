extends RefCounted
class_name SkillStats

## What a skill, a generator or an ultimate has done until a moment of a battle. See BattleStats

## sorted by how much they say about a skill. Each skill chooses which one the panels show (see Skill)
enum Kind {
	AUTOMATIC = -1, # only to choose: the first one that the skill has in the battle
	DAMAGE, # of its own attacks, without what other skills change
	DAMAGE_ADDED, # to any attack
	DAMAGE_PREVENTED,
	CLASHES, # won because of it
	DISTANCE, # forward
	STAMINA,
	ATTRIBUTE, # detail: which one
	MANA,
	STRENGTH, # in clashes
	BUFF, # how many times. detail: which one
	USES, # only to choose: how many times it was used
}

var uses: int
var last: BattleEvent # the last time it was used
var totals: Dictionary[Vector3i, float] = {} # by Kind, detail (or 0) and fighter
var _weighted: Dictionary[Vector3i, float] = {} # each change of an attribute multiplied by its turn, for the average

func add(kind: Kind, fighter: int, amount: float, detail: int = 0) -> void:
	var key := Vector3i(kind, detail, fighter)
	totals[key] = totals.get(key, 0.0) + amount

## changes last until the end of the battle, or until another change
func add_attribute(attribute: int, fighter: int, amount: float, turn: int) -> void:
	add(Kind.ATTRIBUTE, fighter, amount, attribute)
	var key := Vector3i(Kind.ATTRIBUTE, attribute, fighter)
	_weighted[key] = _weighted.get(key, 0.0) + amount * turn

## all the damage because of this skill
func get_damage() -> float:
	var damage := 0.0
	for key in totals:
		if key.x == Kind.DAMAGE or key.x == Kind.DAMAGE_ADDED:
			damage += totals[key]
	return damage

## how much an attribute has been changed on average, over all the turns until this one
func get_average(key: Vector3i, turn: int) -> float:
	return totals[key] - _weighted[key] / maxi(turn, 1)

func copy() -> SkillStats:
	var stats := SkillStats.new()
	stats.uses = uses
	stats.last = last
	stats.totals = totals.duplicate()
	stats._weighted = _weighted.duplicate()
	return stats

## every value, to compare it with others
func to_array() -> Array:
	return [uses, last.id if last else BattleEvent.NONE, totals, _weighted]
