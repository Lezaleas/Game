extends Node

const PROJECTILE_SCENE = preload("res://Systems/Battle/Visuals/Projectile.tscn")

var view: BattleView

func on_cast(event: BattleEvent) -> void:
	# Play caster animation
	var caster_view := view.fighter_views[event.source]
	caster_view.play_magic_animation()
	
	# Spawn projectiles
	for result in view.battle.events.get_results(event):
		if result.type != BattleEvent.Type.HIT and result.type != BattleEvent.Type.EVADED: continue
		var target_view := view.fighter_views[result.target]
		target_view.lock_movement()
		var projectile = PROJECTILE_SCENE.instantiate()
		add_child(projectile)
		# Offset projectile start to handle sprite size? 
		projectile.setup(caster_view.position, target_view, view.turn_timer.anim_speed, func(): _on_projectile_hit(target_view))

func _on_projectile_hit(target_view) -> void:
	if target_view:
		target_view.unlock_movement()
		target_view.play_damaged_animation()
