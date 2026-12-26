extends RefCounted
class_name BattleReport

## Explains in words what the fighters and their skills have done until a moment of the battle, from its
## stats (see BattleStats). InfoBox shows it for what is under the mouse

const SIDES = ["On itself", "On its team", "On the enemies"]

var setup: BattleSetup
var text: BattleText
var _start: BattleMoment

func _init(battle: Battle) -> void:
	setup = battle.setup
	text = BattleText.new(battle)
	_start = battle.events.start

func describe_fighter(id: int, moment: BattleMoment) -> String:
	var fighter := moment.fighters[id]
	var stats := moment.stats.fighters[id]
	var lines := PackedStringArray(["%s (fighter %d)" % [setup.fighters[id].creature_id, id]])
	lines.append("Damage dealt: %s, %d%% of its team's" % [
		Utils.format_number(stats.dealt), roundi(moment.stats.get_dealt_share(id) * 100.0)])
	if stats.own_team > 0.0:
		lines.append("Damage to its own team: %s" % Utils.format_number(stats.own_team))
	lines.append("Damage received: %s, %d%% of its team's" % [
		Utils.format_number(stats.received), roundi(moment.stats.get_received_share(id) * 100.0)])
	lines.append("Walked: %s" % Utils.format_number(stats.walked))
	lines.append("Clashes won: %d of %d" % [stats.clashes_won, stats.clashes_fought])
	lines.append(describe_casts(stats))
	lines.append("Stamina: %d" % fighter.stamina)
	for buff in fighter.buffs:
		lines.append("%s: %d" % [Defines.BUFF.find_key(buff), fighter.buffs[buff]])
	if fighter.ultimate_active:
		lines.append("%s is active" % setup.fighters[id].ultimate.skill_name)
	return "\n".join(lines)

## how many times a fighter has cast its ultimate, and how long it takes since it gets the mana turn
func describe_casts(stats: FighterStats) -> String:
	var casts := "Ultimate: not cast yet"
	if stats.casts > 0:
		casts = "Ultimate: cast %s, after earning mana for %.1f seconds%s" % [_get_times(stats.casts),
			stats.get_cast_time(), " on average" if stats.casts > 1 else ""]
	if stats.timeouts > 0:
		casts += "\nRan out of time to cast it: %s" % _get_times(stats.timeouts)
	return casts

func _get_times(count: int) -> String:
	return "%d times" % count if count != 1 else "once"

func describe_attribute(id: int, attribute: Defines.ATTRIBUTE, moment: BattleMoment) -> String:
	return "%s: %s\nAt the start: %s" % [Defines.ATTRIBUTE.find_key(attribute),
		_get_number(moment.fighters[id].attributes[attribute]),
		_get_number(_start.fighters[id].attributes[attribute])]

## attributes always have their decimal, because it matters
func _get_number(value: float) -> String:
	return ("%.1f" % value).trim_suffix(".0")

## the generator, the ultimate and the mana of a fighter
func describe_mana(id: int, moment: BattleMoment) -> String:
	var fighter := moment.fighters[id]
	var mana := "Mana: %d of %d" % [fighter.mana + fighter.undecayable_mana, Defines.MANA_ULTIMATE_COST]
	if fighter.undecayable_mana > 0.0:
		mana += ", %d of it doesn't decay" % fighter.undecayable_mana
	return "\n\n".join([mana, describe_skill(id, setup.get_generator_id(id), moment),
		describe_skill(id, setup.get_ultimate_id(id), moment)])

func describe_skill(fighter: int, skill_id: int, moment: BattleMoment) -> String:
	var skill := setup.get_skill(skill_id)
	# some descriptions already start with the name
	return "%s: %s\n%s" % [skill.skill_name, skill.description.trim_prefix(skill.skill_name + ": "),
		"\n".join(_get_results(fighter, skill_id, moment))]

## what a skill has done until a moment
func _get_results(fighter: int, skill_id: int, moment: BattleMoment) -> PackedStringArray:
	if not skill_id in moment.stats.skills:
		return ["Hasn't done anything yet"]
	var stats := moment.stats.skills[skill_id]
	var lines := PackedStringArray()
	if stats.uses > 0:
		lines.append("Used %s" % _get_times(stats.uses))
	for side in SIDES.size():
		var results := _get_side_results(fighter, side, stats, moment.turn)
		if results:
			lines.append("%s: %s" % [SIDES[side], ", ".join(results)])
	if stats.last:
		lines.append("Last time: %s" % stats.last.text)
	if lines.is_empty():
		lines.append("Hasn't done anything yet")
	return lines

## what a skill has done to its fighter, to the rest of the team or to the enemies
func _get_side_results(fighter: int, side: int, stats: SkillStats, turn: int) -> PackedStringArray:
	var sums: Dictionary[Vector2i, float] = {} # by kind and detail
	var averages: Dictionary[Vector2i, float] = {}
	for key in stats.totals:
		if _get_side(fighter, key.z) != side: continue
		var kind := Vector2i(key.x, key.y)
		sums[kind] = sums.get(kind, 0.0) + stats.totals[key]
		if key.x == SkillStats.Kind.ATTRIBUTE:
			averages[kind] = averages.get(kind, 0.0) + stats.get_average(key, turn)
	sums.sort()
	var results := PackedStringArray()
	for kind in sums:
		var average: float = averages.get(kind, 0.0)
		if snappedf(sums[kind], 0.1) != 0.0 or snappedf(average, 0.1) != 0.0:
			results.append(_describe_result(kind, sums[kind], average))
	return results

func _describe_result(kind: Vector2i, amount: float, average: float) -> String:
	var number := Utils.format_number(amount)
	var change := Utils.format_number(amount, true)
	match kind.x:
		SkillStats.Kind.DAMAGE: return "%s damage" % number
		SkillStats.Kind.DAMAGE_ADDED: return "%s damage added" % change
		SkillStats.Kind.DAMAGE_PREVENTED: return "%s damage prevented" % number
		SkillStats.Kind.CLASHES: return "%s won because of it" % ("%d clashes" % amount if amount != 1.0 else "1 clash")
		SkillStats.Kind.DISTANCE: return "%s distance" % change
		SkillStats.Kind.STAMINA: return "%s stamina" % change
		SkillStats.Kind.ATTRIBUTE: return "%s %s now, %s on average" % [
			change, Defines.ATTRIBUTE.find_key(kind.y), Utils.format_number(average, true)]
		SkillStats.Kind.MANA: return "%s mana" % change
		SkillStats.Kind.STRENGTH: return "%s strength in clashes" % change
	return "%s %s times" % [Defines.BUFF.find_key(kind.y), number]

func _get_side(fighter: int, target: int) -> int:
	if target == fighter: return 0
	return 1 if BattleMoment.get_team(target) == BattleMoment.get_team(fighter) else 2
