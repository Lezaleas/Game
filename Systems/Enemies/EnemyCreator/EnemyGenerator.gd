@tool
extends EditorScript

# Set this to the path of the template you want to generate enemies from
const TEMPLATE_PATH = "res://Systems/Enemies/EnemyCreator/8.tres"

func _run():
	var template = ResourceLoader.load(TEMPLATE_PATH) as EnemyTemplate
	if not template:
		push_warning("Failed to load template at " + TEMPLATE_PATH)
		print("Failed to load template at ", TEMPLATE_PATH)
		return
		
	for stage in range(Defines.NUMBER_OF_STAGES):
		_generate_stage_enemy(template, stage)

func _generate_stage_enemy(template: EnemyTemplate, stage: int):
	var enemy_id = template.get("id_" + str(stage))
	if enemy_id == null or enemy_id == "":
		push_warning("Skipping stage %d because id is empty" % stage)
		print("Skipping stage %d because id is empty" % stage)
		return
		
	var target_dir = Defines.ENEMIES_FOLDER + "Stage" + str(stage) + "/"
	# Ensure the directory exists
	var dir = DirAccess.open(Defines.ENEMIES_FOLDER)
	if dir == null:
		push_warning("Failed to open target directory: " + Defines.ENEMIES_FOLDER)
		print("Failed to open target directory: " + Defines.ENEMIES_FOLDER)
		return
		
	if not dir.dir_exists("Stage" + str(stage)):
		dir.make_dir("Stage" + str(stage))
		
	var target_path = target_dir + enemy_id + ".tres"
	
	var enemy: EnemyData
	if ResourceLoader.exists(target_path):
		enemy = ResourceLoader.load(target_path)
		print("Updating existing enemy at: ", target_path)
	else:
		enemy = EnemyData.new()
		print("Creating new enemy at: ", target_path)
		
	enemy.id = enemy_id
	enemy.sprite = template.get("sprite_" + str(stage))
	
	# Calculate attributes
	var base_power = Defines.ENEMY_STAGE_POWER[stage]
	var mults = Defines.ENEMY_ATTRIBUTE_MULT
	
	if enemy.attributes_base.size() < Defines.ATTRIBUTE.size():
		enemy.attributes_base.resize(Defines.ATTRIBUTE.size())
		enemy.attributes_base.fill(0)
		
	enemy.attributes_base[Defines.ATTRIBUTE.Pwr] = int(base_power * mults[template.attribute_pow])
	enemy.attributes_base[Defines.ATTRIBUTE.Spi] = int(base_power * mults[template.attribute_spi])
	enemy.attributes_base[Defines.ATTRIBUTE.Wis] = int(base_power * mults[template.attribute_wis])
	enemy.attributes_base[Defines.ATTRIBUTE.Agi] = int(base_power * mults[template.attribute_agi])
	
	# Gather skills and passives for this stage
	var active_skills: Array[Skill] = []
	var passives: Array[Skill] = []
	
	for i in range(stage + 1):
		var skill = template.get("skill_" + str(i))
		if skill != null:
			active_skills.append(skill)
			
		var passive = template.get("passive_" + str(i))
		if passive != null:
			passives.append(passive)
			
	# Pad arrays with empty slots to match EnemyData's expected size
	active_skills.resize(Defines.SKILL_SLOTS)
	passives.resize(Defines.SKILL_SLOTS)
		
	enemy.skills = active_skills
	enemy.passives = passives
	
	# Force an icon update if the method exists
	if enemy.has_method("_update_icon"):
		enemy._update_icon()
	
	var err = ResourceSaver.save(enemy, target_path)
	if err != OK:
		push_warning("Failed to save enemy at %s (Error code: %d)" % [target_path, err])
		print("Failed to save enemy at %s (Error code: %d)" % [target_path, err])
	else:
		print("Successfully saved enemy at ", target_path)
