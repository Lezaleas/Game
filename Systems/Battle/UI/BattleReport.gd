extends RefCounted
class_name BattleReport

## Explains in words what the fighters and their skills have done until a moment of the battle. InfoBox
## shows it for what is under the mouse

const SIDES = ["On itself", "On its team", "On the enemies"]

var setup: BattleSetup
var text: BattleText
var _timeline: BattleTimeline
var _events_by_skill: Dictionary[int, Array] = {}

func _init(battle: Battle, timeline: BattleTimeline) -> void:
	setup = battle.setup
	text = BattleText.new(battle)
	_timeline = timeline
	for event in battle.events.events:
		if event.skill != BattleEvent.NONE:
			_events_by_skill.get_or_add(event.skill, []).append(event)

func describe_fighter(id: int, moment: BattleMoment) -> String:
	var fighter := moment.fighters[id]
	var lines := PackedStringArray([
		"%s (fighter %d)" % [setup.fighters[id].creature_id, id],
		"Damage dealt: %d" % fighter.damage_dealt,
		"Damage received: %d" % fighter.damage_received,
		"Clashes won: %d of %d" % [fighter.clashes_won, fighter.clashes_fought],
		"Stamina: %d" % fighter.stamina])
	for buff in fighter.buffs:
		lines.append("%s: %d" % [Defines.BUFF.find_key(buff), fighter.buffs[buff]])
	if fighter.ultimate_active:
		lines.append("%s is active" % setup.fighters[id].ultimate.skill_name)
	return "\n".join(lines)

func describe_attribute(id: int, attribute: Defines.ATTRIBUTE, moment: BattleMoment) -> String:
	return "%s: %s\nAt the start: %s" % [Defines.ATTRIBUTE.find_key(attribute),
		_get_number(moment.fighters[id].attributes[attribute]),
		_get_number(_timeline.get_moment_after(0).fighters[id].attributes[attribute])]

## the generator, the ultimate and the mana of a fighter
func describe_mana(id: int, moment: BattleMoment, time: float) -> String:
	var fighter := moment.fighters[id]
	var mana := "Mana: %d of %d" % [fighter.mana + fighter.undecayable_mana, Defines.MANA_ULTIMATE_COST]
	if fighter.undecayable_mana > 0.0:
		mana += ", %d of it doesn't decay" % fighter.undecayable_mana
	return "\n\n".join([mana, describe_skill(id, setup.get_generator_id(id), time),
		describe_skill(id, setup.get_ultimate_id(id), time)])

func describe_skill(fighter: int, skill_id: int, time: float) -> String:
	var skill := setup.get_skill(skill_id)
	# some descriptions already start with the name
	return "%s: %s\n%s" % [skill.skill_name, skill.description.trim_prefix(skill.skill_name + ": "),
		"\n".join(_get_results(fighter, skill_id, time))]

## what a skill has done until a time
func _get_results(fighter: int, skill_id: int, time: float) -> PackedStringArray:
	var uses := 0
	var last: BattleEvent
	var totals: Array[Dictionary] = [{}, {}, {}] # by side: how much of each thing
	for event: BattleEvent in _events_by_skill.get(skill_id, []):
		if _timeline.times[event.id] > time: continue
		if event.type == BattleEvent.Type.SKILL_TRIGGERED:
			last = event
		if event.type == BattleEvent.Type.SKILL_TRIGGERED or event.type == BattleEvent.Type.ULTIMATE_CAST:
			uses += 1
		var kind := _get_kind(event)
		if kind:
			var total := totals[_get_side(fighter, event.target)]
			total[kind] = total.get(kind, 0.0) + (1.0 if event.type == BattleEvent.Type.BUFF_STARTED else event.amount)

	var lines := PackedStringArray()
	if uses > 0:
		lines.append("Used %d times" % uses if uses > 1 else "Used once")
	for side in SIDES.size():
		var changes := PackedStringArray()
		for kind in totals[side]:
			var amount: float = totals[side][kind]
			if snappedf(amount, 0.1) != 0.0:
				changes.append("%s%s %s" % ["+" if amount > 0.0 and kind != "damage" else "", _get_number(amount), kind])
		if changes:
			lines.append("%s: %s" % [SIDES[side], ", ".join(changes)])
	if last:
		lines.append("Last time: %s" % last.text)
	if lines.is_empty():
		lines.append("Hasn't done anything yet")
	return lines

func _get_number(value: float) -> String:
	return ("%.1f" % value).trim_suffix(".0")

func _get_kind(event: BattleEvent) -> String:
	match event.type:
		BattleEvent.Type.HIT: return "damage"
		BattleEvent.Type.STAMINA_CHANGED: return "stamina"
		BattleEvent.Type.MANA_CHANGED, BattleEvent.Type.UNDECAYABLE_MANA_CHANGED: return "mana"
		BattleEvent.Type.ATTRIBUTE_CHANGED: return Defines.ATTRIBUTE.find_key(event.extra)
		BattleEvent.Type.BUFF_STARTED: return Defines.BUFF.find_key(event.extra)
	return ""

func _get_side(fighter: int, target: int) -> int:
	if target == fighter: return 0
	return 1 if BattleMoment.get_team(target) == BattleMoment.get_team(fighter) else 2
