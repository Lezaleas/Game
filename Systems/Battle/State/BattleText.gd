extends RefCounted
class_name BattleText

## Puts the log of a battle into words

var battle: Battle

func _init(_battle: Battle) -> void:
	battle = _battle

## writes the whole battle to a text file, to look for problems in the rules. Each event is under the one
## that caused it
func save(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if not file:
		push_warning("The text of the battle couldn't be written to " + path)
		return
	var lines := PackedStringArray()
	for x in battle.setup.fighters.size():
		lines.append("%s: %s" % [get_fighter_name(x), battle.setup.fighters[x].skills])
	var depths := PackedInt32Array()
	for event in battle.events.events:
		var depth := 0 if event.cause == BattleEvent.NONE else depths[event.cause] + 1
		depths.append(depth)
		lines.append("    ".repeat(depth) + describe(event))
	file.store_string("\n".join(lines))

func get_fighter_name(id: int) -> String:
	return "%s (%d)" % [battle.setup.fighters[id].creature_id, id] if id != BattleEvent.NONE else "nobody"

func get_skill_name(id: int) -> String:
	return battle.setup.get_skill(id).skill_name if id != BattleEvent.NONE else ""

func describe(event: BattleEvent) -> String:
	var text := _describe_change(event)
	if event.skill != BattleEvent.NONE and event.type != BattleEvent.Type.ULTIMATE_CAST:
		text += " [%s]" % get_skill_name(event.skill)
	return text

func _describe_change(event: BattleEvent) -> String:
	var source := get_fighter_name(event.source)
	var target := get_fighter_name(event.target)
	match event.type:
		BattleEvent.Type.TURN_STARTED: return "\n--- Turn %d ---" % event.turn
		BattleEvent.Type.WALKED: return "%s walks %d, to %d" % [target, event.amount, event.after]
		BattleEvent.Type.MOVED: return "%s moves %d, to %d" % [target, event.amount, event.after]
		BattleEvent.Type.CLASH_STARTED: return "%s and %s clash" % [source, target]
		BattleEvent.Type.CLASH_WON: return "%s wins the clash against %s, %d to %d" % [
			source, target, event.amount, event.after]
		BattleEvent.Type.CLASH_EVADED: return "%s evades the attacks of the clash" % target
		BattleEvent.Type.CLASH_CRITICAL: return "Critical clash, damage x%.1f" % event.amount
		BattleEvent.Type.CAST: return "%s attacks %s" % [source, target if event.target != BattleEvent.NONE else "several"]
		BattleEvent.Type.HIT: return "%s hits %s for %d, now at %d%s" % [
			source, target, event.amount, event.after, " (critical)" if event.extra else ""]
		BattleEvent.Type.DAMAGE_CHANGED: return "damage %+d%s" % [event.amount, _get_rule(event)]
		BattleEvent.Type.WALK_CHANGED: return "distance %+d" % event.amount
		BattleEvent.Type.STRENGTH_CHANGED: return "strength of %s %+d%s" % [
			target, event.amount, ", which wins the clash" if event.extra else ""]
		BattleEvent.Type.EVADED: return "%s evades the attack of %s" % [target, source]
		BattleEvent.Type.STAMINA_CHANGED: return "%s: stamina %+d, now %d" % [target, event.amount, event.after]
		BattleEvent.Type.ATTRIBUTE_CHANGED: return "%s: %s %+.1f, now %.1f" % [
			target, Defines.ATTRIBUTE.find_key(event.extra), event.amount, event.after]
		BattleEvent.Type.MANA_CHANGED: return "%s: mana %+.1f, now %.1f" % [target, event.amount, event.after]
		BattleEvent.Type.UNDECAYABLE_MANA_CHANGED: return "%s: undecayable mana %+.1f, now %.1f" % [
			target, event.amount, event.after]
		BattleEvent.Type.RELAY_MOVED: return "%s earns mana now%s" % [
			target, ", because %s ran out of time" % source if event.source != BattleEvent.NONE else ""]
		BattleEvent.Type.ULTIMATE_CAST: return "%s casts %s" % [source, get_skill_name(event.skill)]
		BattleEvent.Type.ULTIMATE_ENDED: return "The ultimate of %s ends" % source
		BattleEvent.Type.BUFF_STARTED: return "%s gets %s for %d turns" % [
			target, Defines.BUFF.find_key(event.extra), event.amount]
		BattleEvent.Type.BUFF_ENDED: return "%s loses %s" % [target, Defines.BUFF.find_key(event.extra)]
		BattleEvent.Type.SKILL_TRIGGERED: return "%s %s" % [source, event.text]
		BattleEvent.Type.BATTLE_ENDED: return "Battle ended! Team %d wins!" % event.extra
	return str(event)

## why a hit changed, when it wasn't because of a skill
func _get_rule(event: BattleEvent) -> String:
	if event.skill != BattleEvent.NONE: return ""
	return " (critical)" if battle.events.events[event.cause].extra else " (the minimum)"
