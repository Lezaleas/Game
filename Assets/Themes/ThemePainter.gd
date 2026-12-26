extends Node
class_name ThemePainter
## Paints the textures that the theme uses for panels and buttons. They are pictures of the panel
## scenes used in battle, so the whole game shares their style and the colors of the theme.
##
## It works by itself. When the player changes the colors in the settings, it paints the textures of the
## running game again. And if one of those scenes or the colors of Defines.Visuals changed, the next time
## the game runs from the editor it also saves the new textures in the project

const FOLDER = "res://Assets/Themes/BlueUI/"
const PAINTED_FROM = FOLDER + "painted_from.txt" # code of the scenes and colors used the last time
const PANEL = "res://Scenes/Panel.tscn"
const SMALL_PANEL = "res://Scenes/PanelSmall.tscn"
const INSET = "res://Scenes/PanelInside.tscn"
const SHADER = "res://Assets/Shaders/DefaultBorder2.gdshader"
const PADDING = 8 # space around each panel, for its shadow

static var _shown: Dictionary[StringName, Color] = {} # the colors that were different when they were painted

var _is_painting := false

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		queue_free()
		return
	if OS.has_feature("editor"):
		await _update_project()
	ThemeColors.events.changed.connect(_update)
	_update()

## paints the textures again if they don't have the colors of now
func _update() -> void:
	if _is_painting: return # it will see the new colors when it finishes
	_is_painting = true
	while _shown != ThemeColors.get_differences():
		var colors := ThemeColors.get_differences()
		await _paint_all()
		_shown = colors
	_is_painting = false

## saves the textures in the project if they aren't up to date. They always have the original colors
func _update_project() -> void:
	var code := _get_code()
	if code == FileAccess.get_file_as_string(PAINTED_FROM): return
	var theme := ThemeColors.get_theme()
	var picked := ThemeColors.get_picked()
	ThemeColors.pick(Defines.Visuals.THEMES.keys()[0]) # it has the original colors
	var images := await _paint_all()
	for texture_name in images:
		images[texture_name].save_png(FOLDER + texture_name + ".png")
	FileAccess.open(PAINTED_FROM, FileAccess.WRITE).store_string(code)
	_shown = {}
	ThemeColors.pick(theme, picked)

## returns a code that changes when the textures of the project have to be painted again
func _get_code() -> String:
	var text := str(ThemeColors.get_original(&"INSET_BACKGROUND"))
	for path in [PANEL, SMALL_PANEL, INSET, SHADER]:
		text += FileAccess.get_file_as_string(path).replace("\r", "")
	for color_name in ThemeColors.get_color_names():
		if color_name in text:
			text += str(ThemeColors.get_original(color_name))
	return text.md5_text()

## paints the three textures, shows them in the running game and returns their images by name
func _paint_all() -> Dictionary[String, Image]:
	var panels: Dictionary[String, SubViewport] = {
		"frame": _place(PANEL, Vector2i(128, 128)),
		"plate": _place(SMALL_PANEL, Vector2i(96, 40)),
		# this one is translucent
		"inset": _place(INSET, Vector2i(96, 96), ThemeColors.get_color(&"INSET_BACKGROUND"))}
	# how much of the space around each panel is kept: left, top, right and bottom. The last one has a
	# margin around it
	var shadows := {"frame": [3, 1, 5, 7], "plate": [4, 1, 4, 7], "inset": [-8, -8, -8, -8]}
	for i in 3: # until their containers are in place
		await RenderingServer.frame_post_draw
	var images: Dictionary[String, Image] = {}
	for texture_name in panels:
		var viewport := panels[texture_name]
		var shadow: Array = shadows[texture_name]
		var area := Rect2i(Vector2i(PADDING, PADDING), viewport.size - Vector2i(PADDING, PADDING) * 2)
		area = area.grow_individual(shadow[0], shadow[1], shadow[2], shadow[3])
		var image := viewport.get_texture().get_image().get_region(area)
		images[texture_name] = image
		RenderingServer.texture_replace(load(FOLDER + texture_name + ".png").get_rid(),
			RenderingServer.texture_2d_create(image))
		viewport.queue_free()
	return images

## puts a panel where the player can't see it
func _place(scene: String, size: Vector2i, background := Color.TRANSPARENT) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = size + Vector2i(PADDING, PADDING) * 2
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var back := ColorRect.new()
	back.color = background
	back.size = viewport.size
	viewport.add_child(back)
	var panel: Control = load(scene).instantiate()
	viewport.add_child(panel)
	panel.position = Vector2(PADDING, PADDING)
	panel.size = size
	return viewport
