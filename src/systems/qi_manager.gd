class_name QiManager
extends Node

## Qi Manager - Manages Qi resource for combat
## Qi is the energy resource used to play cards

var player: Player = null
var current_qi: int = 0
var max_qi: int = 0
var base_qi_per_turn: int = 3

signal qi_changed(current: int, maximum: int)
signal qi_depleted()
signal qi_restored(amount: int)

func _ready():
	reset_qi()

func set_player(p: Player) -> void:
	player = p

func reset_qi():
	max_qi = base_qi_per_turn
	current_qi = max_qi
	qi_changed.emit(current_qi, max_qi)

func restore_qi_for_turn() -> void:
	"""Restore Qi at the start of player turn."""
	if player:
		player.restore_qi()
		current_qi = player.current_qi
		max_qi = player.max_qi
	else:
		current_qi = max_qi
	qi_changed.emit(current_qi, max_qi)

func can_spend_qi(amount: int) -> bool:
	if player:
		return player.has_enough_qi(amount)
	return current_qi >= amount

func spend_qi(amount: int) -> bool:
	if player:
		return player.spend_qi(amount)
	
	if amount > current_qi:
		return false
	
	current_qi -= amount
	qi_changed.emit(current_qi, max_qi)
	
	if current_qi <= 0:
		qi_depleted.emit()
	
	return true

func set_max_qi(value: int):
	max_qi = max(value, 0)
	if current_qi > max_qi:
		current_qi = max_qi
	qi_changed.emit(current_qi, max_qi)

func increase_max_qi(amount: int):
	max_qi += amount
	qi_changed.emit(current_qi, max_qi)

func restore_qi(amount: int):
	var previous = current_qi
	current_qi = min(current_qi + amount, max_qi)
	var restored = current_qi - previous
	if restored > 0:
		qi_restored.emit(restored)
		qi_changed.emit(current_qi, max_qi)

func has_enough_qi(amount: int) -> bool:
	return can_spend_qi(amount)

func get_qi_ratio() -> float:
	if max_qi <= 0:
		return 0.0
	return float(current_qi) / float(max_qi)

func start_turn():
	restore_qi_for_turn()

func end_turn():
	pass
