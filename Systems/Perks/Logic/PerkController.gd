extends Node
class_name PerkController

func _ready() -> void:
	EventBus.subscribe("request_perk_unlock", self)
	EventBus.subscribe("request_perk_remove", self)
	
func on_request_perk_unlock(perk:Perk) -> void:
	if perk.unlocked: return
	perk.unlocked = true
	perk.unlock_or_remove(true)

func on_request_perk_remove(perk:Perk) -> void:
	if not perk.unlocked: return
	perk.unlocked = false
	perk.unlock_or_remove(false)
