extends RefCounted
class_name ManaPairing

## Matches generators with ultimates. A pair is clean when the same attribute improves both,
## and those are almost always avoided so the player has to build hybrids

static func is_clean(generator: GeneratorSkill, ultimate: UltimateSkill) -> bool:
	return generator.stat == ultimate.stat

## Returns [GeneratorSkill, UltimateSkill] for a creature. The pair is the same for the whole
## run, so a captured enemy keeps the one it had in battle. The generator can always go with the
## skills of the creature
static func get_pair(creature_id: String, creature_skills: Array[Skill], run_seed: int) -> Array[Skill]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s %s" % [run_seed, creature_id])
	var generators: Array = Utils.get_entries(Defines.generators).filter(func(generator):
		return creature_skills.all(func(skill): return not skill or generator.can_go_with(skill)))
	if generators.is_empty():
		push_error("No generator can go with the skills of %s" % creature_id)
		generators = Utils.get_entries(Defines.generators)
	var generator := generators[rng.randi_range(0, generators.size() - 1)] as GeneratorSkill
	var wants_clean := Utils.chance(Defines.MANA_CLEAN_PAIR_CHANCE, rng)
	var ultimates: Array = Utils.get_entries(Defines.ultimates).filter(
		func(ultimate): return is_clean(generator, ultimate) == wants_clean)
	return [generator, ultimates[rng.randi_range(0, ultimates.size() - 1)]]

## text that explains a creature's pair, for the screens between battles
static func describe(critter: Critter) -> String:
	var pair := get_pair(critter.id, critter.skills, RunManager.run_seed)
	return "Generator - %s: %s\nUltimate - %s: %s" % [pair[0].skill_name, pair[0].get_text(),
		pair[1].skill_name, pair[1].get_text()]
