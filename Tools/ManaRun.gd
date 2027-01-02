extends SharedRun

## Fights thousands of battles without showing them, to see how many seconds each generator takes to cast:
##   godot --headless --path . res://Tools/ManaRun.tscn
##
## It should be around 4 in the last stage, where mana decays the most, if the fighter has two skills that help its
## generator. First every fighter has random skills, to find out which ones help each generator. Then the battles are
## fought again, and each fighter has two of the three that help its generator the most.
##
## A skill that helps a generator much more than any other one does can go in the exclusive skills of the generator.
##
## Options, after "--" and separated by spaces:
##   battles=4000   of each kind
## and the ones of SharedRun

const SKILLS = 2 # of each fighter
const HELPING = 3 # how many of the skills that help a generator are used
const ANY = "" # the name of all the skills together
const HELPING_FILE = "user://mana_run.json"

var _helping := {} # the names of the skills that help each generator
var _random := {} # the results with random skills, until the others are ready

func _get_default_options() -> Dictionary:
	return {"battles": 4000, "helped": 0} # helped is 1 when the skills aren't random

func _prepare() -> bool:
	if options.helped:
		_helping = load_data(HELPING_FILE)
	return true

func _work(part: int) -> Dictionary:
	var results := {} # by the names of the generator and the skill: [casts, turns with the mana turn, mana earned]
	for index in range(part, options.battles, options.processes):
		var battle := Battle.new(_get_setup(get_rng(index)), false)
		battle.simulator.simulate()
		for fighter in battle.state.fighters:
			var totals: Dictionary = results.get_or_add(fighter.mana.generator.skill_name, {})
			for title in [ANY] + battle.setup.fighters[fighter.id].skills.map(func(skill): return skill.skill_name):
				_add(totals, title, [fighter.mana.casts, fighter.mana.turns_active, fighter.mana.earned])
	return results

func _finish(parts: Array[Dictionary]) -> void:
	var results := {}
	for part in parts:
		for generator in part:
			for title in part[generator]:
				_add(results.get_or_add(generator, {}), title, part[generator][title])
	if options.helped:
		_describe(results)
		return
	_random = results
	for generator in results:
		var titles: Array = results[generator].keys().filter(func(title): return title != ANY)
		titles.sort_custom(func(a, b): return _get_mana(results[generator][a]) > _get_mana(results[generator][b]))
		_helping[generator] = titles.slice(0, HELPING)
	save_data(HELPING_FILE, _helping) # the other processes need it
	options.helped = 1
	_share_work()

func _describe(results: Dictionary) -> void:
	print("\nSeconds to cast in the last stage, and how much more mana the generator earns with the skills that help it")
	print("  generator     with two of them  with random skills")
	var generators := results.keys()
	generators.sort()
	for generator: String in generators:
		var usual := _get_mana(_random[generator][ANY])
		print("  %s %8.1f  %18.1f          %s" % [generator.rpad(14), _get_seconds(results[generator][ANY]),
			_get_seconds(_random[generator][ANY]), ", ".join(_helping[generator].map(func(title):
				return "%s %+d%%" % [title, roundi(100.0 * (_get_mana(_random[generator][title]) / usual - 1.0))]))])

func _get_setup(rng: RandomNumberGenerator) -> BattleSetup:
	var setup := BattleSetup.new()
	var last_round: RoundData = Utils.get_entries(Defines.rounds).back()
	setup.stage = last_round.stage
	setup.rng_seed = rng.randi()
	for x in Defines.TEAM_SIZE * Defines.NUMBER_OF_TEAMS:
		var fighter := get_random_fighter(setup.stage, SKILLS, rng)
		# as strong as in that round. Faster fighters clash more, and then they earn more mana
		fighter.attributes_base = fighter.attributes_base.map(func(value): return value * last_round.strength)
		if options.helped:
			var titles: Array = _helping[fighter.generator.skill_name].duplicate()
			while titles.size() > SKILLS:
				titles.remove_at(rng.randi_range(0, titles.size() - 1))
			fighter.skills.assign(Utils.get_entries(Defines.skills).filter(func(skill): return skill.skill_name in titles))
		setup.fighters.append(fighter)
	return setup

func _add(totals: Dictionary, title: String, values: Array) -> void:
	var total: Array = totals.get_or_add(title, [0, 0, 0.0])
	for x in values.size():
		total[x] += values[x]

func _get_seconds(total: Array) -> float:
	return total[1] * Defines.TURN_DURATION / maxf(total[0], 1.0)

## earned each second
func _get_mana(total: Array) -> float:
	return total[2] / maxf(total[1] * Defines.TURN_DURATION, 1.0)
