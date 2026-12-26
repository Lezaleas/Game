extends RefCounted
class_name EnemyGrades
## Shows in the level editor how strong the main attributes of an enemy are for its stage

## returns a number for each main attribute, from 1 (weak) to 5 (strong)
static func get_grades(enemy: EnemyData) -> Array[int]:
	var stage := enemy.resource_path.get_base_dir().get_file().trim_prefix("Stage").to_int()
	var first_power: float = Defines.ENEMY_STAGE_POWER[0]
	var grades: Array[int] = []
	for attribute in Defines.MAIN_ATTRIBUTES:
		# what the attribute would be on an enemy of the first stage
		var value := roundf(enemy.attributes_base[attribute] * first_power / Defines.ENEMY_STAGE_POWER[stage])
		var passed := Defines.ENEMY_ATTRIBUTE_MULT.filter(func(mult): return value > first_power * mult)
		grades.append(mini(passed.size() + 1, Defines.ENEMY_ATTRIBUTE_MULT.size()))
	return grades

## returns the grades as text, each one with the color of its attribute
static func get_text(grades: Array[int], separator := "") -> String:
	var texts := []
	for x in range(grades.size()):
		texts.append("[color=#%s]%d[/color]" % [Defines.Visuals.ATTRIBUTE_COLORS[x].to_html(), grades[x]])
	return separator.join(texts)
