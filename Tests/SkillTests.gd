extends TestScene

## Checks that the skills, the generators, the ultimates and the buffs do what they say, in small battles made for it:
##   godot --headless --path . res://Tests/SkillTests.tscn

const ATTRIBUTE = 10 # of everyone, if nothing else is said

var _battle: Battle
var _blue: Array[FighterState]
var _red: Array[FighterState]

func run() -> void:
	check("Slipstream earns mana when it gets ahead of an ally", _try_slipstream())
	check("Renown earns mana by its share of the clashes won", _try_renown())
	check("Chorus earns mana when an ally attacks", _try_chorus())
	check("Spite earns mana by the damage before spirit and wisdom", _try_spite())
	check("Scapegoat earns more each time in a row that it's hit", _try_scapegoat())
	check("Scatter and Fixation look at who was hit before", _try_targets())
	check("Grit earns more with less stamina", _try_desperation())
	check("Challenger and Predator look at the stamina of the loser", _try_clash_generators())
	check("Manhunt changes who the team attacks, until the enemy is out of the screen", _try_manhunt())
	check("Mirror Shield attacks back with its share of the strength, and two of them stop", _try_mirror())
	check("Rally puts the whole team with its leader and gives it stamina", _try_rally())
	check("Second Wind gives back the stamina of the clashes that it wins, for a while", _try_second_wind())
	check("Slingshot makes the attack after overtaking stronger", _try_slingshot())
	check("Tag Team moves the winner back and the wisest ally forward, and gives them stamina", _try_tag_team())
	check("Miasma stops the enemies from recovering stamina, for a while", _try_miasma())
	check("Hexstrike answers to debuffs, and only to them", _try_hexstrike())
	check("The skills that attack do it when they have to, each one with its own strength", _try_attacks())
	check("The skills that change a hit do it in order, and every hit pushes a bit", _try_hits())
	check("The skills that change the attacks after a clash do it when they win", _try_links())
	check("The skills that give attributes take them back later", _try_attributes())
	check("The skills that give or take stamina do it", _try_stamina())
	check("Jump and Teleport move as far as they have to", _try_moves())
	check("Every skill, generator and ultimate can be cast and explained", _look_at_texts())

## a battle where the first fighter of the blue team has these skills. The rest have none that matter
func _start(generator: String, ultimate: String, skills: Array = [], red_ultimate := "Nova") -> void:
	var setup := BattleSetup.new()
	for x in Defines.TEAM_SIZE * Defines.NUMBER_OF_TEAMS:
		var fighter := FighterSetup.new()
		fighter.creature_id = "Test %d" % x
		fighter.attributes_mult = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
		fighter.attributes_base = [ATTRIBUTE, ATTRIBUTE, ATTRIBUTE, ATTRIBUTE, 0, 0, 0, 0, 0, 0, 0]
		fighter.generator = Defines.generators.load_entry(generator if x == 0 else "Conquest")
		fighter.ultimate = Defines.ultimates.load_entry(ultimate if x == 0 else red_ultimate)
		if x == 0:
			for skill in skills:
				fighter.skills.append(Defines.skills.load_entry(skill))
		setup.fighters.append(fighter)
	_battle = Battle.new(setup)
	_blue = _battle.state.teams[0].fighters
	_red = _battle.state.teams[1].fighters

func _attack(attacker: FighterState, target: FighterState, potency := 1.0) -> void:
	_battle.attack_handler.cast(attacker, 0, potency, Defines.TARGETING_TYPE.Choose, target)

## the mana that the first fighter earns with something. Its generator has this power
func _earn(action: Callable) -> float:
	var before := _blue[0].mana.regular
	action.call()
	return _blue[0].mana.regular - before

func _power() -> float:
	return _blue[0].mana.generator.power

## the first skill of the first fighter
func _skill() -> Skill:
	return _battle.state.skills.list[0]

## what the skills do when someone wins a clash. Nobody else attacks
func _clash(winner: FighterState, loser: FighterState) -> CmdClashLink:
	var links: Array[FighterState] = []
	return _battle.resolve(CmdClashLink.new(winner, links, loser, 1.0))

func _start_turns(seconds: float) -> void:
	for turn in Defines.seconds_to_turns(seconds):
		_battle.resolve(CmdTurnStart.new())

func _cast_ultimate(fighter: FighterState = _blue[0]) -> void:
	fighter.mana.ultimate.cast()

func _damage_of(fighters: Array[FighterState], action: Callable) -> Array:
	var before := fighters.map(func(fighter): return fighter.dmg_rec)
	action.call()
	return range(fighters.size()).map(func(x): return fighters[x].dmg_rec - before[x])

func _compare(problems: PackedStringArray, title: String, value: Variant, expected: Variant) -> void:
	var equal: bool = value.size() == expected.size() and range(value.size()).all(func(x): return is_equal_approx(value[x], expected[x])) \
		if value is Array else is_equal_approx(value, expected)
	if not equal:
		problems.append("%s: %s instead of %s" % [title, value, expected])

func _try_slipstream() -> PackedStringArray:
	var problems := PackedStringArray()
	_start("Slipstream", "Nova")
	var end_turn := func(): _battle.overtake_handler.process_turn()
	_compare(problems, "at the start", _earn(end_turn), 0.0)
	_blue[0].jump(60) # the second one is 50 ahead
	_compare(problems, "after passing one", _earn(end_turn), _power())
	_compare(problems, "a turn later", _earn(end_turn), 0.0)
	_blue[2].move_to(_blue[0].position_x) # it isn't ahead yet
	_compare(problems, "with an ally at the same place", _earn(end_turn), 0.0)
	_blue[2].jump(-1)
	_blue[3].jump(-200)
	_compare(problems, "when two allies are pushed back", _earn(end_turn), _power() * 2)
	_blue[1].jump(500)
	_compare(problems, "when an ally passes it", _earn(end_turn), 0.0)
	return problems

func _try_renown() -> PackedStringArray:
	var problems := PackedStringArray()
	_start("Renown", "Nova")
	var start_turn := func(): _battle.resolve(CmdTurnStart.new())
	_compare(problems, "without clashes", _earn(start_turn), 0.0)
	_blue[1].clash_won = 1
	_compare(problems, "when an ally won", _earn(start_turn), 0.0)
	_blue[0].clash_won = 3
	_compare(problems, "with three of four", _earn(start_turn), _power() * Defines.TURN_DURATION * 0.75)
	return problems

func _try_chorus() -> PackedStringArray:
	var problems := PackedStringArray()
	_start("Chorus", "Nova")
	_compare(problems, "when an ally attacks", _earn(_attack.bind(_blue[2], _red[0])), _power())
	_compare(problems, "when it attacks", _earn(_attack.bind(_blue[0], _red[0])), 0.0)
	_compare(problems, "when an enemy attacks", _earn(_attack.bind(_red[0], _blue[1])), 0.0)
	return problems

func _try_spite() -> PackedStringArray:
	var problems := PackedStringArray()
	_start("Spite", "Nova", ["Block"])
	_compare(problems, "with a normal attack", _earn(_attack.bind(_red[0], _blue[0])), _power())
	_red[0].attributes[Defines.ATTRIBUTE.Spi].set_base(40).update()
	_blue[0].attributes[Defines.ATTRIBUTE.Wis].set_base(20).update()
	_compare(problems, "with other attributes", _earn(_attack.bind(_red[0], _blue[0])), _power())
	_compare(problems, "with an attack twice as strong", _earn(_attack.bind(_red[0], _blue[0], 2.0)), _power() * 2)
	_compare(problems, "when an ally is hit", _earn(_attack.bind(_red[0], _blue[1])), 0.0)
	return problems

func _try_scapegoat() -> PackedStringArray:
	var problems := PackedStringArray()
	_start("Scapegoat", "Nova")
	for hit in 3:
		_compare(problems, "hit %d" % (hit + 1), _earn(_attack.bind(_red[hit], _blue[0])), _power() * (hit + 1))
	_attack(_blue[0], _red[0])
	_compare(problems, "after an enemy is hit", _earn(_attack.bind(_red[0], _blue[0])), _power() * 4)
	_attack(_red[0], _blue[3])
	_compare(problems, "after an ally is hit", _earn(_attack.bind(_red[0], _blue[0])), _power())
	return problems

func _try_targets() -> PackedStringArray:
	var problems := PackedStringArray()
	for generator in ["Scatter", "Fixation"]:
		_start(generator, "Nova")
		var results := []
		for target in [0, 0, 1, 1, 0]:
			results.append(_earn(_attack.bind(_blue[0], _red[target])) / _power())
			_attack(_blue[1], _red[3]) # the attacks of others don't matter
		_compare(problems, generator, results, [0, 0, 1, 0, 1] if generator == "Scatter" else [0, 1, 0, 1, 0])
	return problems

func _try_desperation() -> PackedStringArray:
	var problems := PackedStringArray()
	_start("Grit", "Nova")
	var start_turn := func(): _battle.resolve(CmdTurnStart.new())
	var regen: float = _blue[0].mana.generator.regen
	_compare(problems, "with full stamina", _earn(start_turn), regen * Defines.TURN_DURATION)
	_blue[0].gain_stamina(-60)
	_compare(problems, "with 60 missing", _earn(start_turn), (regen + _power() * 60) * Defines.TURN_DURATION)
	return problems

func _try_clash_generators() -> PackedStringArray:
	var problems := PackedStringArray()
	for generator in ["Challenger", "Predator"]:
		_start(generator, "Nova")
		var regen: float = _blue[0].mana.generator.regen
		_compare(problems, generator + " over time", _earn(func(): _battle.resolve(CmdTurnStart.new())), regen * Defines.TURN_DURATION)
		var links: Array[FighterState] = []
		var win := func(): _battle.resolve(CmdClashLink.new(_blue[0], links, _red[0], 1.0))
		_compare(problems, generator + " against full stamina", _earn(win), _power() if generator == "Challenger" else 0.0)
		_red[0].gain_stamina(-30)
		_compare(problems, generator + " against 70 stamina", _earn(win), 0.0 if generator == "Challenger" else _power() * 30)
		var lose := func(): _battle.resolve(CmdClashLink.new(_red[0], links, _blue[0], 1.0))
		_compare(problems, generator + " when it loses", _earn(lose), 0.0)
	return problems

func _try_manhunt() -> PackedStringArray:
	var problems := PackedStringArray()
	_start("Conquest", "Manhunt")
	var hit := 100.0
	_cast_ultimate() # the last one of each team is the leader, and the first one is at the back
	if _red.map(func(enemy): return enemy.buffs.has(Defines.BUFF.Mark)) != [true, false, false, false]:
		problems.append("the marked one isn't the one at the back")
	_compare(problems, "an attack to the leader", _damage_of(_red, _attack.bind(_blue[1], _red[3])), [hit, 0, 0, 0])
	_compare(problems, "an attack of an enemy", _damage_of(_blue, _attack.bind(_red[1], _blue[1])), [0, hit, 0, 0])
	var attack_everyone := func(): _battle.attack_handler.cast(_blue[1], 0, 1.0, Defines.TARGETING_TYPE.Enemies)
	_compare(problems, "an attack to everyone", _damage_of(_red, attack_everyone), [hit, hit, hit, hit])
	_red[0].move_to(Defines.RIGHT_BOUNDARY - 50)
	var last := hit * _blue[0].mana.ultimate.power
	_compare(problems, "the one that pushes it out", _damage_of(_red, _attack.bind(_blue[1], _red[3])), [hit, last, last, last])
	if _red[0].buffs.has(Defines.BUFF.Mark):
		problems.append("the mark is still there")
	_compare(problems, "an attack after that", _damage_of(_red, _attack.bind(_blue[1], _red[3])), [0, 0, 0, hit])
	# casting it again moves the mark
	_cast_ultimate()
	_red[1].move_to(2500)
	_cast_ultimate()
	if _red.map(func(enemy): return enemy.buffs.has(Defines.BUFF.Mark)) != [false, true, false, false]:
		problems.append("the mark didn't move with the second cast")
	return problems

func _try_mirror() -> PackedStringArray:
	var problems := PackedStringArray()
	_start("Conquest", "MirrorShield", [], "MirrorShield")
	_cast_ultimate() # the leader is the last one
	_red[1].attributes[Defines.ATTRIBUTE.Wis].set_base(20).update()
	_blue[3].attributes[Defines.ATTRIBUTE.Wis].set_base(40).update()
	var back := 100.0 * _blue[0].mana.ultimate.power
	_compare(problems, "what the attacker gets", _damage_of(_red, _attack.bind(_red[1], _blue[3], 2.0)), [0, back, 0, 0])
	_compare(problems, "attacking another one", _damage_of(_red, _attack.bind(_red[1], _blue[2])), [0, 0, 0, 0])
	_cast_ultimate(_red[0]) # which mirrors the last one
	_compare(problems, "two mirrors", _damage_of(_red, _attack.bind(_red[3], _blue[3])), [0, 0, 0, back])
	for turn in Defines.buffs.load_entry("Mirror").duration_turns:
		_blue[3].buffs.tick_all()
	_compare(problems, "when it ends", _damage_of(_red, _attack.bind(_red[1], _blue[3])), [0, 0, 0, 0])
	return problems

func _try_rally() -> PackedStringArray:
	var problems := PackedStringArray()
	_start("Slipstream", "Rally")
	_blue[1].move_to(900)
	for fighter in _battle.state.fighters:
		fighter.gain_stamina(-80)
	_blue[1].gain_stamina(70) # it can't have more than all of it
	_cast_ultimate()
	_compare(problems, "positions", _blue.map(func(fighter): return fighter.position_x), [900, 900, 900, 900])
	var better: float = 20 + _blue[0].mana.ultimate.stamina
	_compare(problems, "stamina", _battle.state.fighters.map(func(fighter): return fighter.stamina), [better, 100, better, better, 20, 20, 20, 20])
	return problems

func _try_second_wind() -> PackedStringArray:
	var problems := PackedStringArray()
	_start("Slipstream", "SecondWind")
	# what its stamina changes. The clash itself takes it before
	var win := func(winner: FighterState):
		var before := winner.stamina
		winner.gain_stamina(-Defines.STAMINA_LOSS_VICTORY)
		_clash(winner, _red[0])
		return winner.stamina - before
	_compare(problems, "before casting it", win.call(_blue[0]), -Defines.STAMINA_LOSS_VICTORY)
	_cast_ultimate()
	_compare(problems, "stamina", _blue[0].stamina, Defines.MAX_STAMINA)
	_compare(problems, "position", _blue[0].position_x, _red[3].position_x - Defines.CLASH_ENGAGE_RANGE)
	_compare(problems, "after winning", win.call(_blue[0]), 0)
	_compare(problems, "when an ally wins", win.call(_blue[1]), -Defines.STAMINA_LOSS_VICTORY)
	_start_turns(_blue[0].mana.ultimate.duration)
	_compare(problems, "when it ends", win.call(_blue[0]), -Defines.STAMINA_LOSS_VICTORY)
	return problems

func _try_slingshot() -> PackedStringArray:
	var problems := PackedStringArray()
	_start("Conquest", "Slingshot")
	var overtake := func():
		_blue[0].move_to(_battle.state.teams[0].get_front_fighter().position_x + 10)
		_battle.overtake_handler.process_turn()
		for x in range(1, 4):
			_blue[x].move_to(600 - x) # behind again, without passing it
	var attack := func(): return _damage_of(_red, _attack.bind(_blue[0], _red[0]))[0]
	overtake.call()
	_compare(problems, "before casting it", attack.call(), 100)
	_blue[0].move_to(400)
	_battle.overtake_handler.process_turn()
	_cast_ultimate()
	overtake.call() # the three at once
	_compare(problems, "after three", attack.call(), 100 * (1 + 3 * _blue[0].mana.ultimate.power * ATTRIBUTE))
	_compare(problems, "the next one", attack.call(), 100)
	return problems

func _try_tag_team() -> PackedStringArray:
	var problems := PackedStringArray()
	_start("Conquest", "TagTeam")
	var ultimate: TagTeam = _blue[0].mana.ultimate
	_blue[0].attributes[Defines.ATTRIBUTE.Wis].set_base(50).update() # it can't choose itself
	_blue[2].attributes[Defines.ATTRIBUTE.Wis].set_base(30).update()
	var links: Array[FighterState] = []
	var win := func():
		var before := _blue.map(func(fighter): return fighter.position_x)
		_battle.resolve(CmdClashLink.new(_blue[0], links, _red[0], 1.0))
		return range(4).map(func(x): return _blue[x].position_x - before[x])
	for fighter in _blue:
		fighter.gain_stamina(-60)
	_compare(problems, "before casting it", win.call(), [0, 0, 0, 0])
	_cast_ultimate()
	_compare(problems, "after winning", win.call(), [-ultimate.push_back, 0, ultimate.power, 0])
	var better := 40 + ultimate.stamina
	_compare(problems, "stamina", _blue.map(func(fighter): return fighter.stamina), [better, 40, better, 40])
	_blue[2].move_to(_red[3].position_x - Defines.CLASH_ENGAGE_RANGE - 10)
	_compare(problems, "next to the enemies", win.call(), [-ultimate.push_back, 0, 10, 0])
	return problems

func _try_miasma() -> PackedStringArray:
	var problems := PackedStringArray()
	_start("Conquest", "Miasma")
	for fighter in _battle.state.fighters:
		fighter.gain_stamina(-50)
	_cast_ultimate()
	var stamina := func(): return _battle.state.fighters.map(func(fighter): return fighter.stamina)
	for fighter in _battle.state.fighters:
		_battle.fighter_handler.process_turn(fighter)
	var better := 50 + Defines.STAMINA_GAIN_TURN
	_compare(problems, "with poison", stamina.call(), [better, better, better, better, 50, 50, 50, 50])
	_red[0].gain_stamina(10)
	_compare(problems, "what a skill gives", _red[0].stamina, 60)
	for turn in Defines.buffs.load_entry("Poison").duration_turns:
		_red[0].buffs.tick_all()
	_battle.fighter_handler.process_turn(_red[0])
	_compare(problems, "when it ends", _red[0].stamina, 60 + Defines.STAMINA_GAIN_TURN)
	return problems

func _try_hexstrike() -> PackedStringArray:
	var problems := PackedStringArray()
	_start("Conquest", "Miasma", ["Hexstrike"], "MirrorShield")
	var hit := 100.0 * _skill().power
	_compare(problems, "with poison", _damage_of(_red, _cast_ultimate), [hit, hit, hit, hit])
	_compare(problems, "with something good", _damage_of(_red, _cast_ultimate.bind(_red[0])), [0, 0, 0, 0])
	return problems

func _try_attacks() -> PackedStringArray:
	var problems := PackedStringArray()
	var nothing := [0, 0, 0, 0]
	_start("Conquest", "Nova", ["Manablade"])
	_compare(problems, "Manablade", _damage_of(_red, _clash.bind(_blue[0], _red[1])), [0, 100 * _skill().power, 0, 0])
	_compare(problems, "Manablade losing", _damage_of(_red, _clash.bind(_red[1], _blue[0])), nothing)
	_start("Conquest", "Nova", ["Counter"])
	_compare(problems, "Counter", _damage_of(_red, _clash.bind(_red[1], _blue[0])), [0, 100 * _skill().power, 0, 0])
	_compare(problems, "Counter when an ally loses", _damage_of(_red, _clash.bind(_red[1], _blue[1])), nothing)
	_start("Conquest", "Nova", ["Reprisal"])
	_compare(problems, "Reprisal", _damage_of(_red, _clash.bind(_red[1], _blue[1])), [0, 100 * _skill().power, 0, 0])
	_compare(problems, "Reprisal when it loses", _damage_of(_red, _clash.bind(_red[1], _blue[0])), nothing)
	_start("Conquest", "Nova", ["Monk"])
	for x in _skill().losses_needed - 1:
		_compare(problems, "Monk too soon", _damage_of(_red, _clash.bind(_red[1], _blue[0])), nothing)
	_compare(problems, "Monk", _damage_of(_red, _clash.bind(_red[1], _blue[0])), [0, 3 * 100 * _skill().power, 0, 0])
	_start("Conquest", "Nova", ["BloodMage"])
	for x in _skill().attacks_needed - 1:
		_compare(problems, "Bloodmage too soon", _damage_of(_red, _attack.bind(_red[0], _blue[0])), nothing)
	_compare(problems, "Bloodmage", _damage_of(_red, _attack.bind(_red[1], _blue[0])), [0, 100 * _skill().power, 0, 0])
	_start("Conquest", "Nova", ["ShadowCast"])
	_compare(problems, "ShadowCast too soon", _damage_of(_red, _start_turns.bind(_skill().cooldown / 2)), nothing)
	_compare(problems, "ShadowCast", _damage_of(_red, _start_turns.bind(_skill().cooldown / 2)), [0, 0, 0, 100 * _skill().power])
	return problems

func _try_hits() -> PackedStringArray:
	var problems := PackedStringArray()
	var hit := func(attacker: FighterState, target: FighterState, potency := 1.0) -> float:
		return _damage_of([target] as Array[FighterState], _attack.bind(attacker, target, potency))[0]
	_start("Conquest", "Nova", ["Ranger"])
	_compare(problems, "Ranger with full stamina", hit.call(_blue[0], _red[0]), 100)
	_blue[0].gain_stamina(-50)
	_compare(problems, "Ranger with half of it", hit.call(_blue[0], _red[0]), 100 * (1 + _skill().power / 2))
	_start("Conquest", "Nova", ["Sniper"])
	_blue[0].move_to(_red[0].position_x - Defines.SNIPER_DISTANCE / 2.0)
	_compare(problems, "Sniper", hit.call(_blue[0], _red[0]), 100 * (1 + _skill().power / 2))
	_blue[0].move_to(_red[0].position_x - Defines.SNIPER_DISTANCE * 2.0)
	_compare(problems, "Sniper from too far", hit.call(_blue[0], _red[0]), 100 * (1 + _skill().power))
	_start("Conquest", "Nova", ["Recoil"])
	var before := _blue[0].position_x
	_compare(problems, "Recoil", hit.call(_blue[0], _red[0]), 100 * (1 + _skill().power))
	_compare(problems, "how far back Recoil goes", before - _blue[0].position_x, _skill().distance)
	_start("Conquest", "Nova", ["Block"])
	_compare(problems, "Block", hit.call(_red[0], _blue[0]), 100 - _skill().power)
	_compare(problems, "Block with a weak attack", hit.call(_red[0], _blue[0], 0.1), Defines.MIN_PUSH)
	_start("Conquest", "Nova", ["FrostShield"])
	_compare(problems, "FrostShield with a normal attack", hit.call(_red[0], _blue[0]), 100)
	_compare(problems, "FrostShield with a strong one", hit.call(_red[0], _blue[0], 10), _skill().power)
	# hitting itself uses them all
	_start("Conquest", "Nova", ["Block", "Ranger"])
	_blue[0].gain_stamina(-50)
	_compare(problems, "Block after Ranger", hit.call(_blue[0], _blue[0]),
		100 * (1 + _battle.state.skills.list[1].power / 2) - _skill().power)
	_start("Conquest", "Nova", ["FrostShield", "Block", "Recoil"])
	_compare(problems, "FrostShield after the rest", hit.call(_blue[0], _blue[0], 10), _skill().power)
	return problems

func _try_links() -> PackedStringArray:
	var problems := PackedStringArray()
	for skill in ["Berserk", "Triumph", "Charm", "Rogue"]:
		_start("Conquest", "Nova", [skill])
		_blue[0].gain_stamina(-50)
		_red[1].gain_stamina(-50)
		var command := _clash(_blue[0], _red[1])
		_compare(problems, skill, command.damage_mult, _skill().power if skill in ["Triumph", "Charm"] else 1 + _skill().power / 2)
		if command.links != (([_red[0], _red[2], _red[3]] if skill == "Charm" else []) as Array[FighterState]):
			problems.append("%s: these attack the loser: %s" % [skill, command.links])
		_compare(problems, skill + " when an ally wins", _clash(_blue[1], _red[1]).damage_mult, 1)
	return problems

func _try_attributes() -> PackedStringArray:
	var problems := PackedStringArray()
	var get_next := func(attribute: Defines.ATTRIBUTE) -> float: return _blue[0].attributes[attribute].get_next()
	_start("Conquest", "Nova", ["Anger"])
	for x in 2:
		_attack(_red[0], _blue[0])
	_compare(problems, "Anger", get_next.call(Defines.ATTRIBUTE.Pwr), ATTRIBUTE * (1 + 2 * _skill().power))
	_clash(_red[0], _blue[0])
	_compare(problems, "Anger after a clash", get_next.call(Defines.ATTRIBUTE.Pwr), ATTRIBUTE)
	_start("Conquest", "Nova", ["Rogue"])
	_red[0].gain_stamina(-50)
	for x in 2:
		_battle.resolve(CmdClashStart.new(_blue[0], _red[0]))
	_compare(problems, "Rogue", get_next.call(Defines.ATTRIBUTE.Pwr), ATTRIBUTE * (1 + 2 * _skill().power / 2))
	_clash(_red[0], _blue[0])
	_compare(problems, "Rogue after losing", get_next.call(Defines.ATTRIBUTE.Pwr), ATTRIBUTE * (1 + 2 * _skill().power / 2))
	_clash(_blue[0], _red[0])
	_compare(problems, "Rogue after winning", get_next.call(Defines.ATTRIBUTE.Pwr), ATTRIBUTE)
	_start("Conquest", "Nova", ["Focus"])
	_start_turns(3)
	_compare(problems, "Focus", get_next.call(Defines.ATTRIBUTE.Spi), ATTRIBUTE * (1 + 3 * _skill().power))
	_attack(_red[0], _blue[0])
	_compare(problems, "Focus after a hit", get_next.call(Defines.ATTRIBUTE.Spi), ATTRIBUTE)
	_start("Conquest", "Nova", ["Paladin"])
	for x in 2:
		_clash(_blue[0], _red[0])
	_compare(problems, "Paladin", get_next.call(Defines.ATTRIBUTE.Wis), ATTRIBUTE * (1 + 2 * _skill().power))
	_clash(_blue[1], _red[0])
	_compare(problems, "Paladin when an ally clashes", get_next.call(Defines.ATTRIBUTE.Wis), ATTRIBUTE)
	_start("Conquest", "Nova", ["Lancer"])
	var get_bonus := func(ally: FighterState) -> float:
		return _battle.resolve(CmdClashStart.new(ally, _red[0])).blue_strength_bonus
	_compare(problems, "Lancer", [_blue[1], _blue[3], _blue[0]].map(get_bonus), [ATTRIBUTE * _skill().power, 0, 0]) # the second is too far
	return problems

func _try_stamina() -> PackedStringArray:
	var problems := PackedStringArray()
	# what each one of both teams gains after doing something with half of the stamina
	var compare := func(title: String, action: Callable, expected: Array) -> void:
		for fighter in _battle.state.fighters:
			fighter.gain_stamina(50 - fighter.stamina)
		action.call()
		_compare(problems, title, _battle.state.fighters.map(func(fighter): return fighter.stamina - 50), expected)
	_start("Conquest", "Nova", ["Adrenaline"])
	compare.call("Adrenaline", _clash.bind(_red[0], _blue[0]), [_skill().power, 0, 0, 0, 0, 0, 0, 0])
	compare.call("Adrenaline when it wins", _clash.bind(_blue[0], _red[0]), [0, 0, 0, 0, 0, 0, 0, 0])
	_start("Conquest", "Nova", ["Guerrilla"])
	compare.call("Guerrilla", _clash.bind(_red[0], _blue[0]), [0, 0, 0, 0, -_skill().power, 0, 0, 0])
	_start("Conquest", "Nova", ["Sergeant"])
	var gain := _skill().power
	compare.call("Sergeant", _clash.bind(_blue[0], _red[0]), [0, gain, gain, gain, 0, 0, 0, 0])
	_start("Conquest", "Nova", ["BloodRush"])
	compare.call("BloodRush with a weak attack", _attack.bind(_blue[0], _red[0], _skill().power / 100 * 0.9), [0, 0, 0, 0, 0, 0, 0, 0])
	compare.call("BloodRush", _attack.bind(_blue[0], _red[0], _skill().power / 100 * 1.1), [_skill().stamina_to_gain, 0, 0, 0, 0, 0, 0, 0])
	return problems

func _try_moves() -> PackedStringArray:
	var problems := PackedStringArray()
	_start("Conquest", "Nova", ["Jump"])
	var jump := func() -> float:
		var before := _blue[0].position_x
		_start_turns(_skill().cooldown)
		return _blue[0].position_x - before
	_compare(problems, "Jump", jump.call(), ATTRIBUTE * Defines.MOVE_SPEED * _skill().power / Defines.TURN_DURATION)
	_blue[0].move_to(_red[3].position_x - Defines.CLASH_ENGAGE_RANGE - 10)
	_compare(problems, "Jump next to the enemies", jump.call(), 10)
	_start("Conquest", "Nova", ["Teleport"])
	var walk := func(spirit: float) -> float:
		_blue[0].attributes[Defines.ATTRIBUTE.Spi].set_base(spirit).update()
		return _battle.resolve(CmdWalk.new(_blue[0], 30)).distance
	_compare(problems, "Teleport", walk.call(3 * ATTRIBUTE / _skill().power), 90)
	_compare(problems, "Teleport with little spirit", walk.call(ATTRIBUTE / 2.0), 30)
	return problems

## a creature with each one fights a whole battle, and the screens have something to say about it
func _look_at_texts() -> PackedStringArray:
	var problems := PackedStringArray()
	for registry: Registry in [Defines.skills, Defines.generators, Defines.ultimates]:
		var names := {}
		for skill: Skill in Utils.get_entries(registry):
			if not skill.skill_name or not skill.get_text() or skill.get_text().ends_with(".") or "{" in skill.get_text():
				problems.append("%s has no name, or its text is wrong: %s" % [skill.resource_path, skill.get_text()])
			if skill.skill_name in names:
				problems.append("%s is twice" % skill.skill_name)
			names[skill.skill_name] = true
	for ultimate in Defines.ultimates.get_all_string_ids():
		_start("Grit", ultimate, [], ultimate)
		_battle.simulator.simulate()
		var report := BattleReport.new(_battle)
		if report.end.stats.fighters[0].casts == 0:
			problems.append("%s was never cast" % ultimate)
		var text := BattleText.new(_battle)
		for event in _battle.events.events:
			if "<null>" in text.describe(event):
				problems.append("%s: %s" % [ultimate, text.describe(event)])
				break
		for id in _battle.state.fighters.size():
			report.describe_mana(id, report.end)
			report.describe_fighter(id, report.end)
	return problems
