extends CanvasLayer

var debug_label: Label
var _registry_entries: Dictionary = {}
var _registry_lock := Mutex.new() # battles can ask from several threads

func _ready() -> void:
	debug_label = Label.new()
	debug_label.visible = true
	debug_label.position = Defines.Visuals.DEBUG_TEXT_POSITION
	add_child(debug_label)

## debug function
func show_debug(text: String) -> void:
	debug_label.text = text
	debug_label.visible = true

func hide_debug() -> void:
	debug_label.visible = false


## returns everything in a registry, always in the same order. It stays loaded, so it's fast to ask again
func get_entries(registry: Registry) -> Array:
	_registry_lock.lock()
	if not _registry_entries.has(registry):
		_registry_entries[registry] = registry.get_all_string_ids().map(registry.load_entry)
	var entries: Array = _registry_entries[registry]
	_registry_lock.unlock()
	return entries

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("exit_game"): get_tree().quit()
	if event.is_action_pressed("toggle_fullscreen"): toggle_fullscreen()

func toggle_fullscreen() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)		
		
func start_arena():
	var arena = Arena.new()
	arena.start_arena()
	
## Returns a number between 1 and max_value inclusive.
## Pass the RNG instance you want to use.
func roll_dice(max_value: int, rng: RandomNumberGenerator) -> int:
	return rng.randi_range(1, max_value)

## Returns true with the given percent chance.
## Example: 20.0 = 20% chance.
func chance(percent: float, rng: RandomNumberGenerator) -> bool:
	return rng.randf() < percent / 100.0

## receives a herostate and a fighterstate and writes the hero properties on the fighter
func HeroToFighter(hero:HeroState, fighter:FighterState, team: Array[HeroState] = RunManager.heroes) -> FighterState:

	var base_attributes: = hero.get_base_attributes()
	var equipment_attributes: = hero.get_equip_attributes()
	for x in range(Defines.ATTRIBUTE.size()):	#set attributes
		fighter.attributes[x].base = base_attributes[x]
		fighter.attributes[x].mult = hero.attributes_mult[x]
		fighter.attributes[x].base += equipment_attributes[x]

	fighter.skills = SkillGrid.get_skills(hero, team) + hero.passives
	fighter.sprite = hero.critter.sprite
	fighter.creature_id = hero.critter.id
	return fighter

func get_enemy_registry(level: int) -> Array[EnemyData]:
	var result: Array[EnemyData] = []

	for resource in Defines.enemies_by_level[level].load_all_blocking().values():
		result.append(resource as EnemyData)

	return result

func _non_null(s):
	return s != null
	
## receives a enemydata and a fighterstate and writes the hero properties on the fighter
func EnemyToFighter(enemy:EnemyData, fighter:FighterState) -> FighterState:
	for x in range(Defines.ATTRIBUTE.size()):
		fighter.attributes[x].base = enemy.attributes_base[x]
		fighter.attributes[x].mult = enemy.attributes_mult[x]

	fighter.skills = (enemy.skills.duplicate(true) + enemy.passives.duplicate(true)).filter(_non_null)

	fighter.sprite = enemy.sprite
	fighter.enemy_data = enemy
	fighter.creature_id = enemy.id
	return fighter

func _on_reduce_stats_pressed() -> void:
	for hero in RunManager.heroes:
		if not hero:
			continue
		for attr in Defines.MAIN_ATTRIBUTES:
			var new_val = hero.critter.attributes[attr] - 1
			if new_val < 0:
				push_warning("Hero %s attribute %s would go below 0; clamped to 0" % [hero.id, attr])
				hero.critter.attributes[attr] = 0
			else:
				hero.critter.attributes[attr] = new_val
	print("Reduced main stats of all heroes by 1.")
