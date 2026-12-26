@tool
extends Control

@onready var scaler = %Scaler

func _notification(what):
	if what == NOTIFICATION_RESIZED:
		scaler.scale = Vector2.ONE / Defines.Visuals.BAR_DRAW_SCALE
		scaler.size = size * Defines.Visuals.BAR_DRAW_SCALE
