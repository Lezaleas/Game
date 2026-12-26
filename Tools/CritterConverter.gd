@tool
extends EditorScript

func _run() -> void:
	# ensure output directory exists
	DirAccess.make_dir_recursive_absolute(Defines.CRITTERS_FOLDER)
	
	var count = 0
	
	for x in range(Defines.NUMBER_OF_STAGES):
		var stage = "Stage%d" % x
		var stage_path = Defines.ENEMIES_FOLDER + stage
		var stage_dir = DirAccess.open(stage_path)
		if stage_dir:
			stage_dir.list_dir_begin()
			var file_name = stage_dir.get_next()
			while file_name != "":
				if file_name.ends_with(".tres") and not file_name.begins_with("."):
					var enemy = ResourceLoader.load(stage_path + "/" + file_name) as EnemyData
					if enemy:
						var critter = Critter.from_enemy(enemy)
						
						var save_path = Defines.CRITTERS_FOLDER + file_name.replace(".tres", "_" + stage + ".tres")
						var err = ResourceSaver.save(critter, save_path)
						if err == OK:
							count += 1
							print("Converted: ", enemy.id, " -> ", save_path)
						else:
							push_warning("Failed to save critter: " + save_path)
				file_name = stage_dir.get_next()
	print("Done! Converted ", count, " enemies to critters.")
