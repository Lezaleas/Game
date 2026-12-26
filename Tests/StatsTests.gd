extends TestScene

## Checks the numbers that the player sees about a battle, without showing it:
##   godot --headless --path . res://Tests/StatsTests.tscn

## a word that is in the number of a skill when it's about each thing
const NUMBER_WORDS: Dictionary[SkillStats.Kind, Array] = {SkillStats.Kind.DAMAGE: ["dmg"], SkillStats.Kind.DAMAGE_ADDED: ["dmg"],
	SkillStats.Kind.DAMAGE_PREVENTED: ["dmg"], SkillStats.Kind.CLASHES: ["clash"], SkillStats.Kind.DISTANCE: ["dist"],
	SkillStats.Kind.STAMINA: ["sta"], SkillStats.Kind.ATTRIBUTE: ["Pwr", "Spi", "Wis", "Agi"], SkillStats.Kind.MANA: ["mana"],
	SkillStats.Kind.STRENGTH: ["str"], SkillStats.Kind.BUFF: ["Burn", "Freeze", "Shock", "Poison", "Shield"]}

var _numbers_seen: Dictionary[SkillStats.Kind, bool] = {}

func run() -> void:
	var wrong_changes := PackedStringArray()
	var wrong_stats := PackedStringArray()
	var wrong_numbers := PackedStringArray()
	for index in TestBattles.COUNT:
		var battle := Battle.new(TestBattles.get_setup(index))
		battle.simulator.simulate()
		_find_wrong_changes(index, battle, wrong_changes)
		_find_wrong_stats(index, battle, wrong_stats)
		if index % 10 == 0:
			_find_wrong_numbers(index, battle, wrong_numbers)
	check("What skills change adds up to the total", wrong_changes)
	check("The stats add up to what happened in the battle", wrong_stats)
	for kind in NUMBER_WORDS:
		if not kind in _numbers_seen and kind != SkillStats.Kind.BUFF: # no skill puts any in these battles
			wrong_numbers.append("no skill shows %s" % SkillStats.Kind.find_key(kind))
	check("Each skill shows the number that it chooses", wrong_numbers)

## hits, walks and clashes have to be the same as the rules give, plus what the log says that each skill changed
func _find_wrong_changes(index: int, battle: Battle, problems: PackedStringArray) -> void:
	var moment := battle.events.start.copy()
	for event in battle.events.events:
		var wrong := _find_wrong_change(event, battle.events.get_results(event), moment)
		if wrong:
			problems.append("battle %d: %s: %s" % [index, event, wrong])
			return
		moment.apply(event)

func _find_wrong_change(event: BattleEvent, results: Array[BattleEvent], moment: BattleMoment) -> String:
	var get_attribute := func(id: int, attribute: Defines.ATTRIBUTE) -> float:
		return moment.fighters[id].attributes[attribute]
	match event.type:
		BattleEvent.Type.HIT:
			var plain: float = Defines.ATTACK_MULT * get_attribute.call(event.source, Defines.ATTRIBUTE.Spi) \
				/ get_attribute.call(event.target, Defines.ATTRIBUTE.Wis)
			var base := event.amount - _add_changes(results, BattleEvent.Type.DAMAGE_CHANGED)
			# the attacks of skills have their own strength
			if base <= 0.0 or (event.skill == BattleEvent.NONE and not is_equal_approx(base, plain)):
				return "%f without skills instead of %f" % [base, plain]
		BattleEvent.Type.WALKED:
			var plain: float = get_attribute.call(event.target, Defines.ATTRIBUTE.Agi) * Defines.MOVE_SPEED
			if moment.fighters[event.target].buffs.has(Defines.BUFF.Freeze):
				plain /= Defines.FREEZE_SLOW
			var base := absf(event.amount - _add_changes(results, BattleEvent.Type.WALK_CHANGED))
			if not is_equal_approx(base, plain):
				return "%f without skills instead of %f" % [base, plain]
		BattleEvent.Type.CLASH_WON:
			for id: int in [event.source, event.target]:
				var strength: float = get_attribute.call(id, Defines.ATTRIBUTE.Pwr) * moment.fighters[id].stamina \
					+ _add_changes(results, BattleEvent.Type.STRENGTH_CHANGED, id)
				var written := event.amount if id == event.source else event.after
				if absf(written - strength) > 0.501: # the rules round it
					return "the strength of fighter %d is %f instead of %f" % [id, strength, written]
	return ""

func _add_changes(results: Array[BattleEvent], type: BattleEvent.Type, target: int = BattleEvent.NONE) -> float:
	var sum := 0.0
	for event in results:
		if event.type == type and (target == BattleEvent.NONE or event.target == target):
			sum += event.amount
	return sum

## the numbers of the fighters and the skills have to be the ones of the real battle
func _find_wrong_stats(index: int, battle: Battle, problems: PackedStringArray) -> void:
	var moment := battle.events.start.copy()
	var plain_damage := 0.0 # what isn't of any skill
	var casting := [0, 0] # turns that each team spends casting ultimates
	for event in battle.events.events:
		moment.apply(event)
		if event.type == BattleEvent.Type.HIT and event.skill == BattleEvent.NONE:
			plain_damage += event.amount
		elif event.type == BattleEvent.Type.DAMAGE_CHANGED:
			plain_damage += (event.amount if event.skill == BattleEvent.NONE else 0.0) \
				- (event.amount if event.extra == BattleEvent.NONE else 0.0)
		elif event.type == BattleEvent.Type.ULTIMATE_CAST:
			casting[BattleMoment.get_team(event.source)] += int(event.amount)

	var stats := moment.stats
	var damage := 0.0
	for fighter in battle.state.fighters:
		var shown := stats.fighters[fighter.id]
		var direction := BattleMoment.get_direction(fighter.id)
		var advanced := (fighter.position_x - battle.events.start.fighters[fighter.id].position_x) * direction
		var from_stats := [shown.dealt + shown.own_team, shown.received, shown.walked - shown.received,
			shown.clashes_won, shown.clashes_fought]
		var real := [fighter.dmg_del, fighter.dmg_rec, advanced, fighter.clash_won, fighter.clash_fought]
		for x in real.size():
			if absf(from_stats[x] - real[x]) > maxf(0.001, absf(real[x]) * 0.00001):
				problems.append("battle %d: fighter %d has %s instead of %s" % [index, fighter.id, from_stats, real])
				break
		damage += fighter.dmg_del

	var from_parts := plain_damage
	for id in stats.skills:
		for key in stats.skills[id].totals:
			match key.x:
				SkillStats.Kind.DAMAGE, SkillStats.Kind.DAMAGE_ADDED: from_parts += stats.skills[id].totals[key]
				SkillStats.Kind.DAMAGE_PREVENTED: from_parts -= stats.skills[id].totals[key]
	if absf(from_parts - damage) > maxf(0.01, damage * 0.00001):
		problems.append("battle %d: the damage is %f, but its parts add up to %f" % [index, damage, from_parts])

	# every turn, someone in the team is waiting to cast or casting
	for team in battle.state.teams.size():
		var relay := battle.state.teams[team].relay
		var turns: int = casting[team] + (-relay.cast_turns_left if relay.is_casting() else relay.turns_active)
		for shown in stats.get_team(team):
			turns += shown.cast_turns + shown.timeouts * Defines.seconds_to_turns(Defines.MANA_TIME_LIMIT)
		if absi(turns - battle.state.turn) > 1:
			problems.append("battle %d: team %d has %d turns of mana instead of %d" % [index, team, turns, battle.state.turn])

## a skill shows the number that it chooses, or how many times it was used if it did nothing of that
func _find_wrong_numbers(index: int, battle: Battle, problems: PackedStringArray) -> void:
	var report := BattleReport.new(battle)
	for id in report.end.stats.skills:
		var skill := battle.setup.get_skill(id)
		var kept := skill.number_shown
		for kind in NUMBER_WORDS:
			skill.number_shown = kind
			report._main_kinds.clear()
			var shown := report.get_skill_number(battle.setup.get_skill_owner(id), id, report.end)
			if NUMBER_WORDS[kind].any(func(word): return word in shown):
				_numbers_seen[kind] = true
			elif not shown.begins_with("used x"):
				problems.append("battle %d: %s shows \"%s\" when it chooses %s" % [
					index, skill.skill_name, shown, SkillStats.Kind.find_key(kind)])
		skill.number_shown = kept
