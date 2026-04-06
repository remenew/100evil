class_name BattleContext
extends RefCounted

## Battle Context - Provides context for card effect execution
## Passed to effects when they execute

var player: CombatEntity            # The player character
var target_enemy: CombatEntity      # Currently selected/targeted enemy
var enemies: Array = []    # All enemies in combat (using plain Array to avoid type mismatch)
var deck_manager: DeckManager       # Reference to deck manager (for draw effects)
var combo_count: int = 0            # Current combo count
var last_element: Element.Type = Element.Type.NONE  # Last played element

func _init(p_player: CombatEntity, p_target: CombatEntity, p_enemies: Array, p_deck: DeckManager = null):
	player = p_player
	target_enemy = p_target
	enemies = p_enemies
	deck_manager = p_deck

## Get all alive enemies
func get_alive_enemies() -> Array:
	var alive = []
	for enemy in enemies:
		if enemy.is_alive:
			alive.append(enemy)
	return alive

## Check if there are any enemies alive
func has_alive_enemies() -> bool:
	for enemy in enemies:
		if enemy.is_alive:
			return true
	return false

## Get random alive enemy
func get_random_enemy() -> CombatEntity:
	var alive = get_alive_enemies()
	if alive.size() > 0:
		return alive[randi() % alive.size()]
	return null

## Set the target enemy (used when player selects a different target)
func set_target(enemy: CombatEntity) -> void:
	target_enemy = enemy
