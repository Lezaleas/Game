extends RefCounted
class_name BalanceResults

## Counts the results of many battles for BalanceRun, and puts them into words

const FAIR = 0.5 # how much everything should win in the battles between random teams
const NAME_WIDTH = 14

## only numbers, texts, lists and dictionaries, because the processes share it as JSON
var data := {
	"battles": 0, "blue": 0, "by_time": 0, # between random teams
	"turns": [], "clashes": 0,
	"Skills": {}, "Generators": {}, "Ultimates": {}, "Creatures": {}, # name: [fighters, wins, damage]
	"Levels": {}, # name: [battles, wins of the player, turns]
}

func add_random_battle(battle: Battle) -> void:
	data.battles += 1
	data.turns.append(battle.state.turn)
	for team in battle.state.teams:
		data.clashes += team.fighters.reduce(func(sum, fighter): return sum + fighter.clash_won, 0)
	if _ended_by_time(battle): # nobody was better
		data.by_time += 1
		return
	data.blue += int(battle.state.won)
	for id in battle.setup.fighters.size():
		var fighter := battle.setup.fighters[id]
		var values := [1, int(battle.state.won == (BattleMoment.get_team(id) == 0)), battle.state.fighters[id].dmg_del]
		for skill in fighter.skills:
			_add("Skills", skill.skill_name, values)
		_add("Generators", fighter.generator.skill_name, values)
		_add("Ultimates", fighter.ultimate.skill_name, values)
		_add("Creatures", fighter.creature_id, values)

func add_level_battle(level: LevelData, battle: Battle) -> void:
	_add("Levels", level.resource_path.get_file().get_basename(), [1, int(battle.state.won), battle.state.turn])

func _ended_by_time(battle: Battle) -> bool:
	return battle.state.turn >= Defines.seconds_to_turns(Defines.ARENA_TIME_LIMIT)

func _add(kind: String, title: String, values: Array) -> void:
	var total: Array = data[kind].get_or_add(title, [0, 0, 0.0])
	for x in values.size():
		total[x] += values[x]

## adds what another process counted
func add_results(other: Dictionary) -> void:
	for key in data:
		if data[key] is Dictionary:
			for title in other[key]:
				_add(key, title, other[key][title])
		else:
			data[key] += other[key]

## last is the data of the run before, to compare them
func describe(last: Dictionary) -> String:
	var can_compare := JSON.stringify(last.get("options")) == JSON.stringify(JSON.parse_string(JSON.stringify(data.options)))
	var lines := PackedStringArray()
	if data.battles > 0:
		var turns: Array = data.turns.map(func(turn): return int(turn))
		turns.sort()
		var decided: int = data.battles - data.by_time
		lines.append("%d battles between random teams" % data.battles)
		lines.append("  Blue wins %s, and it should be about 50%%" % _get_rate(data.blue, decided))
		lines.append("  Turns: half of the battles take up to %d, and 90%% up to %d" % [
			turns[turns.size() / 2], turns[turns.size() * 9 / 10]])
		lines.append("  Stopped by the time limit, and not counted below: %.1f%%" % (100.0 * data.by_time / data.battles))
		lines.append("  Clashes in each battle: %.1f" % (float(data.clashes) / data.battles))
	for kind in ["Skills", "Generators", "Ultimates", "Creatures", "Levels"]:
		if data[kind].is_empty(): continue
		var is_levels: bool = kind == "Levels"
		var titles: Array = data[kind].keys()
		if is_levels:
			titles.sort()
		else:
			titles.sort_custom(func(a, b): return _get_wins(data[kind][a]) > _get_wins(data[kind][b]))
		lines.append("\n%s %s %s  %s" % [kind.rpad(NAME_WIDTH), "player wins    " if is_levels else "wins           ",
			"change" if can_compare else "      ", "turns" if is_levels else "damage  fighters"])
		for title in titles:
			var values: Array = data[kind][title]
			var change := ""
			if can_compare and last[kind].has(title):
				change = "%+.1f" % (100.0 * (_get_wins(values) - _get_wins(last[kind][title])))
			var line := "  %s %s %s  %s" % [title.rpad(NAME_WIDTH - 2), _get_rate(values[1], values[0]).rpad(15),
				change.lpad(6), str(roundi(values[2] / values[0])).lpad(5 if is_levels else 6)]
			lines.append(line if is_levels else line + "  %8d" % values[0])
	if last and not can_compare:
		lines.append("\nThe last run had other options, so they can't be compared")
	return "\n".join(lines)

func _get_wins(values: Array) -> float:
	return float(values[1]) / values[0]

## with how far it can be from the real one, 95% of the times
func _get_rate(wins: float, count: float) -> String:
	if count == 0: return "-"
	var rate := wins / count
	return "%5.1f%% +-%.1f" % [100.0 * rate, 196.0 * sqrt(rate * (1.0 - rate) / count)]
