extends TestScene

## Checks the battle screen, its controls and the colors of the settings, on the real screen but without a window:
##   godot --headless --path . res://Tests/ScreenTests.tscn

const BATTLES = [0, 7, 33, 57, 120, 165, 210, 301]
const MOMENTS = 25 # of each battle
const FRAME = 1.0 / 60.0
const TEMP_FILE = "user://test_last_battle.tres"
const MIN_CONTRAST = 4.5 # what is recommended for text

func run() -> void:
	check("Any moment looks the same, coming from the start or from anywhere else", _compare_moments())
	check("What it shows at the end is how the battle ended", _compare_ends())
	check("The controls go where they say", _use_controls())
	check("Every panel can change to its numbers and back during the battle", _show_numbers())
	check("The summary opens when the battle ends, and capturing and leaving still work", _use_summary())
	check("The last battle shows the same after saving and loading it", _keep_last_battle())
	check("The last battle can be watched again, and it changes nothing", _watch_last_battle())
	check("The screen of each fighter shows its numbers in the last battle", _show_fighter_screens())
	check("The battle fills windows of any shape", _change_window())
	check("The information of each skill is about that skill", _compare_skills())
	check("The themes and colors of the settings change the game, and can go back", _change_colors())

func _open(index: int) -> BattleInstance:
	var instance := BattleInstance.create(TestBattles.get_setup(index))
	add_child(instance)
	instance.player.pause()
	return instance

func _compare_moments() -> PackedStringArray:
	var problems := PackedStringArray()
	var rng := RandomNumberGenerator.new()
	for index in BATTLES:
		var instance := _open(index)
		var player := instance.player
		var shown := {}
		for panel in instance.view.panels:
			panel.show_numbers = panel.id % 2 == 0
		for x in MOMENTS:
			var time := player.timeline.duration * x / (MOMENTS - 1)
			player.go_to(time)
			shown[time] = _describe(instance.view)
		for x in MOMENTS * 2:
			player.go_to(rng.randf() * player.timeline.duration) # somewhere else
			var time: float = shown.keys()[rng.randi_range(0, MOMENTS - 1)]
			player.go_to(time)
			var difference := _find_difference(shown[time], _describe(instance.view))
			if difference:
				problems.append("battle %d at %.2f: %s" % [index, time, difference])
		instance.free()
	return problems

## everything that can be seen of a node and the ones under it, one line for each
func _describe(node: Node) -> PackedStringArray:
	var lines := PackedStringArray()
	if "visible" in node and not node.visible or node is DebugOverlay or node is InfoBox:
		return lines
	var line := str(node.get_path())
	for property in ["position", "rotation", "modulate", "text", "animation", "frame", "texture", "fill_ratio", "value"]:
		if property in node:
			var value: Variant = node.get(property)
			line += " %s" % str(snappedf(value, 0.0001) if value is float else value)
	lines.append(line)
	for child in node.get_children():
		lines.append_array(_describe(child))
	return lines

func _find_difference(a: PackedStringArray, b: PackedStringArray) -> String:
	for x in mini(a.size(), b.size()):
		if a[x] != b[x]:
			return "%s\n               and then %s" % [a[x], b[x]]
	return "" if a.size() == b.size() else "%d things and then %d" % [a.size(), b.size()]

func _compare_ends() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in BATTLES:
		var instance := _open(index)
		instance.player.play(5.0)
		while instance.player.is_playing():
			instance.player._process(FRAME)
		var shown := str(instance.player.moment.to_array())
		var real := str(BattleMoment.from_state(instance.battle.state).to_array())
		if shown != real:
			problems.append("battle %d ends like %s,\n               and shows %s" % [index, real, shown])
		instance.free()
	return problems

func _use_controls() -> PackedStringArray:
	var problems := PackedStringArray()
	var instance := _open(BATTLES[1])
	var player := instance.player
	var turns := player.timeline.turns
	var find := func(button: String) -> Node: return instance.view.get_node("%Controls").get_node("%" + button)
	var expect := func(what: String, time: float, playing: bool) -> void:
		if not is_equal_approx(player.time, time) or player.is_playing() != playing:
			problems.append("%s: at %.2f instead of %.2f, playing: %s" % [what, player.time, time, player.is_playing()])

	player.go_to(turns[5] + 0.05)
	find.call("StepBack").pressed.emit()
	expect.call("step back in the middle of a turn", turns[5], false)
	find.call("StepBack").pressed.emit()
	expect.call("step back at the start of a turn", turns[4], false)
	find.call("Step").pressed.emit()
	_play(player)
	expect.call("step", turns[5], false)
	find.call("End").pressed.emit()
	expect.call("end", player.timeline.duration, false)
	find.call("Play").pressed.emit()
	expect.call("play at the end starts again", 0.0, true)
	player._process(FRAME)
	expect.call("play", FRAME, true)
	find.call("Play").pressed.emit()
	expect.call("stop", FRAME, false)
	player.go_to(1.0)
	find.call("Rewind").pressed.emit()
	player._process(FRAME)
	expect.call("rewind", 1.0 - FRAME, true)
	_play(player)
	expect.call("rewind until the start", 0.0, false)
	player.go_to(3.0)
	find.call("Restart").pressed.emit()
	expect.call("restart", 0.0, false)

	player.go_to(turns[5] + 0.05)
	_press(instance, "step_back")
	expect.call("left arrow", turns[5], false)
	_press(instance, "step_forward")
	_play(player)
	expect.call("right arrow", turns[6], false)
	_press(instance, "play_pause")
	expect.call("space plays", turns[6], true)
	_press(instance, "play_pause")
	expect.call("space stops", turns[6], false)
	instance.free()
	return problems

func _show_numbers() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in BATTLES:
		var instance := _open(index)
		var player := instance.player
		var panels := instance.view.panels
		var expect := func(what: String, ids: Array) -> void:
			var open := range(panels.size()).filter(func(id): return panels[id].get_node("%Numbers").visible \
				and not panels[id].mana_panel.visible and panels[id].get_node("%NumbersButton").button_pressed)
			if open != ids:
				problems.append("battle %d, %s: the numbers of %s are open, instead of %s" % [index, what, open, ids])
		var before := _describe(instance.view)
		player.go_to(player.timeline.duration * 0.5)
		panels[2].get_node("%NumbersButton").button_pressed = true
		expect.call("the button of one", [2])
		_press(instance, "numbers")
		expect.call("the key with one open", range(panels.size()))
		player.play()
		for x in 60:
			player._process(FRAME)
		player.go_to(player.timeline.duration)
		for id in panels.size():
			var stats := player.moment.stats.fighters[id]
			var numbers := _get_numbers(panels[id])
			if numbers["Dealt"] != Utils.format_number(stats.dealt) or numbers["Walked"] != Utils.format_number(stats.walked):
				problems.append("battle %d: fighter %d shows %s, and it did %.1f and walked %.1f" % [
					index, id, numbers, stats.dealt, stats.walked])
		var sources := (instance.view.get_node("%InfoBox") as InfoBox)._sources
		for control in sources:
			if control is BattleLine or control is FrontChart: continue # they need the mouse
			if RematchBox.ANSWERS.any(func(path): return control == instance.view.get_node("%Summary").get_node(path)): continue # they need some time. RematchTests checks them
			var is_empty: bool = control is BattleSummary or control is NumberRow and control.get_node("%Name").text == ""
			if (sources[control].call() == "") != is_empty:
				problems.append("battle %d: %s says \"%s\"" % [index, control.get_path(), sources[control].call()])
		_press(instance, "numbers")
		expect.call("the key with all open", [])
		player.go_to(0.0)
		var difference := _find_difference(before, _describe(instance.view))
		if difference:
			problems.append("battle %d after closing them: %s" % [index, difference])
		instance.free()
	return problems

func _use_summary() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in BATTLES:
		var instance := _open(index)
		var view := instance.view
		var player := instance.player
		var won := instance.battle.state.won
		var summary: BattleSummary = view.get_node("%Summary")
		var button: Button = view.get_node("%Controls").get_node("%Summary")
		var expect := func(what: String, open: bool, with_button: bool) -> void:
			view._process(0.0)
			var numbers := view.panels.map(func(panel): return panel.show_numbers)
			var expected := range(view.panels.size()).map(func(id): return open or id == 2)
			if summary.visible != open or button.visible != with_button or button.button_pressed != open or numbers != expected:
				problems.append("battle %d, %s: open %s, button %s and pressed %s, numbers %s" % [
					index, what, summary.visible, button.visible, button.button_pressed, numbers])

		view.panels[2].show_numbers = true
		expect.call("at the start", false, false)
		player.go_to(player.timeline.duration - 0.05)
		expect.call("before the end", false, false)
		player.play(1.0)
		player._process(0.1)
		expect.call("just after the end", false, false)
		player._process(Defines.Visuals.SUMMARY_DELAY)
		expect.call("some time after the end", true, true)
		player.pause()
		player.go_to(player.timeline.duration)
		summary.get_node("%Close").pressed.emit()
		expect.call("closed", false, true)
		button.button_pressed = true
		expect.call("opened again with the button", true, true)
		player.go_to(1.0)
		expect.call("back in the battle", false, false)
		player.go_to(player.timeline.duration)
		expect.call("at the end again", true, true)

		if summary.get_node("%Result").text != ("Victory" if won else "Defeat") \
				or not summary.get_node("%Reason").text.begins_with("You won" if won else "You lost"):
			problems.append("battle %d: %s. %s" % [index, summary.get_node("%Result").text, summary.get_node("%Reason").text])
		var asked := []
		view.capture_requested.disconnect(instance._on_capture_requested)
		view.leave_requested.disconnect(instance._on_leave_requested)
		view.capture_requested.connect(asked.append)
		view.leave_requested.connect(asked.append.bind("leave"))
		var buttons := view.panels.map(func(panel): return panel.get_node("%CaptureButton"))
		buttons.append(view.get_node("%Controls").get_node("%Continue"))
		view.get_node("%Controls")._process(0.0)
		for x in buttons.filter(func(shown): return shown.is_visible_in_tree()):
			x.pressed.emit()
		if asked != ([4, 5, 6, 7] if won else ["leave"]):
			problems.append("battle %d: the buttons at the end ask for %s" % [index, asked])
		problems.append_array(_compare_chart(index, instance))
		instance.free()
	return problems

func _keep_last_battle() -> PackedStringArray:
	var problems := PackedStringArray()
	var kept := RunManager.last_battle
	for index in BATTLES:
		var instance := _open(index)
		instance.player.go_to(instance.player.timeline.duration)
		instance.view._process(0.0)
		var expected := _get_texts([instance.view.get_node("%Summary"), instance.view.get_node("%Panels")])
		ResourceSaver.save(LastBattle.from_battle(instance.battle), TEMP_FILE)
		instance.free()

		RunManager.last_battle = ResourceLoader.load(TEMP_FILE, "", ResourceLoader.CACHE_MODE_IGNORE)
		var screen := _open_last_battle()
		var shown := _get_texts([screen.get_node("%Summary"), screen.get_node("%Panels")])
		if shown != expected or not screen.get_node("%Summary").visible or screen.get_node("%Message").visible:
			problems.append("battle %d: %s" % [index, _find_difference(expected, shown)])
		screen.get_node("%Summary").get_node("%Close").pressed.emit()
		if screen.visible:
			problems.append("battle %d: its last battle doesn't close" % index)
		screen.free()

		RunManager.last_battle = ResourceLoader.load(TEMP_FILE, "", ResourceLoader.CACHE_MODE_IGNORE)
		RunManager.last_battle.turns += 1 # as if the game had changed since then
		screen = _open_last_battle()
		if screen.get_node("%Summary").visible or not screen.get_node("%Message").visible:
			problems.append("battle %d: it shows a battle that didn't end like this" % index)
		screen.free()
	RunManager.last_battle = kept
	DirAccess.remove_absolute(TEMP_FILE)
	return problems

func _watch_last_battle() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in BATTLES.slice(0, 4):
		var instance := _open(index)
		instance.player.go_to(5.0)
		var expected := _get_texts([instance.view.get_node("%Panels")])
		var last_battle := LastBattle.from_battle(instance.battle)
		instance.free()

		instance = BattleInstance.create(last_battle.setup)
		instance.is_replay = true
		add_child(instance)
		instance.player.pause()
		instance.player.go_to(5.0)
		var shown := _get_texts([instance.view.get_node("%Panels")])
		if shown != expected:
			problems.append("battle %d: %s" % [index, _find_difference(expected, shown)])
		var back: Button = instance.view.get_node("%Controls").get_node("%Continue")
		for time in [1.0, instance.player.timeline.duration]:
			instance.player.go_to(time)
			instance.on_q_pressed()
			instance.view.get_node("%Controls")._process(0.0)
			instance.view._process(0.0)
			if not back.visible or back.text != "Back":
				problems.append("battle %d: it can't go back at %.1f s" % [index, time])
			if instance.view.panels.any(func(panel): return panel.get_node("%CaptureButton").visible):
				problems.append("battle %d: something can be captured at %.1f s" % [index, time])
		instance.free()
	return problems

func _show_fighter_screens() -> PackedStringArray:
	var problems := PackedStringArray()
	var kept := RunManager.last_battle
	var kept_heroes := RunManager.heroes
	RunManager.heroes = []
	for id in Defines.TEAM_SIZE:
		RunManager.heroes.append(HeroState.new())
		RunManager.heroes[id].id = id
		RunManager.heroes[id].critter = Critter.from_enemy(Utils.get_entries(Defines.enemies)[id])
	for index in BATTLES:
		var instance := _open(index)
		instance.player.go_to(instance.player.timeline.duration)
		RunManager.last_battle = LastBattle.from_battle(instance.battle)
		var screen: SkillSelection = load("res://Systems/Run/Visuals/SkillSelection/SkillSelection.tscn").instantiate()
		add_child(screen)
		for id in [2, 0, 1, 3, 2]:
			screen.display(RunManager.heroes[id])
			instance.view.panels[id].show_numbers = true
			var expected := _get_texts([instance.view.panels[id].get_node("%Numbers")])
			var shown := _get_texts(screen.get_node("%Numbers").get_children().filter(func(page): return page.visible))
			if shown != expected or not screen.get_node("%LastBattlePanel").visible:
				problems.append("battle %d, fighter %d: %s" % [index, id, _find_difference(expected, shown)])
		instance.free()
		screen.free()
	RunManager.last_battle = null
	var empty: SkillSelection = load("res://Systems/Run/Visuals/SkillSelection/SkillSelection.tscn").instantiate()
	add_child(empty)
	empty.display(RunManager.heroes[0])
	if empty.get_node("%LastBattlePanel").visible:
		problems.append("it shows a last battle before the first one")
	empty.free()
	RunManager.last_battle = kept
	RunManager.heroes = kept_heroes
	return problems

## the ends of the field are the sides of the window, and the scenery and the bars have no empty places around them
func _change_window() -> PackedStringArray:
	var problems := PackedStringArray()
	var window := SubViewport.new()
	add_child(window)
	window.size = Defines.Visuals.SCREEN_SIZE
	var instance := BattleInstance.create(TestBattles.get_setup(BATTLES[0]))
	window.add_child(instance)
	instance.player.pause()
	instance.player.go_to(3.0)
	var view := instance.view
	for size: Vector2 in [Vector2(2560, 1080), Vector2(3840, 1080), Vector2(1920, 1200), Vector2(1920, 1440), Vector2(1920, 1080)]:
		window.size = size
		var picture: Sprite2D = view.get_node("%Scenery/Background")
		var covered := picture.get_global_transform() * picture.get_rect()
		if not covered.grow(1.0).encloses(Rect2(Vector2.ZERO, size)):
			problems.append("%s: the scenery is only in %s" % [size, covered])
		var ends := [view.field.to_global(Vector2(Defines.LEFT_BOUNDARY, 0)).x, view.field.to_global(Vector2(Defines.RIGHT_BOUNDARY, 0)).x]
		if absf(ends[0]) > 0.01 or absf(ends[1] - size.x) > 0.01:
			problems.append("%s: the field goes from %.1f to %.1f" % [size, ends[0], ends[1]])
		for bar: Control in [view.get_node("%TopPanel/ControlsPanel"), view.get_node("%Panels")]:
			var place := bar.get_global_rect()
			if place.position.x != 0.0 or place.end.x != size.x:
				problems.append("%s: %s is in %s" % [size, bar.name, place])
		if absf(view.get_node("%Panels").get_global_rect().end.y - size.y) > 1.0:
			problems.append("%s: the panels aren't at the bottom" % size)
		for id in view.panels.size():
			var fighter: Node2D = view.field.find_child("Fighter%d" % id, true, false)
			var place := fighter.global_position
			# others can be over it
			var found := view.field.get_fighter_at(place)
			if found < id or place.y < size.y * 0.2 or place.y > size.y * 0.6:
				problems.append("%s: fighter %d is at %s, and the mouse finds %d there" % [size, id, place, found])
	window.free()
	return problems

func _open_last_battle() -> LastBattleScreen:
	var screen: LastBattleScreen = load(Defines.LAST_BATTLE_SCENE).instantiate()
	screen.visible = false
	add_child(screen)
	screen.toggle()
	return screen

func _get_texts(nodes: Array[Node]) -> PackedStringArray:
	var texts := PackedStringArray()
	for node in nodes:
		for label: Label in node.find_children("*", "Label", true, false):
			texts.append(label.text)
	return texts

## the chart says where each team is in the same turn of the battle
func _compare_chart(index: int, instance: BattleInstance) -> PackedStringArray:
	var problems := PackedStringArray()
	var chart := FrontChart.new()
	chart.size = Vector2(800, 200)
	chart.start(BattleReport.new(instance.battle))
	var turns: int = instance.battle.state.turn
	var moment := instance.battle.events.start.copy()
	for event in instance.battle.events.events:
		if event.type == BattleEvent.Type.TURN_STARTED and event.turn % 7 == 0:
			var blue: float = moment.fighters.slice(0, 4).map(func(fighter): return fighter.position_x).max()
			var way := (blue - Defines.WIN_TRESHOLD_RED) / (Defines.WIN_TRESHOLD_BLUE - Defines.WIN_TRESHOLD_RED)
			var expected := "Turn %d\nYou: %d%% of the way" % [event.turn - 1, roundi(clampf(way, 0.0, 1.0) * 100.0)]
			var shown := chart.describe(chart.size.x * (event.turn - 2) / (turns - 1))
			if not shown.begins_with(expected + "\n"):
				problems.append("battle %d: the chart says %s, instead of %s" % [index, shown.c_escape(), expected.c_escape()])
		moment.apply(event)
	chart.free()
	return problems

## the numbers of the panel of a fighter, by their name
func _get_numbers(panel: FighterPanel) -> Dictionary[String, String]:
	var numbers: Dictionary[String, String] = {}
	for box in ["%Stats", "%Skills"]:
		for row in panel.get_node("%Numbers").get_node(box).get_children():
			numbers[row.get_node("%Name").text] = row.get_node("%Number").text
	return numbers

func _change_colors() -> PackedStringArray:
	var problems := PackedStringArray()
	var before := ThemeColors.get_picked()
	var theme_before := ThemeColors.get_theme()
	var themes := Defines.Visuals.THEMES
	var original: String = themes.keys()[0]
	var groups := Defines.Visuals.THEME_COLORS
	var boxes: Dictionary[StringName, ThemeBox] = {}
	for color_name in ThemeColors.get_color_names():
		boxes[color_name] = ThemeBox.new()
		boxes[color_name].background = color_name
	for group in groups:
		var color := Color(0.8, 0.3, 0.1)
		ThemeColors.pick(original, {group: color} as Dictionary[String, Color])
		if not boxes[groups[group][0]].bg_color.is_equal_approx(Color(color, boxes[groups[group][0]].bg_color.a)):
			problems.append("%s doesn't take the color" % group)
		for color_name in boxes:
			if (boxes[color_name].bg_color != ThemeColors.get_original(color_name)) != (color_name in groups[group]):
				problems.append("%s and %s" % [group, color_name])
	ThemeColors.pick(original, {"Text": Color.RED} as Dictionary[String, Color])
	var label := Label.new()
	add_child(label)
	if not label.get_theme_color("font_color").is_equal_approx(Color.RED):
		problems.append("the text is still %s" % label.get_theme_color("font_color"))
	ThemeColors.pick(original)
	if label.get_theme_color("font_color") != Defines.Visuals.TEXT:
		problems.append("the text doesn't go back")
	label.free()
	if not ThemeColors.get_differences().is_empty():
		problems.append("%s, the first theme, doesn't have the original colors" % original)
	for theme in themes:
		for group in themes[theme]:
			if not group in groups:
				problems.append("%s has a color for %s, which isn't a group" % [theme, group])
		ThemeColors.pick(theme)
		for back in ["PANEL_BACKGROUND", "INSET_BACKGROUND", "SCREEN_BACKGROUND"]:
			for text in ["TEXT", "TEXT_TITLE"]:
				var contrast := _get_contrast(ThemeColors.get_color(text), ThemeColors.get_color(back))
				if contrast < MIN_CONTRAST:
					problems.append("%s: %s is hard to read over %s (%.1f)" % [theme, text, back, contrast])
	ThemeColors.pick(theme_before, before)
	return problems

## how easy it is to read a color over another one, from 1 to 21
func _get_contrast(a: Color, b: Color) -> float:
	var light := a.srgb_to_linear().get_luminance() + 0.05
	var dark := b.srgb_to_linear().get_luminance() + 0.05
	return maxf(light, dark) / minf(light, dark)

func _press(instance: BattleInstance, action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	instance.get_node("%InputHandler")._input(event)

func _play(player: BattlePlayer) -> void:
	while player.is_playing():
		player._process(FRAME)

func _compare_skills() -> PackedStringArray:
	var problems := PackedStringArray()
	for index in BATTLES:
		var battle := Battle.new(TestBattles.get_setup(index))
		for skill in battle.state.skills.list:
			var fighter := skill.owner.id
			var ids := [battle.setup.get_generator_id(fighter), battle.setup.get_ultimate_id(fighter)]
			for place in battle.setup.fighters[fighter].skills.size():
				ids.append(battle.setup.get_skill_id(fighter, place))
			if not skill.id in ids or battle.setup.get_skill(skill.id).skill_name != skill.skill_name:
				problems.append("battle %d: %s of fighter %d isn't skill %d" % [index, skill, fighter, skill.id])
	return problems
