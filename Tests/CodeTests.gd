extends TestScene

## Checks that the rules of the battles and the screen that shows them stay apart, by reading the code:
##   godot --headless --path . res://Tests/CodeTests.tscn

const RULES = [
	"res://Systems/Battle/Logic", "res://Systems/Battle/State",
	"res://Systems/Mana/Logic", "res://Systems/Mana/State", "res://Systems/Mana/Data",
	"res://Systems/Skills/Logic", "res://Systems/Skills/State", "res://Systems/Skills/Data",
]
# these prepare a battle before it starts, so they can use the run
const BEFORE_BATTLE = ["BattleSetup.gd", "ManaPairing.gd", "SkillGrid.gd"]
const SCREEN = ["res://Systems/Battle/Visuals", "res://Systems/Battle/UI"]

# what the rules can't use, and why
const NOT_IN_RULES = {
	"Defines\\.Visuals|AudioBus|BattleView|BattlePlayer|BattleAnimator|BattleTimeline|FighterView|Sprite2D|Tween": "is part of the screen",
	"\\bawait\\b|get_tree\\(|Timer\\b|_process\\(": "waits for the screen",
	"\\bEventBus\\b|\\bRunManager\\b|\\bProgressionManager\\b": "is outside of the battle",
	"(?<!\\.)\\b(randi|randf|randi_range|randf_range|randomize|randfn)\\(|\\.shuffle\\(|pick_random\\(|\\bTime\\.": "gives a different battle each time. Use the rng of the battle",
}
# what the screen can't use. BattleInstance fights the battle, so it's the only one that can
const NOT_IN_SCREEN = {
	"battle\\.state|simulator|\\bBattleState\\b|\\bFighterState\\b": "is the battle when it's already over. Use the BattleMoment",
}
const NOT_IN_DRAWING = {
	"\\bawait\\b|create_tween\\(|Timer\\b|\\.play\\(": "moves by itself. Everything has to depend on the time of the timeline",
}

func run() -> void:
	check("The rules don't know about the screen, or anything outside of the battle", _find(RULES, NOT_IN_RULES, BEFORE_BATTLE))
	check("The screen only reads the log", _find(SCREEN, NOT_IN_SCREEN, ["BattleInstance.gd"]))
	check("Nothing on the field moves by itself", _find([SCREEN[0]], NOT_IN_DRAWING))

func _find(folders: Array, forbidden: Dictionary, exceptions: Array = []) -> PackedStringArray:
	var problems := PackedStringArray()
	var files := 0
	for folder in folders:
		for path in _get_scripts(folder):
			if path.get_file() in exceptions: continue
			files += 1
			var lines := FileAccess.get_file_as_string(path).split("\n")
			for x in lines.size():
				var code := lines[x].get_slice("#", 0)
				for pattern in forbidden:
					var found := RegEx.create_from_string(pattern).search(code)
					if found:
						problems.append("%s:%d: %s %s" % [path, x + 1, found.get_string(), forbidden[pattern]])
	if files == 0:
		problems.append("There are no scripts in %s" % [folders])
	return problems

func _get_scripts(folder: String) -> PackedStringArray:
	var paths := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() == "gd":
			paths.append(folder.path_join(file))
	for child in DirAccess.get_directories_at(folder):
		paths.append_array(_get_scripts(folder.path_join(child)))
	return paths
