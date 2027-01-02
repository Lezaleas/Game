extends RefCounted
class_name BattleRematch

## Fights a battle again with something changed, to know what decided it: without each skill of the
## player's team, and against stronger or weaker enemies. The same battle always gives the same answers.
##
## To know what each skill is worth, it fights the battle many times with different luck, with all the
## skills and without each of them. How long it takes to win says how big the advantage of the team is (see
## AdvantageTable), and a skill is worth the part of it that the team loses without that skill. The skills that clearly
## help need few battles, and the other ones get more.
##
## It takes some seconds, so it fights in the background. Ask is_known() before reading an answer

signal answered(question: Question) # SKILL_VALUES has several, and each one is more exact

enum Question {DECISIVE_SKILLS, ENEMY_STRENGTH, SKILL_VALUES} # in the order they are answered

const PLAYER = 0 # team

## the skills of the player that change who wins if they are taken away
var decisive_skills: Array[int] = []
## how strong the enemies have to be for the other team to win, where 1 is how they were
var enemy_strength: float = 1.0

var _setup: BattleSetup
var _won: bool
var _thread := Thread.new() # it only waits for the battles, which use the threads of WorkerThreadPool
var _started := false
var _stopped := false
var _known := 0 # how many questions have an answer
# how fast the player won each battle, without each skill. The ones with all the skills are in NONE
var _speeds: Dictionary[int, Array] = {}
var _fought: Dictionary[int, int] = {} # how many of them are over. Only the background uses it
var _told: Dictionary[int, int] = {} # the same, in the last answer. The background never changes the speeds of these ones

func _init(setup: BattleSetup, won: bool) -> void:
	_setup = setup.copy()
	_won = won
	for skill_id in [BattleEvent.NONE] + _get_player_skills():
		_speeds[skill_id] = []
		_speeds[skill_id].resize(Defines.REMATCH_BATTLES.most + Defines.REMATCH_ROUND_BATTLES) # a round can go over the limit
		_fought[skill_id] = 0
		_told[skill_id] = 0

## does nothing if it already did
func start() -> void:
	if not _started:
		_started = true
		_thread.start(_answer_all)

## waits until it has finished. If it's still fighting, it only finishes the battle it's in. Always call it
## before forgetting about it
func stop() -> void:
	_stopped = true
	wait()

func wait() -> void:
	if _thread.is_started():
		_thread.wait_to_finish()

func is_known(question: Question) -> bool:
	return question < _known

## if the enemies can be as strong or as weak as we try, and it doesn't change who wins
func is_out_of_reach() -> bool:
	return enemy_strength >= Defines.REMATCH_MAX_STRENGTH or enemy_strength <= 1.0 / Defines.REMATCH_MAX_STRENGTH

## how many times harder than the enemies the player's team seems to push, with all its skills or without one
func get_push(without_skill: int = BattleEvent.NONE) -> float:
	var push := _get_push(BattleEvent.NONE, _told[BattleEvent.NONE])
	return push if without_skill == BattleEvent.NONE else push / (1.0 + get_skill_value(without_skill))

## how much harder the team pushes thanks to the skill, where 0.2 is 20%. Negative if it does better without it
func get_skill_value(skill_id: int) -> float:
	return _get_value(skill_id, _told[skill_id])

## the least and the most that the skill can be worth, because some luck is left in the value. If one of them is
## negative and the other one isn't, we don't know if the skill helps
func get_skill_range(skill_id: int) -> Array[float]:
	var error := Defines.REMATCH_SURENESS * _get_error(skill_id, _told[skill_id])
	var value := 1.0 + get_skill_value(skill_id)
	return [value * exp(-error) - 1.0, value * exp(error) - 1.0]

## the skills of the player, from the one that is worth the most
func get_best_skills() -> Array[int]:
	var skills := _get_player_skills()
	var values: Dictionary[int, float] = {}
	for skill_id in skills:
		values[skill_id] = get_skill_value(skill_id)
	skills.sort_custom(func(a, b): return values[a] > values[b] if values[a] != values[b] else a < b)
	return skills

## how many battles without the skill its value comes from, or how many with all of them
func get_number_of_battles(without_skill: int = BattleEvent.NONE) -> int:
	return _told[without_skill]

## the ones that are getting more battles, so their values will change
func get_unsure_skills() -> Array[int]:
	return _get_player_skills().filter(func(skill_id): return not _is_sure(skill_id, _told[skill_id]))

## with the first battles, that have the same luck for all the skills
func _get_value(skill_id: int, battles: int) -> float:
	return _get_push(BattleEvent.NONE, battles) / _get_push(skill_id, battles) - 1.0

func _get_push(without_skill: int, battles: int) -> float:
	return Defines.advantage_table.get_push(_setup.stage, _get_speed(without_skill, battles))

func _get_speed(without_skill: int, battles: int) -> float:
	return _speeds[without_skill].slice(0, battles).reduce(func(sum, speed): return sum + speed, 0.0) / maxi(battles, 1)

## the standard error of the logarithm of 1 + the value
func _get_error(skill_id: int, battles: int) -> float:
	var slope := _get_slope(BattleEvent.NONE, battles)
	var slope_without := _get_slope(skill_id, battles)
	var changes: Array[float] = [] # of each battle, with the same luck with and without the skill
	var sum := 0.0
	for x in battles:
		changes.append(_speeds[BattleEvent.NONE][x] * slope - _speeds[skill_id][x] * slope_without)
		sum += changes[x]
	var squares := 0.0
	for change in changes:
		squares += pow(change - sum / battles, 2.0)
	return sqrt(squares / maxi(battles - 1, 1) / maxi(battles, 1))

## how much the logarithm of the push changes when the team wins a bit faster
func _get_slope(without_skill: int, battles: int) -> float:
	const STEP = 0.001
	var speed := _get_speed(without_skill, battles)
	var table := Defines.advantage_table
	return log(table.get_push(_setup.stage, speed + STEP) / table.get_push(_setup.stage, speed - STEP)) / (2.0 * STEP)

## if the value of the skill is good enough with this many battles
func _is_sure(skill_id: int, battles: int) -> bool:
	if battles < Defines.REMATCH_BATTLES.least: return false
	if battles >= Defines.REMATCH_BATTLES.most: return true
	var error := _get_error(skill_id, battles)
	var value := _get_value(skill_id, battles)
	var margin: float = Defines.REMATCH_MARGIN.good if value > 0.0 else Defines.REMATCH_MARGIN.bad
	return error < Defines.REMATCH_VALUE_ERROR and absf(log(1.0 + value)) >= margin * error

func _answer_all() -> void:
	_find_decisive_skills()
	_answer(Question.DECISIVE_SKILLS)
	_find_enemy_strength()
	_answer(Question.ENEMY_STRENGTH)
	var skills := _get_player_skills()
	while not _stopped and (not skills.is_empty() or _fought[BattleEvent.NONE] < Defines.REMATCH_BATTLES.least):
		_fight_round(skills)
		_answer(Question.SKILL_VALUES)
		skills = skills.filter(func(skill_id): return not _is_sure(skill_id, _fought[skill_id]))

func _answer(question: Question) -> void:
	if not _stopped:
		_tell.call_deferred(question, _fought.duplicate())

## in the main thread, so what is known never changes in the middle of a frame
func _tell(question: Question, fought: Dictionary[int, int]) -> void:
	_known = question + 1
	_told = fought
	answered.emit(question)

func _find_decisive_skills() -> void:
	var skills := _get_player_skills()
	var wins := _fight_many(skills.size(), func(x: int): return _wins(1.0, skills[x]))
	for x in skills.size():
		if wins[x] != _won:
			decisive_skills.append(skills[x])

func _find_enemy_strength() -> void:
	var limit: float = Defines.REMATCH_MAX_STRENGTH
	enemy_strength = _find_limit(1.0, limit) if _won else _find_limit(1.0 / limit, 1.0)
	if not is_out_of_reach():
		enemy_strength = _measure_limit(enemy_strength)
		enemy_strength = maxf(enemy_strength, 1.0) if _won else minf(enemy_strength, 1.0)

## some more battles with all the skills, and without each of these ones
func _fight_round(skills: Array[int]) -> void:
	var changes: Array[int] = [BattleEvent.NONE]
	changes.append_array(skills)
	var first: int = _fought[BattleEvent.NONE]
	_fight_many(changes.size() * Defines.REMATCH_ROUND_BATTLES, func(index: int):
		var skill_id := changes[index % changes.size()]
		var battle := first + index / changes.size()
		var setup := _change_setup(1.0, skill_id)
		setup.rng_seed = hash([_setup.rng_seed, battle]) # the same luck for all the skills, to compare them better
		setup.push_luck = Defines.ADVANTAGE_LUCK
		_speeds[skill_id][battle] = AdvantageTable.measure(setup))
	if not _stopped:
		for skill_id in changes:
			_fought[skill_id] += Defines.REMATCH_ROUND_BATTLES

## the strength of the enemies where the player stops winning, by trying in the middle each time. If the
## player always wins or always loses, it returns one of the ends
func _find_limit(weakest: float, strongest: float) -> float:
	var low := weakest
	var high := strongest
	while high / low > 1.0 + Defines.REMATCH_PRECISION and not _stopped:
		var middle := sqrt(low * high)
		if _wins(middle):
			low = middle
		else:
			high = middle
	if low == weakest: return weakest
	if high == strongest: return strongest
	return sqrt(low * high)

## a better measure of a limit that we already found. Near it, the player can lose to some enemies and win
## against slightly stronger ones, so it counts how many battles the player wins around it
func _measure_limit(limit: float) -> float:
	var row := Defines.REMATCH_STRENGTH_ROW
	var wins := _fight_many(row.battles, func(x: int):
		return _wins(limit * pow(row.width, 2.0 * x / (row.battles - 1) - 1.0))).count(true)
	return limit * pow(row.width, 2.0 * wins / row.battles - 1.0)

## calls a function that fights a battle for each number until this one, some of them at the same time. Returns what each
## one gives, or null for the ones that it didn't get to because of stop()
func _fight_many(count: int, fight: Callable) -> Array:
	var results := []
	results.resize(count)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(index: int):
		if not _stopped:
			results[index] = fight.call(index), count, Defines.BATTLE_THREADS))
	return results

## fights the battle again. Returns true if the player wins
func _wins(strength: float, without_skill: int = BattleEvent.NONE) -> bool:
	if _stopped: return false
	var battle := Battle.new(_change_setup(strength, without_skill), false)
	return battle.simulator.simulate(Defines.BATTLE_SAFETY_LIMIT)

func _change_setup(strength: float, without_skill: int) -> BattleSetup:
	var changed := _setup.duplicate() as BattleSetup
	changed.fighters = _setup.fighters.duplicate()
	if without_skill != BattleEvent.NONE:
		var id := _setup.get_skill_owner(without_skill)
		changed.fighters[id] = _setup.fighters[id].duplicate()
		changed.fighters[id].skills = _setup.fighters[id].skills.duplicate()
		changed.fighters[id].skills.remove_at(without_skill - _setup.get_skill_id(id, 0))
	for id in _setup.fighters.size():
		if BattleMoment.get_team(id) != PLAYER:
			changed.fighters[id] = _setup.fighters[id].duplicate()
			changed.fighters[id].attributes_base = _setup.fighters[id].attributes_base.map(func(value): return value * strength)
	return changed

## the ones that the player knows about. The generator and the ultimate can't be taken away
func _get_player_skills() -> Array[int]:
	var skills: Array[int] = []
	for id in _setup.fighters.size():
		if BattleMoment.get_team(id) == PLAYER:
			for place in _setup.fighters[id].skills.size():
				if _setup.fighters[id].skills[place].show_to_player:
					skills.append(_setup.get_skill_id(id, place))
	return skills
