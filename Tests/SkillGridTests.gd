extends TestScene

## Checks the rules for picking skills (SkillGrid), and the skills that can't go with a generator:
##   godot --headless --path . res://Tests/SkillGridTests.tscn

const RUNS = 40 # each with other mana pairs
const CHANGES = 60 # things the player does in each run

var _rng := RandomNumberGenerator.new()

func run() -> void:
	var generators := Utils.get_entries(Defines.generators)
	var before := generators.map(func(generator): return generator.exclusive_skills)
	check("Nothing is out of reach of a generator without exclusive skills", _pick_everything())
	# each generator with different ones, so there is always one that can go with a creature
	var skills := _pick_skills(Utils.get_entries(Defines.skills).size())
	var amount := skills.size() / generators.size()
	for x in generators.size():
		generators[x].exclusive_skills = skills.slice(x * amount, (x + 1) * amount)
	check("The rules hold after any change", _change_things())
	check("The generator of a creature can go with its skills", _compare_pairs())
	check("A skill that can't go with the generator can't be picked, and the texts say so", _pick_exclusive())
	check("A saved pick that became exclusive isn't used in battle", _load_old_pick())
	for x in generators.size():
		generators[x].exclusive_skills = before[x]

func _start_run(run_seed: int) -> void:
	_rng.seed = run_seed
	RunManager.run_seed = run_seed
	RunManager.heroes = []
	for x in Defines.TEAM_SIZE:
		var hero := HeroState.new()
		hero.id = x
		hero.critter = _create_critter()
		hero.picks[x] = 0
		RunManager.heroes.append(hero)

## with a skill in some of its slots, starting by the first
func _create_critter() -> Critter:
	var enemies := Utils.get_entries(Defines.enemies)
	var critter := Critter.new()
	critter.id = enemies[_rng.randi_range(0, enemies.size() - 1)].id
	var skills := _pick_skills(_rng.randi_range(1, Defines.SKILL_SLOTS))
	for x in skills.size():
		critter.skills[x] = skills[x]
	return critter

func _pick_skills(amount: int) -> Array[Skill]:
	var skills: Array[Skill] = []
	var all := Utils.get_entries(Defines.skills)
	while skills.size() < amount:
		var skill: Skill = all[_rng.randi_range(0, all.size() - 1)]
		if not skill in skills:
			skills.append(skill)
	return skills

func _create_item() -> EquipmentState:
	var item := EquipmentState.new()
	item.type = _rng.randi_range(0, Defines.EQUIP_TYPE.size() - 1) as Defines.EQUIP_TYPE
	item.skill = _pick_skills(1)[0] if Utils.chance(80, _rng) else null
	return item

func _pick_everything() -> PackedStringArray:
	var problems := PackedStringArray()
	_start_run(0)
	for hero in RunManager.heroes:
		for generator in Utils.get_entries(Defines.generators):
			if generator.exclusive_skills.is_empty():
				for skill in Utils.get_entries(Defines.skills):
					if not generator.can_go_with(skill):
						problems.append("%s with %s" % [skill, generator])
	return problems

func _change_things() -> PackedStringArray:
	var problems := PackedStringArray()
	var refused := 0
	for x in RUNS:
		_start_run(x)
		for i in CHANGES:
			var hero := RunManager.heroes[_rng.randi_range(0, Defines.TEAM_SIZE - 1)]
			var change := _rng.randi_range(0, 9)
			var done := ""
			if change == 0:
				SkillGrid.give_critter(hero, _create_critter())
				done = "a new creature"
			elif change == 1:
				SkillGrid.give_critter(hero, RunManager.heroes[_rng.randi_range(0, Defines.TEAM_SIZE - 1)].critter)
				done = "a trade"
			elif change == 2:
				hero.equip(_create_item())
				done = "an item"
			elif change == 3:
				hero.unequip(_rng.randi_range(0, Defines.EQUIP_TYPE.size() - 1) as Defines.EQUIP_TYPE)
				done = "taking off an item"
			else:
				var column := _rng.randi_range(0, Defines.TEAM_SIZE - 1)
				var slot := _rng.randi_range(0, Defines.SKILL_SLOTS - 1)
				var options := SkillGrid.get_options(hero, column, slot)
				if options.is_empty(): continue
				var skill: Skill = options[_rng.randi_range(0, options.size() - 1)]
				refused += int(not SkillGrid.get_generator(hero).can_go_with(skill))
				SkillGrid.toggle_pick(hero, column, slot, skill)
				done = "picking %s" % skill
			for other in RunManager.heroes:
				var problem := _find_broken_rule(other)
				if problem:
					problems.append("run %d, fighter %d after %s: %s" % [x, other.id, done, problem])
	if refused == 0:
		problems.append("it never tried to pick an exclusive skill")
	return problems

func _find_broken_rule(hero: HeroState) -> String:
	var slots := {}
	var names := {}
	for column in hero.picks.size():
		if hero.picks[column] == SkillGrid.NONE: continue
		var skill := SkillGrid.get_pick(hero, column)
		if not skill:
			return "picked nothing on column %d" % column
		if hero.picks[column] in slots:
			return "two skills of slot %d" % hero.picks[column]
		if skill.skill_name in names:
			return "%s twice" % skill
		if not SkillGrid.get_generator(hero).can_go_with(skill):
			return "%s with %s" % [skill, SkillGrid.get_generator(hero)]
		slots[hero.picks[column]] = true
		names[skill.skill_name] = true
	var in_battle := FighterSetup.from_hero(hero, RunManager.heroes, RunManager.run_seed).skills
	if in_battle.size() != names.size() or in_battle.any(func(skill): return not skill.skill_name in names):
		return "picked %s and takes %s to battle" % [names.keys(), in_battle]
	return ""

func _compare_pairs() -> PackedStringArray:
	var problems := PackedStringArray()
	for enemy: EnemyData in Utils.get_entries(Defines.enemies):
		var caught := Critter.from_enemy(enemy)
		for run_seed in RUNS:
			var setup := FighterSetup.from_enemy(enemy, run_seed)
			for skill in enemy.skills:
				if skill and not setup.generator.can_go_with(skill):
					problems.append("%s has %s and %s" % [enemy.id, setup.generator, skill])
			if ManaPairing.get_pair(caught.id, caught.skills, run_seed) != [setup.generator, setup.ultimate]:
				problems.append("%s changes its mana pair when it's caught" % enemy.id)
	return problems

func _pick_exclusive() -> PackedStringArray:
	var problems := PackedStringArray()
	_start_run(1)
	var hero := RunManager.heroes[0]
	var generator := SkillGrid.get_generator(hero)
	var skill := generator.exclusive_skills[0]
	RunManager.heroes[1].critter.skills = [skill, null, null, null] as Array[Skill]
	hero.picks = [-1, -1, -1, -1] as Array[int]
	SkillGrid.toggle_pick(hero, 1, 0, skill)
	if SkillGrid.is_picked(hero, 1, 0, skill) or hero.picks[1] != SkillGrid.NONE:
		problems.append("%s was picked with %s" % [skill, generator])
	if not skill.skill_name in ManaPairing.describe(hero.critter):
		problems.append("the text doesn't say it: %s" % ManaPairing.describe(hero.critter))
	# the skill screen
	var screen: SkillSelection = load("res://Systems/Run/Visuals/SkillSelection/SkillSelection.tscn").instantiate()
	add_child(screen)
	screen.display(hero)
	var found := false
	for icon: SkillIcon in screen.find_children("*", "SkillIcon", true, false):
		if icon.disabled == generator.can_go_with(icon.skill):
			problems.append("%s looks wrong with %s" % [icon.skill, generator])
		if icon.skill == skill:
			found = true
			icon.mouse_entered.emit()
			if not generator.skill_name in screen.info_panel.description.text:
				problems.append("the screen doesn't say why: %s" % screen.info_panel.description.text)
	if not found:
		problems.append("%s isn't on the screen" % skill)
	screen.free()
	return problems

func _load_old_pick() -> PackedStringArray:
	_start_run(2)
	var hero := RunManager.heroes[0]
	var skill := SkillGrid.get_generator(hero).exclusive_skills[0]
	RunManager.heroes[1].critter.skills = [skill, null, null, null] as Array[Skill]
	hero.picks = [-1, 0, -1, -1] as Array[int]
	var skills := FighterSetup.from_hero(hero, RunManager.heroes, RunManager.run_seed).skills
	return PackedStringArray() if skills.is_empty() else PackedStringArray(["it takes %s to battle" % [skills]])
