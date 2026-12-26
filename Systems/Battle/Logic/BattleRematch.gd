extends RefCounted
class_name BattleRematch

## Fights a battle again with something changed, to know what decided it: without each skill of the
## player's team, and against stronger or weaker enemies. The same battle always gives the same answers.
##
## It takes some seconds, so it fights in the background. Read each answer after its signal

signal answered(question: Question)

enum Question {DECISIVE_SKILLS, ENEMY_STRENGTH, SKILL_VALUES} # in the order they are answered

const PLAYER = 0 # team

## the skills of the player that change who wins if they are taken away
var decisive_skills: Array[int] = []
## how strong the enemies have to be for the other team to win, where 1 is how they were
var enemy_strength: float = 1.0
## what each skill of the player is worth, as how much stronger the enemies can be thanks to it. 0.2 is 20%.
## It's 0 if it's less than REMATCH_MIN_VALUE, because one battle can't tell. Negative if it made things worse
var skill_values: Dictionary[int, float] = {}

var _setup: BattleSetup
var _won: bool
var _task: int = -1
var _stopped := false

func _init(setup: BattleSetup, won: bool) -> void:
	_setup = setup
	_won = won

func start() -> void:
	if _task == -1:
		_task = WorkerThreadPool.add_task(_answer_all)

## waits until it has finished. If it's still fighting, it only finishes the battle it's in. Always call it
## before forgetting about it
func stop() -> void:
	_stopped = true
	wait()

func wait() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1

## if the enemies can be as strong or as weak as we try, and it doesn't change who wins
func is_out_of_reach() -> bool:
	return enemy_strength >= Defines.REMATCH_MAX_STRENGTH or enemy_strength <= 1.0 / Defines.REMATCH_MAX_STRENGTH

func _answer_all() -> void:
	var questions := [_find_decisive_skills, _find_enemy_strength, _find_skill_values]
	for question in questions.size():
		questions[question].call()
		if _stopped: return
		answered.emit.call_deferred(question) # in the main thread

func _find_decisive_skills() -> void:
	for skill_id in _get_player_skills():
		if _wins(1.0, skill_id) != _won:
			decisive_skills.append(skill_id)

func _find_enemy_strength() -> void:
	var limit: float = Defines.REMATCH_MAX_STRENGTH
	enemy_strength = _find_limit(1.0, limit) if _won else _find_limit(1.0 / limit, 1.0)
	if not is_out_of_reach():
		enemy_strength = _measure_limit(enemy_strength, Defines.REMATCH_TEAM_ROW)
		enemy_strength = maxf(enemy_strength, 1.0) if _won else minf(enemy_strength, 1.0)

## the skill is worth the difference between how strong the enemies can be with it and without it
func _find_skill_values() -> void:
	var least: float = 1.0 + Defines.REMATCH_MIN_VALUE
	var most: float = Defines.REMATCH_MAX_STRENGTH
	for skill_id in _get_player_skills():
		skill_values[skill_id] = 0.0
		if is_out_of_reach():
			continue
		var limit := 0.0
		if not _wins(enemy_strength / least, skill_id):
			limit = _find_limit(enemy_strength / most, enemy_strength / least, skill_id)
		elif _wins(enemy_strength * least, skill_id):
			limit = _find_limit(enemy_strength * least, enemy_strength * most, skill_id)
		else: # most skills
			continue
		var value := enemy_strength / _measure_limit(limit, Defines.REMATCH_SKILL_ROW, skill_id) - 1.0
		if absf(value) >= Defines.REMATCH_MIN_VALUE:
			skill_values[skill_id] = value

## the strength of the enemies where the player stops winning, by trying in the middle each time. If the
## player always wins or always loses, it returns one of the ends
func _find_limit(weakest: float, strongest: float, without_skill: int = BattleEvent.NONE) -> float:
	var low := weakest
	var high := strongest
	while high / low > 1.0 + Defines.REMATCH_PRECISION and not _stopped:
		var middle := sqrt(low * high)
		if _wins(middle, without_skill):
			low = middle
		else:
			high = middle
	if low == weakest: return weakest
	if high == strongest: return strongest
	return sqrt(low * high)

## a better measure of a limit that we already found. Near it, the player can lose to some enemies and win
## against slightly stronger ones, so it counts how many battles the player wins around it
func _measure_limit(limit: float, row: Dictionary, without_skill: int = BattleEvent.NONE) -> float:
	var wins := 0
	for x in row.battles:
		wins += int(_wins(limit * pow(row.width, 2.0 * x / (row.battles - 1) - 1.0), without_skill))
	return limit * pow(row.width, 2.0 * wins / row.battles - 1.0)

## fights the battle again. Returns true if the player wins
func _wins(strength: float, without_skill: int = BattleEvent.NONE) -> bool:
	if _stopped: return false
	var battle := Battle.new(_change_setup(strength, without_skill))
	battle.events.recording = false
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
