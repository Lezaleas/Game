extends Node
class_name ThemePainter
## Paints the textures that the theme uses for panels and buttons. They are pictures of the panel
## scenes used in battle, so the whole game shares their style and the colors of Defines.Visuals.
##
## It works by itself: if one of those scenes or colors changed, the next time the game runs from the
## editor it paints the textures again and saves them. Games that are exported just use the textures

const FOLDER = "res://Assets/Themes/BlueUI/"
const PAINTED_FROM = FOLDER + "painted_from.txt" # code of the scenes and colors used the last time
const PANEL = "res://Scenes/Panel.tscn"
const SMALL_PANEL = "res://Scenes/PanelSmall.tscn"
const INSET = "res://Scenes/PanelInside.tscn"
const SHADER = "res://Assets/Shaders/DefaultBorder2.gdshader"
const PADDING = 8 # space around each panel, for its shadow

func _ready() -> void:
	if OS.has_feature("editor") and DisplayServer.get_name() != "headless":
		var code := _get_code()
		if code != FileAccess.get_file_as_string(PAINTED_FROM):
			await _paint("frame", PANEL, Vector2i(128, 128), [3, 1, 5, 7])
			await _paint("plate", SMALL_PANEL, Vector2i(96, 40), [4, 1, 4, 7])
			# this one is translucent and has a margin around it
			await _paint("inset", INSET, Vector2i(96, 96), [-8, -8, -8, -8], Defines.Visuals.INSET_BACKGROUND)
			FileAccess.open(PAINTED_FROM, FileAccess.WRITE).store_string(code)
	queue_free()

## returns a code that changes when the textures have to be painted again
func _get_code() -> String:
	var text := str(Defines.Visuals.INSET_BACKGROUND)
	for path in [PANEL, SMALL_PANEL, INSET, SHADER]:
		text += FileAccess.get_file_as_string(path).replace("\r", "")
	for color_name in ThemeBox.get_color_names():
		if color_name in text:
			text += str(ThemeBox.get_color(color_name))
	return text.md5_text()

## paints a panel, saves it and shows it in the running game. shadow is how much of the space around
## the panel is kept: left, top, right and bottom
func _paint(texture_name: String, scene: String, size: Vector2i, shadow: Array, background := Color.TRANSPARENT) -> void:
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
	for i in 3: # until its containers are in place
		await RenderingServer.frame_post_draw
	var area := Rect2i(Vector2i(PADDING, PADDING), size).grow_individual(shadow[0], shadow[1], shadow[2], shadow[3])
	var image := viewport.get_texture().get_image().get_region(area)
	var path := FOLDER + texture_name + ".png"
	image.save_png(path)
	RenderingServer.texture_replace(load(path).get_rid(), RenderingServer.texture_2d_create(image))
	viewport.queue_free()
