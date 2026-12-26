extends Node
class_name SharedRun

## A tool that fights many battles without showing them. Several copies of the game share the work,
## because each of them only uses one part of the processor. Extend it and write the functions that
## start with "_" and do nothing here.
##
## Options, after "--" and separated by spaces:
##   seed=1         other battles
##   processes=4    how many copies of the game share the work

const PART_FILE = "user://run_part_%d.json"

var options := {"seed": 1, "processes": maxi(1, OS.get_processor_count() / 2), "part": -1}

## the options of this tool and their values if you don't write them
func _get_default_options() -> Dictionary:
	return {}

## returns false if it can't start. It has to say why
func _prepare() -> bool:
	return true

## does one of the parts, from 0 to options.processes - 1. What it returns has to fit in a JSON file
func _work(_part: int) -> Dictionary:
	return {}

## with what each part returned
func _finish(_parts: Array[Dictionary]) -> void:
	pass

func _ready() -> void:
	options.merge(_get_default_options())
	if not _read_options() or not _prepare():
		get_tree().quit(1)
	elif options.part >= 0: # started by another one to help it
		save_data(PART_FILE % options.part, _work(options.part))
		get_tree().quit()
	else:
		get_tree().quit(0 if _share_work() else 1)

func _read_options() -> bool:
	for argument in OS.get_cmdline_user_args():
		var key := argument.get_slice("=", 0)
		if not key in options or not "=" in argument:
			printerr("There is no option like %s. The options are: %s" % [argument, ", ".join(options.keys())])
			return false
		var value := argument.get_slice("=", 1)
		options[key] = value if options[key] is String else int(value)
	options.processes = maxi(1, options.processes)
	return true

func _share_work() -> bool:
	var start := Time.get_ticks_msec()
	print("Fighting with %d processes..." % options.processes)
	var helpers := {} # part: id of its process
	for part in range(1, options.processes):
		DirAccess.remove_absolute(PART_FILE % part)
		helpers[part] = OS.create_process(OS.get_executable_path(), ["--headless", "--path",
			ProjectSettings.globalize_path("res://"), scene_file_path, "--"] + _get_arguments(part))
	var parts: Array[Dictionary] = [_work(0)]
	for part in helpers:
		while helpers[part] > 0 and OS.is_process_running(helpers[part]):
			OS.delay_msec(20)
		parts.append(load_data(PART_FILE % part))
		DirAccess.remove_absolute(PART_FILE % part)
		if parts[part].is_empty():
			printerr("Part %d of the battles failed" % part)
			return false
	print("Took %.0f seconds" % ((Time.get_ticks_msec() - start) / 1000.0))
	_finish(parts)
	return true

func _get_arguments(part: int) -> Array:
	var arguments := []
	for key in options:
		arguments.append("%s=%s" % [key, part if key == "part" else options[key]])
	return arguments

## for one of the battles. The battle is the same no matter which part does it
func get_rng(index: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([options.seed, index])
	return rng

## a creature of the stage with random skills, generator and ultimate
func get_random_fighter(stage: int, number_of_skills: int, rng: RandomNumberGenerator) -> FighterSetup:
	var fighter := FighterSetup.from_enemy(pick_enemy(stage, rng), rng.randi()) # with any mana pair
	var skills := Utils.get_entries(Defines.skills)
	fighter.skills.clear()
	while fighter.skills.size() < number_of_skills:
		var skill: Skill = skills[rng.randi_range(0, skills.size() - 1)]
		if not skill in fighter.skills and fighter.generator.can_go_with(skill):
			fighter.skills.append(skill)
	return fighter

func pick_enemy(stage: int, rng: RandomNumberGenerator) -> EnemyData:
	var enemies := Utils.get_entries(Defines.enemies_by_level[stage])
	while enemies.is_empty() and stage > 0: # some stages have no enemies yet
		stage -= 1
		enemies = Utils.get_entries(Defines.enemies_by_level[stage])
	return enemies[rng.randi_range(0, enemies.size() - 1)]

func save_data(path: String, data: Dictionary) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(data))

func load_data(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return data if data is Dictionary else {}
