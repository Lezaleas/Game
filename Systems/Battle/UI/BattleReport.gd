extends RefCounted
class_name BattleReport

## Explains in words what the fighters and their skills have done until a moment of the battle, from its
## stats (see BattleStats). InfoBox shows it for what is under the mouse

const SIDES = ["On itself", "On its team", "On the enemies"]

## the numbers of each fighter that its panel shows
enum Stat {DEALT, OWN_TEAM, RECEIVED, WALKED, CLASHES, ULTIMATE}
const STAT_NAMES = {Stat.DEALT: "Dealt", Stat.OWN_TEAM: "Own team", Stat.RECEIVED: "Received",
	Stat.WALKED: "Walked", Stat.CLASHES: "Clashes", Stat.ULTIMATE: "Ultimate"}
const STAT_DESCRIPTIONS = {
	Stat.DEALT: "Damage that its attacks did to the enemies. The attacks of its team after it wins a clash count for them.",
	Stat.OWN_TEAM: "Damage that its attacks did to its own team, because of a skill of the enemies.",
	Stat.RECEIVED: "Damage that it got. Each point pushes it back by 1.",
	Stat.WALKED: "How far it went forward, with the skills that move it.",
	Stat.CLASHES: "Clashes won, of the ones that it fought.",
	Stat.ULTIMATE: "How many times it cast its ultimate, and how long it takes on average since it's its turn to earn mana."}
const MAX_SHOWN_SKILLS = 4 # besides the generator and the ultimate

var setup: BattleSetup
var text: BattleText
var end: BattleMoment
var rematch: BattleRematch # what would have changed the result. It doesn't know it until somebody starts it
var fronts: PackedVector2Array = [] # how far the first fighter of each team is in each turn. Blue is x, red is y
var ultimates: Array[BattleEvent] = []
var _start: BattleMoment
var _main_kinds: Dictionary[int, Vector2i] = {}

func _init(battle: Battle) -> void:
	setup = battle.setup
	text = BattleText.new(battle)
	_start = battle.events.start
	end = _start.copy()
	for event in battle.events.events:
		if event.type == BattleEvent.Type.TURN_STARTED and event.turn > 1:
			fronts.append(_get_fronts())
		end.apply(event)
		if event.type == BattleEvent.Type.ULTIMATE_CAST:
			ultimates.append(event)
	fronts.append(_get_fronts())
	rematch = BattleRematch.new(setup, end.winner == BattleRematch.PLAYER)

func _get_fronts() -> Vector2:
	var positions := end.fighters.map(func(fighter): return fighter.position_x)
	return Vector2(positions.slice(0, Defines.TEAM_SIZE).max(), positions.slice(Defines.TEAM_SIZE).min())

## the numbers to show of a fighter, always the same during a battle
func get_stats(id: int) -> Array[Stat]:
	var stats: Array[Stat] = []
	for stat: Stat in STAT_NAMES:
		if stat != Stat.OWN_TEAM or end.stats.fighters[id].own_team > 0.0:
			stats.append(stat)
	return stats

func get_stat(id: int, stat: Stat, moment: BattleMoment) -> String:
	var stats := moment.stats.fighters[id]
	match stat:
		Stat.DEALT: return Utils.format_number(stats.dealt)
		Stat.OWN_TEAM: return Utils.format_number(stats.own_team)
		Stat.RECEIVED: return Utils.format_number(stats.received)
		Stat.WALKED: return Utils.format_number(stats.walked)
		Stat.CLASHES: return "%d/%d" % [stats.clashes_won, stats.clashes_fought]
	return "x%d" % stats.casts

## what goes next to some of the numbers: the share of the team, or the time to cast
func get_stat_detail(id: int, stat: Stat, moment: BattleMoment) -> String:
	var stats := moment.stats.fighters[id]
	match stat:
		Stat.DEALT: return "%d%%" % roundi(moment.stats.get_dealt_share(id) * 100.0)
		Stat.RECEIVED: return "%d%%" % roundi(moment.stats.get_received_share(id) * 100.0)
		Stat.ULTIMATE: return "%.1fs" % stats.get_cast_time() if stats.casts > 0 else "-"
	return ""

func describe_stat(id: int, stat: Stat, moment: BattleMoment) -> String:
	var description: String = STAT_DESCRIPTIONS[stat]
	match stat:
		Stat.DEALT, Stat.RECEIVED:
			description += "\n%s of all the damage that its team %s" % [
				get_stat_detail(id, stat, moment), "did" if stat == Stat.DEALT else "got"]
		Stat.ULTIMATE:
			description += "\n" + describe_casts(moment.stats.fighters[id])
	return description

## the ids of the skills that the panel of a fighter shows, with its generator and its ultimate
func get_shown_skills(id: int) -> Array[int]:
	var skills: Array[int] = []
	for place in setup.fighters[id].skills.size():
		if setup.fighters[id].skills[place].show_to_player and skills.size() < MAX_SHOWN_SKILLS:
			skills.append(setup.get_skill_id(id, place))
	skills.append(setup.get_generator_id(id))
	skills.append(setup.get_ultimate_id(id))
	return skills

## the number of a skill that the panels show. It's about the same thing during the whole battle
func get_skill_number(fighter: int, skill_id: int, moment: BattleMoment) -> String:
	if not skill_id in end.stats.skills:
		return "not used"
	var kind := _get_main_kind(fighter, skill_id)
	var amount := _get_amount(fighter, skill_id, kind, moment)
	match kind.x:
		SkillStats.Kind.DAMAGE: return "%s dmg" % Utils.format_number(amount)
		SkillStats.Kind.DAMAGE_ADDED: return "%s dmg" % Utils.format_number(amount, true)
		SkillStats.Kind.DAMAGE_PREVENTED: return "%s dmg" % Utils.format_number(-amount, true)
		SkillStats.Kind.CLASHES: return "%s %s" % [Utils.format_number(amount, true), "clash" if amount == 1.0 else "clashes"]
		SkillStats.Kind.DISTANCE: return "%s dist" % Utils.format_number(amount, true)
		SkillStats.Kind.STAMINA: return "%s sta" % Utils.format_number(amount, true)
		SkillStats.Kind.ATTRIBUTE: return "%s %s" % [Utils.format_number(amount, true), Defines.ATTRIBUTE.find_key(kind.y)]
		SkillStats.Kind.MANA: return "%s mana" % Utils.format_number(amount)
		SkillStats.Kind.STRENGTH: return "%s str" % Utils.format_number(amount, true)
		SkillStats.Kind.BUFF: return "%s x%d" % [Defines.BUFF.find_key(kind.y), amount]
	var uses := moment.stats.skills[skill_id].uses if skill_id in moment.stats.skills else 0
	return "used x%d" % uses

## the Kind of SkillStats that a skill shows, and its detail. It's the one that the skill has chosen, or the
## first one that it does in this battle. If it does none, it's how many times it was used
func _get_main_kind(fighter: int, skill_id: int) -> Vector2i:
	if not skill_id in _main_kinds:
		var chosen := setup.get_skill(skill_id).number_shown
		var best := Vector2i(SkillStats.Kind.USES, 0)
		var best_amount := 0.0
		for key in end.stats.skills[skill_id].totals:
			var kind := Vector2i(key.x, key.y)
			# strength and buffs can't say much without more words
			if kind.x != chosen and (chosen != SkillStats.Kind.AUTOMATIC or kind.x in [SkillStats.Kind.STRENGTH, SkillStats.Kind.BUFF]):
				continue
			var amount := absf(_get_amount(fighter, skill_id, kind, end))
			# of several attributes or buffs, the one that changes the most
			if snappedf(amount, 0.1) > 0.0 and (kind.x < best.x or kind.x == best.x and amount > best_amount):
				best = kind
				best_amount = amount
		_main_kinds[skill_id] = best
	return _main_kinds[skill_id]

## how much a skill has done of something. What it does to its own team goes first, and then to the enemies
func _get_amount(fighter: int, skill_id: int, kind: Vector2i, moment: BattleMoment) -> float:
	if not skill_id in moment.stats.skills: return 0.0
	var stats := moment.stats.skills[skill_id]
	var sums := [0.0, 0.0, 0.0] # by side
	for key in stats.totals:
		if key.x == kind.x and key.y == kind.y:
			sums[_get_side(fighter, key.z)] += stats.totals[key] if kind.x != SkillStats.Kind.ATTRIBUTE \
				else stats.get_average(key, moment.turn)
	match kind.x:
		SkillStats.Kind.DAMAGE, SkillStats.Kind.DAMAGE_ADDED, SkillStats.Kind.DAMAGE_PREVENTED:
			return sums[0] + sums[1] + sums[2]
		SkillStats.Kind.MANA: # casting an ultimate takes it from the fighter, and gives some to others
			return maxf(sums[0], 0.0)
	return sums[0] + sums[1] if sums[0] + sums[1] != 0.0 else sums[2]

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
	for buff in Buff.get_all(fighter.buffs):
		var stacks := fighter.buffs[buff.id]
		lines.append("%s%s: %s" % [buff.display_name, " x%d" % stacks if stacks > 0 else "", buff.description])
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
	return "%s: %s\n%s" % [skill.skill_name, skill.get_description(), "\n".join(_get_results(fighter, skill_id, moment))]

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
