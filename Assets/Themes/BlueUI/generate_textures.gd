extends SceneTree

# Renders the layered panel scenes used in battle into 9-patch textures for game_theme.tres.
# Run again after changing one of those scenes:
#   godot --path . --script res://Assets/Themes/BlueUI/generate_textures.gd
# (needs a window; --headless cannot render)

const OUT_DIR := "res://Assets/Themes/BlueUI/"
const PADDING := 8

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	# name, layers (bottom to top), size
	await _render("frame", ["res://Scenes/Panel.tscn"], Vector2i(128, 128))
	await _render_inset(Vector2i(96, 96))
	await _render("plate", ["res://Scenes/PanelSmall.tscn"], Vector2i(96, 40))
	quit()

func _render(file_name: String, layers: Array, size: Vector2i) -> void:
	var viewport := SubViewport.new()
	viewport.size = size + Vector2i(PADDING, PADDING) * 2
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	for path in layers:
		var panel: Control = load(path).instantiate()
		viewport.add_child(panel)
		panel.position = Vector2(PADDING, PADDING)
		panel.size = Vector2(size)
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	# Keep the drop shadow but drop the empty border around it.
	var used := image.get_used_rect()
	image.get_region(used).save_png(OUT_DIR + file_name + ".png")
	print(file_name, " panel_at=", Vector2i(PADDING, PADDING) - used.position, " texture=", used.size)
	viewport.queue_free()

# PanelInside is translucent and drawn with a margin, so render it over the frame's fill
# colour and cut away the margin.
func _render_inset(size: Vector2i) -> void:
	const MARGIN := 8
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var fill := ColorRect.new()
	fill.color = Color(0.0, 0.235, 0.43)
	fill.size = Vector2(size)
	viewport.add_child(fill)
	var panel: Control = load("res://Scenes/PanelInside.tscn").instantiate()
	viewport.add_child(panel)
	panel.size = Vector2(size)
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	image.get_region(Rect2i(Vector2i(MARGIN, MARGIN), size - Vector2i(MARGIN, MARGIN) * 2)).save_png(OUT_DIR + "inset.png")
	viewport.queue_free()
